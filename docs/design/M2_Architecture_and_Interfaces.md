# Milestone 2 — Dual-Issue In-Order Superscalar Architecture & Interfaces

**Course weighting:** 20 points  
**Status:** `IMPLEMENTED AND VERIFIED IN RTL SIMULATION` (Icarus Verilog 12.0) — `tb_superscalar_m2.v` 9/9 PASS; shared regression (benchmarks, 14 directed, 100 random) PASS on Policies A and B in both latency modes. Sections 2–4 below are the original pre-RTL plan; **section 2b lists the actual interfaces and 2c the bugs fixed during simulation.**  
**Prerequisite:** Milestone 1 scalar baseline **VERIFIED** (`7/7 PASSED`, EDA Playground / Icarus Verilog 12.0).

---

## 1. Architectural Overview

Milestone 2 extends the verified `ECE447-RISC32` scalar core into a **2-way dual-issue in-order superscalar processor** with selectable execution policy:
- **`POLICY = 0` (Policy A):** In-order issue, **in-order completion**.
- **`POLICY = 1` (Policy B):** In-order issue, **out-of-order completion**.

```mermaid
flowchart TB
    PC["PC (advances +0 / +4 / +8)"] --> IMEM["imem_dual (PC, PC+4)"]
    IMEM --> IFQ["IF/ID 2-Entry Fetch Buffer (I0, I1)"]
    IFQ --> DEC0["decoder u_dec0 (reused M1)"]
    IFQ --> DEC1["decoder u_dec1 (reused M1)"]
    DEC0 --> ISS["pair_hazard_and_issue (POLICY=0/1)"]
    DEC1 --> ISS
    SB["Pending Write / Rem-Latency Scoreboard"] --> ISS
    ISS --> ALU0["alu_int u_alu0 (1-cyc, reused M1 + Branch)"]
    ISS --> ALU1["alu_int u_alu1 (1-cyc, reused M1)"]
    ISS --> FPP["alu_fp_pipe (3-cyc pipe wrapping alu_fp)"]
    ISS --> LSUP["lsu_pipe (2-cyc pipe wrapping dmem)"]
    ALU0 --> IRF["regfile_int_dual (4R/3W)"]
    ALU1 --> IRF
    LSUP --> IRF
    FPP --> FRF["regfile_fp_dual (4R/2W)"]
    LSUP --> FRF
    ALU0 -. "Branch Taken Flush" .-> PC
    ALU0 -. "Flush Buffer" .-> IFQ
```

### Functional Unit Latencies & Course-Sheet Mode (`UNIT_LATENCY_MODE`)

> **Important Distinction (per `COURSE_LATENCY_ASSUMPTIONS.md`):** Multi-cycle latencies (`Int=1, LSU=2, FP=3`) are **project architectural implementation decisions** chosen to expose real Policy A vs Policy B completion differences — they are **not** mandated by Sheet 4 Q1.

| Functional Unit | Count | `UNIT_LATENCY_MODE=0` (Default) | `UNIT_LATENCY_MODE=1` (Sheet 4 Q1) | Initiation Interval | Handled Instructions |
|---|---:|---:|---:|---:|---|
| Integer ALU (`ALU0`, `ALU1`) | 2 | **1 cycle** | **1 cycle** | 1 cycle | Int ALU, shifts, `SLT`, `MUL`, `ADDI`, `MULI`; `ALU0` handles branches/jumps |
| Floating-Point ALU (`alu_fp_pipe`) | 1 | **3 cycles** (`FP1→FP2→FP3`) | **1 cycle** | 1 cycle (pipelined) | `FADD`, `FSUB`, `FMUL` |
| Load/Store Unit (`lsu_pipe`) | 1 | **2 cycles** (`LSU1→LSU2`) | **1 cycle** | 1 cycle (pipelined) | `LW`, `SW`, `FLW`, `FSW` |

**Issue vs Completion vs Commit (per `Sheet 4 Notes.pdf` p. 1 & `4-SuperScalar` Slide 29):**
- **Issue:** instruction enters a functional unit and starts executing.
- **Completion:** functional unit finishes computing the result.
- **Commit:** result becomes architecturally visible in the register file/memory (in M2 Policy B, completion writes directly only when WAW/WAR-safe; full **in-order commit via ROB** is implemented in M3 Policy C!).

