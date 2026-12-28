#!/usr/bin/env python3
"""pipetable.py - cycle-by-cycle execution tables from real RTL simulation traces.

Runs a program with tracing on the chosen configurations (it must also pass
the golden-ISS comparison) and writes, per configuration:
  * <prog>_<cfg>_cycles.csv : one row per cycle in the columns of
    M2 CYCLE_BY_CYCLE_TABLE_TEMPLATE.csv (issue lanes, ALU0, ALU1, FP ALU, LSU,
    stall reason, branch flush, completions)
  * a Markdown section: per-instruction timeline (issue cycle and unit,
    completion cycle; dispatch and commit for Policy C) and the
    cycle-by-cycle functional-unit usage table
Instructions tagged "# I<n>" in the source (I1..I12 of Sheet 4 Q1, ...) are
shown by that tag. Cycle 1 is the first cycle after reset.

Usage: pipetable.py ../programs/sheet4_q1_dep12.s -c A B C Au Cu
"""
import argparse
import csv
import os
import re
import sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import regress  # noqa: E402

FU_NAME = {0: 'ALU0', 1: 'ALU1', 2: 'FPU', 3: 'LSU'}


def listing(path):
    """pc word index -> (tag, instruction text), same line rules as asm_and_sim.assemble."""
    out, pc = {}, 0
    for raw in open(path):
        if re.match(r'\s*\.preload\b', raw):      # RTL program starts here (see regress.py)
            out, pc = {}, 0
            continue
        if re.match(r'\s*\.(word|float)\b', raw):
            continue
        tag = re.search(r'#\s*(?:BB\d\s+)?(I\d+)\b', raw)
        line = re.split(r'[#;]', raw, maxsplit=1)[0].strip()
        while ':' in line:
            line = line.split(':', 1)[1].strip()
        if not line:
            continue
        out[pc] = (tag.group(1) if tag else None, re.sub(r'\s+', ' ', line))
        pc += 1
    return out


def name_of(lst, pc):
    tag, txt = lst.get(pc, (None, f'pc{pc}'))
    return f"{tag} {txt}" if tag else txt


def parse_m2(path):
    """M2 trace -> per-cycle dicts and per-instance events (keyed by issue order)."""
    cycles, inst = [], []
    pending_fp, pending_ls = [], []
    for line in open(path):
        v = [int(x) for x in line.split()]
        cyc, i0, pc0, fu0, i1, pc1, fu1, fpv, fppc, lsv, lspc, sd, ss, si, br = v
        c = cyc + 1
        row = dict(cycle=c, lane0='', lane1='', ALU0='', ALU1='', FPU='', LSU='', stall='', flush=br, done=[])
        for iss, pc, fu, lane in ((i0, pc0, fu0, 'lane0'), (i1, pc1, fu1, 'lane1')):
            if iss:
                e = dict(pc=pc, issue=c, unit=FU_NAME[fu])
                inst.append(e)
                row[lane] = pc
                row[FU_NAME[fu]] = pc
                if fu in (0, 1):
                    e['wb'] = c
                    row['done'].append(pc)
                elif fu == 2:
                    pending_fp.append(e)
                else:
                    pending_ls.append(e)
        if fpv and pending_fp:
            e = pending_fp.pop(0)
            e['wb'] = c
            row['done'].append(e['pc'])
        if lsv and pending_ls:
            e = pending_ls.pop(0)
            e['wb'] = c
            row['done'].append(e['pc'])
        row['stall'] = '/'.join(n for n, f in (('data', sd), ('struct', ss), ('in-order', si)) if f)
        cycles.append(row)
    return cycles, inst


def parse_m3(path):
    ev = defaultdict(dict)
    cycles = defaultdict(lambda: dict(DS=[], ALU0='', ALU1='', ALU2='', ALU3='', FPU='', LSU='',
                                      done=[], commit=[], flush=0))
    for line in open(path):
        p = line.split()
        c, kind = int(p[0]) + 1, p[1]
        if kind in ('REDIRECT', 'FLUSH'):
            cycles[c]['flush'] = 1
            continue
        seq, pc = int(p[2]), int(p[3])
        ev[seq].setdefault('pc', pc)
        if kind not in ev[seq]:
            ev[seq][kind] = c
        if kind == 'DS':
            cycles[c]['DS'].append(pc)
            ev[seq]['ren'] = ' '.join(p[5:]) if len(p) > 5 else ''
        elif kind == 'IS':
            cycles[c][p[4]] = pc
            ev[seq]['unit'] = p[4]
        elif kind == 'WB':
            cycles[c]['done'].append(pc)
        elif kind == 'CM':
            cycles[c]['commit'].append(pc)
    return cycles, ev


def run(cfg, src):
    name, pref, gold = regress.prepare(src)
    sim = regress.build(cfg)
    trace = f"{pref}.{cfg}.trace"
    _, _, errs, d = regress.run_one(sim, cfg, name, pref, gold, 200000, trace=trace)
    if errs:
        sys.exit(f"{name} on {cfg} does not match the golden ISS: {errs[:3]}")
    return name, trace, d


