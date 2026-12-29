# Milestone 3 — Register Renaming and Out-of-Order Issue (Policy C)

**Status:** implemented and verified in RTL simulation (Icarus Verilog 12.0).
Every benchmark, directed test and random program matches the golden ISS
(`M1_Specification_and_Scalar_Baseline/outputs/scripts/asm_and_sim.py`) on every
configuration. See **Verification** below for the counts and how to rerun them.

## Files

| File | Purpose |
|---|---|
| `rtl/superscalar_cpu_m3.v` | Policy C core: rename, reservation stations, ROB, commit, recovery, counters |
| `rtl/fetch_m3.v` | 2-wide fetch with an 8-entry instruction queue and static prediction |
| `rtl/fp_pipe_m3.v` | Pipelined FP unit around the M1 `alu_fp` (latency 3, or 1 in unit-latency mode) |
| `scripts/make_eda_m3.py` | Builds the EDA Playground bundle (`simulation/eda_playground_m3_*.v`) |
| `simulation/m3_sim_results.log` | Output of the M3 bundle: 23 programs × 2 configurations, all PASS |

**Reused unchanged:** M1 `decoder.v` (×2), `alu_int.v` (× NUM_INT_ALUS), `alu_fp.v`,
`dmem.v`, `ece447_defs.vh`; M2 `imem_dual.v`. No frozen M1 file was modified.

## Parameters

| Parameter | Default | Tested values | Meaning |
|---|---|---|---|
| `NUM_INT_ALUS` | 2 | 1, 2, 4 | integer ALUs (branches execute on any ALU) |
| `WINDOW_SIZE` | 8 | 4, 8, 16 | integer reservation-station entries (FP RS = WINDOW/2, load/store queue = WINDOW) |
| `ROB_SIZE` | 16 | 8, 16, 32 | reorder-buffer entries; physical registers = 32 + ROB_SIZE |
| `UNIT_LATENCY_MODE` | 0 | 0, 1 | 0: ALU 1, load 2, FP 3 cycles. 1: every unit 1 cycle (Sheet 4 model) |
| `BTFN` | 1 | 0, 1 | 1: backward-taken / forward-not-taken prediction. 0: always not-taken |

## Block diagram

```
 imem_dual ─► fetch_m3 (2/cycle, BTFN, JMP redirected) ─► [fetch queue, 8]
                                                              │
                          2 × M1 decoder ◄────────────────────┘
                                │
             Rename / dispatch (2 per cycle, in order)
             RAT[32] → physical tag, free-list bitmap, ROB allocate
        ┌───────────────┬───────────────┬────────────────┐
        ▼               ▼               ▼                ▼
   INT RS (WINDOW)  FP RS (WINDOW/2)  LSQ FIFO (WINDOW)   ROB (ROB_SIZE)
   wakeup + oldest  wakeup + oldest   in-order head      done / mispredict / next-PC
   ready select     ready select
        │               │               │
        ▼               ▼               ▼
   ALU0..ALUn       fp_pipe_m3      LSU E1 ─► store queue (memory written at commit)
   (M1 alu_int)    (M1 alu_fp)      E2 (load data)
        └──────────── result buses ──► physical register file + bypass
                                                       │
                     Commit (2 per cycle, in order) ◄──┘
                     CRAT update, free old register, store → dmem,
                     mispredicted branch → flush
```

## How each mechanism works

**Register renaming.** Architectural IDs are the decoder's unified 5-bit
`{is_fp, idx}` (0–15 = R0–R15, 16–31 = F0–F15). `rat` maps each to a physical
register. Every instruction with a destination gets a fresh physical register at
dispatch, so a later write can never disturb an earlier read (WAR) or an earlier
write (WAW). Only true RAW dependences remain, as physical tags. R0 is never
renamed: it is permanently P0, which is never allocated and always reads 0.
F0 is an ordinary renamed register. With 32 + ROB_SIZE physical registers a free
register always exists for every ROB entry.

**Two renames in one cycle.** Slot 1 reads slot 0's new register when it uses
slot 0's destination (intra-group RAW). When both write the same register,
slot 1 records slot 0's new register as its previous mapping (intra-group WAW).

**Wakeup and select.** Each reservation-station entry holds its two source tags
and ready bits. A producer broadcasts its tag one cycle before its value reaches
the result buses: ALUs in their issue cycle, the FPU in stage LAT−1, loads when
they leave E1. A dependant therefore issues exactly when the value arrives on the
bypass network, so dependent ALU operations run back to back. Each cycle the
NUM_INT_ALUS oldest ready integer entries are selected, by distance from the ROB
head, plus the oldest ready FP entry and the head of the load/store queue.

**In-order commit (ROB).** Up to two finished instructions leave the ROB head per
cycle. A commit copies the new mapping into the committed map `crat` and frees
the previous physical register. Results are written to the physical register file
as soon as they are computed (out-of-order completion), but they become
architectural only at commit.

**Memory.** Loads and stores issue in program order, one per cycle. A store
computes its address and data in E1 into the store queue. Memory is written only
when the store commits, so wrong-path stores never reach memory. A load in E1
reads memory and takes the youngest matching store-queue entry if there is one
(store-to-load forwarding). The M1 `dmem` has a single address port, so a store
does not commit in a cycle in which a load is reading.

**Branches and recovery.** `fetch_m3` predicts backward branches taken and
forward branches not taken, and redirects JMP immediately. Branches execute on
any ALU and record "mispredicted" and the correct next PC in the ROB. As soon as
a mispredicted branch executes, fetch is redirected to the correct path and
dispatch pauses. An older mispredicted branch found later takes over the redirect.
When the branch reaches the ROB head the back end is flushed in one cycle:
RAT := CRAT, free list := committed free list, and all queues and units are
cleared. A HALT commits only at the ROB head, so a HALT on a wrong path never
stops the machine (`test_10`, random tests).

## Verification

* `python SHARED_Mandatory_Test_Programs/regression/regress.py -s all -c all`
  runs 123 programs (9 benchmarks, 14 directed tests, 100 random programs) on 15
  configurations, including every Policy C sweep point. **1845/1845 PASS.**
  Each run compares all 32 architectural registers (read through the committed
  map), every data-memory word and the instruction count with the golden ISS.
* An extra 300 longer random programs (`gen_random.py --seed 2026 --len 300`)
  passed on all 9 Policy C configurations: **2700/2700 PASS.**
* EDA Playground bundle: `simulation/eda_playground_m3_design.v` (69,120 characters)
  plus `eda_playground_m3_testbench.v` (36,770 characters). Icarus Verilog 12.0,
  `-Wall -g2012`. Result: **23/23 programs PASS on both configurations**
  (`simulation/m3_sim_results.log`).
* Verilator `--lint-only -Wall` shows no warnings except width and unused-signal
  ones, and Yosys infers no latches.
* Evidence that WAR and WAW are removed: `RENAMING_EVIDENCE.md`.

## Known limitations

* Static prediction only, and recovery happens at commit (fetch is redirected
  early, but the back end waits for the branch to reach the ROB head).
* Memory operations issue in order: a load cannot pass an older store.
* Policy C has a longer pipeline than M2 (fetch queue, dispatch, issue, commit).
  On very short programs this start-up cost makes it slower than Policy B (for
  example Sheet 4 Q1: 26 vs 19 cycles). See the M4 results.
