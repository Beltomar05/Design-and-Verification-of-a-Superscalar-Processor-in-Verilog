# ECE447 Project Handover Documentation (`PROJECT_HANDOFF.md`)

**Project:** Design and Verification of a Superscalar Processor in Verilog (`ECE447-RISC32`)  
**Course:** ECE447 — Advanced Computer Architecture, Nile University (Fall 2026)  
**Authoritative Spec:** `ECE447_Project_Specification.pdf` (6 pages) + course PDFs under `SHARED_Mandatory_Test_Programs/course_sheet_programs/`  
**Submission Deadline (from LMS screenshot):** **Tuesday, 29 December 2026, 11:59 PM**  
**Handover Basis:** Direct read-only inspection of the current workspace files (no existing files were modified, moved, renamed, or deleted during this handover audit).

> **Status update, 26 Dec 2026 (read first):** Sections 2, 9, 11 and 12 below describe the state *before* that day. Since then M2 compiles and passes 9/9 (bypass loop, duplicate declaration and a testbench reset bug fixed). M3 Policy C is implemented and verified, a shared regression runs 123 programs on 15 configurations (1845/1845 PASS vs the golden ISS), and the M4 results and charts exist. The M1 frozen files are unchanged (all 18 SHA-256 prefixes re-checked). Details and remaining tasks: [`CHANGES_FOR_REVIEW.md`](CHANGES_FOR_REVIEW.md).

---

## 1. Project Overview

This repository implements an incremental Verilog-2001 superscalar processor targeting the custom 32-bit fixed-length RISC ISA **`ECE447-RISC32`**. The project follows the four milestones required by `ECE447_Project_Specification.pdf`:

1. **M1 — Specification and Scalar Baseline (10 pts):** ISA definition, instruction encoding, target 2-way superscalar block diagram, and a verified single-issue 5-stage pipelined scalar baseline with forwarding, load-use hazard stalling, and static predict-not-taken branch flushing.
2. **M2 — Dual-Issue In-Order Superscalar (20 pts):** Dual fetch/decode, 2 integer ALUs, 1 pipelined FP ALU, 1 pipelined LSU, inter-instruction dependency/structural checks, **Policy A** (in-order issue / in-order completion), and **Policy B** (in-order issue / out-of-order completion).
3. **M3 — Register Renaming and Out-of-Order Issue (20 pts):** Register Alias Table (RAT), physical register file, reservation stations / instruction window, wakeup/select, reorder buffer (ROB) with in-order commit, and **Policy C** (out-of-order issue / out-of-order completion / in-order commit).
4. **M4 — Evaluation, Demo, and Final Report (50 pts total across verification, performance, report, demo/oral, and code/Git):** Cross-policy benchmarking, cycle/CPI/IPC/speedup/stall/utilization analysis, parameter sweeps, final PDF report, PPTX deck, and 15-minute live demo.

### Submission Notice Warning (Critical)

Per the official LMS submission notice:
- **Only the Team Leader** submits: (1) **Project Report in PDF format**, (2) **Project Codes**, and (3) **PowerPoint presentation (PPTX)**.
- **Every team member's exact full name and Nile University ID must appear on the PDF cover page.** Any missing or mismatched name/ID results in **ZERO** for that student.

### Team Roster (`TEAM_ROSTER.md`)

| # | Full Name (as recorded) | Nile University ID |
|---|---|---|
| 1 | Ahmed Haitham Amer | `231000443` |
| 2 | Yara alhussany | `231001303` |
| 3 | Amr Ghaith | `231001663` |
| 4 | Youssef Waleed Samir | `231000789` |
| 5 | Omar Hisham Elbeltagy | `231000164` |
| 6 | Abdulrahman Elsisi | `231001959` |

> Verify exact spelling and capitalization of every name/ID against the LMS roster before submitting.

---

## 2. Current Project Status

Status labels follow strict evidence rules:

- **`Implemented`** — Source files exist in the workspace.
- **`Static checks passed`** — Automated Python static lint/port/ASCII/quote checker passed (NOT an RTL simulation).
- **`Verified only using a Python golden ISS`** — Assembled and executed on `M1_Specification_and_Scalar_Baseline/outputs/scripts/asm_and_sim.py` (reference model, NOT Verilog simulation).
- **`Verified using EDA Playground`** — Compiled and passed in EDA Playground using Icarus Verilog 12.0 (`-Wall -g2012`) with archived console log, screenshots, and VCD waveform.
- **`Locally simulated and verified`** — Compiled and passed locally with `iverilog`/`vvp`.
- **`Not tested`** — RTL simulation has NOT been executed anywhere.
- **`Planned but not implemented`** — Design/planning documents exist; no RTL or testbench code exists yet.

