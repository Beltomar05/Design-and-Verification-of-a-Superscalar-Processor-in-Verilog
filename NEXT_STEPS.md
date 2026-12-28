# ECE447 Continuation Task Tracker (`NEXT_STEPS.md`)

**Deadline (LMS notice):** Tuesday, 29 December 2026, 11:59 PM  
**Use with:** `PROJECT_HANDOFF.md` and `FILE_REFERENCE.md` (all paths are relative to the repository root).

---

## Priority 0 — Understand and Secure the Existing Project

- [ ] **P0.1 — Read core handover & specification docs**
  - **Priority:** P0 | **Dependencies:** None
  - **Description:** Review the official project spec, ISA contract, verified M1 summary, and handover issues so every team member understands `ECE447-RISC32` and the frozen M1 baseline.
  - **Relevant files:** `ECE447_Project_Specification.pdf`, `PROJECT_HANDOFF.md`, `FILE_REFERENCE.md`, `M1_Specification_and_Scalar_Baseline/outputs/INTERFACE_CONTRACT.md`, `M1_Specification_and_Scalar_Baseline/M1_ORAL_DEFENSE.md`
  - **Expected deliverable:** Shared team understanding of architecture, rubric, and submission rules.
  - **Completion criterion:** All active contributors confirm they have read `PROJECT_HANDOFF.md` Sections 1–11 and 17.

- [ ] **P0.2 — Verify Git identity, restore workflow guide & commit M1 checkpoint**
  - **Priority:** P0 | **Dependencies:** P0.1
  - **Description:** Replace placeholder Git identity (`ECE447 Project Setup`), ignore `__pycache__/` and `*.pyc` in `.gitignore`, restore or replace the deleted `GIT_WORKFLOW.md` (fixing the broken link in `README.md`), and make a clean checkpoint commit (`main`) plus tag `m1-verified` before starting M2 fixes.
  - **Relevant files:** `.gitignore`, `README.md`, `PROJECT_HANDOFF.md`
  - **Expected deliverable:** Clean `git status` with real author identity, checkpoint commit, and remote repository (optional, team-approved).
  - **Completion criterion:** `git log -1` shows real author name/email, `git tag` lists `m1-verified`, and `git status` is clean.

- [ ] **P0.3 — Verify frozen M1 integrity**
  - **Priority:** P0 | **Dependencies:** None
  - **Description:** Confirm all 18 frozen M1 files still match the SHA-256 prefixes recorded in `PROJECT_HANDOFF.md` Section 17 and keep `M1_SUBMISSION/` untouched.
  - **Relevant files:** `M1_Specification_and_Scalar_Baseline/outputs/rtl/`, `M1_Specification_and_Scalar_Baseline/M1_SUBMISSION/`, `M1_Specification_and_Scalar_Baseline/ECE447_M1_SUBMISSION.zip`
  - **Expected deliverable:** Verified checksum confirmation.
  - **Completion criterion:** Zero SHA-256 mismatches across all 18 frozen M1 files.

- [ ] **P0.4 — Verify team roster spellings & NU IDs**
  - **Priority:** P0 | **Dependencies:** None
  - **Description:** Cross-check every member's exact name and NU ID against the LMS roster (cover-page mismatch = ZERO).
  - **Relevant files:** `TEAM_ROSTER.md`
  - **Expected deliverable:** Confirmed cover-page roster.
  - **Completion criterion:** Team Leader confirms all 6 entries match LMS records character-for-character.

---

## Priority 1 — Verify and Debug M2 (Dual-Issue Superscalar)