---

## 2. Reused M1 Modules vs New M2 Modules

### Reused Verified M1 Modules (Read-Only Reuse — Zero Edits to M1!)
| Module | Instance(s) in M2 | Notes |
|---|---|---|
| `ece447_defs.vh` | Shared header | Same opcodes, functs, ALU/FP/branch encodings, 5-bit reg IDs |
| `decoder.v` | `u_dec0`, `u_dec1` | 2 parallel combinational decoders |
| `alu_int.v` | `u_alu_int0`, `u_alu_int1` | 2 parallel 1-cycle integer ALUs |
| `alu_fp.v` | Inside `alu_fp_pipe.v` | Verified binary32 combinational core |
| `dmem.v` | `u_dmem` in `superscalar_cpu_m2.v` (driven by `lsu_pipe`) | Verified separate data memory |

### New M2 Verilog-2001 Modules (`M2_Dual_Issue_In_Order_Superscalar/outputs/rtl/`)

#### 1. `imem_dual.v` — Dual-Read-Port Instruction Memory
- Parameters: `WORDS = 1024`, `INIT_FILE = ""`
- Ports:
  - `input  [31:0] addr0`, `addr1` (`PC`, `PC + 4`)
  - `output [31:0] rdata0`, `rdata1` (out-of-range returns `INSTR_NOP`)

#### 2. `regfile_int_dual.v` — 16×32-bit Integer RF (`R0 = 0`, 4R / 3W)
- Read ports (async with internal WB-to-ID bypass):
  - `raddr0a[3:0] -> rdata0a[31:0]` (`I0.rs1`)
  - `raddr0b[3:0] -> rdata0b[31:0]` (`I0.rs2`)
  - `raddr1a[3:0] -> rdata1a[31:0]` (`I1.rs1`)
  - `raddr1b[3:0] -> rdata1b[31:0]` (`I1.rs2`)
- Write ports (sync `posedge clk`):
  - Port 0 (`ALU0`): `we0, waddr0[3:0], wdata0[31:0]`
  - Port 1 (`ALU1`): `we1, waddr1[3:0], wdata1[31:0]`
  - Port 2 (`LSU`):  `we2, waddr2[3:0], wdata2[31:0]`
- Scoreboard WAW checking guarantees no two simultaneously completing write ports target the same non-zero register.

#### 3. `regfile_fp_dual.v` — 16×32-bit FP RF (`F0` writable, 4R / 2W)
- 4 async read ports (with internal WB-to-ID bypass)
- 2 sync write ports: Port 0 (`FP_PIPE`), Port 1 (`LSU`)

#### 4. `alu_fp_pipe.v` — 3-Stage Pipelined FP ALU (`FP1 -> FP2 -> FP3`)
- Inputs: `clk, rst, flush, in_valid, in_a[31:0], in_b[31:0], in_fp_op[1:0], in_rd[3:0], in_rd_id[4:0], in_seq[7:0]`
- Outputs:
  - Writeback: `out_valid, out_result[31:0], out_rd[3:0], out_rd_id[4:0], out_seq[7:0]`
  - Scoreboard/Policy metadata: `s1_valid, s1_rd_id[4:0], s2_valid, s2_rd_id[4:0], busy_vec[2:0]` (`s1` rem_lat=2, `s2` rem_lat=1)

#### 5. `lsu_pipe.v` — 2-Stage Pipelined Load/Store Unit (`LSU1_ADDR -> LSU2_MEM`)
- Inputs: `clk, rst, flush, in_valid, in_mem_read, in_mem_write, in_reg_write, in_dst_is_fp, in_base[31:0], in_offset[31:0], in_store_data[31:0], in_rd[3:0], in_rd_id[4:0], in_seq[7:0]`
- Outputs:
  - Writeback: `out_valid, out_reg_write, out_dst_is_fp, out_rdata[31:0], out_rd[3:0], out_rd_id[4:0], out_seq[7:0]`
  - Scoreboard/Policy metadata: `s1_valid, s1_reg_write, s1_rd_id[4:0], busy_vec[1:0]` (`s1` rem_lat=1)
- In-order issue preserves strict program-order memory accesses.

