# Changes for review (26 December 2026)

This work continues `PROJECT_HANDOFF.md` / `NEXT_STEPS.md` and was done with an AI
assistant (Claude). **Declare it in the report (spec section 12, traceability row INT-01).**
Every member must be able to explain and modify this code in the oral discussion, so read
the files below before you commit them.

No frozen M1 file was changed. All 18 SHA-256 prefixes in `PROJECT_HANDOFF.md`
section 17 were re-checked and match. `M1_SUBMISSION/` and `ECE447_M1_SUBMISSION.zip`
are untouched.

## 1. Results in one table

| Item | Result |
|---|---|
| M1 testbench (re-run, unchanged) | 7/7 PASS |
| M2 testbench `tb_superscalar_m2.v` | **9/9 PASS** (was: did not compile) |
| M2 EDA bundle | design 60,495 + testbench 47,188 characters (was 110,658), same 895 checks |
| M3 Policy C EDA bundle | design 69,120 + testbench 36,770 characters; **23/23 programs PASS** on 2 configurations |
| Shared regression `regress.py -s all -c all` | **1845/1845 PASS** (123 programs × 15 configurations) vs golden ISS |
| Extra stress: 300 long random programs | 1500/1500 on S/A/B/Au/Bu, 2700/2700 on 9 Policy C configurations |
| Lint / synthesis check (M3) | Verilator lint clean; Yosys: no latches |
| Suite IPC (M1 / A / B / C) | 0.719 / 0.846 / 0.959 / 1.029 (speed-up 1.00 / 1.18 / 1.33 / 1.43) |

All simulations used Icarus Verilog 12.0, the same version as EDA Playground.

## 2. M2 fixes (`M2_Dual_Issue_In_Order_Superscalar/outputs/`)

| File | Change | Why |
|---|---|---|
| `rtl/superscalar_cpu_m2.v` | internal wire renamed `w_stall_inorder`; register files get `UNIT_LATENCY_MODE` | `stall_inorder_comp` was declared twice, so the file did not compile |
| `rtl/regfile_int_dual.v` | ALU0/ALU1 bypass removed; LSU bypass only when `UNIT_LATENCY_MODE = 0` | the combinational self-bypass loop (handoff issue 1) |
| `rtl/regfile_fp_dual.v` | bypass only when `UNIT_LATENCY_MODE = 0` | same loop in unit-latency mode |
| `tb/tb_superscalar_m2.v` | each run task resets only its own DUT; helper tasks `put_i/put_d/chk_r/chk_f/chk_m/chk_ur/chk_uf` | `run_pb` was resetting Policy A before its checks (every PA check read 0); the helpers shrink the bundle |
| `scripts/run_m2.py` | emits the helper calls; log named `m2_sim_results.log` | bundle under 100k; the name `NEXT_STEPS.md` expects |
| `tb/m2_generated_tests.vh`, `simulation/*` | regenerated | 9 `.hex` programs and the golden JSON came out byte-identical |
| `M2_Architecture_and_Interfaces.md` | status; new §2b (actual ports, extracted from the RTL), §2c (fixes) | task P2.1 |
| `Policy_A_B_Comparison.md` (new) | A vs B schedule, WAW on F6, benchmark table | task P2.2 |

## 3. M3 Policy C (new, `M3_Register_Renaming_and_Out_of_Order/outputs/`)

* `rtl/superscalar_cpu_m3.v`: rename table plus committed map, free-list bitmap,
  32 + ROB_SIZE physical registers, integer/FP reservation stations with wakeup and
  oldest-first select, in-order load/store queue with store queue and store-to-load
  forwarding, 2-wide in-order commit, early fetch redirect, flush recovery, and
  performance counters and trace.
* `rtl/fetch_m3.v` (2-wide fetch, instruction queue, static prediction) and
  `rtl/fp_pipe_m3.v` (pipelined FP unit around M1 `alu_fp`).
* Reuses the M1 decoder, alu_int, alu_fp and dmem, and the M2 imem_dual, all unchanged.
* Parameters: `NUM_INT_ALUS` 1/2/4, `WINDOW_SIZE` 4/8/16, `ROB_SIZE` 8/16/32,
  `UNIT_LATENCY_MODE`, `BTFN`.
* Docs: `M3_Architecture.md`, `RENAMING_EVIDENCE.md`. Bundle builder: `scripts/make_eda_m3.py`.
* Differences from `M3_Implementation_Plan.md`:
  * Rename, RS and ROB live in one module instead of 4 files. Split them if you prefer.
  * Physical registers are 32 + ROB_SIZE rather than a fixed 64.
  * Branches use backward-taken prediction. `BTFN = 0` gives not-taken, for a like-for-like comparison with A/B.

## 4. Shared verification (new, `SHARED_Mandatory_Test_Programs/`)

* `programs/*.s`: the 9 official benchmarks as source with their data (`.word` lines),
  captured exactly from `scripts/build_benchmarks.py`. `benchmarks/` is untouched.