- [x] **P1.1 — Install local Icarus Verilog (`iverilog` / `vvp`) or prepare compact M2 TB**
  - **Priority:** P1 | **Dependencies:** P0.2
  - **Description:** Install Icarus Verilog locally (recommended: `winget install --id IcarusVerilog.IcarusVerilog`) so full M2/M3 regression runs locally without EDA Playground's 100,000-character limit. If relying on EDA Playground, refactor `m2_generated_tests.vh` / `run_m2.py` to use Verilog `for` loops or split into two TB runs (`m2_t1`–`m2_t6` and `m2_t7`–`m2_t9`).
  - **Relevant files:** `M2_Dual_Issue_In_Order_Superscalar/outputs/simulation/eda_playground_m2_design.v`, `M2_Dual_Issue_In_Order_Superscalar/outputs/simulation/eda_playground_m2_testbench.v`, `M2_Dual_Issue_In_Order_Superscalar/outputs/scripts/run_m2.py`
  - **Expected deliverable:** Working simulator (`iverilog -V` succeeds) OR split/compact bundles each `< 100,000` chars.
  - **Completion criterion:** Testbench compiles cleanly without exceeding character limits.
  - **Status:** Done 26 Dec: Icarus 12.0 used; M2 TB bundle compacted to 47,188 chars (same 895 checks).

- [x] **P1.2 — Fix the critical M2 combinational self-bypass loop**
  - **Priority:** P1 | **Dependencies:** P0.2, P1.1
  - **Description:** On a feature branch (e.g., `m2/fix-bypass-and-sim`), eliminate the zero-delay combinational loop where `regfile_int_dual.v` bypasses same-cycle `alu0_result`/`alu1_result` (`we0`/`we1`) back into `rdata0a..rdata1b`. Bypass *only registered* completing multi-cycle writebacks (`we2` from `lsu_pipe` and `we0` from `alu_fp_pipe` when `UNIT_LATENCY_MODE == 0`); gate bypass off when `UNIT_LATENCY_MODE == 1`. Also audit `fp_s2` bypass timing in `pair_hazard_and_issue.v`.
  - **Relevant files:** `M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/regfile_int_dual.v`, `M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/regfile_fp_dual.v`, `M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/superscalar_cpu_m2.v`, `M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/pair_hazard_and_issue.v`
  - **Expected deliverable:** Loop-free M2 RTL passing `static_check_m2.py`.
  - **Completion criterion:** Zero combinational feedback warnings/hangs in `iverilog -Wall -g2012` and `vvp`.
  - **Status:** Done 26 Dec: ALU self-bypass removed, all bypass off in unit-latency mode, duplicate `stall_inorder_comp` declaration fixed. `-Wall -g2012` clean.

- [x] **P1.3 — Execute all 9 M2 RTL tests & debug any failures**
  - **Priority:** P1 | **Dependencies:** P1.1, P1.2
  - **Description:** Run `tb_superscalar_m2.v` across `dut_pa` (Policy A), `dut_pb` (Policy B), and `dut_u` (`UNIT_LATENCY_MODE=1`) for `m2_t1` through `m2_t9`. Debug any mismatches against the Python golden ISS without weakening assertions.
  - **Relevant files:** `M2_Dual_Issue_In_Order_Superscalar/outputs/tb/tb_superscalar_m2.v`, `M2_Dual_Issue_In_Order_Superscalar/outputs/tb/m2_generated_tests.vh`, `M2_Dual_Issue_In_Order_Superscalar/outputs/programs/m2_golden_summary.json`
  - **Expected deliverable:** Real console log saved as `M2_Dual_Issue_In_Order_Superscalar/outputs/simulation/m2_sim_results.log` and waveform `superscalar_m2.vcd`.
  - **Completion criterion:** `M2 DUAL-ISSUE SUMMARY: 9/9 PASSED, 0 FAILED` (actual simulator output, zero timeouts).
  - **Status:** Done 26 Dec: `M2 DUAL-ISSUE SUMMARY: 9/9 PASSED, 0 FAILED` (`simulation/m2_sim_results.log`). Also fixed a TB bug: `run_pb` reset Policy A before its checks.