#### 6. `pair_hazard_and_issue.v` — Combinational Issue, Hazard & Policy Controller (`parameter POLICY = 0`)
- Inputs:
  - Slot validity (`valid0`, `valid1`) & decoded fields for `I0` and `I1` (`rs1_id`, `rs2_id`, `rd_id`, `use_rs1`, `use_rs2`, `reg_write`, `is_fp_op`, `mem_read`, `mem_write`, `branch_type`, `is_halt`, `is_nop`)
  - Active in-flight scoreboard tags from `alu_fp_pipe` (`s1`, `s2`) and `lsu_pipe` (`s1`) + `max_inflight_rem_lat[2:0]`
  - `halt_in_flight`
- Outputs:
  - `issue0`, `issue1`, `pc_step[3:0]` (`4'd0`, `4'd4`, `4'd8`)
  - FU selects: `i0_fu[1:0]`, `i1_fu[1:0]` (`2'd0=ALU0`, `2'd1=ALU1`, `2'd2=FPU`, `2'd3=LSU`)
  - Diagnostic stall flags: `stall_raw`, `stall_war`, `stall_waw`, `stall_struct`, `stall_branch_barrier`, `stall_inorder_comp`

#### 7. `superscalar_cpu_m2.v` — Top-Level Dual-Issue Processor (`parameter POLICY = 0`)
- Same reset/clock/self-checking conventions as `scalar_cpu.v`:
  - Testbench hierarchy: `u_imem.mem`, `u_dmem.mem`, `u_irf.regs`, `u_frf.regs`
- Performance counters:
  - `cycle_count`, `instr_committed`, `dual_issue_cycles`, `single_issue_cycles`
  - `stall_data_hazard`, `stall_structural`, `stall_branch_flush`, `stall_inorder_comp`
  - `branch_count`, `branch_mispredict_count`
  - `alu0_busy_cycles`, `alu1_busy_cycles`, `fpu_busy_cycles`, `lsu_busy_cycles`
- Cycle-by-cycle trace outputs (`dbg_issue0_pc`, `dbg_issue1_pc`, `dbg_issue0_valid`, `dbg_issue1_valid`, `dbg_stall_flags`, `dbg_wb_events`) to emit CSV tables directly from simulation.

## 2b. Actual RTL interfaces (extracted from the Verilog)

Generated from the module headers in `rtl/`, so names match the code exactly. Where section 2 above (the pre-RTL plan) differs, this section is correct.

**`imem_dual.v`** — parameters: `WORDS = 1024`, `INIT_FILE = ""`
- inputs: `addr0[31:0]`, `addr1[31:0]`
- outputs: `rdata0[31:0]`, `rdata1[31:0]`

**`regfile_int_dual.v`** — parameters: `UNIT_LATENCY_MODE = 0`
- inputs: `clk`, `rst`, `raddr0a[3:0]`, `raddr0b[3:0]`, `raddr1a[3:0]`, `raddr1b[3:0]`, `we0`, `waddr0[3:0]`, `wdata0[31:0]`, `we1`, `waddr1[3:0]`, `wdata1[31:0]`, `we2`, `waddr2[3:0]`, `wdata2[31:0]`
- outputs: `rdata0a[31:0]`, `rdata0b[31:0]`, `rdata1a[31:0]`, `rdata1b[31:0]`

**`regfile_fp_dual.v`** — parameters: `UNIT_LATENCY_MODE = 0`
- inputs: `clk`, `rst`, `raddr0a[3:0]`, `raddr0b[3:0]`, `raddr1a[3:0]`, `raddr1b[3:0]`, `we0`, `waddr0[3:0]`, `wdata0[31:0]`, `we1`, `waddr1[3:0]`, `wdata1[31:0]`
- outputs: `rdata0a[31:0]`, `rdata0b[31:0]`, `rdata1a[31:0]`, `rdata1b[31:0]`

**`alu_fp_pipe.v`** — parameters: `UNIT_LATENCY_MODE = 0`
- inputs: `clk`, `rst`, `in_valid`, `in_a[31:0]`, `in_b[31:0]`, `in_fp_op[1:0]`, `in_rd[3:0]`, `in_rd_id[4:0]`, `in_pc[31:0]`
- outputs: `out_valid`, `out_result[31:0]`, `out_rd[3:0]`, `out_rd_id[4:0]`, `out_pc[31:0]`, `s1_valid`, `s1_rd_id[4:0]`, `s2_valid`, `s2_rd_id[4:0]`, `busy`

