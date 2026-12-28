# ECE447 — Superscalar Processor Project Workspace

This workspace is organized around the **four milestones in the ECE447 course project PDF**. Each milestone has its own task checklist and an `outputs/` folder for actual Verilog RTL, testbenches, waveforms, tables, and documentation.

## Milestone map

| Milestone | Required work | Main outputs |
|---|---|---|
| M1 — Specification and scalar baseline (`VERIFIED`) | Define ISA and register conventions; draw target block diagram; implement and verify single-issue five-stage pipeline | `M1_SUBMISSION/` (45 files) + `ECE447_M1_SUBMISSION.zip` |
| M2 — Dual-issue in-order superscalar (`VERIFIED in RTL simulation`) | Fetch/decode up to two instructions; pair dependency and resource checks; 2 Int ALUs, 1 FP ALU, 1 LSU; Policies A and B | Working design, test programs, waveforms, cycle-by-cycle tables |
| M3 — Register renaming and out-of-order issue (`VERIFIED in RTL simulation`) | RAT, physical registers, instruction window/reservation stations, wakeup/select, in-order commit, Policy C | Working design, WAR/WAW-removal evidence, golden-model correctness tests |
| M4 — Evaluation, demo, and report (`results done; report/PPTX/demo to do`) | Run benchmarks under all three policies; collect metrics; analyze; prepare final report and live demo | Results tables/charts, final PDF report, 15-minute presentation/demo, final code |

## Where to work

- `M1_Specification_and_Scalar_Baseline/` (frozen verified M1 + `M1_SUBMISSION/`)
- `M2_Dual_Issue_In_Order_Superscalar/`
- `M3_Register_Renaming_and_Out_of_Order/`
- `M4_Evaluation_Demo_and_Report/`
- `SHARED_Mandatory_Test_Programs/` — course materials, benchmark sources (`programs/`), directed tests, random tests, and the shared regression (`regression/`).
- `FINAL_SUBMISSION/` — clean consolidated structure for the final hand-in.
- `M1_DEVELOPMENT_ARCHIVE/` — archived superseded drafts, starter templates, and `TEAM_SPLIT.md`.

## Run everything

```text
python SHARED_Mandatory_Test_Programs/regression/regress.py -s all -c all   # full regression, one command
python M4_Evaluation_Demo_and_Report/outputs/scripts/perf.py                # performance tables + charts
```
(or `make regress-all` / `make perf` from `FINAL_SUBMISSION/`). What changed on 26 Dec 2026: [`CHANGES_FOR_REVIEW.md`](CHANGES_FOR_REVIEW.md).

## Git workflow

Six members, feature branches, milestone tags. See [`GIT_WORKFLOW.md`](GIT_WORKFLOW.md).

## Source of truth

`ECE447_Project_Specification.pdf` and the official course materials under `SHARED_Mandatory_Test_Programs/course_sheet_programs/` are the authoritative references. Never mark an item `VERIFIED` without reproducible simulation evidence.