- [ ] **P1.4 — Verify Policy A vs Policy B completion ordering & save waveforms**
  - **Priority:** P1 | **Dependencies:** P1.3
  - **Description:** Confirm on `m2_t3_policy_ab_mixed` that Policy B completes younger 1-cycle integer ops ahead of the 3-cycle `FADD`, takes fewer cycles than Policy A, and preserves exact final state (including WAW protection on `F6`). Inspect `superscalar_m2.vcd` in GTKWave/EPWave and capture waveform screenshots. Record Sheet 4 Q1 `UNIT_LATENCY_MODE=1` schedule (note 2-way 8 cyc vs course 3-wide 7 cyc).
  - **Relevant files:** `M2_Dual_Issue_In_Order_Superscalar/outputs/CYCLE_BY_CYCLE_TABLE_TEMPLATE.csv`, `M2_Dual_Issue_In_Order_Superscalar/outputs/Policy_A_B_Comparison_TEMPLATE.md`, `M2_Dual_Issue_In_Order_Superscalar/outputs/waveforms/README.md`
  - **Expected deliverable:** Cycle-by-cycle CSV traces for ≥ 2 programs (`m2_t3`, `m2_t4`), waveform PNGs, and actual CPI/IPC/stall numbers.
  - **Completion criterion:** Real CSV traces and screenshots match `m2_sim_results.log` verbatim.
  - **Status:** Mostly done 26 Dec: CSV traces + tables in `M4_.../cycle_tables/`, WAW on F6 verified. STILL TO DO: capture EPWave screenshots yourselves.

- [x] **P1.5 — Regenerate clean M2 EDA Playground bundles & `.gitignore` exceptions**
  - **Priority:** P1 | **Dependencies:** P1.3
  - **Description:** Rebuild `eda_playground_m2_design.v` and `eda_playground_m2_testbench.v` (split or compact so both `< 100k` chars) after RTL fixes and add explicit `!` exceptions in `.gitignore` for the archived M2 log/VCD if desired.
  - **Relevant files:** `M2_Dual_Issue_In_Order_Superscalar/outputs/scripts/run_m2.py`, `M2_Dual_Issue_In_Order_Superscalar/outputs/simulation/eda_playground_m2_design.v`, `M2_Dual_Issue_In_Order_Superscalar/outputs/simulation/eda_playground_m2_testbench.v`, `.gitignore`
  - **Expected deliverable:** Reproducible M2 EDA Playground bundles matching verified RTL.
  - **Completion criterion:** `static_check_m2.py` passes and merged to `main` with tag `m2-verified`.
  - **Status:** Done 26 Dec: bundles regenerated; `static_check_m2.py` passes. Tag `m2-verified` after you commit.

---

## Priority 2 — Complete M2 Documentation

- [x] **P2.1 — Sync `M2_Architecture_and_Interfaces.md` with actual RTL**
  - **Priority:** P2 | **Dependencies:** P1.3
  - **Description:** Update stale status header, actual port names (`in_pc`, `busy`, `stall_data`, `stall_struct`, `stall_inorder_comp`, `flag_pair_*`, `dbg_pc0/1`, external `u_dmem`), actual bundle filenames, and document the resolved bypass-loop fix.
  - **Relevant files:** `M2_Dual_Issue_In_Order_Superscalar/outputs/M2_Architecture_and_Interfaces.md`, `M2_Dual_Issue_In_Order_Superscalar/outputs/README.md`
  - **Expected deliverable:** Accurate M2 design doc + block diagram.
  - **Completion criterion:** Every module/port name matches actual Verilog files.
  - **Status:** Done 26 Dec: status, section 2b (interfaces extracted from RTL) and 2c (fixes) added.

- [x] **P2.2 — Record real M2 results in traceability matrix & `Policy_A_B_Comparison.md`**
  - **Priority:** P2 | **Dependencies:** P1.4, P2.1
  - **Description:** Fill in actual cycles, CPI, IPC, stalls, FU utilization, and `VERIFIED` statuses ONLY for tests actually run in Verilog simulation.
  - **Relevant files:** `FINAL_SUBMISSION/docs/REQUIREMENTS_TRACEABILITY.md`, `M2_Dual_Issue_In_Order_Superscalar/outputs/Policy_A_B_Comparison_TEMPLATE.md`
  - **Expected deliverable:** Updated traceability matrix & M2 verification report.
  - **Completion criterion:** Every metric traces directly to `m2_sim_results.log`.
  - **Status:** Done 26 Dec: `Policy_A_B_Comparison.md` + traceability matrix updated from real runs.

---