**`lsu_pipe.v`** — parameters: `UNIT_LATENCY_MODE = 0`
- inputs: `clk`, `rst`, `in_valid`, `in_mem_read`, `in_mem_write`, `in_reg_write`, `in_dst_is_fp`, `in_base[31:0]`, `in_offset[31:0]`, `in_store_data[31:0]`, `in_rd[3:0]`, `in_rd_id[4:0]`, `in_pc[31:0]`, `dmem_rdata[31:0]`
- outputs: `dmem_we`, `dmem_addr[31:0]`, `dmem_wdata[31:0]`, `out_valid`, `out_reg_write`, `out_dst_is_fp`, `out_rdata[31:0]`, `out_rd[3:0]`, `out_rd_id[4:0]`, `out_pc[31:0]`, `s1_valid`, `s1_reg_write`, `s1_rd_id[4:0]`, `busy`

**`pair_hazard_and_issue.v`** — parameters: `POLICY = 0`, `UNIT_LATENCY_MODE = 0`
- inputs: `valid0`, `valid1`, `i0_rs1_id[4:0]`, `i0_rs2_id[4:0]`, `i0_rd_id[4:0]`, `i0_use_rs1`, `i0_use_rs2`, `i0_reg_write`, `i0_is_fp_op`, `i0_mem_read`, `i0_mem_write`, `i0_branch_type[2:0]`, `i0_is_halt`, `i1_rs1_id[4:0]`, `i1_rs2_id[4:0]`, `i1_rd_id[4:0]`, `i1_use_rs1`, `i1_use_rs2`, `i1_reg_write`, `i1_is_fp_op`, `i1_mem_read`, `i1_mem_write`, `i1_branch_type[2:0]`, `i1_is_halt`, `fp_s1_valid`, `fp_s1_rd_id[4:0]`, `fp_s2_valid`, `fp_s2_rd_id[4:0]`, `lsu_s1_valid`, `lsu_s1_reg_write`, `lsu_s1_rd_id[4:0]`
- outputs: `issue0`, `issue1`, `i0_fu[1:0]`, `i1_fu[1:0]`, `stall_data`, `stall_struct`, `stall_inorder_comp`, `flag_pair_raw`, `flag_pair_war`, `flag_pair_waw`, `flag_waw_stall`

**`superscalar_cpu_m2.v`** — parameters: `POLICY = 0`, `UNIT_LATENCY_MODE = 0`, `IMEM_WORDS = 1024`, `DMEM_WORDS = 1024`, `IMEM_FILE = ""`, `DMEM_FILE = ""`
- inputs: `clk`, `rst`
- outputs: `halted`, `pc_out[31:0]`, `cycle_count[31:0]`, `instr_committed[31:0]`, `dual_issue_cycles[31:0]`, `single_issue_cycles[31:0]`, `stall_data_hazard[31:0]`, `stall_structural[31:0]`, `stall_branch_flush[31:0]`, `stall_inorder_comp[31:0]`, `branch_count[31:0]`, `branch_mispredict_count[31:0]`, `war_detected_count[31:0]`, `waw_stall_count[31:0]`, `alu0_busy_cycles[31:0]`, `alu1_busy_cycles[31:0]`, `fpu_busy_cycles[31:0]`, `lsu_busy_cycles[31:0]`, `dbg_issue0`, `dbg_issue1`, `dbg_pc0[31:0]`, `dbg_pc1[31:0]`, `dbg_fu0[1:0]`, `dbg_fu1[1:0]`, `dbg_fp_wb_valid`, `dbg_fp_wb_pc[31:0]`, `dbg_lsu_wb_valid`, `dbg_lsu_wb_pc[31:0]`, `dbg_stall_data`, `dbg_stall_struct`, `dbg_stall_inorder`, `dbg_branch_taken`

