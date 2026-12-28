# Shared Module Interface Contract (M1 → M2 → M3)

**Status:** Frozen baseline for M1, M2, and M3 development  
**Language standard:** Strict **Verilog-2001** (no SystemVerilog-only keywords) for universal compatibility with `iverilog -g2005`, `verilator`, and EDA Playground.

---

## 1. Global Conventions

- **Clock:** `clk` — positive-edge triggered (`posedge clk`).
- **Reset:** `rst` — **synchronous active-high**.
- **Data width:** 32 bits (`[31:0]`).
- **Unified register ID:** 5 bits (`[4:0]`): `{is_fp, reg_idx[3:0]}` (`5'd0` = `R0` hardwired 0; `5'd16` = `F0` writable).
- **Policy parameter (M2/M3 top level):**
  - `POLICY = 0`: Policy A — In-order issue, in-order completion (and M1 scalar baseline)
  - `POLICY = 1`: Policy B — In-order issue, out-of-order completion
  - `POLICY = 2`: Policy C — Out-of-order issue/completion with register renaming & ROB

---

## 2. Reusable Leaf Module Ports

### `imem` (`imem.v`)
- Parameters: `WORDS = 1024`, `INIT_FILE = ""`
- Ports: `input [31:0] addr`, `output [31:0] rdata`
- Timing: Combinational read; out-of-range returns `32'h0000_0000` (`NOP`).
- *M2/M3 note:* Dual-issue wraps two read ports (`addr0 = PC`, `addr1 = PC + 4`) over the same array.

### `dmem` (`dmem.v`)
- Parameters: `WORDS = 1024`, `INIT_FILE = ""`
- Ports: `input clk`, `input we`, `input [31:0] addr`, `input [31:0] wdata`, `output [31:0] rdata`
- Timing: Combinational read, synchronous write on `posedge clk` when `we == 1'b1`.

### `regfile_int` (`regfile_int.v`)
- Ports: `input clk`, `input rst`, `input [3:0] raddr1`, `input [3:0] raddr2`, `output [31:0] rdata1`, `output [31:0] rdata2`, `input we`, `input [3:0] waddr`, `input [31:0] wdata`
- Semantics: `R0` always reads `0` and ignores writes. Async read includes internal WB-to-ID bypass.

### `regfile_fp` (`regfile_fp.v`)
- Ports: Same signature as `regfile_int`.
- Semantics: **`F0` IS writable.** Async read includes internal WB-to-ID bypass.

### `decoder` (`decoder.v`)
- Input: `input [31:0] instr`
- Outputs:
  - Register fields: `rd[3:0]`, `rs1[3:0]`, `rs2[3:0]`, `rd_id[4:0]`, `rs1_id[4:0]`, `rs2_id[4:0]`
  - Usage/bank flags: `use_rs1`, `use_rs2`, `rs1_is_fp`, `rs2_is_fp`, `dst_is_fp`
  - Control: `reg_write`, `mem_read`, `mem_write`, `mem_to_reg`, `alu_src_imm`, `alu_use_shamt`, `is_fp_op`, `alu_op[3:0]`, `fp_op[1:0]`, `branch_type[2:0]`, `is_halt`, `is_nop`
  - Immediates: `imm_ext[31:0]`, `shamt[4:0]`
- *M2/M3 note:* Instantiate **twice** (`u_dec0`, `u_dec1`) for 2-way decode.

### `alu_int` (`alu_int.v`)
- Inputs: `a[31:0]`, `b[31:0]`, `alu_op[3:0]`
- Output: `result[31:0]`
- *M2/M3 note:* Instantiate **twice** (or 1/2/4 in M4 sweep).

### `alu_fp` (`alu_fp.v`)
- Inputs: `a[31:0]`, `b[31:0]`, `fp_op[1:0]`
- Output: `result[31:0]`
- *M2/M3 note:* Pure combinational core; wrap in 2- or 3-stage pipeline registers in M2/M3 to model multi-cycle FP latency and expose out-of-order completion differences between Policy A, Policy B, and Policy C!

### `forwarding_unit` (`forwarding_unit.v`) — M1 Scalar
- Inputs: `ex_rs1_id[4:0]`, `ex_rs2_id[4:0]`, `ex_use_rs1`, `ex_use_rs2`, `ex_mem_reg_write`, `ex_mem_mem_to_reg`, `ex_mem_rd_id[4:0]`, `mem_wb_reg_write`, `mem_wb_rd_id[4:0]`
- Outputs: `fwd_a[1:0]`, `fwd_b[1:0]` (`FWD_NONE=0`, `FWD_EX_MEM=1`, `FWD_MEM_WB=2`)

### `hazard_unit` (`hazard_unit.v`) — M1 Scalar
- Inputs: `if_id_valid`, `if_id_rs1_id[4:0]`, `if_id_rs2_id[4:0]`, `id_use_rs1`, `id_use_rs2`, `id_ex_valid`, `id_ex_mem_read`, `id_ex_rd_id[4:0]`, `ex_branch_taken`
- Outputs: `pc_stall`, `if_id_stall`, `if_id_flush`, `id_ex_flush`, `is_load_use_stall`

### `scalar_cpu` (`scalar_cpu.v`) — M1 Top Level
- Parameters: `IMEM_WORDS = 1024`, `DMEM_WORDS = 1024`, `IMEM_FILE = ""`, `DMEM_FILE = ""`
- Ports: `clk`, `rst`, `halted`, `pc_out[31:0]`, `cycle_count[31:0]`, `instr_committed[31:0]`, `stall_data_hazard[31:0]`, `stall_branch_flush[31:0]`, `stall_structural[31:0]`, `branch_count[31:0]`, `branch_mispredict_count[31:0]`
- Testbench hierarchy: `u_imem.mem`, `u_dmem.mem`, `u_irf.regs`, `u_frf.regs`.
