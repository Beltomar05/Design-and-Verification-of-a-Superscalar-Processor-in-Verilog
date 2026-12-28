# Milestone 3 — Register Renaming & Out-of-Order Issue (`Policy C`) Implementation Plan

**Course weighting:** 20 points  
**Status:** `PLAN REFINED` — Grounded in official `Sheet4.pdf` Q1/Q2, `Sheet 4 Notes.pdf`, `4-SuperScalar Processors.pdf` (Slides 18–25, 40–44, 57–58), and verified M1/M2 interfaces. **No M3 RTL written yet.**

---

## 1. Architectural Parameters (`superscalar_cpu_m3.v`)

| Parameter | Default | Supported Sweep | Purpose |
|---|---:|---|---|
| `POLICY` | `2` | `2` (Policy C) | Out-of-order issue, out-of-order completion, in-order commit |
| `NUM_INT_ALUS` | `2` | `1`, **`2`**, **`4`** | `2` = project baseline & Sheet 4 Q1 (5 cyc); **`4`** = Sheet 4 Q2 (3 cyc!) & M4 sweep |
| `WINDOW_SIZE` | `8` | `4`, `8`, `16` | Reservation Station / Instruction Window entries (M4 parameter sweep) |
| `ROB_SIZE` | `16` | `8`, `16`, `32` | Reorder Buffer entries for strict in-order commit & precise branch rollback |
| `PHYS_REGS` | `64` | `64` | 64 × 32-bit physical register pool (`P0` hardwired `0`; 63 allocatable tags) |
| `UNIT_LATENCY_MODE` | `0` | `0`, `1` | `0`: Int=1, LSU=2, FP=3 cyc; `1`: 1-cyc all ops (reproduces Q1 **5-cyc** & Q2 **3-cyc**!) |

## 2. Reused Modules vs New M3 Modules

- **Reused unchanged:** `ece447_defs.vh`, `imem_dual.v`, `decoder.v` (2×), `alu_int.v` (`NUM_INT_ALUS`×), `alu_fp_pipe.v`, `lsu_pipe.v`.
- **New M3 modules (`M3_Register_Renaming_and_Out_of_Order/outputs/rtl/`):**
  1. **`rename_rat.v`:** Front-end Register Alias Table (32 logical IDs `{is_fp, reg[3:0]}` → 6-bit physical reg tag) + architectural retirement RAT (`arch_rat`) for instant precise branch misprediction recovery + free list FIFO (63 free tags, `P0` never freed/reallocated). Handles dual-rename dependencies inside one dispatch cycle (`I1` sees `I0`'s newly allocated physical destination!).
  2. **`phys_regfile.v`:** 64 × 32-bit physical register file with ready-bit vector (`phys_ready[63:0]`), multi-port read at dispatch/issue, and CDB writeback setting `phys_ready[tag] <= 1`.
  3. **`reservation_station.v`:** `WINDOW_SIZE`-entry instruction window storing `(valid, op_ctrl, fu_type, src1_tag/val/ready, src2_tag/val/ready, dst_phys, rob_idx, seq)`. Performs:
     - **Wakeup:** snoops CDB tags every cycle and latches ready values.
     - **Select:** oldest-ready-first arbiter dispatching up to `NUM_INT_ALUS` integer ops + 1 FP op + 1 LSU op per cycle.
  4. **`reorder_buffer.v`:** `ROB_SIZE`-entry circular FIFO storing `(valid, done, pc, is_branch, is_store, dst_arch_id, dst_phys, prev_phys, result)`. Commits up to **2 completed head entries in strict program order** per cycle, freeing `prev_phys` back to the free list ONLY when the instruction retires! Flushes younger entries and restores `spec_rat <= arch_rat` on branch misprediction.
  5. **`superscalar_cpu_m3.v`:** Top-level Policy C processor integrating fetch/decode → rename/alloc → RS/ROB → parallel FUs → CDB broadcast → in-order ROB commit, exposing all M4 counters (`rename_count`, `war_eliminated`, `waw_eliminated`, `rob_full_stalls`, `rs_full_stalls`, FU busy cycles, CPI/IPC).

## 3. Mandatory M3 Verification Targets (Golden ISS Parity)

| Benchmark | Config | Expected Scheduling / Correctness Target |
|---|---|---|
| `sheet4_q1_dep12.hex` | `NUM_INT_ALUS=2, UNIT_LATENCY_MODE=1` | **5-cycle** core ALU schedule matching `Sheet 4 Notes.pdf` p. 2 (vs 7 cyc in-order); golden IRF/FRF match |
| `sheet4_q2_rename8_before.hex` | `NUM_INT_ALUS=4, UNIT_LATENCY_MODE=1` | Hardware renaming eliminates `R7` WAW/WAR and `R4`(course `R0`) WAR → **3-cycle** core ALU schedule matching `Sheet 4 Notes.pdf` p. 3 (vs 5 cyc without renaming)! |
| `bubble_sort_lec_unrenamed.hex` | `NUM_INT_ALUS=2, UNIT_LATENCY_MODE=0` | Hardware renaming eliminates Slide 21 BB1 `R3` WAW/WAR automatically; matches `[1,3,7,12,19,42,55,88]`, `R5=16` |
| `array64_{plain,unroll2,unroll4}.hex` | `NUM_INT_ALUS=2, UNIT_LATENCY_MODE=0` | Bit-exact 64-element final memory across all 3 variants + M4 speedup comparison vs M1/M2 |
| `policy_b_mixed_latency.hex` | `NUM_INT_ALUS=2, UNIT_LATENCY_MODE=0` | Proves out-of-order execution/completion **AND strict in-order ROB commit** |
| Random instruction test | `NUM_INT_ALUS=2` | Automated Python generator comparing randomized programs against `asm_and_sim.py` ISS |