Differences from the plan in section 2: there is no `flush`, `in_seq`/`out_seq`,
`busy_vec` or `pc_step` port. The units expose `in_pc`/`out_pc` and a single `busy` flag.
`pair_hazard_and_issue` reports `stall_data`, `stall_struct`, `stall_inorder_comp` and
`flag_pair_raw` / `flag_pair_war` / `flag_pair_waw` / `flag_waw_stall` instead of
`stall_raw` / `stall_war` / `stall_waw`. The data memory is instantiated in
`superscalar_cpu_m2.v` as `u_dmem` (not inside `lsu_pipe.v`), and `lsu_pipe` drives it
through `dmem_we` / `dmem_addr` / `dmem_wdata` / `dmem_rdata`. The debug trace outputs are
`dbg_issue0/1`, `dbg_pc0/1`, `dbg_fu0/1`, `dbg_fp_wb_valid/pc`, `dbg_lsu_wb_valid/pc`,
`dbg_stall_data/struct/inorder` and `dbg_branch_taken`. The EDA bundle files are
`simulation/eda_playground_m2_design.v` and `simulation/eda_playground_m2_testbench.v`.

## 2c. Bugs found in simulation and fixed

1. **Compile error.** `superscalar_cpu_m2.v` declared `stall_inorder_comp` twice (output
   counter and internal wire). The wire is now `w_stall_inorder`.
2. **Combinational self-bypass loop.** `regfile_int_dual.v` bypassed the same-cycle ALU0/ALU1
   results (`we0`/`we1`) onto its read ports. Those results are computed from the same read
   ports, so `ADD R4, R4, R7` formed a zero-delay loop. The ALU bypass was removed: it is not
   needed, because an ALU result is written at the clock edge and read next cycle, and a
   same-cycle consumer is already blocked by `pair_raw`. The LSU bypass (`we2`, a registered
   stage) is kept when `UNIT_LATENCY_MODE = 0`. In unit-latency mode the FP and LSU units are
   combinational pass-throughs, so `regfile_fp_dual` and `regfile_int_dual` now take a
   `UNIT_LATENCY_MODE` parameter and switch every bypass off in that mode.
3. **Testbench reset bug.** `run_pa` / `run_pb` / `run_unit` each reset all three DUTs, so
   Policy A's registers were cleared by `run_pb` before they were checked. Each task now
   resets only its own DUT.
4. **EDA Playground limit.** The test include was rewritten with short helper tasks
   (`put_i`, `put_d`, `chk_r`, `chk_f`, `chk_m`, `chk_ur`, `chk_uf`). The 895 checks are
   identical (verified line by line), and the testbench bundle shrank from 110,658 to
   47,188 characters.

---

## 2d. Pipeline depth (read this before comparing with M1 or Policy C)

The M2 core is shorter than the 5-stage M1 pipeline. For an integer instruction the
stages are:

| Cycle | Stage | What happens |
|---|---|---|
| 1 | Fetch | two instructions read from `imem` into the 2-entry IF/ID buffer |
| 2 | Decode + issue + execute | decode, pair hazard / resource check, register read, ALU |
| (edge) | Write-back | the ALU result is written into the register file at the clock edge that ends cycle 2 |

Loads use the 2-stage LSU (`LSU1`, `LSU2`) and FP operations the 3-stage FP pipe, so those
instructions have 3 or 4 stages. Branches and jumps are resolved in ALU0 in the issue cycle,
so a taken branch flushes only the one younger fetch group (1 lost cycle per taken branch,
M1 loses 2).

This keeps the issue logic simple, and it is legal ("stages may be refined" in the
project spec), but two consequences must be stated in the report:

* The A/B speed-up over M1 includes the benefit of the shorter branch penalty, not only
  of dual issue.
* Policy C has separate fetch, dispatch (rename), issue, execute, write-back and commit
  stages, so it starts each program 1-2 cycles later and pays more per mispredicted branch.
  On short straight-line programs (Sheet 4) this makes C slower than B even though C
  issues out of order.

A deeper M2 (separate ID and EX registers) would make the comparison fairer; it is listed
under future work rather than changed before the deadline.

## 3. Hazard & Policy Decision Matrix

