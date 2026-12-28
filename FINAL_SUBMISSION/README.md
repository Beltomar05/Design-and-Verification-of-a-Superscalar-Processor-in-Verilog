# ECE447 Superscalar Processor — Final Submission

Dual-issue superscalar processor for the ECE447-RISC32 ISA in Verilog, with three
selectable issue/completion policies, a self-checking regression against a Python golden
model, and the performance evaluation. Built by `../make_final_submission.py` from the
milestone folders (re-run it after any change).

```text
FINAL_SUBMISSION/
├── rtl/m1/          5-stage scalar baseline (Milestone 1, frozen) + shared decoder, ALUs, FPU, memories
├── rtl/m2/          dual-issue in-order core, Policy A / B (superscalar_cpu_m2.v, POLICY parameter)
├── rtl/m3/          out-of-order core, Policy C (superscalar_cpu_m3.v) and
│                    superscalar_top.v  <- single top level, POLICY = 0 (A), 1 (B), 2 (C)
├── tb/              tb_prog.v (runs any program on any core), tb_scalar_cpu.v (M1), tb_superscalar_m2.v (M2)
├── programs/        9 mandatory benchmarks (*.s), preloaded/ (Sheet 4 timed with operands ready),
│                    directed/ (14 directed tests + descriptions), random/ (100 random programs)
├── scripts/         regress.py (regression), asm_and_sim.py (assembler + golden ISS, unchanged M1 copy),
│                    gen_random.py, pipetable.py (cycle tables), perf.py (metrics + charts)
├── simulation/      EDA Playground bundles (design + testbench) and logs for M1, M2, M3
└── docs/            design/, benchmarks/, cycle_tables/, performance/, demo/, REQUIREMENTS_TRACEABILITY.md,
                     report PDF and slides
```

## Run

Needs Icarus Verilog 12 (`winget install --id IcarusVerilog.IcarusVerilog` on Windows) and
Python 3 (+ `pip install matplotlib` for the charts). From this folder:

| make target | same command without make | what it does |
|---|---|---|
| `make regress-all` | `python scripts/regress.py -s all -c all` | **full regression, one command**: 126 programs × 18 configurations, each compared with the golden model |
| `make regress` | `python scripts/regress.py` | benchmarks + directed + preloaded on M1, A, B, C |
| `make top` | `python scripts/regress.py -c TA TB TC` | the same programs through `superscalar_top.v` with POLICY 0, 1, 2 |
| `make m1` / `m2` / `m3` | see `Makefile` | milestone testbenches (7, 9 and 23 programs) |
| `make perf` | `python scripts/perf.py` | CPI, IPC, speed-up, stalls, FU utilisation, sweeps → `docs/performance/` |
| `make tables` | see `Makefile` | cycle-by-cycle tables → `docs/cycle_tables/` |

Configuration names: `S` = M1 scalar, `A`/`B` = Policy A/B, `C` = Policy C, suffix `u` = all
latencies 1 (Sheet 4 mode), `C_alu1/C_alu4` = 1 or 4 integer ALUs, `C_win4/C_win16` = window,
`C_rob8/C_rob32` = reorder buffer, `C_nt` = not-taken prediction, `TA/TB/TC` = top level.

Last verified on 28 December 2026 from a clean copy: 2268/2268 PASS.
