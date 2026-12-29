# ECE447 Requirements Traceability Matrix

Authoritative source: [`ECE447_Project_Specification.pdf`](../../ECE447_Project_Specification.pdf) (Fall 2026, Dr. Ibrahim Qamar, Nile University), official course sheets under `SHARED_Mandatory_Test_Programs/course_sheet_programs/`, and submission notice (Due: **Tuesday, 29 December 2026, 11:59 PM**).

Status legend: `NOT STARTED` | `IN PROGRESS` | `IMPLEMENTED` | `VERIFIED` | `BLOCKED`

> **M2/M3/M4 Verification Note (26–29 Dec 2026):** M2, M3, `superscalar_top.v`, and the evaluation were simulated with Icarus Verilog 12.0 (same version as EDA Playground) using the shared regression (`scripts/regress.py`): **2,268/2,268 runs** (126 programs × 18 configurations) match the golden ISS, plus 4,200 long random stress runs. Logs: `simulation/m2/m2_sim_results.log`, `simulation/m3/m3_sim_results.log`. M1, M2, and M3 EDA Playground bundles (`< 100k` chars each) were run on EDA Playground and console/EPWave screenshots are embedded in the final PDF report (§5.5). AI assistance is declared in Final Report §9 (`INT-01`).
>
> **M1 Verification Note:** M1 scalar baseline was externally verified on **EDA Playground (Icarus Verilog 12.0, `-Wall -g2012`)**, **7/7 PASSED, 0 FAILED**, `scalar_m1.vcd` opened in **EPWave** (`2026-12-26 11:57:51 UTC`). Evidence: [`m1_eda_playground_sim_results.log`](../../M1_Specification_and_Scalar_Baseline/outputs/simulation/m1_eda_playground_sim_results.log), [`eda_playground_m1_console.png`](../../M1_Specification_and_Scalar_Baseline/outputs/simulation/eda_playground_m1_console.png), [`epwave_m1_waveform.png`](../../M1_Specification_and_Scalar_Baseline/outputs/simulation/epwave_m1_waveform.png).

## 1. Processor Specification (PDF Section 3)