| Condition | Policy A (`POLICY=0`, In-Order Comp) | Policy B (`POLICY=1`, OoO Comp) |
|---|---|---|
| **In-flight RAW** (`I0`/`I1` reads pending `FP`/`LSU` destination) | Stall offending slot (`I0` stalls both) | Stall offending slot (`I0` stalls both) |
| **Intra-pair RAW** (`I1` reads `I0.rd`, `I0.rd != R0`) | Issue `I0` only (`pc_step = +4`) | Issue `I0` only (`pc_step = +4`) |
| **Intra-pair WAR** (`I0` reads `I1.rd`, `I1.rd != R0`) | Flagged in counter/CSV; safe with synchronous WB (or stalled conservatively if documented — we will **explicitly log** and verify against Policy C!) | Flagged in counter/CSV; safe because operands read at issue before `I1` writes |
| **In-flight WAW** (`I0`/`I1` writes same non-zero `rd` as pending `FP`/`LSU`) | Stall offending slot | Stall offending slot (prevents older slow op overwriting newer fast op!) |
| **Intra-pair WAW** (`I0.rd == I1.rd != R0`) | Issue `I0` only (`pc_step = +4`) | Issue `I0` only (`pc_step = +4`) |
| **Structural conflict** (2× FP, 2× LSU, or 2× branch) | Issue `I0` only (`pc_step = +4`) | Issue `I0` only (`pc_step = +4`) |
| **Branch / `HALT` in `I0`** | Issue `I0` only (barrier) | Issue `I0` only (barrier) |
| **Latency ordering** (`I0.lat < max_inflight_rem_lat` or `I1.lat < I0.lat`) | **STALL** to guarantee strict in-order completion | **ALLOWED** — younger shorter-latency op completes ahead of older multi-cycle op! |

### Expected Demonstration Difference (Policy A vs Policy B)
On a mixed sequence such as:
```asm
FADD F2, F0, F1   # 3 cycles (FP_PIPE)
ADD  R3, R1, R2   # 1 cycle  (ALU0 — independent!)
SUB  R5, R4, R1   # 1 cycle  (ALU1 — independent!)
```
- **Policy A (`POLICY=0`):** Cannot let `ADD`/`SUB` finish before `FADD` finishes → inserts `stall_inorder_comp` cycles until `FADD` reaches completion.
- **Policy B (`POLICY=1`):** Issues `FADD` + `ADD` together in cycle 1 (if independent) and `SUB` immediately → `ADD` and `SUB` **complete out of order before `FADD`**, visibly reducing total cycles and increasing IPC while preserving exact architectural state!

---

## 4. M2 Verification & Deliverables (planned list; status in `Policy_A_B_Comparison.md` and `simulation/m2_sim_results.log`)

1. Self-checking `tb_superscalar_m2.v` verifying **exact architectural match** against the M1 Python golden ISS under **both `POLICY=0` and `POLICY=1`** across:
   - M1 regression programs (ALU, forwarding, load-use, FP, branches/flush, array add 16, bubble sort)
   - Dedicated M2 dual-issue tests: dual independent Int ALU, intra-pair RAW, intra-pair WAR, intra-pair WAW, structural conflict (2× FP, 2× LSU), and Policy A vs B mixed Int/FP OoO completion test
2. **Cycle-by-cycle execution CSV tables** for at least 2 programs matching [`CYCLE_BY_CYCLE_TABLE_TEMPLATE.csv`](CYCLE_BY_CYCLE_TABLE_TEMPLATE.csv).
3. Zero-include pure-ASCII **EDA Playground bundles** (`eda_playground_m2_a_*.v`, `eda_playground_m2_b_*.v`) verified by `static_check.py`.
4. Waveforms (EPWave screenshots + VCD notes) and filled `Policy_A_B_Comparison.md`.
5. Official course benchmarks **now unblocked & golden-ISS-verified** under `SHARED_Mandatory_Test_Programs/benchmarks/`:
   - `sheet4_q1_dep12.hex` (run in `UNIT_LATENCY_MODE=1`; measured: I1–I12 take **8 cycles** on this strict 2-wide machine; the sheet's 7 cycles needs 3-wide issue, see `Policy_A_B_Comparison.md`)
   - `policy_b_mixed_latency.hex` (run in `UNIT_LATENCY_MODE=0` to prove Policy B out-of-order completion ahead of 3-cycle `FADD` while protecting `WAW` on `F6`!)
   - `bubble_sort_lec_unrenamed.hex` & `bubble_sort_lec_renamed.hex` (Lecture 4 Slides 21 & 25)
   - `array64_plain.hex`, `array64_unroll2.hex`, `array64_unroll4.hex` (64-element FP array loop)
