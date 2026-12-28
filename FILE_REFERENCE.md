# ECE447 Quick File Reference (`FILE_REFERENCE.md`)

Concise relative-path map showing where every important file lives and **which files to open first** for each milestone. For full technical details and known issues, see `PROJECT_HANDOFF.md`. For actionable tasks, see `NEXT_STEPS.md`.

---

## Open First (By Role / Milestone)

### New Team Member (Start Here)
1. `PROJECT_HANDOFF.md` — full technical handover, status, bugs, and rules
2. `NEXT_STEPS.md` — prioritized checkbox tracker (P0–P5)
3. `ECE447_Project_Specification.pdf` — official grading rubric & deliverables
4. `TEAM_ROSTER.md` — exact 6 member names & NU IDs for PDF cover page
5. `FINAL_SUBMISSION/docs/REQUIREMENTS_TRACEABILITY.md` — requirement-to-file mapping

### Milestone 1 (Frozen & Verified — Reference Only)
1. `M1_Specification_and_Scalar_Baseline/M1_ORAL_DEFENSE.md` — 12 concise Q&As matching actual RTL
2. `M1_Specification_and_Scalar_Baseline/outputs/INTERFACE_CONTRACT.md` — shared ISA & 5-bit register ID contract
3. `M1_Specification_and_Scalar_Baseline/outputs/M1_Design_Specification.pdf` — consolidated M1 spec PDF
4. `M1_Specification_and_Scalar_Baseline/outputs/simulation/m1_eda_playground_sim_results.log` — verified 7/7 console output
5. `M1_Specification_and_Scalar_Baseline/outputs/rtl/scalar_cpu.v` — top-level scalar baseline (**DO NOT EDIT**)

### Milestone 2 (Open Next to Fix & Simulate)
1. `M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/superscalar_cpu_m2.v` — top-level dual-issue core
2. `M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/pair_hazard_and_issue.v` — Policy A/B & hazard controller
3. `M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/regfile_int_dual.v` — **fix combinational self-bypass loop here**
4. `M2_Dual_Issue_In_Order_Superscalar/outputs/tb/tb_superscalar_m2.v` — self-checking TB (`dut_pa`, `dut_pb`, `dut_u`)
5. `M2_Dual_Issue_In_Order_Superscalar/outputs/scripts/static_check_m2.py` — fast static sanity check
6. `M2_Dual_Issue_In_Order_Superscalar/outputs/scripts/run_m2.py` — test generator & golden-ISS runner

### Milestone 3 (Planned — Build After M2 Passes)
1. `M3_Register_Renaming_and_Out_of_Order/outputs/M3_Implementation_Plan.md` — parameterized Policy C architecture
2. `SHARED_Mandatory_Test_Programs/SHEET4_RENAMING_TEST.md` — official Q2 renaming benchmark (3 cyc w/ 4 ALUs)
3. `SHARED_Mandatory_Test_Programs/SHEET4_DEPENDENCY_TEST.md` — official Q1 dependency benchmark (5 cyc OoO)
4. `M3_Register_Renaming_and_Out_of_Order/outputs/RENAMING_EVIDENCE_TEMPLATE.md` — evidence template

### Milestone 4 & Final Hand-In
1. `M4_Evaluation_Demo_and_Report/outputs/performance/METRIC_FORMULAS.md` — CPI, IPC, speedup, Amdahl formulas
2. `M4_Evaluation_Demo_and_Report/outputs/final_report/REPORT_OUTLINE.md` — 13-section final PDF report outline
3. `M4_Evaluation_Demo_and_Report/outputs/demo/DEMO_CHECKLIST.md` — 15-min demo checklist
4. `FINAL_SUBMISSION/Makefile` — build/regression entry point (currently M1 only)

---

## Directory Map

| Path | Contents | Status |
|---|---|---|
| `ECE447_Project_Specification.pdf` | Official 6-page assignment & rubric PDF | Authoritative |
| `TEAM_ROSTER.md` | 6 team members' names & NU IDs | Active |
| `PROJECT_HANDOFF.md` / `NEXT_STEPS.md` / `FILE_REFERENCE.md` | Handover suite created for incoming students | Active |
| `M1_Specification_and_Scalar_Baseline/outputs/rtl/` | 11 frozen Verilog files (5 reused read-only by M2) | **FROZEN** |
| `M1_Specification_and_Scalar_Baseline/outputs/scripts/` | `asm_and_sim.py` (golden ISS), `run_m1.py`, `static_check.py`, PDF/diagram exporters | **FROZEN** (core 3) |
| `M1_Specification_and_Scalar_Baseline/outputs/simulation/` | `eda_playground_design.v`, `eda_playground_testbench.v`, `scalar_m1.vcd`, log, screenshots | **FROZEN** (verified) |
| `M1_Specification_and_Scalar_Baseline/M1_SUBMISSION/` | Clean 45-file M1 submission tree | **FROZEN** |
| `M1_Specification_and_Scalar_Baseline/ECE447_M1_SUBMISSION.zip` | Packaged M1 submission ZIP (`2,077,187` B) | **FROZEN** |
| `M1_DEVELOPMENT_ARCHIVE/` | 6 archived superseded drafts/templates + `ARCHIVE_INDEX.md` | Archive |
| `M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/` | 7 new M2 Verilog modules | Implemented, **not simulated** |
| `M2_Dual_Issue_In_Order_Superscalar/outputs/tb/` | `tb_superscalar_m2.v`, `m2_generated_tests.vh` | Implemented, **not simulated** |
| `M2_Dual_Issue_In_Order_Superscalar/outputs/programs/` | 9 `.hex` tests + `m2_golden_summary.json` | Golden ISS only |
| `M2_Dual_Issue_In_Order_Superscalar/outputs/simulation/` | `eda_playground_m2_design.v` (`59,776` B), `eda_playground_m2_testbench.v` (**`110,658` B**) | Exceeds 100k limit |
| `M3_Register_Renaming_and_Out_of_Order/outputs/` | Plan & templates only (no RTL) | Planned |
| `M4_Evaluation_Demo_and_Report/outputs/` | Formulas, report outline, demo checklist, CSV template | Planned |
| `SHARED_Mandatory_Test_Programs/course_sheet_programs/` | 20 official lecture/sheet PDFs | Authoritative |
| `SHARED_Mandatory_Test_Programs/benchmarks/` | 9 assembled `.hex` benchmarks + `benchmarks_golden.json` | Golden ISS only |
| `SHARED_Mandatory_Test_Programs/directed_tests/` | 10 markdown placeholders (`test_01`–`test_10`) | Placeholders |
| `SHARED_Mandatory_Test_Programs/scripts/build_benchmarks.py` | Rebuilds official benchmarks & golden JSON | Active |
| `FINAL_SUBMISSION/` | Final hand-in folder (only traceability matrix & M1 Makefile populated) | Partial |

> **Warning:** `GIT_WORKFLOW.md` is currently deleted in the working tree (broken link in root `README.md`). Restore or replace it in Priority 0 (`NEXT_STEPS.md`).