| ID | Requirement | Milestone | Source Files | Test / Evidence | Status |
|---|---|---|---|---|---|
| SPEC-01 | 2-way superscalar (fetch, decode, issue up to 2 instr/cycle) | M2 | `rtl/m2/superscalar_cpu_m2.v`, `rtl/m3/superscalar_cpu_m3.v`, `rtl/m3/superscalar_top.v` | M2 TB 9/9; regression 2,268/2,268 (`dual_issue` counters > 0) | VERIFIED |
| SPEC-02 | 32-bit fixed-length RISC ISA (`ECE447-RISC32`) | M1 | `M1_.../outputs/M1_Design_Specification.md`, `outputs/rtl/ece447_defs.vh`, `decoder.v` | M1 EDA Playground sim (7/7 PASS) | VERIFIED |
| SPEC-03 | 16 integer registers (`R0`–`R15`, `R0` hardwired 0) | M1 | `M1_.../outputs/rtl/regfile_int.v` | `test1_alu_basic` (PASS, R0 immutability checked) | VERIFIED |
| SPEC-04 | 16 FP registers (`F0`–`F15`, `F0` writable) & simplified FP unit | M1 | `M1_.../outputs/rtl/regfile_fp.v`, `alu_fp.v` | `test4_fp_unit` (PASS, F0 writable & bit-exact IEEE-754) | VERIFIED |
| SPEC-05 | 2 integer ALUs (scalar M1 has 1; M2/M3 integrate 2; M3 supports `NUM_INT_ALUS=4` for Q2) | M2/M3 | M2: `u_alu_int0/1`; M3: `NUM_INT_ALUS` = 1/2/4 (`superscalar_cpu_m3.v`) | Regression PASS on A, B, C, C_alu1, C_alu4 | VERIFIED |
| SPEC-06 | 1 floating-point ALU (adder/subtractor/multiplier) | M1/M2 | `alu_fp.v` (M1), `alu_fp_pipe.v` (M2, 3-cycle), `fp_pipe_m3.v` (M3) | `test4_fp_unit`, `test_13_fp_edge_cases`, array benchmarks PASS on all cores | VERIFIED |
| SPEC-07 | 1 load/store unit (`LW`/`SW`/`FLW`/`FSW`) | M1/M2 | `M1_.../outputs/rtl/scalar_cpu.v`, `dmem.v` | `test3`, `test4`, `test6`, `test7` (PASS) | VERIFIED |
| SPEC-08 | Separate instruction and data memories (behavioral) | M1 | `M1_.../outputs/rtl/imem.v`, `dmem.v` | All 7 M1 tests (PASS) | VERIFIED |
| SPEC-09 | Pipeline stages: Fetch, Decode, (Issue), Execute, Memory, Write-back/Commit | M1/M2 | M1 5-stage; M2 fetch/issue/execute/WB; M3 fetch/dispatch/issue/execute/WB/commit | M1 7/7, M2 9/9, M3 bundle 23/23 + regression | VERIFIED |
| SPEC-10 | Minimum ISA: `ADD`, `SUB`, `AND`, `OR`, shifts, `ADDI`, `MUL`/`MULI`, `FADD`, `FMUL` (plus `FSUB`), `LW`/`SW`/`FLW`/`FSW`, `BEQ`/`BGEZ`/`BNE`/`BLT`, `JMP`, `NOP`, `HALT` | M1 | `M1_Design_Specification.md`, `ece447_defs.vh`, `decoder.v`, `alu_int.v`, `alu_fp.v` | `test1`–`test7` on EDA Playground (PASS) | VERIFIED |
| SPEC-11 | Hardware RAW/WAR/WAW hazard detection (M1: RAW forwarding/load-use; M2: full pair RAW/WAR/WAW + structural) | M1/M2 | `hazard_unit.v`, `pair_hazard_and_issue.v` (RAW/WAR/WAW/structural), M3 renaming | `test_01..03`, `test_06`, M2 `m2_t2/t3` PASS; WAW protection on F6 shown in `Policy_A_B_Comparison.md` | VERIFIED |
| SPEC-12 | Operand forwarding (EX/MEM, MEM/WB, WB-to-ID bypass, store-data & branch operands) | M1 | `forwarding_unit.v`, `regfile_int.v`, `regfile_fp.v`, `scalar_cpu.v` | `test2_forwarding_chains` (0 data stalls, PASS) | VERIFIED |
| SPEC-13 | Static branch prediction (predict not-taken) & correct flush on misprediction | M1 | M1/M2 predict not-taken; M3 `fetch_m3.v` backward-taken + flush/recovery | `test5`, `test_08`, `test_09`, `test_12`, random programs PASS on all cores | VERIFIED |
| SPEC-14 | Policy A: In-order issue, in-order completion (`POLICY=0`) | M2 | `pair_hazard_and_issue.v` (`POLICY=0`), `superscalar_cpu_m2.v` | M2 TB 9/9; 0 out-of-order completions in every Policy A cycle table | VERIFIED |
| SPEC-15 | Policy B: In-order issue, out-of-order completion (`POLICY=1`) | M2 | `pair_hazard_and_issue.v` (`POLICY=1`) | `policy_b_mixed_latency`: B 17 vs A 18 cycles, 2 out-of-order completions, F6 WAW protected | VERIFIED |
| SPEC-16 | Policy C: Out-of-order issue/completion + register renaming + RS/ROB (`POLICY=2`) | M3 | `rtl/m3/superscalar_cpu_m3.v`, `fetch_m3.v`, `fp_pipe_m3.v`; single top level `rtl/m3/superscalar_top.v` selects A/B/C by `POLICY`; `M3_Architecture.md` | M3 bundle 23/23 x 2 configs; regression + 300 long random programs on 9 C configs (2700/2700) | VERIFIED |

## 2. Milestones (PDF Section 4 & Grading Rubric Section 10 — 100 pts)

