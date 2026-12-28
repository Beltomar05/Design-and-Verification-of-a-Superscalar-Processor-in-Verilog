#!/usr/bin/env python3
"""regress.py - self-checking regression for every ECE447-RISC32 core and policy.

For each program: assemble with the M1 assembler -> run the M1 golden ISS ->
simulate each selected configuration with tb_prog.v -> compare all 16 integer
registers, all 16 FP registers, all of data memory and the retired-instruction
count. Any difference is a FAIL. Performance counters go to a CSV.

Program format (.s): ECE447-RISC32 assembly as accepted by asm_and_sim.py, plus
data directives that this script reads and removes before assembling:
    .word  <word_index> <value>     initial data-memory word (int or 0x hex)
    .float <word_index> <value>     initial data-memory word (binary32 float)
    .preload                        optional. Everything above this line is a setup
                                    prologue: the golden ISS runs it, but the RTL does
                                    not. The RTL starts at the line below, with its
                                    registers preloaded (+regs) to the ISS state after
                                    the prologue. Used to time the Sheet 4 programs the
                                    way the course does (all operands ready at cycle 1).

Examples
    python regress.py                         # all programs, configs S A B Au Bu (+ C if M3 exists)
    python regress.py -c A B -p ../programs/sheet4_q1_dep12.s
    python regress.py -s random -c all
    python regress.py -c TA TB TC              # the single top level superscalar_top.v (POLICY = 0/1/2)
"""
import argparse
import csv
import glob
import os
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
# Two layouts are supported:
#   * development repo: this file is SHARED_Mandatory_Test_Programs/regression/regress.py
#   * submission tree:  this file is FINAL_SUBMISSION/scripts/regress.py next to rtl/ tb/ programs/ docs/
FINAL_LAYOUT = os.path.isdir(os.path.join(HERE, '..', 'rtl', 'm1'))
if FINAL_LAYOUT:
    REPO = os.path.dirname(HERE)
    M1_RTL = os.path.join(REPO, 'rtl', 'm1')
    M2_RTL = os.path.join(REPO, 'rtl', 'm2')
    M3_RTL = os.path.join(REPO, 'rtl', 'm3')
    M1_SCRIPTS = HERE                       # unchanged copy of the frozen M1 asm_and_sim.py
    TB_PROG = os.path.join(REPO, 'tb', 'tb_prog.v')
    PROGRAMS = os.path.join(REPO, 'programs')
    DIRECTED = os.path.join(PROGRAMS, 'directed')
    CYCLE_TABLES = os.path.join(REPO, 'docs', 'cycle_tables')
else:
    SHARED = os.path.dirname(HERE)
    REPO = os.path.dirname(SHARED)
    M1_RTL = os.path.join(REPO, 'M1_Specification_and_Scalar_Baseline', 'outputs', 'rtl')
    M1_SCRIPTS = os.path.join(REPO, 'M1_Specification_and_Scalar_Baseline', 'outputs', 'scripts')
    M2_RTL = os.path.join(REPO, 'M2_Dual_Issue_In_Order_Superscalar', 'outputs', 'rtl')
    M3_RTL = os.path.join(REPO, 'M3_Register_Renaming_and_Out_of_Order', 'outputs', 'rtl')
    TB_PROG = os.path.join(HERE, 'tb_prog.v')
    PROGRAMS = os.path.join(SHARED, 'programs')
    DIRECTED = os.path.join(SHARED, 'directed_tests')
    CYCLE_TABLES = os.path.join(REPO, 'M4_Evaluation_Demo_and_Report', 'outputs', 'cycle_tables')
BUILD = os.path.join(REPO, 'build', 'regression')
sys.path.insert(0, M1_SCRIPTS)
from asm_and_sim import assemble, run_iss, f32_to_bits, u32  # noqa: E402  (frozen M1, read-only)

# name -> tb_prog parameters
CONFIGS = {
    'S':      dict(CORE=0),
    'A':      dict(CORE=1),
    'B':      dict(CORE=2),
    'Au':     dict(CORE=1, UNIT_LAT=1),
    'Bu':     dict(CORE=2, UNIT_LAT=1),
    'C':      dict(CORE=3),
    'Cu':     dict(CORE=3, UNIT_LAT=1),
    'C_alu1': dict(CORE=3, NUM_ALU=1),
    'C_alu4': dict(CORE=3, NUM_ALU=4),
    'Cu_alu4': dict(CORE=3, NUM_ALU=4, UNIT_LAT=1),
    'C_rob8':  dict(CORE=3, ROB_SIZE=8),
    'C_rob32': dict(CORE=3, ROB_SIZE=32, WINDOW=16),
    'C_win4':  dict(CORE=3, WINDOW=4),
    'C_win16': dict(CORE=3, WINDOW=16),
    'C_nt':    dict(CORE=3, BTFN=0),
    # the single top level superscalar_top.v, POLICY selected by parameter
    'TA':      dict(CORE=4, TOP_POLICY=0),
    'TB':      dict(CORE=4, TOP_POLICY=1),
    'TC':      dict(CORE=4, TOP_POLICY=2),
}
M3_AVAILABLE = os.path.exists(os.path.join(M3_RTL, 'superscalar_cpu_m3.v'))
MAIN = ['S', 'A', 'B', 'Au', 'Bu'] + (['C', 'Cu'] if M3_AVAILABLE else [])
TOP = ['TA', 'TB', 'TC'] if M3_AVAILABLE else []
SWEEP = ['C_alu1', 'C_alu4', 'Cu_alu4', 'C_rob8', 'C_rob32', 'C_win4', 'C_win16', 'C_nt'] if M3_AVAILABLE else []