def tables(cfg, src, outdir, rows):
    lst = listing(src)
    name, trace, d = run(cfg, src)
    core = regress.CONFIGS[cfg]['CORE']
    md = [f"### {name} -- configuration {cfg} ({d['CYCLES']} cycles, {d['RETIRED']} instructions, "
          f"IPC {d['RETIRED'] / d['CYCLES']:.3f})\n"]
    csv_path = os.path.join(outdir, f"{name}_{cfg}_cycles.csv")
    hdr = ['Cycle', 'Issue_Lane_0', 'Issue_Lane_1', 'Int_ALU0', 'Int_ALU1', 'FP_ALU', 'Load_Store',
           'Stall_Reason', 'Branch_Flush', 'Completion_Order', 'Notes']
    nm = lambda pc: '' if pc == '' else name_of(lst, pc)
    if core in (1, 2):
        cyc, inst = parse_m2(trace)
        with open(csv_path, 'w', newline='') as f:
            w = csv.writer(f)
            w.writerow(hdr)
            for r in cyc:
                w.writerow([r['cycle'], nm(r['lane0']), nm(r['lane1']), nm(r['ALU0']), nm(r['ALU1']),
                            nm(r['FPU']), nm(r['LSU']), r['stall'], r['flush'],
                            '; '.join(nm(p) for p in r['done']), ''])
        md.append("| # | instruction | issue cycle | unit | completes (write-back) |")
        md.append("|---|---|---|---|---|")
        for k, e in enumerate(inst[:rows], 1):
            md.append(f"| {k} | {name_of(lst, e['pc'])} | {e['issue']} | {e['unit']} | {e.get('wb', '')} |")
        units = ['ALU0', 'ALU1', 'FPU', 'LSU']
        grid = [(r['cycle'], {u: r[u] for u in units}, r['stall']) for r in cyc]
        wb = [(e['pc'], e.get('wb', 0)) for e in inst]
    elif core == 3:
        cyc, ev = parse_m3(trace)
        n_alu = regress.CONFIGS[cfg].get('NUM_ALU', 2)
        units = [f'ALU{i}' for i in range(n_alu)] + ['FPU', 'LSU']
        seqs = sorted((s for s in ev if 'CM' in ev[s]), key=lambda s: ev[s]['CM'] * 1000 + s)
        last = max(cyc) if cyc else 0
        with open(csv_path, 'w', newline='') as f:
            w = csv.writer(f)
            w.writerow(hdr + ['Dispatched', 'Committed'] + ([f'Int_ALU{i}' for i in range(2, n_alu)]))
            for c in range(1, last + 1):
                r = cyc.get(c, dict(DS=[], ALU0='', ALU1='', ALU2='', ALU3='', FPU='', LSU='',
                                    done=[], commit=[], flush=0))
                w.writerow([c, '', '', nm(r['ALU0']), nm(r['ALU1']), nm(r['FPU']), nm(r['LSU']), '',
                            r['flush'], '; '.join(nm(p) for p in r['done']), 'issue lanes = units (OoO)',
                            '; '.join(nm(p) for p in r['DS']), '; '.join(nm(p) for p in r['commit'])]
                           + [nm(r[f'ALU{i}']) for i in range(2, n_alu)])
        md.append("| # | instruction | dispatch | issue (unit) | write-back | commit | renaming |")
        md.append("|---|---|---|---|---|---|---|")
        for k, s in enumerate(sorted(seqs)[:rows], 1):
            e = ev[s]
            md.append(f"| {k} | {name_of(lst, e['pc'])} | {e.get('DS', '')} | "
                      f"{e.get('IS', '-')}{' (' + e['unit'] + ')' if 'unit' in e else ''} | "
                      f"{e.get('WB', '-')} | {e['CM']} | {e.get('ren', '')} |")
        grid = [(c, {u: cyc[c][u] for u in units}, '') for c in sorted(cyc)
                if any(cyc[c][u] != '' for u in units)]
        wb = [(ev[s]['pc'], ev[s].get('WB', ev[s]['CM'])) for s in sorted(seqs) if 'IS' in ev[s]]
    else:
        sys.exit("cycle tables need an M2 (A/B) or M3 (C) configuration")

    md.append(f"\n**Functional-unit usage per cycle ({cfg})**\n")
    md.append("| cycle | " + " | ".join(units) + (" | stall |" if core in (1, 2) else " |"))
    md.append("|---|" + "---|" * (len(units) + (1 if core in (1, 2) else 0)))
    for c, row, st in grid[:rows]:
        cells = [name_of(lst, row[u]).split(' ')[0] if row[u] != '' and lst.get(row[u], (None,))[0]
                 else (name_of(lst, row[u]) if row[u] != '' else '') for u in units]
        md.append(f"| {c} | " + " | ".join(cells) + (f" | {st} |" if core in (1, 2) else " |"))
    ooo, hi = 0, -1
    for pc, c in wb:
        if c < hi:
            ooo += 1
        hi = max(hi, c)
    md.append(f"\nInstructions that completed before an older instruction: **{ooo}**"
              + (" (Policy A must be 0)" if core == 1 else ""))
    md.append(f"\nCSV: `{os.path.relpath(csv_path, regress.REPO)}`\n")
    return '\n'.join(md)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('src')
    ap.add_argument('-c', '--configs', nargs='+', default=['A', 'B', 'C'])
    ap.add_argument('-o', '--outdir', default=regress.CYCLE_TABLES)
    ap.add_argument('--rows', type=int, default=60)
    a = ap.parse_args()
    os.makedirs(a.outdir, exist_ok=True)
    parts = [tables(c, a.src, a.outdir, a.rows) for c in a.configs]
    name = os.path.splitext(os.path.basename(a.src))[0]
    out = os.path.join(a.outdir, f"{name}.md")
    with open(out, 'w') as f:
        f.write(f"# Cycle-by-cycle execution: {name}\n\nGenerated by "
                f"`{os.path.relpath(os.path.abspath(__file__), regress.REPO)}` from RTL simulation traces "
                f"(each run also matched the golden ISS).\n\n" + '\n\n'.join(parts) + '\n')
    print('\n\n'.join(parts))
    print(f"\n-> {out}")


if __name__ == '__main__':
    main()
