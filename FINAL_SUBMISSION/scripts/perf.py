#!/usr/bin/env python3
"""perf.py - Milestone 4 performance evaluation (spec section 6).

Runs the benchmark suite on the M1 scalar baseline and on Policies A, B and C
(realistic latencies: ALU 1, load 2, FP 3), plus the parameter sweeps, and
writes into M4_Evaluation_Demo_and_Report/outputs/performance/:
  PERFORMANCE_RESULTS.csv   one row per benchmark x policy (template columns)
  SWEEPS.csv                parameter sweeps (Policy C)
  results.md                tables + interpretation hooks
  *.png                     charts
Every number comes from an RTL simulation that also matched the golden ISS;
a mismatching run stops the script.

Functional-unit counts: Policy C has issue counters per unit; for A and B the
issue trace is counted; M1 (frozen, no unit counters) uses the dynamic
instruction mix, which is identical to A's because neither core executes
wrong-path instructions.
"""
import csv
import glob
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if os.path.exists(os.path.join(HERE, 'regress.py')):       # FINAL_SUBMISSION/scripts/
    sys.path.insert(0, HERE)
    import regress  # noqa: E402
    OUT = os.path.join(regress.REPO, 'docs', 'performance')
else:                                                       # development repo
    OUTPUTS = os.path.dirname(HERE)
    REPO = os.path.dirname(os.path.dirname(OUTPUTS))
    sys.path.insert(0, os.path.join(REPO, 'SHARED_Mandatory_Test_Programs', 'regression'))
    import regress  # noqa: E402
    OUT = os.path.join(OUTPUTS, 'performance')
REPO = regress.REPO
BENCH = ['sheet4_q1_dep12', 'sheet4_q2_rename8_before', 'sheet4_q2_rename8_after', 'policy_b_mixed_latency',
         'bubble_sort_lec_unrenamed', 'bubble_sort_lec_renamed', 'array64_plain', 'array64_unroll2',
         'array64_unroll4']
SHORT = {'sheet4_q1_dep12': 'Q1 dep12', 'sheet4_q2_rename8_before': 'Q2 before', 'sheet4_q2_rename8_after': 'Q2 after',
         'policy_b_mixed_latency': 'mixed lat', 'bubble_sort_lec_unrenamed': 'bsort', 'bubble_sort_lec_renamed': 'bsort ren',
         'array64_plain': 'array x1', 'array64_unroll2': 'array x2', 'array64_unroll4': 'array x4'}
POL = ['S', 'A', 'B', 'C']
POLNAME = {'S': 'M1 scalar', 'A': 'Policy A', 'B': 'Policy B', 'C': 'Policy C'}
SWEEPS = [
    ('Integer ALUs (Policy C)', 'NUM_INT_ALUS', [('C_alu1', 1), ('C', 2), ('C_alu4', 4)]),
    ('Instruction window (Policy C)', 'WINDOW_SIZE', [('C_win4', 4), ('C', 8), ('C_win16', 16)]),
    ('Reorder buffer (Policy C)', 'ROB_SIZE', [('C_rob8', 8), ('C', 16), ('C_rob32', 32)]),
    ('Branch prediction (Policy C)', 'BTFN', [('C_nt', 'not-taken'), ('C', 'backward-taken')]),
]
# validated categorical palette (dataviz default, light mode), fixed order
SERIES = ['#257de0', '#f47230', '#00b894', '#f2a600']
INK, INK2, GRID = '#1f1f1f', '#5f5f5f', '#e6e6e6'


def unit_counts_from_m2_trace(path):
    n = dict(alu0=0, alu1=0, fpu=0, lsu=0)
    key = {0: 'alu0', 1: 'alu1', 2: 'fpu', 3: 'lsu'}
    for line in open(path):
        v = [int(x) for x in line.split()]
        if v[1]:
            n[key[v[3]]] += 1
        if v[4]:
            n[key[v[6]]] += 1
    return n