SUITES = {
    'benchmarks': [os.path.join(PROGRAMS, '*.s')],
    'directed':   [os.path.join(DIRECTED, '*.s')],
    'random':     [os.path.join(PROGRAMS, 'random', '*.s')],
    'preloaded':  [os.path.join(PROGRAMS, 'preloaded', '*.s')],
}
SUITES['default'] = SUITES['benchmarks'] + SUITES['directed'] + SUITES['preloaded']
SUITES['all'] = SUITES['default'] + SUITES['random']


def parse_program(path):
    """Returns (assembly text without data directives, {word_index: value}).

    With a .preload line the text is returned as (prologue, body) instead."""
    dmem, lines, pro = {}, [], None
    for raw in open(path):
        if re.match(r'\s*\.preload\b', raw):
            pro, lines = ''.join(lines), []
            continue
        m = re.match(r'\s*\.(word|float)\s+(\S+)\s+(\S+)', raw)
        if m:
            idx = int(m.group(2), 0)
            dmem[idx] = f32_to_bits(float(m.group(3))) if m.group(1) == 'float' else u32(int(m.group(3), 0))
        else:
            lines.append(raw)
    if pro is not None:
        return (pro, ''.join(lines)), dmem
    return ''.join(lines), dmem


def rtl_sources(cfg):
    files = sorted(glob.glob(os.path.join(M1_RTL, '*.v'))) + sorted(glob.glob(os.path.join(M2_RTL, '*.v')))
    if cfg.get('CORE', 0) >= 3:
        files += sorted(glob.glob(os.path.join(M3_RTL, '*.v')))
    return files + [TB_PROG]


def build(name, trace=False):
    cfg = CONFIGS[name]
    os.makedirs(BUILD, exist_ok=True)
    out = os.path.join(BUILD, f"sim_{name}.vvp")
    srcs = rtl_sources(cfg)
    if os.path.exists(out) and os.path.getmtime(out) > max(os.path.getmtime(s) for s in srcs):
        return out
    cmd = ['iverilog', '-g2012', '-I', M1_RTL, '-o', out]
    for k, v in cfg.items():
        cmd += ['-P', f'tb_prog.{k}={v}']
    r = subprocess.run(cmd + srcs, capture_output=True, text=True)
    if r.returncode:
        sys.exit(f"compile {name} failed:\n{r.stderr}")
    return out


def prepare(path):
    """Assemble + golden ISS. Writes hex files and returns (name, prefix, golden)."""
    name = os.path.splitext(os.path.basename(path))[0]
    src, dmem = parse_program(path)
    pref = os.path.join(BUILD, 'progs', name)
    os.makedirs(os.path.dirname(pref), exist_ok=True)
    if os.path.exists(pref + '.regs.hex'):
        os.remove(pref + '.regs.hex')
    if isinstance(src, tuple):
        pro, body = src
        pro_words = assemble(pro)
        gold = run_iss(assemble(pro + '\n' + body), dmem, max_steps=200000)
        gold = dict(gold, instr_retired=gold['instr_retired'] - len(pro_words))
        pre = run_iss(pro_words + [0xFC000000], dmem, max_steps=200000)   # prologue + HALT
        with open(pref + '.regs.hex', 'w') as f:
            f.write('\n'.join(f"{v:08x}" for v in list(pre['irf']) + list(pre['frf'])) + '\n')
        words = assemble(body)
    else:
        words = assemble(src)
        gold = run_iss(words, dmem, max_steps=200000)
    with open(pref + '.imem.hex', 'w') as f:
        f.write('\n'.join(f"{w:08x}" for w in words) + '\n')
    with open(pref + '.dmem.hex', 'w') as f:
        f.write('\n'.join(f"{dmem.get(i, 0):08x}" for i in range(1024)) + '\n')
    return name, pref, gold