| ID | Milestone / Deliverable | Points | Source Files | Test / Evidence | Status |
|---|---|---|---|---|---|
| M1-DOC | Consolidated M1 design specification (MD + PDF), interface contract | (in M1: 10) | `M1_.../outputs/M1_Design_Specification.pdf`, `.md`, `INTERFACE_CONTRACT.md` | Matched to verified M1 RTL; clean `M1_SUBMISSION/` packaged | VERIFIED |
| M1-DIA | Target 2-way superscalar block diagram (PNG, SVG, Mermaid) | (in M1: 10) | `M1_.../outputs/Target_Architecture.png`, `.svg`, `.mmd` | Exported 300-DPI PNG + SVG and visually checked | VERIFIED |
| M1-RTL | Single-issue 5-stage scalar baseline with forwarding & stalls | (in M1: 10) | `M1_.../outputs/rtl/*.v`, `*.vh` (frozen, SHA-256 verified) | EDA Playground, Icarus Verilog 12.0, **7/7 PASS** | VERIFIED |
| M1-TB | Self-checking scalar testbench + sim logs + raw VCD + EPWave waveform | (in M1: 10) | `outputs/tb/tb_scalar_cpu.v`, `outputs/simulation/m1_eda_playground_sim_results.log`, `scalar_m1.vcd`, `*.png` | `7/7 PASSED, 0 FAILED`, `scalar_m1.vcd` (381,694 B, SHA-256 verified) & EPWave screenshot archived | VERIFIED |
| M2-ALL | Dual-issue in-order superscalar (2 Int ALUs, 1 FP, 1 LSU, Policies A & B, cycle-by-cycle tables, waveforms) | 20 | `rtl/m2/`, `tb/tb_superscalar_m2.v`, `simulation/m2/m2_sim_results.log`, `docs/design/Policy_A_B_Comparison.md` | 9/9 PASS (895 checks); cycle tables in `docs/cycle_tables/`; EPWave Policy A vs B screenshot in report §5.5 | VERIFIED |
| M3-ALL | Register renaming (RAT + phys regs), RS/window, wakeup/select, ROB/in-order commit, Policy C, WAR/WAW evidence | 20 | `rtl/m3/`, `docs/design/M3_Architecture.md`, `docs/design/RENAMING_EVIDENCE.md`, `simulation/m3/m3_sim_results.log` | 23/23 PASS x 2 configs; WAR/WAW removal shown on Sheet 4 Q2 trace; EPWave Policy C screenshot in report §5.5 | VERIFIED |
| VER-ALL | Verification quality (testbenches, coverage, mandatory programs) | 15 | `tb/tb_prog.v`, `scripts/regress.py`, `scripts/gen_random.py`, `scripts/pipetable.py` | 126 programs × 18 configs = 2,268/2,268 PASS vs golden ISS + 4,200 long random runs | VERIFIED |
| PERF-ALL | Performance evaluation and analysis | 10 | `scripts/perf.py`, `docs/performance/results.md`, `docs/performance/*.png` | Cycles/CPI/IPC/PET/MIPS/speed-up/Amdahl/stalls/FU use/sweeps from RTL runs; full analysis in report §6 | VERIFIED |
| RPT-ALL | Final report PDF (8 required sections + exact names/IDs on cover page + AI declaration) | 10 | `docs/ECE447 Final Report Dual-Issue Superscalar Processor.pdf`, `docs/TEAM_ROSTER.md` | Exported 21-page PDF with all 8 required sections, Future Work, 6-member Contributions, AI declaration, waveforms & charts | VERIFIED |
| DEMO-ALL | 15-minute presentation (PPTX), live demo, oral discussion | 10 | `docs/ECE447 Dual-Issue Superscalar Processor Final Presentation.pptx`, `docs/demo/DEMO_CHECKLIST.md`, `docs/demo/LIVE_DEMO_SCRIPT_15MIN.md` | 15-slide PPTX with 6-speaker timed notes + EDA Playground/EPWave live demo guide ready for presentation | IMPLEMENTED |
| REPO-ALL | Code quality & Git repository practice (milestone checkpoints on `main`) | 5 | `https://github.com/Beltomar05/Design-and-Verification-of-a-Superscalar-Processor-in-Verilog`, `docs/GIT_WORKFLOW.md` | Repo live on GitHub; remaining 5 teammates to push individual commits & milestone tags (`m1`/`m2`/`m3-verified`) | IN PROGRESS |

## 3. Mandatory Test Programs (PDF Section 5 & Official Course Materials)

| ID | Program | Milestone | Source Files | Test / Evidence | Status |
|---|---|---|---|---|---|
| PROG-01 | 12-instruction Dependency Test (`Sheet4.pdf` p. 1 Q1) | M2/M3/M4 | `SHARED_.../programs/sheet4_q1_dep12.s` | PASS on all 15 configs; tables `cycle_tables/sheet4_q1_dep12.md` | VERIFIED |
| PROG-02 | 8-instruction Renaming Test (`Sheet4.pdf` p. 1 Q2) | M3/M4 | `SHARED_.../programs/sheet4_q2_rename8_{before,after}.s` | PASS on all configs; renaming evidence `M3_.../RENAMING_EVIDENCE.md` | VERIFIED |
| PROG-03 | Bubble-sort inner loop (`4-SuperScalar` Slides 20–25) | M1–M4 | `SHARED_.../programs/bubble_sort_lec_{unrenamed,renamed}.s` | PASS on all configs (sorted array, R5 = 16) | VERIFIED |
| PROG-04 | Array loop `x[i] = x[i] + s` (64 elements: plain, ×2, ×4) | M2–M4 | `SHARED_.../programs/array64_{plain,unroll2,unroll4}.s` | PASS on all configs (bit-exact 64-element memory) | VERIFIED |
| PROG-05 | At least 10 custom directed tests (incl. Policy B mixed-latency) | M1–M3 | `SHARED_.../directed_tests/test_01..14.s` + `.md` | 14 directed tests PASS on all configs | VERIFIED |
| PROG-06 | Random instruction test vs Python reference model (recommended) | M3/M4 | `SHARED_.../regression/gen_random.py` | 100 programs in repo + 300 long ones: all PASS on every config | VERIFIED |