def run_all():
    progs = {}
    for b in BENCH:
        name, pref, gold = regress.prepare(os.path.join(regress.PROGRAMS, b + '.s'))
        progs[b] = (pref, gold)
    cfgs = POL + [c for _, _, pts in SWEEPS for c, _ in pts if c not in POL]
    res = {}
    for c in cfgs:
        sim = regress.build(c)
        for b, (pref, gold) in progs.items():
            trace = f"{pref}.{c}.perftrace" if regress.CONFIGS[c]['CORE'] in (1, 2) else None
            _, _, errs, d = regress.run_one(sim, c, b, pref, gold, 200000, trace=trace)
            if errs:
                sys.exit(f"{b} on {c} FAILED the golden-ISS check: {errs[:3]}")
            if trace:
                d['units'] = unit_counts_from_m2_trace(trace)
            elif regress.CONFIGS[c]['CORE'] == 3:
                p = d['P']
                d['units'] = dict(alu0=p['alu0'], alu1=p['alu1'] + p['alu2'] + p['alu3'], fpu=p['fpu'], lsu=p['lsu'])
            res[(b, c)] = d
    for b in BENCH:      # M1: dynamic mix (same instructions as Policy A)
        u = res[(b, 'A')]['units']
        res[(b, 'S')]['units'] = dict(alu0=u['alu0'] + u['alu1'], alu1=0, fpu=u['fpu'], lsu=u['lsu'])
    return res


def stalls(d, core):
    """(data, resource, branch, other) in the unit each core counts."""
    p = d['P']
    if core == 'S':
        return p['stall_data'], p['stall_struct'], p['stall_branch'], 0
    if core in ('A', 'B'):
        return p['stall_data'], p['stall_struct'], p['stall_branch'], p.get('stall_inorder', 0)
    return p['lost_rob'] + p['lost_rs'], 0, p['lost_ctrl'], p['lost_fetch']


def style(ax):
    for s in ('top', 'right'):
        ax.spines[s].set_visible(False)
    for s in ('left', 'bottom'):
        ax.spines[s].set_color(GRID)
    ax.tick_params(colors=INK2, labelsize=8)
    ax.yaxis.grid(True, color=GRID, linewidth=0.8)
    ax.set_axisbelow(True)


def charts(res):
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    labels = [SHORT[b] for b in BENCH]
    for fname, ylab, title, f in (
            ('ipc.png', 'IPC (instructions per cycle)', 'IPC per benchmark and policy',
             lambda d, b: d['RETIRED'] / d['CYCLES']),
            ('speedup.png', 'speed-up over M1 scalar', 'Speed-up over the M1 scalar baseline',
             lambda d, b: res[(b, 'S')]['CYCLES'] / d['CYCLES'])):
        fig, ax = plt.subplots(figsize=(10, 4.2), dpi=150, layout='constrained')
        w = 0.8 / len(POL)
        for i, p in enumerate(POL):
            xs = [k + (i - (len(POL) - 1) / 2) * w for k in range(len(BENCH))]
            ax.bar(xs, [f(res[(b, p)], b) for b in BENCH], width=w - 0.04, color=SERIES[i],
                   label=POLNAME[p], zorder=2)
        if fname == 'speedup.png':
            ax.axhline(1.0, color=INK2, linewidth=1, linestyle=(0, (4, 3)), zorder=1)
        ax.set_xticks(range(len(BENCH)))
        ax.set_xticklabels(labels, color=INK, fontsize=8)
        ax.set_ylabel(ylab, color=INK2, fontsize=9)
        ax.set_title(title, loc='left', color=INK, fontsize=11)
        style(ax)
        fig.legend(frameon=False, fontsize=9, loc='outside lower center', ncol=len(POL))
        fig.savefig(os.path.join(OUT, fname))
        plt.close(fig)

    # stall breakdown, one panel per core (each core counts in its own unit)
    fig, axes = plt.subplots(1, 4, figsize=(13, 4.4), dpi=150, layout='constrained')
    cats = ['data hazard', 'resource conflict', 'branch / control', 'other']
    other = {'S': 'none counted', 'A': 'in-order completion', 'B': 'in-order completion', 'C': 'fetch empty'}
    for ax, p in zip(axes, POL):
        bottom = [0] * len(BENCH)
        for ci in range(4):
            ys = [stalls(res[(b, p)], p)[ci] / res[(b, p)]['CYCLES'] * 100 for b in BENCH]
            ax.bar(range(len(BENCH)), ys, bottom=bottom, color=SERIES[ci], width=0.7,
                   edgecolor='white', linewidth=1.2, zorder=2, label=cats[ci] if ci < 3 else 'other')
            bottom = [x + y for x, y in zip(bottom, ys)]
        ax.set_xticks(range(len(BENCH)))
        ax.set_xticklabels(labels, rotation=55, ha='right', fontsize=7)
        unit = 'lost dispatch slots' if p == 'C' else 'stall cycles'
        ax.set_title(f"{POLNAME[p]}\n({unit} per 100 cycles; other = {other[p]})", loc='left', fontsize=8, color=INK)
        style(ax)
    h, l = axes[0].get_legend_handles_labels()
    fig.legend(h, l, frameon=False, fontsize=9, loc='outside lower center', ncol=4)
    fig.savefig(os.path.join(OUT, 'stalls.png'))
    plt.close(fig)

    # sweeps: aggregate IPC over the suite
    fig, axes = plt.subplots(1, len(SWEEPS), figsize=(13, 3.6), dpi=150, layout='constrained', sharey=True)
    for ax, (title, _, pts) in zip(axes, SWEEPS):
        ipc = [sum(res[(b, c)]['RETIRED'] for b in BENCH) / sum(res[(b, c)]['CYCLES'] for b in BENCH) for c, _ in pts]
        ax.plot(range(len(pts)), ipc, color=SERIES[0], linewidth=2, marker='o', markersize=8, zorder=2)
        for i, v in enumerate(ipc):
            ax.annotate(f"{v:.3f}", (i, v), textcoords='offset points', xytext=(0, 8), ha='center', fontsize=8, color=INK)
        ax.set_xticks(range(len(pts)))
        ax.set_xticklabels([str(v) for _, v in pts], fontsize=8)
        ax.set_xlim(-0.4, len(pts) - 0.6)
        ax.set_ylim(0.6, 1.1)          # one shared scale, so panels compare honestly
        ax.set_title(title, loc='left', fontsize=9, color=INK)
        style(ax)
    axes[0].set_ylabel('aggregate IPC (suite)', color=INK2, fontsize=9)
    fig.savefig(os.path.join(OUT, 'sweeps.png'))
    plt.close(fig)