def read_dump(path):
    d = dict(R={}, F={}, M={}, P={})
    for line in open(path):
        p = line.split()
        if p[0] in ('HALTED', 'CYCLES', 'RETIRED'):
            d[p[0]] = int(p[1])
        elif p[0] in ('R', 'F', 'M'):
            d[p[0]][int(p[1])] = int(p[2], 16) if 'x' not in p[2].lower() else None
        elif p[0] == 'P':
            d['P'][p[1]] = int(p[2])
    return d


def compare(gold, d):
    errs = []
    if not d.get('HALTED'):
        errs.append('TIMEOUT (no HALT)')
    for i in range(16):
        if d['R'].get(i) != gold['irf'][i]:
            errs.append(f"R{i}: expected {gold['irf'][i]:08x} got {d['R'].get(i)}")
        if d['F'].get(i) != gold['frf'][i]:
            errs.append(f"F{i}: expected {gold['frf'][i]:08x} got {d['F'].get(i)}")
    gm = gold['dmem_nonzero']
    for a in sorted(set(gm) | set(d['M'])):
        if gm.get(a, 0) != d['M'].get(a, 0):
            errs.append(f"mem[{a}]: expected {gm.get(a, 0):08x} got {d['M'].get(a)}")
    if d.get('RETIRED') != gold['instr_retired']:
        errs.append(f"retired: expected {gold['instr_retired']} got {d.get('RETIRED')}")
    return errs


def run_one(sim, cfg, name, pref, gold, max_cycles, trace=None):
    dump = f"{pref}.{cfg}.dump"
    if os.path.exists(dump):
        os.remove(dump)
    cmd = ['vvp', '-n', sim, f"+imem={pref}.imem.hex", f"+dmem={pref}.dmem.hex",
           f"+dump={dump}", f"+max={max_cycles}"]
    if trace:
        cmd.append(f"+trace={trace}")
    if os.path.exists(pref + '.regs.hex'):
        cmd.append(f"+regs={pref}.regs.hex")
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
    if not os.path.exists(dump):
        return name, cfg, ['simulation failed: ' + (r.stdout + r.stderr)[-400:]], None
    d = read_dump(dump)
    return name, cfg, compare(gold, d), d


def select_configs(args):
    out = []
    for c in args:
        if c == 'main':
            out += MAIN
        elif c == 'sweep':
            out += SWEEP
        elif c == 'top':
            out += TOP
        elif c == 'all':
            out += MAIN + SWEEP + TOP
        elif c in CONFIGS:
            out.append(c)
        else:
            sys.exit(f"unknown config {c}; choose from {', '.join(CONFIGS)}")
    return list(dict.fromkeys(out))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('-s', '--suite', default='default', choices=SUITES)
    ap.add_argument('-p', '--programs', nargs='*')
    ap.add_argument('-c', '--configs', nargs='*', default=['main'])
    ap.add_argument('--csv')
    ap.add_argument('--max', type=int, default=200000)
    ap.add_argument('-j', type=int, default=os.cpu_count() or 2)
    a = ap.parse_args()

    cfgs = select_configs(a.configs)
    files = []
    for pat in (a.programs or SUITES[a.suite]):
        files += sorted(glob.glob(pat))
    if not files:
        sys.exit("no programs found")
    sims = {c: build(c) for c in cfgs}
    progs = [prepare(f) for f in files]
    jobs = [(sims[c], c, n, p, g, a.max) for n, p, g in progs for c in cfgs]
    with ThreadPoolExecutor(max_workers=a.j) as ex:
        results = list(ex.map(lambda j: run_one(*j), jobs))

    by = {(n, c): (e, d) for n, c, e, d in results}
    w = max(len(n) for n, _, _ in progs)
    print(f"{'program':<{w}}  " + '  '.join(f"{c:>12s}" for c in cfgs))
    fails, rows = 0, []
    for n, _, g in progs:
        cells = []
        for c in cfgs:
            e, d = by[(n, c)]
            if e:
                fails += 1
                cells.append(f"{'FAIL':>12s}")
            else:
                cells.append(f"{d['CYCLES']:>7d} PASS")
                rows.append(dict(program=n, config=c, cycles=d['CYCLES'], retired=d['RETIRED'], **d['P']))
        print(f"{n:<{w}}  " + '  '.join(cells))
    for n, c, e, d in results:
        if e:
            print(f"\n--- {n} [{c}] ---")
            for x in e[:12]:
                print("   " + x)
    print(f"\n{len(results) - fails}/{len(results)} runs passed "
          f"({len(progs)} programs x {len(cfgs)} configs)")
    if a.csv and rows:
        keys = []
        for r in rows:
            keys += [k for k in r if k not in keys]
        os.makedirs(os.path.dirname(os.path.abspath(a.csv)), exist_ok=True)
        with open(a.csv, 'w', newline='') as f:
            wr = csv.DictWriter(f, fieldnames=keys)
            wr.writeheader()
            wr.writerows(rows)
        print(f"performance counters -> {a.csv}")
    sys.exit(1 if fails else 0)


if __name__ == '__main__':
    main()