| Component / Milestone | Status | Evidence & Notes |
|---|---|---|
| **Course Materials Inventory & Reference Docs** | `Implemented` | All 20 PDFs inventoried in `SHARED_Mandatory_Test_Programs/COURSE_MATERIALS_INVENTORY.md`; 7 benchmark/reference docs written; 9 `.hex` benchmarks assembled & golden-ISS verified by `SHARED_Mandatory_Test_Programs/scripts/build_benchmarks.py`. |
| **M1 Scalar Baseline RTL & Testbench** | **`Implemented`, `Static checks passed`, `Verified using EDA Playground`** (NOT locally simulated) | **7/7 PASSED, 0 FAILED** on EDA Playground (`Icarus Verilog 12.0`, `-Wall -g2012`, `$finish` at `5316000 ps`, `2026-12-26 11:57:51 UTC`). Archived log, screenshots, and `scalar_m1.vcd` match via SHA-256. |
| **M1 Documentation & Submission Package** | `Implemented` (synchronized) | `M1_Specification_and_Scalar_Baseline/M1_SUBMISSION/` (45 files), `M1_Design_Specification.pdf`, `M1_ORAL_DEFENSE.md`, `M1_FILE_AUDIT.md`, and `M1_Specification_and_Scalar_Baseline/ECE447_M1_SUBMISSION.zip`. |
| **M2 Dual-Issue Superscalar RTL** | `Implemented`, `Static checks passed` — **RTL `Not tested`** | 7 new `.v` modules + reused M1 leaf modules. **WARNING:** Contains a critical combinational self-bypass loop risk (see Section 11). **Zero RTL simulations have been run.** |
| **M2 Test Suite (9 tests)** | **`Verified only using a Python golden ISS`** — **RTL `Not tested`** | `m2_golden_summary.json` generated by `run_m2.py`; `tb_superscalar_m2.v` and `eda_playground_m2_testbench.v` exist, **never simulated**. |
| **M2 EDA Playground Bundles** | `Implemented` — **Exceeds 100k-char limit** | `eda_playground_m2_design.v` (`59,776` chars, OK); `eda_playground_m2_testbench.v` (**`110,658` chars**, exceeds EDA Playground's 100,000-char limit; **no split bundles exist**). |
| **M2 Cycle-by-Cycle Tables & Policy Comparison** | `Planned but not implemented` | Templates only (`CYCLE_BY_CYCLE_TABLE_TEMPLATE.csv`, `Policy_A_B_Comparison_TEMPLATE.md`). |
| **M3 Register Renaming & OoO (Policy C)** | `Planned but not implemented` | Plan only: `M3_Register_Renaming_and_Out_of_Order/outputs/M3_Implementation_Plan.md`. Zero RTL/TB files. |
| **M4 Evaluation, Charts, Final Report, Deck** | `Planned but not implemented` | Formulas & templates only (`METRIC_FORMULAS.md`, `PERFORMANCE_RESULTS_TEMPLATE.csv`, `DEMO_CHECKLIST.md`, `REPORT_OUTLINE.md`). |
| **FINAL_SUBMISSION Package** | `Planned but not implemented` (partial) | Only `FINAL_SUBMISSION/docs/REQUIREMENTS_TRACEABILITY.md` and M1-only `FINAL_SUBMISSION/Makefile` are populated; `rtl/`, `tb/`, `programs/`, `scripts/` contain placeholder READMEs. |
| **Local Verilog Toolchain** | **NOT installed** | `python` (3.12.4) and `git` (2.49.0) are installed; `iverilog`, `vvp`, `verilator`, `gtkwave`, and `make` are **not installed** on the handover machine. |

---

## 3. Architecture Overview (`ECE447-RISC32`)

### Core ISA Parameters

Defined authoritatively in `M1_Specification_and_Scalar_Baseline/outputs/rtl/ece447_defs.vh`, `M1_Specification_and_Scalar_Baseline/outputs/INTERFACE_CONTRACT.md`, and `M1_Specification_and_Scalar_Baseline/outputs/M1_Design_Specification.md`:

- **Instruction Width:** Fixed 32-bit RISC instructions, word-aligned (`PC` increments by `+4` per instruction, `+8` for dual fetch).
- **Encoding Bitfields:**
  - `opcode` = `[31:26]` (6 bits)
  - `rd` = `[25:22]` (4 bits)
  - `rs1` = `[21:18]` (4 bits)
  - `rs2` = `[17:14]` (4 bits)
  - `funct` = `[13:8]` (6 bits, R-type)
  - `shamt` = `[4:0]` (5 bits, shift-immediate)
  - Immediates: signed `imm14` (`[13:0]` for stores/branches), signed `imm18` (`[17:0]` for I-type/loads), signed `imm22` (`[21:0]` for `JMP`).
- **Register Files:**
  - **Integer Register File (IRF):** 16 × 32-bit (`R0`–`R15`), **`R0` hardwired to `0`**.
  - **Floating-Point Register File (FRF):** 16 × 32-bit (`F0`–`F15`), **`F0` IS writable**.
  - **Unified 5-bit Register ID:** `{is_fp, reg_idx[3:0]}` (`5'd0` = `R0` unused/zero, `5'd1..5'd15` = `R1..R15`, `5'd16..5'd31` = `F0..F15`). Used uniformly by M1 forwarding/hazard units, M2 pair hazard scoreboard, and planned M3 RAT.
- **Floating-Point Arithmetic (`alu_fp.v`):** Simplified IEEE-754 binary32 (`exp = 1..254` normalized, `exp == 0` treated as `+0`, round-toward-zero, overflow saturates to max normal, underflow flushes to `0`). Supports `FADD`, `FSUB`, `FMUL`.
- **Memory Model:** Separate Harvard memories (`imem` / `imem_dual` and `dmem`), `1024 × 32-bit` words each, byte-addressed (`addr[31:2]` word index), out-of-range instruction fetch returns `NOP` (`32'h0000_0000`).
- **Reset & Branch Policy:** Synchronous active-high reset (`rst`). Static **predict-not-taken** branches; taken branches redirect `PC` to `PC + 4 + (sign_ext(imm) << 2)` and flush younger wrong-path instructions.
- **Supported Instructions (29 ops + `LI` pseudo-op):**
  - Control/Misc: `NOP`, `HALT`
  - Integer R-type: `ADD`, `SUB`, `AND`, `OR`, `XOR`, `SLL`, `SRL`, `SRA`, `SLT`, `MUL`
  - Integer Shift-Imm / I-type: `SLLI`, `SRLI`, `SRAI`, `ADDI`, `MULI` (`LI` pseudo-op in assembler)
  - Floating-Point: `FADD`, `FSUB`, `FMUL`
  - Memory: `LW`, `SW`, `FLW`, `FSW`
  - Branches / Jumps: `BEQ`, `BNE`, `BGEZ`, `BLT`, `JMP`

### Architecture Evolution (M1 → M2 → M3)

```text
M1 (VERIFIED on EDA Playground):
  Single-issue 5-stage pipeline (IF -> ID -> EX -> MEM -> WB)
  1x imem | 1x decoder | 1x alu_int | 1x alu_fp | 1x dmem | 2R/1W IRF & FRF
  EX->EX, MEM->EX, WB->ID forwarding | 1-cycle load-use stall | static predict-not-taken

M2 (IMPLEMENTED, STATIC-CHECKED, RTL NOT TESTED):
  2-way dual-issue in-order superscalar (Policy A: in-order comp | Policy B: OoO comp)
  imem_dual (PC, PC+4) | 2-entry IF/ID buffer | 2x decoder (M1) | pair_hazard_and_issue
  2x alu_int (M1, ALU0 handles branches) | alu_fp_pipe (3-cyc wrapper around M1 alu_fp)
  lsu_pipe (2-cyc wrapper + M1 dmem) | 4R/3W regfile_int_dual | 4R/2W regfile_fp_dual
  UNIT_LATENCY_MODE=0 (Int=1, LSU=2, FP=3) | UNIT_LATENCY_MODE=1 (all 1 cyc, Sheet 4 Q1)

M3 (PLANNED, NOT IMPLEMENTED):
  Policy C: OoO issue, OoO completion, in-order commit
  rename_rat (spec/arch RAT + 63-tag free list) | phys_regfile (64x32 + ready bits)
  reservation_station (wakeup/select) | reorder_buffer (in-order commit & rollback)
```

---

## 4. Milestone 1 Detailed Explanation (Frozen Baseline)

M1 lives under `M1_Specification_and_Scalar_Baseline/`. All core RTL, testbench, scripts, and EDA Playground bundles are **FROZEN** — do not edit them without an explicit team decision.

### Pipeline Stages & Control Flow (`scalar_cpu.v`)

1. **IF (Fetch):** Reads `imem` at `pc`, computes `pc + 4`. Halts advancing when stalled by `hazard_unit` or halted.
2. **ID (Decode):** Runs `decoder.v` to generate control signals, unified 5-bit register IDs (`rs1_id`, `rs2_id`, `rd_id`), sign-extended immediates, and shift amounts. Reads `regfile_int.v` and `regfile_fp.v` (with WB-to-ID bypass semantics).
3. **EX (Execute):** Executes integer ops on `alu_int.v`, FP ops on `alu_fp.v`, computes branch condition/target, and selects forwarded operands via `forwarding_unit.v` (**priority: `EX/MEM` > `MEM/WB` > `ID/EX` register value**). Taken branches override `pc` and flush `IF/ID` and `ID/EX` (counted in `stall_branch_flush`).
4. **MEM (Memory):** Drives `dmem.v` (`LW`, `SW`, `FLW`, `FSW`) with store-data forwarding supported for back-to-back dependent stores.
5. **WB (Writeback):** Writes integer results to `regfile_int.v` (ignoring `R0`) and FP results to `regfile_fp.v` (including `F0`).

### Hazard Handling, Forwarding, Branching, and `HALT`

- **Data forwarding (`forwarding_unit.v`):** Resolves `EX→EX`, `MEM→EX`, and `WB→ID` RAW dependencies across both integer and FP register files using unified 5-bit IDs (ignoring `5'd0`).
- **Load-use stall (`hazard_unit.v`):** Inserts a 1-cycle bubble into `ID/EX` and freezes `PC` and `IF/ID` whenever an `LW`/`FLW` in `EX` feeds a dependent consumer in `ID` (counted in `stall_data_hazard`).
- **Branch handling:** Evaluated in EX; static predict-not-taken. Every taken branch increments `stall_branch_flush` by 2 cycles (flushing the 2 younger instructions in IF/ID) and increments `branch_mispredict_count` for conditional branches.
- **`HALT` draining:** Prevents younger instructions from modifying state and waits until in-flight instructions drain before asserting `halted = 1`.
- **Golden ISS (`outputs/scripts/asm_and_sim.py`):** Python assembler + cycle-independent instruction-set simulator providing `golden_expected.json` and `m1_generated_tests.vh` for self-checking comparison.

### M1 Module & File Table (Frozen Files Marked)

All paths below are relative to `M1_Specification_and_Scalar_Baseline/outputs/`.

| File | Purpose | Status | Important notes |
|---|---|---|---|
| `rtl/ece447_defs.vh` | Shared ISA opcodes, functs, ALU/FP/branch encodings, `INSTR_NOP` | **FROZEN** — Verified (EDA Playground) | Reused read-only by M2 (`run_m2.py` / `static_check_m2.py`) |
| `rtl/imem.v` | Single-port 1024×32b instruction memory | **FROZEN** — Verified (EDA Playground) | Replaced by `imem_dual.v` in M2 |
| `rtl/dmem.v` | 1024×32b data memory (sync write, async read) | **FROZEN** — Verified (EDA Playground) | Reused read-only by M2 as `u_dmem` |
| `rtl/regfile_int.v` | 16×32b integer RF (`R0=0`), 2R/1W | **FROZEN** — Verified (EDA Playground) | Replaced by `regfile_int_dual.v` in M2 |
| `rtl/regfile_fp.v` | 16×32b FP RF (`F0` writable), 2R/1W | **FROZEN** — Verified (EDA Playground) | Replaced by `regfile_fp_dual.v` in M2 |
| `rtl/decoder.v` | Combinational `ECE447-RISC32` instruction decoder | **FROZEN** — Verified (EDA Playground) | Reused read-only in M2 (`u_dec0`, `u_dec1`) |
| `rtl/alu_int.v` | Combinational 32-bit integer ALU + `MUL` + shifts + `SLT` | **FROZEN** — Verified (EDA Playground) | Reused read-only in M2 (`u_alu_int0`, `u_alu_int1`) |
| `rtl/alu_fp.v` | Combinational simplified IEEE-754 binary32 FP ALU | **FROZEN** — Verified (EDA Playground) | Reused read-only inside M2 `alu_fp_pipe.v` |
| `rtl/forwarding_unit.v` | Unified 5-bit EX/MEM & MEM/WB forwarding selector | **FROZEN** — Verified (EDA Playground) | Scalar-only; M2 uses scoreboard + RF bypass |
| `rtl/hazard_unit.v` | 1-cycle load-use hazard detector | **FROZEN** — Verified (EDA Playground) | Scalar-only; M2 uses `pair_hazard_and_issue.v` |
| `rtl/scalar_cpu.v` | Top-level M1 5-stage scalar processor | **FROZEN** — Verified (EDA Playground) | Baseline reference for M4 speedup |
| `tb/tb_scalar_cpu.v` | Self-checking M1 testbench | **FROZEN** — Verified (EDA Playground) | Includes `m1_generated_tests.vh`, writes `scalar_m1.vcd` |
| `tb/m1_generated_tests.vh` | Generated 7-test program & expected checks | **FROZEN** — Verified (EDA Playground) | Built by `run_m1.py` from `asm_and_sim.py` |
| `scripts/asm_and_sim.py` | `ECE447-RISC32` assembler + Python golden ISS | **FROZEN** — Verified | Imported read-only by `run_m2.py` and `build_benchmarks.py` |
| `scripts/run_m1.py` | Generates M1 hex/TB/EDA bundles & runs golden ISS | **FROZEN** — Verified | Contains `lambda _m: vh_src` fix for `\n` escaping |
| `scripts/static_check.py` | Pure-Python static lint/port/ASCII checker | **FROZEN** — Verified | Zero-simulator sanity check |
| `simulation/eda_playground_design.v` | Flat single-file M1 design bundle (`42,681` B) | **FROZEN** — Verified (EDA Playground) | Exact file executed on EDA Playground |
| `simulation/eda_playground_testbench.v` | Flat single-file M1 TB bundle (`21,325` B) | **FROZEN** — Verified (EDA Playground) | Exact file executed on EDA Playground |

### M1 Submission Package & SHA-256 Synchronization

The clean submission directory `M1_Specification_and_Scalar_Baseline/M1_SUBMISSION/` contains **45 files** organized into `docs/`, `rtl/`, `tb/`, `programs/`, `scripts/`, and `simulation/`. Key verified artifact hashes (prefix / full size):

| Artifact | Size (B) | SHA-256 (prefix) | Sync Status |
|---|---:|---|---|
| `outputs/M1_Design_Specification.pdf` | 1,490,706 | `CF00E301D6FC786F...` | Synchronized in `outputs/` and `M1_SUBMISSION/docs/` |
| `outputs/simulation/scalar_m1.vcd` | 381,694 | `A81E3582ABBD99F0...` | Synchronized in `outputs/simulation/` and `M1_SUBMISSION/simulation/`; excepted in `.gitignore` |
| `outputs/simulation/m1_eda_playground_sim_results.log` | 4,275 | `13B104BDA997C98B...` | Synchronized; excepted in `.gitignore` |
| `outputs/simulation/eda_playground_design.v` | 42,681 | `BA7FF156A37EB8EE...` | Frozen & archived |
| `outputs/simulation/eda_playground_testbench.v` | 21,325 | `0E4948A2DF3DE7CC...` | Frozen & archived |
| `ECE447_M1_SUBMISSION.zip` | 2,077,187 | `98A5D75DE80BD59D...` | Packaged clean M1 archive |

**M1 Role as M4 Baseline:** All M4 speedup calculations (`Speedup = Cycles_M1 / Cycles_PolicyX`) require M1 scalar cycles. Note that M1 ran `test6_array_add_16` (16 elements) and `test7_bubble_sort_inner` (6 elements), whereas M2–M4 mandatory benchmarks include 64-element array loops and the 8-element Lecture 4 bubble sort. To compute apples-to-apples speedups in M4, run those exact 64-element / Lecture-4 `.hex` programs on the frozen `scalar_cpu.v` as well (via a new M4 testbench wrapper — do NOT edit frozen M1 files).

---

## 5. Milestone 2 Detailed Explanation (Dual-Issue Superscalar)

M2 lives under `M2_Dual_Issue_In_Order_Superscalar/`. It is **implemented and static-checked**, and its 9 tests are verified **only against the Python golden ISS** — **no RTL simulation has been run yet**.

### Block-Level Architecture (`superscalar_cpu_m2.v`)

```text
                +------------------+
   pc, pc+4 --->|   imem_dual.v    |   (1024x32b, 2 combinational read ports)
                +--------+---------+
                         | imem_rdata0, imem_rdata1
                         v
                +------------------+
                | IF/ID Buffer     |   valid0/1, pc0/1, instr0/1
                +----+--------+----+
                     |        |
              +------+        +------+
              v                      v
        +-----------+          +-----------+
        |  u_dec0   |          |  u_dec1   |   (reused M1 decoder.v)
        +-----+-----+          +-----+-----+
              |                      |
              +----------+-----------+
                         v
          +------------------------------+
          |  pair_hazard_and_issue.v     |<--- scoreboard tags:
          |  POLICY=0 (A) | POLICY=1 (B) |     fp_s1, fp_s2, lsu_s1
          |  UNIT_LATENCY_MODE=0 | 1     |
          +--+-------+--------+-------+--+
             |       |        |       |
             v       v        v       v
       +--------+ +--------+ +-----+ +------+
       | u_irf  | | u_frf  | |FPU  | | LSU  |
       | 4R/3W  | | 4R/2W  | |pipe | | pipe |---> u_dmem (M1 dmem.v)
       +---+----+ +---+----+ +--+--+ +--+---+
           |          |         |       |
      +----+----+     |         |       |
      v         v     v         |       |
  +--------+ +--------+         |       |
  |u_alu0  | |u_alu1  |         |       |
  |(M1+BR) | |(M1)    |         |       |
  +---+----+ +---+----+         |       |
      |          |              |       |
      +----------+---WB back----+-------+--> u_irf (we0=ALU0, we1=ALU1, we2=LSU)
                                             u_frf (we0=FPU, we1=LSU)
  ALU0 ex_branch_taken ---> redirects pc & flushes valid0/valid1 (IF/ID)
```

### Detailed Module Breakdown

1. **Fetch Buffer (`superscalar_cpu_m2.v`):** Holds up to two instructions (`valid0, pc0, instr0` and `valid1, pc1, instr1`). Advances every non-halted cycle:
   - `ex_branch_taken`: redirect `pc <= ex_branch_target`, flush both slots (`valid0=0, valid1=0`, `NOP`).
   - `halt_at_slot0`: flush slot 1; assert `halted <= 1'b1` once `!fp_busy && !lsu_busy`.
   - `halt_at_slot1` (when `issue0=1`): shift slot 1 (`HALT`) into slot 0, clear slot 1.
   - `!valid0 && !valid1` or `issue0 && issue1`: refill both slots from `imem_rdata0/1`, `pc <= pc + 8`.
   - `issue0 && !issue1`: shift slot 1 → slot 0, fetch one instruction from `imem_rdata0` into slot 1, `pc <= pc + 4`.
   - Neither issued: hold buffer and `pc` unchanged.
2. **Dual Instruction Memory (`imem_dual.v`):** Combinational dual-read-port wrapper over `mem[0:WORDS-1]`. Out-of-range addresses return `32'h0000_0000` (`NOP`).
3. **Dual Integer Register File (`regfile_int_dual.v`):** 16×32-bit, `R0` hardwired to `0`, 4 async read ports (`raddr0a..raddr1b`), 3 sync write ports with oldest→youngest write priority: `we2` (LSU) < `we0` (ALU0) < `we1` (ALU1). Uses continuous `assign` ternaries for bypass (NOTE: see **critical combinational loop bug** in Section 11).
4. **Dual FP Register File (`regfile_fp_dual.v`):** 16×32-bit, **`F0` IS writable**, 4 async read ports, 2 sync write ports (`we0` = FP pipe, `we1` = LSU). Also uses continuous `assign` bypass (same caveat in `UNIT_LATENCY_MODE=1`).
5. **Pipelined FP ALU (`alu_fp_pipe.v`):** Wraps verified M1 `alu_fp.v`.
   - `UNIT_LATENCY_MODE == 0`: 3-cycle latency (`FP1→FP2→FP3`, initiation interval = 1). Stage 1 registers inputs; `alu_fp` executes combinationally between Stage 1 and Stage 2; Stage 2 registers `fp_res`. Exposes `s1_valid/s1_rd_id`, `s2_valid/s2_rd_id`, and `busy`.
   - `UNIT_LATENCY_MODE != 0`: 1-cycle combinational pass-through (`s1_valid=0, s2_valid=0, busy=in_valid`).
6. **Pipelined LSU (`lsu_pipe.v`):** Connects to external M1 `dmem u_dmem` instantiated inside `superscalar_cpu_m2.v` (preserving testbench path `dut.u_dmem.mem`).
   - `UNIT_LATENCY_MODE == 0`: 2-cycle latency (`LSU1_ADDR → LSU2_MEM`, II = 1). Computes `eff_addr = in_base + in_offset` in stage 1, drives `dmem` in stage 2.
   - `UNIT_LATENCY_MODE != 0`: 1-cycle combinational pass-through.
7. **Issue & Hazard Controller (`pair_hazard_and_issue.v`):** Combinational controller assigning `issue0`, `issue1`, `i0_fu`, `i1_fu` (`0=ALU0`, `1=ALU1`, `2=FPU`, `3=LSU`). Branches are **always routed to `ALU0`** (if `I1` is a branch and `I0` is a non-branch integer op, `I0` is swapped onto `ALU1` and `I1` takes `ALU0`).
8. **Branch Handling & Flushing:** Evaluated combinationally on `ALU0` (`BEQ`, `BNE`, `BGEZ`, `BLT`, `JMP`). Because `i0_branch_barrier = i0_is_branch`, a branch in `I0` prevents `I1` from issuing simultaneously; when taken, it clears both IF/ID buffer slots and redirects `pc`. Older in-flight FPU/LSU operations are never speculative and always finish cleanly.
9. **`HALT` Draining:** `halt_at_slot0` stalls issuance and clears slot 1 while waiting for `fus_idle = !fp_busy && !lsu_busy`; only then is `halted` latched to `1'b1`.
10. **Performance Counters (16 outputs):** `cycle_count`, `instr_committed`, `dual_issue_cycles`, `single_issue_cycles`, `stall_data_hazard`, `stall_structural`, `stall_branch_flush`, `stall_inorder_comp`, `branch_count`, `branch_mispredict_count`, `war_detected_count`, `waw_stall_count`, `alu0_busy_cycles`, `alu1_busy_cycles`, `fpu_busy_cycles`, `lsu_busy_cycles`.
11. **Debug Trace Outputs (14 outputs):** `dbg_issue0`, `dbg_issue1`, `dbg_pc0`, `dbg_pc1`, `dbg_fu0`, `dbg_fu1`, `dbg_fp_wb_valid`, `dbg_fp_wb_pc`, `dbg_lsu_wb_valid`, `dbg_lsu_wb_pc`, `dbg_stall_data`, `dbg_stall_struct`, `dbg_stall_inorder`, `dbg_branch_taken`.

### M2 Complete File Reference Table

Paths relative to `M2_Dual_Issue_In_Order_Superscalar/outputs/`.

| File | Purpose | Key Interfaces / Parameters | Dependencies | Current Status |
|---|---|---|---|---|
| `rtl/imem_dual.v` | Dual-read-port IMEM | `WORDS=1024, INIT_FILE=""`; `addr0/1 -> rdata0/1` | None | `Implemented`, `Static checks passed`, RTL `Not tested` |
| `rtl/regfile_int_dual.v` | 16×32b IRF (`R0=0`), 4R/3W + bypass | `raddr0a..1b -> rdata0a..1b`; `we0/1/2` | None | `Implemented`, `Static checks passed`, **Self-bypass loop risk**, RTL `Not tested` |
| `rtl/regfile_fp_dual.v` | 16×32b FRF (`F0` writable), 4R/2W + bypass | `raddr0a..1b -> rdata0a..1b`; `we0/1` | None | `Implemented`, `Static checks passed`, **Unit-lat loop risk**, RTL `Not tested` |
| `rtl/alu_fp_pipe.v` | 3-cyc / 1-cyc FP ALU pipeline | `UNIT_LATENCY_MODE=0`; `s1/s2_valid`, `out_*`, `busy` | M1 `alu_fp.v` | `Implemented`, `Static checks passed`, RTL `Not tested` |
| `rtl/lsu_pipe.v` | 2-cyc / 1-cyc LSU pipeline | `UNIT_LATENCY_MODE=0`; `dmem_*`, `s1_*`, `out_*`, `busy` | External `dmem.v` | `Implemented`, `Static checks passed`, RTL `Not tested` |
| `rtl/pair_hazard_and_issue.v` | Hazard, resource & Policy A/B controller | `POLICY=0/1, UNIT_LATENCY_MODE=0/1`; `issue0/1`, `i0/1_fu`, flags | M1 `ece447_defs.vh` | `Implemented`, `Static checks passed`, RTL `Not tested` |
| `rtl/superscalar_cpu_m2.v` | Top-level M2 dual-issue CPU | `POLICY, UNIT_LATENCY_MODE, IMEM/DMEM_*`; 16 counters + 14 dbg | M1 `ece447_defs.vh`, `decoder.v`, `alu_int.v`, `dmem.v` + all 6 M2 modules | `Implemented`, `Static checks passed`, **Self-bypass loop risk**, RTL `Not tested` |
| `tb/tb_superscalar_m2.v` | Self-checking TB (`dut_pa`, `dut_pb`, `dut_u`) | Emits `CSV_PA`/`CSV_PB`/`CSV_UNIT`, writes `superscalar_m2.vcd` | `superscalar_cpu_m2.v`, `m2_generated_tests.vh` | `Implemented`, `Static checks passed`, RTL `Not tested` |
| `tb/m2_generated_tests.vh` | Generated 9-test tasks (`99,954` B) | Included by `tb_superscalar_m2.v` | Generated by `run_m2.py` | `Implemented`, `Static checks passed`, **Too large for EDA Playground** |
| `scripts/run_m2.py` | Assembles 9 tests, runs M1 golden ISS, builds TB & bundles | Imports M1 `asm_and_sim.py` read-only | M1 RTL & scripts | `Implemented` (golden ISS executed) |
| `scripts/static_check_m2.py` | Verifies ASCII, quotes, includes, ports across 16 files | Standalone Python checker | M1 + M2 RTL/TB | `Implemented`, **`Static checks passed`** |
| `simulation/eda_playground_m2_design.v` | Flat M2 design bundle (`59,776` B/chars) | Self-contained, no includes | Generated by `run_m2.py` | `Implemented`, `Static checks passed`, RTL `Not tested` |
| `simulation/eda_playground_m2_testbench.v` | Flat M2 TB bundle (**`110,658` B/chars**) | Self-contained, no includes | Generated by `run_m2.py` | `Implemented` — **EXCEEDS 100k EDA Playground limit** |
| `M2_Architecture_and_Interfaces.md` | Pre-RTL M2 design doc | Outdated port names vs actual RTL (see Section 11) | — | `Implemented` (needs sync) |

**How M1 is reused without modifying frozen files:** `superscalar_cpu_m2.v` directly instantiates M1's `decoder` (×2), `alu_int` (×2), and `dmem` (×1), while `alu_fp_pipe.v` instantiates M1's `alu_fp` (×1), and all M2 RTL files include M1's `ece447_defs.vh`. `run_m2.py` concatenates M1 leaf files read-only into `eda_playground_m2_design.v` and imports `asm_and_sim.py` via `sys.path.insert(0, ...)`.

---

## 6. Policy A vs Policy B

Implemented in `M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/pair_hazard_and_issue.v`:

- **Latency Calculation:**
  - `UNIT_LATENCY_MODE = 1`: all operations have latency `1` (`i0_lat = i1_lat = 1`). Used for Sheet 4 Q1 timing comparison.
  - `UNIT_LATENCY_MODE = 0`: `Int = 1`, `LSU = 2`, `FP = 3` cycles. Used for realistic Policy A vs Policy B comparison.
- **Remaining In-Flight Latency (`max_inflight_rem`):**
  - If `fp_s1_valid`: `2` cycles remaining (will finish in 2 cycles).
  - Else if `fp_s2_valid || lsu_s1_valid`: `1` cycle remaining.
  - Else: `0` cycles remaining.

### Policy A (`POLICY = 0`: In-Order Issue, In-Order Completion)

- Adds two strict ordering guards:
  - `i0_inorder_stall = (POLICY == 0) && (i0_lat < max_inflight_rem)`
  - `i1_inorder_stall = (POLICY == 0) && ((i1_lat < max_inflight_rem) || (i1_lat < i0_lat))`
- **Effect:** After a 3-cycle `FADD` issues, any younger 1-cycle integer instruction (`ADD`, `SUB`) or 2-cycle LSU op is **stalled** until the remaining latency of `FADD` drops to ≤ the younger instruction's latency (`stall_inorder_comp` increments).
- Architectural state updates strictly in issue order (and no WAW overwrite can occur because in-flight WAW is also stalled).

### Policy B (`POLICY = 1`: In-Order Issue, Out-of-Order Completion)

- Both `i0_inorder_stall` and `i1_inorder_stall` evaluate to `1'b0`.
- **Effect:** A younger independent 1-cycle integer instruction (`ADD`, `SUB`) issues and **completes and writes back ahead of** an older 3-cycle `FADD` or 2-cycle `LW`/`FLW`.
- **Dependency preservation:** Still stalls on in-flight RAW (`i0_raw_infl`, `i1_raw_infl`) and in-flight WAW (`i0_waw_infl`, `i1_waw_infl`, including `fp_s2_valid`), and still blocks intra-pair RAW/WAW/structural conflicts.
- **Honest limitations vs a modern OoO processor:**
  - Issue is strictly **in-order** (head-of-line stall blocks `I1` and all younger instructions behind `I0`).
  - **No register renaming** (no RAT / physical registers) and **no reorder buffer (ROB)**.
  - Completion writes directly to architectural register files (no separate commit stage; true out-of-order execution with in-order commit arrives in M3 Policy C).
  - Single-issue fallback on structural conflict (`2× FP`, `2× LSU`, `2× branch`), branch in `I0`, or intra-pair RAW/WAW.

---

## 7. Hazard Detection Explanation (`pair_hazard_and_issue.v`)

Every check uses unified 5-bit register IDs `{is_fp, reg[3:0]}` and ignores `5'd0` (`R0`).

| Hazard Type | Exact Logic Signal(s) | Example (`ECE447-RISC32`) | Safe to Dual-Issue? | Hardware Action |
|---|---|---|---|---|
| **Intra-pair RAW** | `pair_raw` (`I0.reg_write && I0.rd != R0 && I1 reads I0.rd`) | `ADDI R1, R0, 5` / `ADDI R2, R1, 3` (`m2_t2`) | **No** | `issue0=1, issue1=0` (serializes; `pc += 4`) |
| **Intra-pair WAR** | `pair_war` (`I1.reg_write && I1.rd != R0 && I0 reads I1.rd`) | `ADD R3, R2, R1` / `ADDI R2, R0, 99` (`m2_t2`) | **Yes** (with caveat: operands read at issue, synchronous WB at posedge) | Counted in `war_detected_count`; **NOT stalled** (flagged for M3 renaming comparison) |
| **Intra-pair WAW** | `pair_waw` (`I0.reg_write && I1.reg_write && I0.rd == I1.rd != R0`) | `ADDI R4, R0, 11` / `ADDI R4, R0, 22` (`m2_t2`) | **No** | `issue0=1, issue1=0`; increments `waw_stall_count` & `stall_data_hazard` |
| **In-flight RAW** | `i0_raw_infl` / `i1_raw_infl` (checks `fp_s1`, `lsu_s1`) | `FADD F3, F0, F1` then `FMUL F5, F3, F2` (`m2_t3`) | **No** (until older reaches completion) | Stalls offending slot (`i0` stalls pair); increments `stall_data_hazard` |
| **In-flight WAW** | `i0_waw_infl` / `i1_waw_infl` (checks `fp_s1`, `fp_s2`, `lsu_s1`) | `FADD F6, F0, F1` (3 cyc) then `FLW F6, 12(R10)` (2 cyc) (`m2_t3`) | **No** | Stalls younger write so slower older op never overwrites newer value; increments `waw_stall_count` |
| **Structural conflict** | `pair_struct` (`2× FP`, `2× LSU`, or `2× branch`) | `LW R5, 8(R10)` / `LW R6, 12(R10)` or `FADD F2` / `FMUL F3` (`m2_t2`) | **No** | `issue0=1, issue1=0`; increments `stall_structural` |
| **Branch barrier** | `i0_branch_barrier` (`i0_branch_type != BR_NONE`) | `BEQ R1, R2, L_EQ` / `HALT` (`m2_t5`) | **No** | `issue0=1, issue1=0` (prevents `I1` issuing before branch resolves) |
| **`HALT` barrier** | `i0_is_halt` / `i1_is_halt` | `ADDI R6, R0, 42` / `HALT` (`m2_t5`) | **No** | `HALT` never issues; drains `fp_busy`/`lsu_busy`, then asserts `halted` |

> **Subtlety on `fp_s2`:** `i0_raw_fp1` checks `fp_s1`, NOT `fp_s2`, because when an FP op is in `fp_s2`, `r2_result` is already registered and intended to bypass from `u_frf` (`we0`). Verify this timing carefully in RTL waveforms once `iverilog` is run.

---

## 8. Complete Source-File Inventory (Relative Paths)

- **Root:** `ECE447_Project_Specification.pdf`, `README.md`, `TEAM_ROSTER.md`, `.gitignore`, plus these 3 handover docs (`PROJECT_HANDOFF.md`, `NEXT_STEPS.md`, `FILE_REFERENCE.md`). *(Note: `GIT_WORKFLOW.md` is currently deleted in working tree.)*
- **`M1_Specification_and_Scalar_Baseline/`:**
  - `M1_FILE_AUDIT.md`, `M1_ORAL_DEFENSE.md`, `README.md`, `ECE447_M1_SUBMISSION.zip`
  - `M1_SUBMISSION/` (45 files: `docs/`, `rtl/`, `tb/`, `programs/`, `scripts/`, `simulation/`, `README.md`)
  - `outputs/`: `INTERFACE_CONTRACT.md`, `M1_Design_Specification.{md,pdf}`, `Target_Architecture.{mmd,png,svg}`, `rtl/` (11 files), `tb/` (2 files), `programs/` (12 files), `scripts/` (5 `.py` + untracked `__pycache__/`), `simulation/` (7 files)
- **`M1_DEVELOPMENT_ARCHIVE/`:** `ARCHIVE_INDEX.md`, `ISA_Specification.md`, `ISA_Specification_TEMPLATE.md`, `README.md`, `Scalar_Baseline_Notes.md`, `Scalar_Baseline_Notes_TEMPLATE.md`, `TEAM_SPLIT.md` (6 superseded files preserved intact)
- **`M2_Dual_Issue_In_Order_Superscalar/`:**
  - `README.md`, `outputs/M2_Architecture_and_Interfaces.md`, `outputs/README.md`
  - `outputs/CYCLE_BY_CYCLE_TABLE_TEMPLATE.csv`, `outputs/Policy_A_B_Comparison_TEMPLATE.md`, `outputs/waveforms/README.md`
  - `outputs/rtl/` (7 `.v`), `outputs/tb/` (2 files), `outputs/programs/` (9 `.hex` + `m2_golden_summary.json`), `outputs/scripts/` (2 `.py`), `outputs/simulation/` (`eda_playground_m2_design.v`, `eda_playground_m2_testbench.v`)
- **`M3_Register_Renaming_and_Out_of_Order/`:** `README.md`, `outputs/README.md`, `outputs/M3_Implementation_Plan.md`, `outputs/RENAMING_EVIDENCE_TEMPLATE.md`, `outputs/golden_model_comparison/README.md`
- **`M4_Evaluation_Demo_and_Report/`:** `README.md`, `outputs/README.md`, `outputs/demo/DEMO_CHECKLIST.md`, `outputs/final_report/REPORT_OUTLINE.md`, `outputs/performance/METRIC_FORMULAS.md`, `outputs/performance/PERFORMANCE_RESULTS_TEMPLATE.csv`
- **`SHARED_Mandatory_Test_Programs/`:**
  - `README.md`, `COURSE_MATERIALS_INVENTORY.md`, `COURSE_LATENCY_ASSUMPTIONS.md`, `SHEET4_DEPENDENCY_TEST.md`, `SHEET4_RENAMING_TEST.md`, `SHEET4_PIPELINE_SCHEDULING.md`, `BUBBLE_SORT_BENCHMARK.md`, `ARRAY_LOOP_BENCHMARK.md`, `VERIFICATION_PLAN.md`
  - `benchmarks/` (9 `.hex` + `benchmarks_golden.json`), `scripts/build_benchmarks.py`
  - `directed_tests/` (10 markdown placeholders `test_01`–`test_10`), `course_sheet_programs/` (20 PDFs + `README.md`)
- **`FINAL_SUBMISSION/`:** `README.md`, `Makefile` (M1 only), `docs/REQUIREMENTS_TRACEABILITY.md`, placeholder READMEs in `docs/`, `programs/`, `rtl/`, `scripts/`, `tb/`.

---

## 9. Verification and Simulation Status

### Local Tool Check

- **Installed:** `python` (`Python 3.12.4`), `git` (`2.49.0`), `gcc`/`g++`, `node`, `winget`
- **NOT installed:** `iverilog`, `vvp`, `verilator`, `gtkwave`, `make`

### M1 Actual RTL Simulation Results (`Verified using EDA Playground`)

Source: `M1_Specification_and_Scalar_Baseline/outputs/simulation/m1_eda_playground_sim_results.log` (`Icarus Verilog 12.0`, `-Wall -g2012`, `0 ps` to `5,316,000 ps`, **7/7 PASSED, 0 FAILED**, `scalar_m1.vcd` verified):

| # | Test | Cycles | Retired | CPI | IPC | Data Stalls | Br Flushes | Struct Stalls | Branches (Mispred) | Result |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| 1 | `test1_alu_basic` | 23 | 18 | 1.278 | 0.783 | 0 | 0 | 0 | 0 (0) | **PASS** |
| 2 | `test2_forwarding_chains` | 14 | 9 | 1.556 | 0.643 | 0 | 0 | 0 | 0 (0) | **PASS** |
| 3 | `test3_load_use_hazard` | 17 | 9 | 1.889 | 0.529 | 3 | 0 | 0 | 0 (0) | **PASS** |
| 4 | `test4_fp_unit` | 19 | 11 | 1.727 | 0.579 | 3 | 0 | 0 | 0 (0) | **PASS** |
| 5 | `test5_branches_and_flush` | 29 | 14 | 2.071 | 0.483 | 0 | 10 | 0 | 7 (4) | **PASS** |
| 6 | `test6_array_add_16` | 134 | 83 | 1.614 | 0.619 | 16 | 30 | 0 | 16 (15) | **PASS** |
| 7 | `test7_bubble_sort_inner` | 282 | 170 | 1.659 | 0.603 | 25 | 82 | 0 | 63 (41) | **PASS** |

Exact observed cycle identity: `Cycles = Retired + 5 + DataStalls + BranchFlushes`.

### M2 Test Programs Status (9 Tests)

**CRITICAL:** **NONE** of the 9 M2 tests have been simulated in Verilog RTL (`iverilog` or EDA Playground). All 9 are **`Verified only using a Python golden ISS`** (`M2_Dual_Issue_In_Order_Superscalar/outputs/programs/m2_golden_summary.json`).

| # | Test Name | Purpose / Behavior Exercised | Golden ISS (`words` / `ret` / `br(taken)`) | Expected RTL Behavior | RTL Simulation Status | Log / VCD Path |
|---:|---|---|---|---|---|---|
| 1 | `m2_t1_dual_int_alu` | Independent integer ALU pairs | 13w / 12 ret / 0 (0) | Exact IRF match; `dual_issue_cycles > 0` | **`Not tested`** | None yet |
| 2 | `m2_t2_pair_hazards` | Intra-pair RAW, WAR, WAW, 2× LSU & 2× FP structural conflicts | 14w / 13 ret / 0 (0) | Exact IRF/FRF; `war > 0`, `waw > 0`, `struct > 0` | **`Not tested`** | None yet |
| 3 | `m2_t3_policy_ab_mixed` | Mixed 3-cyc `FADD` + 1-cyc Int + WAW on `F6` (CSV trace PA & PB) | 16w / 15 ret / 0 (0) | Exact IRF/FRF/DMEM; `PB cycles < PA cycles`, `dual > 0`, `waw > 0` | **`Not tested`** | None yet |
| 4 | `m2_t4_sheet4_q1_dep12` | Official Sheet 4 Q1 12-instr dep test (PA, PB & `UNIT_LATENCY_MODE=1`) | 22w / 21 ret / 0 (0) | Exact IRF/FRF match; CSV trace emitted for `dut_u` | **`Not tested`** | None yet |
| 5 | `m2_t5_branches_and_flush` | `BEQ`/`BNE`/`BGEZ`/`BLT`/`JMP`, shadow-slot poison & `HALT` flush | 22w / 14 ret / 7 (4) | Exact IRF match; no poisoned regs written | **`Not tested`** | None yet |
| 6 | `m2_t6_bubble_sort_lec` | Lecture 4 Slides 20–25 Bubble Sort (8 elems, unrenamed `R3`) | 21w / 524 ret / 121 (81) | Sorted `[1,3,7,12,19,42,55,88]`, `R5=16` | **`Not tested`** | None yet |
| 7 | `m2_t7_array64_plain` | 64-element FP array loop `x[i] = x[i] + 2.5` (plain) | 9w / 323 ret / 64 (63) | Bit-exact 64-element DMEM | **`Not tested`** | None yet |
| 8 | `m2_t8_array64_unroll2` | 64-element FP array loop (unrolled ×2, renamed) | 12w / 259 ret / 32 (31) | Bit-exact 64-element DMEM; `dual > 0` | **`Not tested`** | None yet |
| 9 | `m2_t9_array64_unroll4` | 64-element FP array loop (unrolled ×4, renamed) | 18w / 227 ret / 16 (15) | Bit-exact 64-element DMEM; `dual > 0` | **`Not tested`** | None yet |

**Course-Sheet ISA Compatibility Mappings** (preserving frozen M1 `R0=0` and 16-reg limits — documented in `SHARED_Mandatory_Test_Programs/`):
- **Sheet 4 Q1 (`sheet4_q1_dep12.hex`):** `R0->R5`, `R16->R10`, `R20->R12`; FP ops mapped `R5->F5, R10->F10, R12->F12, R14->F14, R11->F11, R7->F7`; `R13` used as load-base prologue register.
- **Sheet 4 Q2 (`sheet4_q2_rename8_{before,after}.hex`):** Writable course `R0` mapped to `R4`; renamed `R13`/`R14` kept verbatim; `R15` load-base prologue.
- **Sheet 4 Q3:** `Comp` mapped to `ADDI R15,R0,-1; XOR R6,R6,R15`.
- **Bubble Sort:** `move` → `ADDI rd,rs,0`; `ble` → `BLT; BEQ`.
- **Array64 ×4:** `F16` mapped to `F15`.

### EDA Playground 100,000-Character Limit (M2)

- `M2_Dual_Issue_In_Order_Superscalar/outputs/simulation/eda_playground_m2_design.v` = **`59,776` chars** (fits comfortably).
- `M2_Dual_Issue_In_Order_Superscalar/outputs/simulation/eda_playground_m2_testbench.v` = **`110,658` chars** (**EXCEEDS** EDA Playground's 100,000-char testbench limit by **10,658 chars**, mostly due to unrolled 64-element DMEM `check_eq` assertions in `m2_generated_tests.vh`).
- **IMPORTANT FACT:** **No split M2 testbench bundles currently exist in the workspace.** To run on EDA Playground without installing `iverilog`, either:
  1. Refactor the 64-element DMEM checks in `run_m2.py` to use compact Verilog `for` loops (likely shrinks TB well below 50k chars), **OR**
  2. Manually split `m2_generated_tests.vh` into two testbench files: Run 1 (`m2_t1`–`m2_t6`) and Run 2 (`m2_t7`–`m2_t9`), both paired with `eda_playground_m2_design.v` (`Icarus Verilog 12.0`, `-Wall -g2012`).

---

## 10. How to Run the Project

### A. Python Golden ISS, Regenerators & Static Checks (Works Right Now)

```powershell
# M1 static check (does NOT edit frozen files)
python M1_Specification_and_Scalar_Baseline/outputs/scripts/static_check.py

# M2 static check (checks 16 files, 11 modules, 30 port connections, ASCII/quotes)
python M2_Dual_Issue_In_Order_Superscalar/outputs/scripts/static_check_m2.py

# M2 golden ISS regeneration (WARNING: overwrites M2 hex/TB/bundles — inspect first)
python M2_Dual_Issue_In_Order_Superscalar/outputs/scripts/run_m2.py
```

### B. Local Icarus Verilog Commands (After Installing `iverilog` / `vvp`)

*(Example installation on Windows via winget: `winget install --id IcarusVerilog.IcarusVerilog` — verify `iverilog -V` afterwards.)*

**Reproduce M1 (read-only verification):**
```powershell
iverilog -Wall -g2012 -I M1_Specification_and_Scalar_Baseline/outputs/rtl `
  -I M1_Specification_and_Scalar_Baseline/outputs/tb `
  -o m1_sim.vvp `
  M1_Specification_and_Scalar_Baseline/outputs/rtl/imem.v `
  M1_Specification_and_Scalar_Baseline/outputs/rtl/dmem.v `
  M1_Specification_and_Scalar_Baseline/outputs/rtl/regfile_int.v `
  M1_Specification_and_Scalar_Baseline/outputs/rtl/regfile_fp.v `
  M1_Specification_and_Scalar_Baseline/outputs/rtl/decoder.v `
  M1_Specification_and_Scalar_Baseline/outputs/rtl/alu_int.v `
  M1_Specification_and_Scalar_Baseline/outputs/rtl/alu_fp.v `
  M1_Specification_and_Scalar_Baseline/outputs/rtl/forwarding_unit.v `
  M1_Specification_and_Scalar_Baseline/outputs/rtl/hazard_unit.v `
  M1_Specification_and_Scalar_Baseline/outputs/rtl/scalar_cpu.v `
  M1_Specification_and_Scalar_Baseline/outputs/tb/tb_scalar_cpu.v
vvp m1_sim.vvp
```

**Compile & Run M2 (remember to fix the Section 11 self-bypass loop first!):**
```powershell
iverilog -Wall -g2012 -I M1_Specification_and_Scalar_Baseline/outputs/rtl `
  -I M2_Dual_Issue_In_Order_Superscalar/outputs/tb `
  -o m2_sim.vvp `
  M1_Specification_and_Scalar_Baseline/outputs/rtl/decoder.v `
  M1_Specification_and_Scalar_Baseline/outputs/rtl/alu_int.v `
  M1_Specification_and_Scalar_Baseline/outputs/rtl/alu_fp.v `
  M1_Specification_and_Scalar_Baseline/outputs/rtl/dmem.v `
  M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/imem_dual.v `
  M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/regfile_int_dual.v `
  M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/regfile_fp_dual.v `
  M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/alu_fp_pipe.v `
  M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/lsu_pipe.v `
  M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/pair_hazard_and_issue.v `
  M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/superscalar_cpu_m2.v `
  M2_Dual_Issue_In_Order_Superscalar/outputs/tb/tb_superscalar_m2.v
vvp m2_sim.vvp | Tee-Object -FilePath M2_Dual_Issue_In_Order_Superscalar/outputs/simulation/m2_sim_results.log
```

*(Or compile the two flat bundles directly: `iverilog -Wall -g2012 -o m2_sim.vvp M2_Dual_Issue_In_Order_Superscalar/outputs/simulation/eda_playground_m2_design.v M2_Dual_Issue_In_Order_Superscalar/outputs/simulation/eda_playground_m2_testbench.v`.)*

### C. EDA Playground Settings

- **Language:** SystemVerilog/Verilog
- **Simulator:** Icarus Verilog **12.0**
- **Compile Options:** `-Wall -g2012`
- **Waveform:** Check *"Open EPWave after run"* (`scalar_m1.vcd` for M1; `superscalar_m2.vcd` for M2).

---

## 11. Existing Known Issues (Verified in Workspace)

1. **[CRITICAL] M2 Combinational Self-Bypass Loop (`regfile_int_dual.v`, `regfile_fp_dual.v`, `superscalar_cpu_m2.v`):**
   - `regfile_int_dual.v` (lines 42–60) combinationally forwards `we1/wdata1` (`alu1_result`) and `we0/wdata0` (`alu0_result`) onto read ports `rdata0a..rdata1b`. Because `alu0_result`/`alu1_result` are combinationally derived from `rdata0a..rdata1b`, **any instruction where `rd == rs1` or `rd == rs2`** (e.g., `ADD R4, R4, R7` in `m2_t4`, `ADDI R3, R3, 4` in `m2_t6`, `ADDI R1, R1, -4` in `m2_t7..t9`) forms a **zero-delay combinational feedback loop** (`rdata -> alu -> wdata -> rdata`), which can cause infinite delta-cycle hangs or `X` corruption in Icarus Verilog.
   - In `UNIT_LATENCY_MODE == 1`, `alu_fp_pipe.v` and `lsu_pipe.v` become combinational pass-throughs, exposing the same loop via `regfile_fp_dual.v` (`we0`) and `regfile_int_dual.v` (`we2`).
   - **Recommended fix (not applied in this handover):** Remove same-cycle combinational bypass of `ALU0`/`ALU1` (`we0`/`we1`) in `regfile_int_dual.v` (no same-cycle instruction can legally read another same-cycle instruction's result because `pair_raw` blocks it, and single-cycle ops commit at `posedge clk` before the next cycle reads!). Bypass *only registered* completing multi-cycle writebacks (`we2` from `lsu_pipe` and `we0` from `alu_fp_pipe` when `UNIT_LATENCY_MODE == 0`), and gate bypass off when `UNIT_LATENCY_MODE == 1`.
2. **[HIGH] `eda_playground_m2_testbench.v` Exceeds 100,000-Char Limit:** `110,658` chars; no split bundles exist yet. Must either compact `check_eq` loops or split into 2 files (or simulate locally with `iverilog`).
3. **[HIGH] `GIT_WORKFLOW.md` Deleted in Working Tree:** `git status` reports `D GIT_WORKFLOW.md`, leaving a broken link in root `README.md`.
4. **[HIGH] Placeholder Git Identity & Uncommitted Work:** All work since initial commit `29f8658` is uncommitted; `user.name = ECE447 Project Setup` and `user.email = ece447-setup@example.invalid`; no remote configured.
5. **[MEDIUM] `M2_Architecture_and_Interfaces.md` Out of Sync with M2 RTL:** Still states *"Awaiting approval before writing M2 RTL"* and lists old port names (`in_seq`, `flush`, `busy_vec`, `pc_step`, `stall_raw`, `stall_war`, `stall_waw`, `dbg_issue0_pc`, `eda_playground_m2_a_*.v`, and `dmem.v` inside `lsu_pipe.v`) that do not match the actual RTL.
6. **[MEDIUM] Sheet 4 Q1 Width Difference (7 vs 8 cycles):** `Sheet 4 Notes.pdf` p. 2 issues `I4, I6, I5` simultaneously in Cycle 3 (a **3-wide** issue of 2 Int + 1 FP), achieving 7 cycles. A strict **2-way** superscalar (`M2`) takes **8 cycles** on Q1 in-order even with `UNIT_LATENCY_MODE=1`. Document this clearly when comparing against the course sheet!
7. **[LOW] Untracked `__pycache__/` & Minor Doc Inconsistencies:**
   - `M1_Specification_and_Scalar_Baseline/outputs/scripts/__pycache__/asm_and_sim.cpython-312.pyc` is untracked and not covered by `.gitignore`.
   - `M4_Evaluation_Demo_and_Report/outputs/demo/DEMO_CHECKLIST.md` still says *"both team members"* instead of the 6-student roster.
   - `m1_eda_playground_sim_results.log` retains its historical pre-upload note (*"awaiting Superscalar & VLIW course sheet"*).
   - Source-PDF quirks logged in `SHARED_Mandatory_Test_Programs/COURSE_MATERIALS_INVENTORY.md`: `3-SuperScalar` (30 slides) is a subset of `4-SuperScalar` (58 slides); `sheet1.pdf` has `ECE 477` typo and duplicates `sheet2.pdf`; `sheet2.pdf` duplicates Problem 1 as Problem 6; `4-SuperScalar` Slide 42 title typo; `5_6-VLIW` Slide 21 heading typo (`8` vs `6`).

---

## 12. Unfinished Work

- Fixing the M2 combinational self-bypass loop and running actual RTL simulation on all 9 M2 tests.
- Generating M2 simulation logs, VCD waveforms, EPWave screenshots, filled `CYCLE_BY_CYCLE_TABLE`, and `Policy_A_B_Comparison.md`.
- Syncing `M2_Architecture_and_Interfaces.md` to actual RTL ports.
- Implementing the entire **M3** Policy C processor (`rename_rat.v`, `phys_regfile.v`, `reservation_station.v`, `reorder_buffer.v`, `superscalar_cpu_m3.v`) and its testbenches (including Q2 4-ALU renaming test & random instruction test).
- Running M1 scalar baseline on the 64-element array and Lecture-4 bubble-sort benchmarks for apples-to-apples M4 speedup tables.
- Implementing **M4** evaluation scripts, charts, parameter sweeps, final PDF report, PPTX deck, and `FINAL_SUBMISSION/` assembly.
- Writing executable directed tests `test_01`–`test_10` (currently markdown placeholders under `SHARED_Mandatory_Test_Programs/directed_tests/`).

---

## 13. M3 and M4 Requirements (From Official Course Materials)

### Milestone 3 — Register Renaming & Out-of-Order Execution (20 pts)

Authoritative sources: `ECE447_Project_Specification.pdf`, `Sheet4.pdf` Q1/Q2, `Sheet 4 Notes.pdf`, `4-SuperScalar Processors.pdf` (Slides 18–25, 40–44, 57–58). Detailed plan: `M3_Register_Renaming_and_Out_of_Order/outputs/M3_Implementation_Plan.md`.

- **Required Features:** RAT (speculative + architectural), 64×32b physical register file with ready bits (`P0` hardwired `0`), reservation stations / instruction window with wakeup & oldest-ready-first select, Reorder Buffer (ROB) with strict in-order commit (up to 2/cycle) and precise branch-misprediction rollback (`spec_rat <= arch_rat`).
- **Required Parameterization:** `NUM_INT_ALUS` (`1, 2, 4`), `WINDOW_SIZE` (`4, 8, 16`), `ROB_SIZE` (`8, 16, 32`), `UNIT_LATENCY_MODE` (`0, 1`).
- **Reusable Modules (unchanged):** `ece447_defs.vh`, `imem_dual.v`, `decoder.v` (×2), `alu_int.v` (`NUM_INT_ALUS`×), `alu_fp_pipe.v`, `lsu_pipe.v`, `dmem.v`.
- **Verification Evidence Required:**
  - `sheet4_q1_dep12.hex` (`NUM_INT_ALUS=2, UNIT_LATENCY_MODE=1`) → **5-cycle** core ALU schedule.
  - `sheet4_q2_rename8_before.hex` (`NUM_INT_ALUS=4, UNIT_LATENCY_MODE=1`) → **3-cycle** core ALU schedule after hardware renaming (eliminating `R7` WAW/WAR & `R4`[course `R0`] WAR).
  - `bubble_sort_lec_unrenamed.hex`, `array64_{plain,unroll2,unroll4}.hex`, `policy_b_mixed_latency.hex` (proving OoO completion + in-order commit).
  - Randomized instruction test compared against `asm_and_sim.py`.
- **Recommended Order:** `phys_regfile.v` → `rename_rat.v` → `reorder_buffer.v` → `reservation_station.v` → `superscalar_cpu_m3.v` → `tb_superscalar_m3.v`.

### Milestone 4 — Evaluation, Demo & Final Report

Authoritative sources: `ECE447_Project_Specification.pdf` Section 6, `2-Computer Performance.pdf` (Slides 1–12), `sheet1.pdf`, `sheet2.pdf`. Formulas: `M4_Evaluation_Demo_and_Report/outputs/performance/METRIC_FORMULAS.md`.

- **Required Metrics (ONLY real RTL simulation counts):** Total cycles, committed instructions, CPI, IPC, speedup vs M1 scalar baseline, stall breakdown (`data`, `structural`, `branch_flush`, `inorder_comp`, `rob_full`, `rs_full`), per-FU utilization (`ALU0`, `ALU1`, `FP_ALU`, `LSU`), Amdahl's Law interpretation, and design-parameter sweeps (`WINDOW_SIZE`, `ROB_SIZE`, `NUM_INT_ALUS`).
- **Required Deliverables:** Populated `PERFORMANCE_RESULTS.csv`, tables/charts, final PDF report (matching `REPORT_OUTLINE.md`), PPTX presentation, 15-minute live demo (`DEMO_CHECKLIST.md`), and consolidated `FINAL_SUBMISSION/`.

---

## 14. Final Submission Requirements & Grading Rubric

From `ECE447_Project_Specification.pdf` (100 points total):

| Category | Points | Required Evidence |
|---|---:|---|
| M1: Spec & Scalar Baseline | 10 | **Complete** (`M1_SUBMISSION/` + `ECE447_M1_SUBMISSION.zip`) |
| M2: Dual-Issue In-Order (Policies A & B) | 20 | Working RTL, simulation logs, waveforms, cycle-by-cycle tables |
| M3: Renaming & OoO (Policy C) | 20 | RAT/ROB/RS RTL, WAR/WAW elimination proof, golden-ISS parity |
| Verification & Mandatory Programs | 15 | All course-sheet & array/sort/directed tests verified |
| Performance Evaluation | 10 | Real CPI/IPC/speedup/stalls/FU utilization & parameter study |
| Final Technical Report (PDF) | 10 | Cover page with **exact names & NU IDs**, all sections + AI disclosure |
| Live Demo & Oral Defense | 10 | 15-min presentation/demo; all members able to defend code |
| Code Quality & Git History | 5 | Clean modular RTL, meaningful commits, genuine member authorship |

**LMS Submission Files (Team Leader only, by Tue 29 Dec 2026 11:59 PM):**
1. Final Report PDF (exact member names & NU IDs on cover page + AI/tool declaration + contribution statement)
2. Project Codes (`FINAL_SUBMISSION/` ZIP verified by SHA-256)
3. PowerPoint Presentation (PPTX)

---

## 15. Git & Collaboration Instructions

### Actual Current Git State (Verified Read-Only)

- **Branch:** single branch `main` (prior `person1/*` and `person2/*` branches no longer exist).
- **Last commit:** `29f8658 chore: initialize milestone-based ECE447 workspace` (**ZERO work since init is committed**).
- **Configured identity:** `user.name = ECE447 Project Setup`, `user.email = ece447-setup@example.invalid` (**placeholder!**).
- **Remotes:** `<none>` configured.
- **Working tree:** many modified (`M`), deleted (`D`: `GIT_WORKFLOW.md`, `TEAM_SPLIT.md`, two M1 templates, `outputs/README.md`), and untracked (`??`) directories/files including `M1_Specification_and_Scalar_Baseline/outputs/scripts/__pycache__/`.
- **`.gitignore`:** Ignores `build/`, `*.vvp`, `*.out`, `*.o`, `*.log`, `*.vcd`, `*.fst`, `*.lxt`, `*.lxt2`, editor/OS artifacts, with `!` exceptions ONLY for M1's `scalar_m1.vcd` and `m1_eda_playground_sim_results.log` (both `outputs/` and `M1_SUBMISSION/`).

### Recommended Safe Multi-Student Collaboration Workflow

Because 6 students are continuing together:
1. Each student sets their **real Git identity**: `git config user.name "<Full Name>"` and `git config user.email "<nu-email>"`.
2. Add `__pycache__/` and `*.pyc` to `.gitignore` before committing.
3. Make a clean checkpoint commit on `main` preserving verified M1 (`tag: m1-verified`). Never rewrite history or edit files under `M1_Specification_and_Scalar_Baseline/`.
4. Use short-lived feature branches per task: e.g., `m2/fix-bypass-and-sim`, `m2/docs-and-tables`, `m3/rat-phys-rf`, `m3/rs-rob`, `m4/benchmarks-and-report`.
5. Require passing `iverilog` + `vvp` simulation logs before merging any RTL branch into `main` via PR/review.
6. Keep M1 frozen — any benchmark wrapper running M1 uses a separate top-level TB in `M2_`/`M4_`/`FINAL_SUBMISSION/`.

---

## 16. Recommended Continuation Roadmap

1. **Secure repo & tooling:** Fix Git identity, restore/replace `GIT_WORKFLOW.md`, commit baseline checkpoint (`m1-verified`), install local `iverilog`/`vvp` (or compact M2 TB).
2. **Unblock & verify M2:** Fix combinational self-bypass loop in `regfile_int_dual.v` / `regfile_fp_dual.v` (and `UNIT_LATENCY_MODE=1` pass-throughs), simulate all 9 tests, debug any timing/WAW/branch issues, archive real logs + VCDs + EPWave screenshots, produce cycle-by-cycle tables & `Policy_A_B_Comparison.md`, sync `M2_Architecture_and_Interfaces.md`.
3. **Implement & verify M3:** Build `phys_regfile`, `rename_rat`, `reorder_buffer`, `reservation_station`, `superscalar_cpu_m3`, and self-checking TB covering Q1 (5 cyc), Q2 (3 cyc w/ 4 ALUs), bubble sort, array64 ×3, mixed latency, and random tests.
4. **Run M4 evaluation:** Run identical benchmark suite across M1 scalar, M2 Policy A, M2 Policy B, and M3 Policy C; generate tables, charts, Amdahl analysis, and parameter sweeps.
5. **Finalize submission:** Populate `FINAL_SUBMISSION/`, write final PDF report (exact names & NU IDs on cover page!), build PPTX, rehearse 15-min demo, zip & SHA-256 verify.

---

## 17. Important Warnings & Frozen Files

**DO NOT MODIFY** these 18 frozen M1 files (verified SHA-256 baseline — all 0 mismatches at handover):

| File (under `M1_Specification_and_Scalar_Baseline/outputs/`) | Size (B) | SHA-256 (first 16 hex) |
|---|---:|---|
| `rtl/alu_fp.v` | 5,645 | `992BE982D545AEDC` |
| `rtl/alu_int.v` | 1,066 | `46981D6C81712472` |
| `rtl/decoder.v` | 7,235 | `1CCAC2BEC8CF3B80` |
| `rtl/dmem.v` | 971 | `9B56255949C3688E` |
| `rtl/ece447_defs.vh` | 2,112 | `5BEFB7061F7285A0` |
| `rtl/forwarding_unit.v` | 1,775 | `A1B0FFCC4BE5AECC` |
| `rtl/hazard_unit.v` | 1,364 | `B9F00908C27DDFFF` |
| `rtl/imem.v` | 764 | `1CC544D1500AF829` |
| `rtl/regfile_fp.v` | 1,031 | `1827EDFBEEAD8A1C` |
| `rtl/regfile_int.v` | 1,199 | `7FC4816D03984F0B` |
| `rtl/scalar_cpu.v` | 19,080 | `AC41A6E1678589F6` |
| `scripts/asm_and_sim.py` | 27,491 | `11940F85D7BA2F4E` |
| `scripts/run_m1.py` | 6,339 | `3B47666262E2D2FC` |
| `scripts/static_check.py` | 7,283 | `39236D5EB11319D8` |
| `simulation/eda_playground_design.v` | 42,681 | `BA7FF156A37EB8EE` |
| `simulation/eda_playground_testbench.v` | 21,325 | `0E4948A2DF3DE7CC` |
| `tb/m1_generated_tests.vh` | 14,926 | `8B3C313DC9667BA8` |
| `tb/tb_scalar_cpu.v` | 6,064 | `C27F0F18B47754FA` |

**Other critical warnings:**
- Never alter `M1_Specification_and_Scalar_Baseline/M1_SUBMISSION/` or `ECE447_M1_SUBMISSION.zip`.
- Never fabricate simulation logs, VCDs, screenshots, or performance metrics.
- Never claim `static_check_m2.py` or `asm_and_sim.py` golden-ISS output proves RTL simulation passed.
- Never forget to declare AI/tool assistance in the final report per academic integrity rules.
- Never omit or misspell any student's name or NU ID on the final report PDF cover page.