def main():
    os.makedirs(OUT, exist_ok=True)
    res = run_all()
    rows = []
    for b in BENCH:
        base = res[(b, 'S')]['CYCLES']
        for p in POL:
            d = res[(b, p)]
            sd, sr, sb, so = stalls(d, p)
            u = d['units']
            rows.append(dict(Benchmark=b, Policy=POLNAME[p], Scalar_Baseline_Cycles=base, Total_Cycles=d['CYCLES'],
                             Instructions_Committed=d['RETIRED'], CPI=f"{d['CYCLES'] / d['RETIRED']:.3f}",
                             IPC=f"{d['RETIRED'] / d['CYCLES']:.3f}", Speedup=f"{base / d['CYCLES']:.3f}",
                             Data_Hazard_Stall_Cycles=sd, Resource_Conflict_Stall_Cycles=sr,
                             Branch_Misprediction_Stall_Cycles=sb, Int_ALU0_Active_Cycles=u['alu0'],
                             Int_ALU1_Active_Cycles=u['alu1'], FP_ALU_Active_Cycles=u['fpu'],
                             Load_Store_Active_Cycles=u['lsu'],
                             Simulation_Evidence='regress.py RTL run vs golden ISS: PASS'))
    with open(os.path.join(OUT, 'PERFORMANCE_RESULTS.csv'), 'w', newline='') as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)
    with open(os.path.join(OUT, 'SWEEPS.csv'), 'w', newline='') as f:
        w = csv.writer(f)
        w.writerow(['Sweep', 'Parameter', 'Value', 'Config', 'Benchmark', 'Cycles', 'Instructions', 'IPC'])
        for title, par, pts in SWEEPS:
            for c, v in pts:
                for b in BENCH:
                    d = res[(b, c)]
                    w.writerow([title, par, v, c, b, d['CYCLES'], d['RETIRED'], f"{d['RETIRED'] / d['CYCLES']:.3f}"])
    charts(res)

    md = ["# Performance results (Milestone 4)\n",
          "Every number below comes from an RTL simulation whose final registers and memory matched the "
          "golden ISS (`asm_and_sim.py`). Regenerate with `python " + os.path.relpath(os.path.abspath(__file__), REPO) + "`.\n",
          "Latencies: integer ALU 1, load 2, FP 3 cycles (UNIT_LATENCY_MODE = 0). Policy C defaults: "
          "2 integer ALUs, 8-entry window, 16-entry ROB, backward-taken prediction.\n",
          "![IPC](ipc.png)\n\n![Speed-up](speedup.png)\n\n![Stalls](stalls.png)\n\n![Sweeps](sweeps.png)\n",
          "## Cycles, IPC and speed-up over M1\n",
          "| benchmark | instructions | " + " | ".join(f"{POLNAME[p]} cycles / IPC / speed-up" for p in POL) + " |",
          "|---|---|" + "---|" * len(POL)]
    for b in BENCH:
        base = res[(b, 'S')]['CYCLES']
        md.append(f"| {b} | {res[(b, 'S')]['RETIRED']} | " + " | ".join(
            f"{res[(b, p)]['CYCLES']} / {res[(b, p)]['RETIRED'] / res[(b, p)]['CYCLES']:.3f} / "
            f"{base / res[(b, p)]['CYCLES']:.2f}x" for p in POL) + " |")
    tot = {p: (sum(res[(b, p)]['RETIRED'] for b in BENCH), sum(res[(b, p)]['CYCLES'] for b in BENCH)) for p in POL}
    md.append("| **whole suite** | " + str(tot['S'][0]) + " | " + " | ".join(
        f"{tot[p][1]} / {tot[p][0] / tot[p][1]:.3f} / {tot['S'][1] / tot[p][1]:.2f}x" for p in POL) + " |")
    md.append("\nCPI = cycles / instructions:\n")
    md.append("| benchmark | " + " | ".join(POLNAME[p] for p in POL) + " |")
    md.append("|---|" + "---|" * len(POL))
    for b in BENCH:
        md.append(f"| {b} | " + " | ".join(f"{res[(b, p)]['CYCLES'] / res[(b, p)]['RETIRED']:.3f}" for p in POL) + " |")

    md.append("\n## Stalls by cause\n")
    md.append("M1, A, B count **stall cycles** (A/B: a cycle in which an issue slot was blocked by that cause; "
              "branch = taken-branch flushes). Policy C counts **lost dispatch slots** (2 per cycle): "
              "a data dependence never stalls C's front end, it fills the window, so C's data column is "
              "\"window full\" (ROB or reservation stations).\n")
    md.append("| benchmark | policy | data | resource | branch | other | branches | mispredicted |")
    md.append("|---|---|---|---|---|---|---|---|")
    for b in BENCH:
        for p in POL:
            d = res[(b, p)]
            sd, sr, sb, so = stalls(d, p)
            br, mp = d['P'].get('branches', 0), d['P'].get('mispredicts', 0)
            md.append(f"| {b} | {p} | {sd} | {sr} | {sb} | {so} | {br} | {mp} |")
    md.append("\n(other: A/B = in-order-completion stalls (only A has them), C = fetch queue empty.)\n")

    md.append("\n## Functional-unit utilisation (% of cycles in which the unit started an instruction)\n")
    md.append("| benchmark | policy | ALU0 | ALU1 (+ALU2/3) | FPU | LSU |")
    md.append("|---|---|---|---|---|---|")
    for b in BENCH:
        for p in POL:
            d = res[(b, p)]
            u, c = d['units'], d['CYCLES']
            alu1 = '-' if p == 'S' else f"{100 * u['alu1'] / c:.1f}"
            md.append(f"| {b} | {p} | {100 * u['alu0'] / c:.1f} | {alu1} | "
                      f"{100 * u['fpu'] / c:.1f} | {100 * u['lsu'] / c:.1f} |")
    md.append("\nM1 has a single integer ALU (shown in the ALU0 column). Policy C's counts include "
              "wrong-path instructions that were issued and then flushed.\n")

    md.append("\n## Parameter sweeps (Policy C, aggregate IPC over the suite)\n")
    for title, par, pts in SWEEPS:
        md.append(f"### {title}\n")
        md.append(f"| {par} | " + " | ".join(SHORT[b] for b in BENCH) + " | suite IPC |")
        md.append("|---|" + "---|" * (len(BENCH) + 1))
        for c, v in pts:
            ipc = sum(res[(b, c)]['RETIRED'] for b in BENCH) / sum(res[(b, c)]['CYCLES'] for b in BENCH)
            md.append(f"| {v} | " + " | ".join(str(res[(b, c)]['CYCLES']) for b in BENCH) + f" | {ipc:.3f} |")
        md.append("\n(cells are cycles)\n")
    with open(os.path.join(OUT, 'results.md'), 'w') as f:
        f.write('\n'.join(md) + '\n')
    print(f"-> {os.path.relpath(OUT, REPO)}/results.md, PERFORMANCE_RESULTS.csv, SWEEPS.csv, *.png")


if __name__ == '__main__':
    main()