* `directed_tests/test_01..10.s` (the 10 planned tests) plus `test_11..14.s` (R0, both
  misprediction directions, FP edge cases, window pressure). The `.md` pages now hold
  the real program, expected state and results. Summary in `directed_tests/README.md`.
* `programs/random/rand_000..099.s` from `regression/gen_random.py`.
* `regression/tb_prog.v`: one testbench for M1, A, B and C, loading programs via plusargs.
* `regression/regress.py`: assemble, run the golden ISS, simulate, compare and report CSV.
* `regression/pipetable.py`: cycle-by-cycle tables from RTL traces.

## 5. M4 (`M4_Evaluation_Demo_and_Report/outputs/`)

* `scripts/perf.py` writes `performance/PERFORMANCE_RESULTS.csv` (template columns),
  `SWEEPS.csv`, `results.md` and `ipc.png`, `speedup.png`, `stalls.png`, `sweeps.png`.
* `cycle_tables/`: per-cycle CSVs (template columns) and Markdown for policy_b_mixed_latency,
  Sheet 4 Q1, Q2 before/after and array64 ×2.
* `demo/DEMO_CHECKLIST.md`: a 15-minute running order with exact commands.

## 6. Other files

`FINAL_SUBMISSION/Makefile` (targets `regress`, `regress-all`, `m1`, `m2`, `m3`, `perf`,
`tables`, `eda`), `FINAL_SUBMISSION/README.md`,
`FINAL_SUBMISSION/docs/REQUIREMENTS_TRACEABILITY.md` (rows updated with evidence),
`GIT_WORKFLOW.md` (recreated; fixes the README link), `README.md`, `NEXT_STEPS.md`
(finished items ticked, with notes), a status banner at the top of `PROJECT_HANDOFF.md`,
and `.gitignore` (adds `__pycache__/`, `*.pyc` and exceptions for the M2/M3 logs and the M2 VCD).

## 7. Findings worth discussing in the report

* Policy C is not always fastest. On short programs (Sheet 4 Q1: 26 cycles, vs 19 for B)
  its longer pipeline (fetch queue, dispatch, issue, commit) dominates. On loops it wins
  (array ×4: 174 vs 195 for B, 262 for M1).
* Prediction matters more than out-of-order issue on these loops. With not-taken
  prediction Policy C's suite IPC drops from 1.029 to 0.728, below Policy A.
* Unrolling exposes ILP. Policy C's speed-up rises from 1.31× (plain) to 1.51× (×4), and
  ROB = 8 hurts ×4 most (248 cycles vs 174).
* 4 ALUs give no gain over 2 for Policy C on this suite: the 2-wide front end caps
  throughput. 1 ALU loses 9%.
* Sheet 4, timed the course way (registers preloaded, unit latency): Q1 I1–I12 takes
  8 cycles in order (sheet: 7, needs 3 issues in one cycle) and 7 out of order (sheet: 5).
  Q2 I1–I8 takes 6 cycles on B and 5 on C with renaming and 4 ALUs (sheet: 3). The gap to
  the sheet's out-of-order answers is the 2-wide front end: the last instructions enter the
  window too late. See `SHEET4_DEPENDENCY_TEST.md` and `SHEET4_RENAMING_TEST.md` section 7.
* M2's integer pipeline has only 2 stages plus write-back (decode, issue and execute in one
  cycle), so part of A/B's speed-up over M1 comes from a 1-cycle branch penalty instead of 2.
  Documented in `M2_Architecture_and_Interfaces.md` section 2d.

## 7b. Added on 28 December 2026

* `M3_.../rtl/superscalar_top.v`: one top-level module, `POLICY` = 0 (A), 1 (B), 2 (C).
  Regression configurations `TA`, `TB`, `TC` run every program through it; cycles are
  identical to the separate cores.
* `.preload` support in `regress.py`, `tb_prog.v` (`+regs`) and `pipetable.py`;
  3 new programs in `SHARED_.../programs/preloaded/`; 2 new cycle-table files.
* `make_final_submission.py`: builds `FINAL_SUBMISSION/` with `rtl/ tb/ programs/ docs/
  scripts/ simulation/`. The scripts work from either layout. From a clean copy of the
  submission tree: `make regress-all` 2268/2268 PASS (126 programs × 18 configurations),
  M1 7/7, M2 9/9, M3 23/23, `make tables` and `make perf` reproduce the repo results exactly.
* Report and slides drafted (see the conversation for links).

## 8. Still to do by the team (not done here)

1. **Read and understand the new code.** You may be asked to modify any part in the oral.
2. P0.2: set real Git identities, commit, and tag `m1-verified` / `m2-verified` / `m3-verified`.
   Commit your own work from your own identity.
3. P0.4: check every name and NU ID against the LMS roster (a cover-page mismatch scores zero).
4. Run the M2 and M3 EDA Playground bundles yourselves and save console and EPWave
   screenshots, as you did for M1.
5. Write the analysis text, the final report PDF (outline in `final_report/REPORT_OUTLINE.md`,
   with AI declaration and contribution statements) and the PPTX, and rehearse the demo.
6. P5: copy the final files into `FINAL_SUBMISSION/` and zip; only the Team Leader uploads.