## Priority 3 — Implement and Verify M3 (Register Renaming & OoO, Policy C)

- [x] **P3.1 — Implement physical register file & RAT (`phys_regfile.v`, `rename_rat.v`)**
  - **Priority:** P3 | **Dependencies:** P1.5
  - **Description:** Create branch `m3/rat-phys-rf`. Implement 64×32b physical RF (`P0` hardwired `0`, ready-bit vector) and speculative + architectural RAT with 63-tag free list handling intra-pair rename (`I1` sees `I0`'s new tag).
  - **Relevant files:** `M3_Register_Renaming_and_Out_of_Order/outputs/M3_Implementation_Plan.md`, `M1_Specification_and_Scalar_Baseline/outputs/rtl/ece447_defs.vh`
  - **Expected deliverable:** Unit-tested `phys_regfile.v` and `rename_rat.v`.
  - **Completion criterion:** Compiles cleanly with `iverilog -Wall -g2012` and passes directed rename/rollback unit checks.
  - **Status:** Done 26 Dec: rename map, committed map and free list are inside `superscalar_cpu_m3.v` (one module, not separate files).

- [x] **P3.2 — Implement ROB & reservation stations (`reorder_buffer.v`, `reservation_station.v`)**
  - **Priority:** P3 | **Dependencies:** P3.1
  - **Description:** Parameterize `ROB_SIZE` (`8,16,32`) and `WINDOW_SIZE` (`4,8,16`). Support CDB wakeup, oldest-ready-first select (`NUM_INT_ALUS=1,2,4`, 1 FP, 1 LSU), strict in-order commit (up to 2/cycle), freeing `prev_phys` only on commit, and full branch misprediction rollback.
  - **Relevant files:** `M3_Register_Renaming_and_Out_of_Order/outputs/M3_Implementation_Plan.md`
  - **Expected deliverable:** `reorder_buffer.v` and `reservation_station.v`.
  - **Completion criterion:** Clean compilation and unit verification of wakeup, select, commit, and flush.
  - **Status:** Done 26 Dec: ROB, reservation stations, wakeup/select, 2-wide commit and recovery in `superscalar_cpu_m3.v`.

- [x] **P3.3 — Integrate `superscalar_cpu_m3.v` & run mandatory M3 tests**
  - **Priority:** P3 | **Dependencies:** P3.2
  - **Description:** Reuse `imem_dual.v`, `decoder.v`, `alu_int.v`, `alu_fp_pipe.v`, `lsu_pipe.v`, `dmem.v`. Build `tb_superscalar_m3.v` and verify: `sheet4_q1_dep12.hex` (`2 ALUs, UNIT_LAT=1` → **5 cyc** core), `sheet4_q2_rename8_before.hex` (`4 ALUs, UNIT_LAT=1` → **3 cyc** core), `bubble_sort_lec_unrenamed.hex`, `array64_{plain,unroll2,unroll4}.hex`, `policy_b_mixed_latency.hex` (OoO completion + in-order commit), and a randomized instruction test vs `asm_and_sim.py`.
  - **Relevant files:** `SHARED_Mandatory_Test_Programs/benchmarks/`, `SHARED_Mandatory_Test_Programs/SHEET4_DEPENDENCY_TEST.md`, `SHARED_Mandatory_Test_Programs/SHEET4_RENAMING_TEST.md`, `M3_Register_Renaming_and_Out_of_Order/outputs/RENAMING_EVIDENCE_TEMPLATE.md`
  - **Expected deliverable:** Passing M3 simulation log, VCD waveforms, renaming evidence table (showing WAR/WAW elimination).
  - **Completion criterion:** All M3 tests pass against Python golden ISS; core schedules match Sheet 4 Notes; merged to `main` with tag `m3-verified`.
  - **Status:** Done 26 Dec: all benchmarks, 14 directed and random tests PASS vs golden ISS; renaming evidence in `RENAMING_EVIDENCE.md`. The course 5-cycle Q1 / 3-cycle Q2 schedules are not reached because operands arrive from a 1-per-cycle load prologue (explained in the evidence docs). Tag `m3-verified` after you commit.

---

## Priority 4 — Evaluation, Benchmarking & M4 Deliverables

- [x] **P4.1 — Run identical benchmark suite across M1, Policy A, Policy B & Policy C**
  - **Priority:** P4 | **Dependencies:** P3.3
  - **Description:** Build an M4 comparison harness running `sheet4_q1_dep12`, `bubble_sort_lec`, `array64_plain/unroll2/unroll4`, and directed tests (`test_01`–`test_10`) on frozen `scalar_cpu.v`, M2 Policy A/B, and M3 Policy C for apples-to-apples cycles, CPI, IPC, speedup, stall breakdown, and FU utilization. Run parameter sweeps (`WINDOW_SIZE`, `ROB_SIZE`, `NUM_INT_ALUS`).
  - **Relevant files:** `M4_Evaluation_Demo_and_Report/outputs/performance/METRIC_FORMULAS.md`, `M4_Evaluation_Demo_and_Report/outputs/performance/PERFORMANCE_RESULTS_TEMPLATE.csv`, `SHARED_Mandatory_Test_Programs/directed_tests/`
  - **Expected deliverable:** Filled CSVs and publication-ready matplotlib charts.
  - **Completion criterion:** Every table entry/chart value traces to an actual simulation log (zero fabricated numbers).
  - **Status:** Done 26 Dec: `M4_.../scripts/perf.py` -> `performance/` (CSV in template columns, charts, sweeps). Directed-test numbers are in `directed_tests/*.md`.

- [ ] **P4.2 — Write Final Technical Report (PDF) & PPTX presentation**
  - **Priority:** P4 | **Dependencies:** P4.1, P0.4
  - **Description:** Follow `REPORT_OUTLINE.md`, include all 6 exact names & NU IDs on the cover page, declare AI/tool assistance, add individual contribution statements, update `DEMO_CHECKLIST.md` to reflect the 6-student team, and prepare the 15-minute demo deck.
  - **Relevant files:** `M4_Evaluation_Demo_and_Report/outputs/final_report/REPORT_OUTLINE.md`, `M4_Evaluation_Demo_and_Report/outputs/demo/DEMO_CHECKLIST.md`, `TEAM_ROSTER.md`
  - **Expected deliverable:** Final report PDF + PPTX deck.
  - **Completion criterion:** All sections match verified evidence and cover page passes spelling/ID check.

---

## Priority 5 — Final Integration and Submission

- [ ] **P5.1 — Populate `FINAL_SUBMISSION/` & update root `Makefile`**
  - **Priority:** P5 | **Dependencies:** P4.2
  - **Description:** Copy verified RTL, testbenches, programs, scripts, logs, waveforms, docs, PDF report, and PPTX into `FINAL_SUBMISSION/` (keeping M1 frozen files untouched). Update `FINAL_SUBMISSION/Makefile` to run M1, M2, and M3 regressions.
  - **Relevant files:** `FINAL_SUBMISSION/Makefile`, `FINAL_SUBMISSION/README.md`, `FINAL_SUBMISSION/docs/REQUIREMENTS_TRACEABILITY.md`
  - **Expected deliverable:** Clean, reproducible final submission tree.
  - **Completion criterion:** Fresh run of regression commands succeeds cleanly from `FINAL_SUBMISSION/`.

- [ ] **P5.2 — Final ZIP, SHA-256 audit, rubric check & LMS upload**
  - **Priority:** P5 | **Dependencies:** P5.1
  - **Description:** Zip `FINAL_SUBMISSION/`, record SHA-256 hashes, audit every requirement against `ECE447_Project_Specification.pdf` (100-pt rubric), rehearse 15-min live demo, and have **only the Team Leader** upload PDF report, code ZIP, and PPTX before **Tue 29 Dec 2026, 11:59 PM**.
  - **Relevant files:** `ECE447_Project_Specification.pdf`, `FINAL_SUBMISSION/`
  - **Expected deliverable:** Verified final submission archive + LMS upload confirmation.
  - **Completion criterion:** All 3 required LMS files uploaded on time; every team member's exact name & NU ID verified on cover page.