## 4. Performance Metrics (PDF Section 6, Lecture 2 & Sheets 1–2)

| ID | Metric / Analysis | Milestone | Source Files | Test / Evidence | Status |
|---|---|---|---|---|---|
| MET-01 | Total cycles, committed instructions, CPI, IPC, PET, MIPS | M1–M4 | `perf.py` -> `PERFORMANCE_RESULTS.csv` | From RTL runs on S/A/B/C | IMPLEMENTED |
| MET-02 | Speedup over M1 scalar baseline & Amdahl's Law analysis | M2–M4 | `perf.py` -> `results.md`, `speedup.png` | Suite speed-up over M1: A 1.18x, B 1.33x, C 1.43x (Amdahl discussion: report) | IMPLEMENTED |
| MET-03 | Stall cycles broken down by cause (data, structural, branch, in-order comp) | M1–M4 | `perf.py` -> `results.md`, `stalls.png` | Per-core stall/lost-slot breakdown | IMPLEMENTED |
| MET-04 | Functional unit utilization | M2–M4 | `perf.py` -> `results.md` | ALU0/ALU1/FPU/LSU utilisation per benchmark and policy | IMPLEMENTED |
| MET-05 | Design parameter sweep (e.g., Int ALU count 1/2/4 or window size) | M4 | `perf.py` -> `SWEEPS.csv`, `sweeps.png` | NUM_INT_ALUS 1/2/4, WINDOW 4/8/16, ROB 8/16/32, prediction | IMPLEMENTED |
| MET-06 | Tables, charts, and ILP/machine-parallelism explanation | M4 | `M4_.../outputs/performance/*.png`, `results.md` | Charts done; ILP and machine-parallelism analysis in report section 6.4 | IMPLEMENTED |

## 5. Final Deliverables & Academic Integrity (PDF Sections 7, 9, 12 + Submission Notice)

| ID | Requirement | Milestone | Source Files | Evidence | Status |
|---|---|---|---|---|---|
| DEL-01 | Organized code (`rtl/`, `tb/`, `programs/`, `docs/`, `scripts/`) | M4 | `FINAL_SUBMISSION/` (`ECE447_FINAL_SUBMISSION.zip`) | Clean consolidated tree rebuilt via `make_final_submission.py`, build artifacts removed | VERIFIED |
| DEL-02 | Single-command regression script / Makefile | M1–M4 | `FINAL_SUBMISSION/Makefile`, `scripts/regress.py` | `make regress-all` / `python scripts/regress.py -s all -c all` (2,268/2,268 PASS) | VERIFIED |
| DEL-03 | Final Report PDF with all 8 required sections + exact names & IDs on cover page | M4 | `docs/ECE447 Final Report Dual-Issue Superscalar Processor.pdf`, `docs/TEAM_ROSTER.md` | Exported 21-page PDF verified visually; confirm LMS spellings before upload | VERIFIED |
| DEL-04 | PowerPoint presentation & 15-min live demo | M4 | `docs/ECE447 Dual-Issue Superscalar Processor Final Presentation.pptx`, `docs/demo/LIVE_DEMO_SCRIPT_15MIN.md` | 15-slide deck + EDA Playground/EPWave demo script ready | IMPLEMENTED |
| DEL-05 | Git repo with visible commit history from every member | All | `https://github.com/Beltomar05/Design-and-Verification-of-a-Superscalar-Processor-in-Verilog` | Repo live; each remaining member to push own commits & milestone tags using `docs/GIT_WORKFLOW.md` | IN PROGRESS |
| INT-01 | Declare all sources, tools, and AI assistance in final report; oral defense prep | M4 | Report §9, `docs/demo/LIVE_DEMO_SCRIPT_15MIN.md` | Complete tool & AI disclosure in Report §9; oral Q&A prep documented | VERIFIED |
| SUB-01 | Submit on time (Due **Tuesday, 29 December 2026, 11:59 PM** — Team Leader only) | M4 | LMS upload (PDF report, `ECE447_FINAL_SUBMISSION.zip`, PPTX) | Ready for Team Leader upload on LMS | IN PROGRESS |

## Update 28 December 2026

* Single policy-selectable top level `rtl/m3/superscalar_top.v` (`POLICY` 0/1/2); regression configs `TA`/`TB`/`TC` pass on every program with cycles identical to the separate cores.
* Sheet 4 programs also run with registers preloaded (`programs/preloaded/`), so the cycle tables match the course's timing assumption; results and the explanation of the remaining gap are in `docs/benchmarks/SHEET4_*.md` section 7.
* Submission tree `rtl/ tb/ programs/ docs/ scripts/` built by `make_final_submission.py`; from a clean copy `make regress-all` gives 2268/2268 PASS.
