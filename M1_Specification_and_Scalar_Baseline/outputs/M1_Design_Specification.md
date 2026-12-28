# ECE447 Milestone 1 Design Specification — ECE447-RISC32 Processor

**Course:** ECE447 Advanced Computer Architecture — Fall 2026  
**Institution:** School of Engineering and Applied Sciences, Nile University  
**Instructor:** Dr. Ibrahim Qamar  
**Deliverable:** Milestone 1 — Specification and Scalar Baseline (10 pts)  
**Verification Status:** **VERIFIED — 7/7 PASSED, 0 FAILED** (EDA Playground, Icarus Verilog 12.0, `-Wall -g2012`, EPWave waveform verified, `2026-12-26 11:57:51 UTC`)

## Team Roster (Cover-Page Reference)

*(Per submission notice, every member's exact full name and NU ID must appear on the final PDF cover page — verify exact LMS spelling before final submission.)*

| # | Full Name | Nile University ID |
|---:|---|---|
| 1 | Ahmed Haitham Amer | `231000443` |
| 2 | Yara alhussany | `231001303` |
| 3 | Amr Ghaith | `231001663` |
| 4 | Youssef Waleed Samir | `231000789` |
| 5 | Omar Hisham Elbeltagy | `231000164` |
| 6 | Abdulrahman Elsisi | `231001959` |

---

## 1. Introduction & Design Objectives

This document is the single consolidated technical specification for **Milestone 1** of the ECE447 course project *"Design and Verification of a Superscalar Processor in Verilog"*, following the official brief (`ECE447_Project_Specification.pdf`).

Milestone 1 objectives:

1. Define a clean, fixed-length 32-bit RISC instruction set subset (`ECE447-RISC32`), covering instruction formats, opcodes, encodings, floating-point representation, and register conventions.
2. Specify the block diagram of the **target 2-way superscalar processor** (supporting Policies A, B, and C across Milestones 2–3).
3. Implement and verify a working **single-issue 5-stage pipelined scalar baseline** (`IF -> ID -> EX -> MEM -> WB`) in synthesizable Verilog-2001 with operand forwarding, hazard/stall detection, static branch prediction, clean `HALT` draining, and built-in performance counters to serve as the speedup denominator for Milestones 2–4.

*Scope clarity:* Milestone 1 implements the **single-issue 5-stage scalar baseline**. The dual-issue datapath (two integer ALUs, pipelined FP ALU/LSU, pair WAR/WAW/structural checker, Policies A/B) belongs to **Milestone 2**, and register renaming/out-of-order execution (Policy C) belongs to **Milestone 3**.

---

## 2. Architecture & Design Parameters

| Parameter | Value | Design Rationale |
|---|---|---|
| Instruction width | 32 bits (fixed-length) | Required by brief; enables uniform `PC+4` scalar fetch and `PC, PC+4` dual fetch in M2/M3 |
| Address width | 32 bits, byte-addressed | Standard RISC convention; word index = `addr[11:2]` |
| PC reset value | `32'h0000_0000` | Simple, deterministic startup |
| Instruction memory (`imem`) | 1024 × 32-bit words (4 KB) | Separate from `dmem` (Harvard architecture); holds all mandatory benchmarks and unrolled loops |
| Data memory (`dmem`) | 1024 × 32-bit words (4 KB) | Accommodates ≥64-element arrays, sorting arrays, and FP constants |
| Integer Register File (`IRF`) | 16 × 32-bit (`R0`–`R15`) | Permitted by brief (16 or 32); compact 4-bit fields and clean waveforms |
| Zero register | `R0` hardwired to `32'h0000_0000` | Writes ignored; never forwarded or stalled; simplifies `LI` pseudo-op |
| FP Register File (`FRF`) | 16 × 32-bit (`F0`–`F15`) | Matches brief requirement; **`F0` is writable** (unlike `R0`) |
| Unified logical register ID | `{is_fp, reg_idx[3:0]}` (5 bits) | Single comparator handles forwarding, stalls, pair hazards, and RAT across Int & FP banks |
| Reset polarity | Synchronous active-high `rst` | Uniform across M1, M2, and M3 |
| HDL standard | Strict Verilog-2001 | Cleanly compiles under Icarus Verilog (`-g2005` / `-g2012`), Verilator, and EDA Playground |

---

## 3. Complete ISA & Instruction Encoding (`ECE447-RISC32`)

### 3.1 Instruction Formats (MSB 31 down to LSB 0)

| Format | `[31:26]` | `[25:22]` | `[21:18]` | `[17:14]` | `[13:8]` | `[7:5]` | `[4:0]` | Used For |
|---|---|---|---|---|---|---|---|---|
| **R-Type** | `opcode` (6) | `rd` (4) | `rs1` (4) | `rs2` (4) | `funct` (6) | `3'b000` | `shamt` (5) | Int ALU, `MUL`, FP ALU, shift-immediate |
| **I-Type** | `opcode` (6) | `rd` (4) | `rs1` (4) | `imm18` (`[17:0]`, signed) | — | — | — | `ADDI`, `MULI`, `LW`, `FLW` |
| **S-Type** | `opcode` (6) | `4'b0000` | `rs1` (4, base) | `rs2` (4, data) | `imm14` (`[13:0]`, signed byte offset) | — | — | `SW`, `FSW` |
| **B-Type** | `opcode` (6) | `4'b0000` | `rs1` (4) | `rs2` (4) | `imm14` (`[13:0]`, signed word offset) | — | — | `BEQ`, `BNE`, `BGEZ`, `BLT` |
| **J-Type** | `opcode` (6) | `4'b0000` | `imm22` (`[21:0]`, signed word offset) | — | — | — | — | `JMP` |
| **SYS** | `opcode` (6) | `26'b0` | — | — | — | — | — | `NOP` (`32'h0000_0000`), `HALT` (`32'hFC00_0000`) |

**Key Encoding Benefit:** `rd` (`[25:22]`), `rs1` (`[21:18]`), and `rs2` (`[17:14]`) sit at **fixed bit positions** across R/I/S/B formats, eliminating format muxing during dual-issue dependency checks in M2/M3.

### 3.2 Complete Opcode & Function Table (29 Instructions)

| Mnemonic | Format | `opcode` | `funct` | Operands | Operation / Side Effect | FU | `use_rs1` | `use_rs2` | `reg_write` |
|---|---|---|---|---|---|---|---|---|---|
| `NOP` | SYS | `6'h00` | — | — | No operation | None | 0 | 0 | 0 |
| `ADD` | R | `6'h01` | `6'h00` | `rd, rs1, rs2` | `R[rd] = R[rs1] + R[rs2]` | Int ALU | 1 | 1 | 1 (Int) |
| `SUB` | R | `6'h01` | `6'h01` | `rd, rs1, rs2` | `R[rd] = R[rs1] - R[rs2]` | Int ALU | 1 | 1 | 1 (Int) |
| `AND` | R | `6'h01` | `6'h02` | `rd, rs1, rs2` | `R[rd] = R[rs1] & R[rs2]` | Int ALU | 1 | 1 | 1 (Int) |
| `OR` | R | `6'h01` | `6'h03` | `rd, rs1, rs2` | `R[rd] = R[rs1] | R[rs2]` | Int ALU | 1 | 1 | 1 (Int) |
| `XOR` | R | `6'h01` | `6'h04` | `rd, rs1, rs2` | `R[rd] = R[rs1] ^ R[rs2]` | Int ALU | 1 | 1 | 1 (Int) |
| `SLL` | R | `6'h01` | `6'h05` | `rd, rs1, rs2` | `R[rd] = R[rs1] << R[rs2][4:0]` | Int ALU | 1 | 1 | 1 (Int) |
| `SRL` | R | `6'h01` | `6'h06` | `rd, rs1, rs2` | `R[rd] = R[rs1] >> R[rs2][4:0]` (logical) | Int ALU | 1 | 1 | 1 (Int) |
| `SRA` | R | `6'h01` | `6'h07` | `rd, rs1, rs2` | `R[rd] = $signed(R[rs1]) >>> R[rs2][4:0]` | Int ALU | 1 | 1 | 1 (Int) |
| `SLLI` | R | `6'h01` | `6'h08` | `rd, rs1, shamt` | `R[rd] = R[rs1] << shamt` | Int ALU | 1 | 0 | 1 (Int) |
| `SRLI` | R | `6'h01` | `6'h09` | `rd, rs1, shamt` | `R[rd] = R[rs1] >> shamt` (logical) | Int ALU | 1 | 0 | 1 (Int) |
| `SRAI` | R | `6'h01` | `6'h0A` | `rd, rs1, shamt` | `R[rd] = $signed(R[rs1]) >>> shamt` | Int ALU | 1 | 0 | 1 (Int) |
| `SLT` | R | `6'h01` | `6'h0B` | `rd, rs1, rs2` | `R[rd] = ($signed(R[rs1]) < $signed(R[rs2])) ? 1 : 0` | Int ALU | 1 | 1 | 1 (Int) |
| `MUL` | R | `6'h01` | `6'h10` | `rd, rs1, rs2` | `R[rd] = (R[rs1] * R[rs2])[31:0]` | Int ALU | 1 | 1 | 1 (Int) |
| `ADDI` | I | `6'h02` | — | `rd, rs1, imm18` | `R[rd] = R[rs1] + sext(imm18)` | Int ALU | 1 | 0 | 1 (Int) |
| `MULI` | I | `6'h03` | — | `rd, rs1, imm18` | `R[rd] = (R[rs1] * sext(imm18))[31:0]` | Int ALU | 1 | 0 | 1 (Int) |
| `FADD` | R | `6'h04` | `6'h00` | `fd, fs1, fs2` | `F[fd] = fp32_add(F[fs1], F[fs2])` | FP ALU | 1 (FP) | 1 (FP) | 1 (FP) |
| `FSUB` | R | `6'h04` | `6'h01` | `fd, fs1, fs2` | `F[fd] = fp32_sub(F[fs1], F[fs2])` | FP ALU | 1 (FP) | 1 (FP) | 1 (FP) |
| `FMUL` | R | `6'h04` | `6'h02` | `fd, fs1, fs2` | `F[fd] = fp32_mul(F[fs1], F[fs2])` | FP ALU | 1 (FP) | 1 (FP) | 1 (FP) |
| `LW` | I | `6'h08` | — | `rd, imm18(rs1)` | `R[rd] = DMEM[R[rs1] + sext(imm18)]` | LSU | 1 (Int) | 0 | 1 (Int) |
| `SW` | S | `6'h09` | — | `rs2, imm14(rs1)` | `DMEM[R[rs1] + sext(imm14)] = R[rs2]` | LSU | 1 (Int) | 1 (Int) | 0 |
| `FLW` | I | `6'h0A` | — | `fd, imm18(rs1)` | `F[fd] = DMEM[R[rs1] + sext(imm18)]` | LSU | 1 (Int) | 0 | 1 (FP) |
| `FSW` | S | `6'h0B` | — | `fs2, imm14(rs1)` | `DMEM[R[rs1] + sext(imm14)] = F[fs2]` | LSU | 1 (Int) | 1 (FP) | 0 |
| `BEQ` | B | `6'h10` | — | `rs1, rs2, label` | If `R[rs1] == R[rs2]`: branch | Branch | 1 (Int) | 1 (Int) | 0 |
| `BNE` | B | `6'h11` | — | `rs1, rs2, label` | If `R[rs1] != R[rs2]`: branch | Branch | 1 (Int) | 1 (Int) | 0 |
| `BGEZ` | B | `6'h12` | — | `rs1, label` | If `$signed(R[rs1]) >= 0`: branch | Branch | 1 (Int) | 0 | 0 |
| `BLT` | B | `6'h13` | — | `rs1, rs2, label` | If `$signed(R[rs1]) < $signed(R[rs2])`: branch | Branch | 1 (Int) | 1 (Int) | 0 |
| `JMP` | J | `6'h18` | — | `label` | Unconditional branch | Branch | 0 | 0 | 0 |
| `HALT` | SYS | `6'h3F` | — | — | Freeze fetch, drain older instrs, assert `halted` | SYS | 0 | 0 | 0 |

Assembler pseudo-instruction: `LI rd, imm18` expands to `ADDI rd, R0, imm18`.  
Branch/jump target formula: `target = PC_of_branch + 4 + (sext(imm) << 2)`. Memory addresses are 4-byte aligned byte offsets (`word_idx = addr[31:2]`); out-of-range `imem` reads return `NOP`.

### 3.3 Simplified IEEE-754 Binary32 FP Arithmetic (`alu_fp.v`)

Implemented in pure synthesizable Verilog-2001 (zero simulator-specific `$shortrealtobits` calls) and matched bit-for-bit by Python `fp32_alu()` in `asm_and_sim.py`:

- **Normalized numbers:** `1 <= exp <= 254` with implicit leading `1` (`1.frac * 2^(exp-127)`).
- **Zero handling:** `exp == 0` treated as canonical `+0.0` (`32'h0000_0000`).
- **Rounding:** Round toward zero (truncation).
- **Overflow / Underflow:** Overflow (`exp >= 255`) saturates to `{sign, 8'hFE, 23'h7FFFFF}`; underflow (`exp <= 0`) flushes to `32'h0000_0000`.
- **Subnormals / NaN / Inf:** Omitted as a documented simplification permitted by the brief (*"16 floating-point registers (or a simplified FP unit)"*).

### 3.4 Verified 32-Bit Encoding Examples (Cross-Checked Against Testbench)

| Assembly | Hex Encoding | Bit Breakdown |
|---|---|---|
| `NOP` | `32'h0000_0000` | `op=000000`, `rest=0` |
| `ADDI R1, R0, 12` | `32'h0840_000C` | `op=000010 (0x02)`, `rd=0001`, `rs1=0000`, `imm18=0x0000C` |
| `ADD R3, R1, R2` | `32'h04C4_8000` | `op=000001 (0x01)`, `rd=0011`, `rs1=0001`, `rs2=0010`, `fn=000000`, `shamt=0` |
| `LW R2, 0(R1)` | `32'h2084_0000` | `op=001000 (0x08)`, `rd=0010`, `rs1=0001`, `imm18=0x00000` |
| `SW R5, 0(R6)` | `32'h2419_4000` | `op=001001 (0x09)`, `rd=0000`, `rs1=0110`, `rs2=0101`, `imm14=0x0000` |
| `BEQ R1, R2, +2` | `32'h4004_8002` | `op=010000 (0x10)`, `rd=0000`, `rs1=0001`, `rs2=0010`, `imm14=+2` |
| `HALT` | `32'hFC00_0000` | `op=111111 (0x3F)`, `rest=0` |

---

## 4. Register Conventions

| Bank | Register(s) | Unified 5-Bit ID (`{is_fp, idx}`) | Hardware Behavior | Software Convention |
|---|---|---|---|---|
| Integer (`IRF`) | `R0` | `5'd0` (`5'b0_0000`) | **Hardwired `0`**; writes ignored; never forwarded/stalled | Constant zero |
| Integer (`IRF`) | `R1`–`R10` | `5'd1`–`5'd10` | 32-bit read/write | Temporaries, scalars, loop counters |
| Integer (`IRF`) | `R11`–`R13` | `5'd11`–`5'd13` | 32-bit read/write | Array base pointers / saved values |
| Integer (`IRF`) | `R14`–`R15` | `5'd14`–`5'd15` | 32-bit read/write | Optional SP / LR convention |
| Floating-Point (`FRF`) | `F0`–`F15` | `5'd16`–`5'd31` (`5'b1_xxxx`) | **All 16 writable** (`F0` is NOT zero) | IEEE-754 binary32 values |

Both `regfile_int.v` and `regfile_fp.v` implement synchronous writes on `posedge clk` and asynchronous reads with **internal WB-to-ID bypass** so a consumer in ID reads the fresh value written in WB on the same cycle.

---

## 5. Target 2-Way Superscalar Block Diagram

The target architecture below illustrates the full dual-issue machine model spanning Milestones 1–3 (`Target_Architecture.svg` / `Target_Architecture.png` / `Target_Architecture.mmd`).

![ECE447-RISC32 Target 2-Way Superscalar Processor Architecture](Target_Architecture.png)

Execution policies selected via a top-level `POLICY` parameter:

- **Policy A (`POLICY=0`, M2):** In-order issue, in-order completion.
- **Policy B (`POLICY=1`, M2):** In-order issue, out-of-order completion.
- **Policy C (`POLICY=2`, M3):** Out-of-order issue and completion with Register Alias Table (RAT), physical registers, reservation stations/instruction window, wakeup/select, and Reorder Buffer (ROB) in-order commit.

---

## 6. Milestone 1 Five-Stage Scalar Pipeline

| Stage | Pipeline Reg Out | Primary Inputs | Operation & Key Signals |
|---|---|---|---|
| **1. Fetch (`IF`)** | `IF/ID` | `pc`, `imem_rdata` | Combinational read from `imem`; advances `PC + 4` unless stalled by load-use or `halt_in_flight`; redirects immediately on `ex_branch_taken`. |
| **2. Decode (`ID`)** | `ID/EX` | `if_id_instr`, `IRF`, `FRF` | Decodes opcode, funct, immediates, bank flags, and unified 5-bit register IDs (`decoder.v`); reads `IRF`/`FRF` with WB-to-ID bypass; runs `hazard_unit.v`. |
| **3. Execute (`EX`)** | `EX/MEM` | `id_ex_*`, `fwd_a`, `fwd_b` | Applies `EX/MEM > MEM/WB > RF` forwarding (`forwarding_unit.v`); executes `alu_int.v` or `alu_fp.v`; captures forwarded store data (`ex_fwd_b`); resolves branch/jump condition & target. |
| **4. Memory (`MEM`)** | `MEM/WB` | `ex_mem_*`, `dmem_rdata` | Combinational read for `LW`/`FLW` or synchronous `posedge clk` write for `SW`/`FSW` against separate `dmem.v`. |
| **5. Write-Back (`WB`)** | Arch. RF | `mem_wb_*` | Selects `mem_data` (loads) or `result` (ALU/FP); writes `IRF` or `FRF`; increments `instr_committed`; latches `halted` when `HALT` commits. |

### Frozen M1 RTL Module Hierarchy (`outputs/rtl/`)

| File | Module | Key Role / Interface Summary |
|---|---|---|
| `ece447_defs.vh` | Header | Opcodes, functs, ALU/FP/branch/forwarding constants, `INSTR_NOP`/`INSTR_HALT` |
| `imem.v` | `imem` | `WORDS=1024`, combinational read (`addr -> rdata`), out-of-range returns `NOP` |
| `dmem.v` | `dmem` | `WORDS=1024`, combinational read, sync write (`clk, we, addr, wdata -> rdata`) |
| `regfile_int.v` | `regfile_int` | 16×32-bit, `R0=0`, 2 async R + WB-to-ID bypass, 1 sync W |
| `regfile_fp.v` | `regfile_fp` | 16×32-bit, `F0` writable, 2 async R + WB-to-ID bypass, 1 sync W |
| `decoder.v` | `decoder` | Pure combinational decoder (26 outputs incl. unified 5-bit IDs) |
| `alu_int.v` | `alu_int` | 10 ops: `ADD`, `SUB`, `AND`, `OR`, `XOR`, `SLL`, `SRL`, `SRA`, `SLT`, `MUL` (low 32) |
| `alu_fp.v` | `alu_fp` | Simplified IEEE-754 binary32 `FADD`, `FSUB`, `FMUL` (synthesizable Verilog-2001) |
| `forwarding_unit.v` | `forwarding_unit` | Unified 5-bit RAW forwarding (`FWD_EX_MEM > FWD_MEM_WB > FWD_NONE`) |
| `hazard_unit.v` | `hazard_unit` | Load-use stall + branch-flush priority control |
| `scalar_cpu.v` | `scalar_cpu` | Top-level 5-stage pipeline + built-in performance counters |

---

## 7. Forwarding Mechanism (`forwarding_unit.v`)

1. **Priority order:**
   - **Highest:** `EX/MEM` (`ex_mem_valid && ex_mem_reg_write && !ex_mem_mem_to_reg && ex_mem_rd_id != 5'd0`)
   - **Second:** `MEM/WB` (`mem_wb_valid && mem_wb_reg_write && mem_wb_rd_id != 5'd0`)
   - **Default:** Register file value latched in `ID/EX` (which itself includes same-cycle WB-to-ID bypass).
2. **No cross-bank false hits:** Matching on unified 5-bit IDs ensures `R1` (`5'd1`) never forwards to `F1` (`5'd17`), while `F0` (`5'd16`) forwards normally.
3. **Store-data forwarding:** `SW` and `FSW` latch `ex_fwd_b` into `ex_mem_store_data` in EX, supporting back-to-back producer-to-store sequences with zero stalls.
4. **Branch-operand forwarding:** `BEQ`, `BNE`, `BGEZ`, and `BLT` evaluate `ex_fwd_a` and `ex_fwd_b` in EX.

---

## 8. Hazard Detection & Stalling (`hazard_unit.v`)

- **Load-use RAW hazard (1-cycle bubble):** Triggered when `id_ex_valid && id_ex_mem_read && id_ex_rd_id != 5'd0` matches either used source of the instruction in ID (`id_use_rs1 && id_rs1_id == id_ex_rd_id` or `id_use_rs2 && id_rs2_id == id_ex_rd_id`). Freezes `pc` and `IF/ID`, flushes `ID/EX` to a bubble, and increments `stall_data_hazard`.
- **Control hazard (static predict not-taken, 2-cycle flush):** Branches and jumps resolve in EX. When `ex_branch_taken == 1`, both `IF/ID` and `ID/EX` are flushed (`stall_branch_flush += 2`) and `pc` redirects to `ex_branch_target`.
- **Priority rule:** **`ex_branch_taken` always overrides `is_load_use_stall`** so a wrong-path instruction in ID never delays a valid taken branch.

---

## 9. Reset & `HALT` Behavior

- **Reset (`rst`):** Synchronous rising-edge active-high reset clears `pc` to `32'h0000_0000`, invalidates all 4 pipeline registers (`valid = 0`), clears both `IRF` and `FRF`, resets `halted = 0`, and zeroes all performance counters.
- **`HALT` drain:** When a valid `HALT` enters ID, EX, or MEM (`halt_in_flight = 1`), IF stops advancing `pc` and feeds invalid bubbles behind it. All older instructions complete and commit normally before `HALT` reaches WB and asserts `halted <= 1'b1`.
- **`HALT` in a branch shadow slot:** If an older taken branch resolves in EX while `HALT` is in ID, `ex_branch_taken` overrides `halt_in_flight`, redirects `pc`, and flushes `HALT` so execution continues at the branch target (verified in `test5_branches_and_flush`).

---

## 10. Verification Methodology

1. **Two-pass assembler & golden ISS (`scripts/asm_and_sim.py`):** Assembles human-readable `ECE447-RISC32` assembly into 32-bit hex, runs a bit-exact Python reference ISS (replicating `alu_fp.v` rounding/saturation bit-for-bit), and auto-generates `tb/m1_generated_tests.vh` and `programs/golden_expected.json`.
2. **Self-checking Verilog-2001 testbench (`tb/tb_scalar_cpu.v`):** Resets the DUT between each test, loads `imem`/`dmem`, runs until `halted` (2000-cycle timeout watchdog), checks **every integer register (`R0`–`R15`)**, modified/FP registers, every initialized/modified data memory word, exact `instr_committed` count, and non-zero hazard/flush counters, and dumps `scalar_m1.vcd`.
3. **Static hygiene checker (`scripts/static_check.py`):** Verifies per-line quote balance, pure ASCII bundles, zero stray `` `include `` directives, balanced `module`/`begin`/`case`/`task` blocks, and exact port-name matching across all instantiations.
4. **EDA Playground execution:** Self-contained bundles (`eda_playground_design.v` and `eda_playground_testbench.v`) compiled and simulated under **Icarus Verilog 12.0** (`-Wall -g2012`) with waveforms inspected in **EPWave**.

---

## 11. Actual EDA Playground Simulation Results (7/7 PASSED)

- **Simulator / Flags:** EDA Playground, Icarus Verilog 12.0, `-Wall -g2012`
- **Timestamp:** `2026-12-26 11:57:51 UTC` (`$finish` at `5316000 ps`)
- **Summary:** **`M1 SCALAR BASELINE SUMMARY: 7/7 PASSED, 0 FAILED`**
- **Log file:** `simulation/m1_eda_playground_sim_results.log`
- **Waveform archive:** `simulation/scalar_m1.vcd` (`381,694` bytes, Icarus Verilog 12.0, `1ps` timescale, SHA-256 `A81E3582ABBD99F0D6EE25B679C63C08BB2A6B9B86E9827BCC9D45418DF7CB31`) is archived locally in both `outputs/simulation/` and `M1_SUBMISSION/simulation/` alongside the EPWave screenshot below.

| # | Test Program | Cycles | Retired | CPI | IPC | Data Stalls | Branch Flushes | Struct Stalls | Branches (Mispred) | Result |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| 1 | `test1_alu_basic` | 23 | 18 | 1.278 | 0.783 | 0 | 0 | 0 | 0 (0) | **PASS** |
| 2 | `test2_forwarding_chains` | 14 | 9 | 1.556 | 0.643 | 0 | 0 | 0 | 0 (0) | **PASS** |
| 3 | `test3_load_use_hazard` | 17 | 9 | 1.889 | 0.529 | 3 | 0 | 0 | 0 (0) | **PASS** |
| 4 | `test4_fp_unit` | 19 | 11 | 1.727 | 0.579 | 3 | 0 | 0 | 0 (0) | **PASS** |
| 5 | `test5_branches_and_flush` | 29 | 14 | 2.071 | 0.483 | 0 | 10 | 0 | 7 (4) | **PASS** |
| 6 | `test6_array_add_16` | 134 | 83 | 1.614 | 0.619 | 16 | 30 | 0 | 16 (15) | **PASS** |
| 7 | `test7_bubble_sort_inner` | 282 | 170 | 1.659 | 0.603 | 25 | 82 | 0 | 63 (41) | **PASS** |

### Exact 5-Stage Pipeline Cycle Accounting

Every single test matches the analytical 5-stage scalar pipeline model exactly:

```text
Cycles = Retired + 5 (fill/drain) + DataStalls + BranchFlushes
```

- `test1`: `18 + 5 + 0 + 0 = 23`
- `test2`: `9 + 5 + 0 + 0 = 14` (forwarding eliminated all data stalls)
- `test3`: `9 + 5 + 3 + 0 = 17` (3 load-use pairs → 3 bubbles)
- `test4`: `11 + 5 + 3 + 0 = 19` (3 FP load-use pairs; `F0` writable; exact IEEE-754 results)
- `test5`: `14 + 5 + 0 + 10 = 29` (4 taken conditional branches + 1 `JMP` = `5 × 2 = 10` flushes; shadow `HALT` flushed)
- `test6`: `83 + 5 + 16 + 30 = 134` (16 iterations × 1 load-use stall; 15 taken loop branches × 2)
- `test7`: `170 + 5 + 25 + 82 = 282` (25 load-use stalls; 41 taken branches × 2; array sorted `[3, 7, 12, 19, 42, 88]`)

### Archived Simulation Evidence Screenshots

![EDA Playground Console Output — 7/7 PASSED](simulation/eda_playground_m1_console.png)

![EPWave Waveform View — scalar_m1.vcd (0 to 5,316,000 ps)](simulation/epwave_m1_waveform.png)

---

## 12. Limitations & Future Work

Milestone 1 is complete as a single-issue scalar baseline. Known limitations intentionally deferred to Milestones 2–4:

- Single-issue only (`IPC <= 1.0`, structural stalls = `0`); no dual fetch/decode or pair hazard checking yet (**M2**).
- Single-cycle combinational FP ALU and single-cycle `dmem` access; M2 wraps `alu_fp.v` in a 3-cycle pipeline and `dmem.v` in a 2-cycle LSU to demonstrate Policy A vs Policy B completion differences.
- No Register Alias Table (RAT), physical register pool, reservation stations, or ROB yet (**M3** — Policy C).
- Official course-sheet programs (**12-instr dependency test**, **8-instr renaming test**, **Bubble-Sort BB1–BB3**, and **64-element array loop** plain/×2/×4) are integrated and golden-ISS verified under `SHARED_Mandatory_Test_Programs/`; pending M2/M3 RTL simulation alongside the remaining directed tests (WAR/WAW/dual-issue/FU conflicts) and random instruction test.
- Static predict-not-taken branch handling pays a 2-cycle flush penalty on every taken branch.

---

## 13. Oral Discussion Preparation

Key defense points (full 12-question guide in `M1_ORAL_DEFENSE.md`):

- **Unified 5-bit register ID (`{is_fp, reg[3:0]}`):** One comparator cleanly separates `R0–R15` and `F0–F15` while keeping `R0` non-forwarding and `F0` writable.
- **Branch override priority:** `ex_branch_taken` overrides `load_use_stall` so wrong-path instructions never delay a taken branch redirect.
- **Forwarding vs stalling:** ALU-to-ALU hazards resolve via `EX/MEM`/`MEM/WB` forwarding (0 stalls in `test2`); `LW`/`FLW` data arrives after MEM, requiring a 1-cycle load-use bubble (3 stalls in `test3` and `test4`).
- **Baseline importance:** Proves ISA correctness, locks reusable modules (`decoder.v`, `alu_int.v`, `alu_fp.v`, `dmem.v`), and supplies the M1 cycle count denominator for M4 speedup calculations.
- **Academic integrity note:** This project was built using Google Antigravity IDE assistance, Python 3.12 (assembler, golden ISS, Matplotlib diagram, PDF export), EDA Playground, and Icarus Verilog 12.0; all AI assistance and tools will be formally declared in the final report per PDF Section 12.
