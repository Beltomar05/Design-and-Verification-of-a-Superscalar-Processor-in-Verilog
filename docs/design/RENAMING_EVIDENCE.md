# Register Renaming Evidence (Milestone 3)

All tables come from RTL simulation traces produced by
`SHARED_Mandatory_Test_Programs/regression/pipetable.py`. Each traced run also
matched the golden ISS. Full tables and per-cycle CSVs are in
`M4_Evaluation_Demo_and_Report/outputs/cycle_tables/sheet4_q2_rename8_before.md`.

## Test program: Sheet 4 Q2 (8 instructions), `sheet4_q2_rename8_before.s`

Course register R0 is writable in the sheet, so it is mapped to R4 (see
`SHARED_Mandatory_Test_Programs/SHEET4_RENAMING_TEST.md`). The program starts with
a 6-instruction prologue that loads R1, R2, R3, R4 and R10 through R15.

| # | Instruction | Reads | Writes | Dependences on earlier instructions |
|---|---|---|---|---|
| I1 | `ADDI R5, R1, 3` | R1 | R5 | — |
| I2 | `ADDI R7, R5, 1` | R5 | R7 | RAW R5 (I1) |
| I3 | `ADD R8, R4, R7` | R4, R7 | R8 | RAW R7 (I2) |
| I4 | `MULI R7, R3, 2` | R3 | R7 | **WAW R7 (I2), WAR R7 (I3)** |
| I5 | `ADDI R11, R1, 7` | R1 | R11 | — |
| I6 | `ADD R12, R11, R10` | R11, R10 | R12 | RAW R11 (I5) |
| I7 | `ADD R6, R12, R7` | R12, R7 | R6 | RAW R12 (I6), RAW R7 (I4) |
| I8 | `ADDI R4, R2, 66` | R2 | R4 | **WAR R4 (I3)** |

## After hardware renaming (Policy C, unit latency, 4 integer ALUs)

Configuration `Cu_alu4`. The renaming column is printed by the RTL itself at dispatch.

| Instruction | New physical destination (previous mapping) | Dispatch | Issue (unit) | Commit | Effect |
|---|---|---|---|---|---|
| I1 `ADDI R5, R1, 3` | R5 → P38 (old P5) | 5 | 6 (ALU0) | 10 | |
| I2 `ADDI R7, R5, 1` | R7 → P39 (old P7) | 5 | 7 (ALU0) | 11 | RAW on I1 kept (P38) |
| I3 `ADD R8, R4, R7` | R8 → P15 (old P8) | 6 | 8 (ALU0) | 11 | reads R7 = **P39** |
| I4 `MULI R7, R3, 2` | R7 → **P40** (old P39) | 6 | **7 (ALU1)** | 12 | **WAW with I2 and WAR with I3 removed: I4 issues before I3** |
| I5 `ADDI R11, R1, 7` | R11 → P1 (old P11) | 7 | 8 (ALU1) | 12 | |
| I6 `ADD R12, R11, R10` | R12 → P41 (old P12) | 7 | 9 (ALU0) | 13 | |
| I7 `ADD R6, R12, R7` | R6 → P2 (old P6) | 8 | 10 (ALU0) | 13 | reads R7 = **P40** (I4's value) |
| I8 `ADDI R4, R2, 66` | R4 → **P42** (old P36) | 8 | **9 (ALU1)** | 14 | **WAR with I3 removed: I8 issues before I7** |

The physical registers recycled here (P15, P1, P2) are mappings freed when the
prologue instructions that replaced them committed.

**Without renaming (Policy B, unit latency, `Bu`)** the same eight instructions
issue strictly in order: I1 7, I2 8, I3 and I4 9, I5 10, I6 11, I7 and I8 12.
I4 can never go before I3, and I8 never before I7. The I1–I8 span is 6 cycles
for B and 5 cycles for C (cycles 6–10), even though in both machines the loads
of the prologue arrive at only one per cycle.

| | Policy B (no renaming) | Policy C (renaming) |
|---|---|---|
| I1 → I8 issue span | 6 cycles | 5 cycles |
| instructions issued before an older instruction | 0 | 4 (I1, I2 overtake the last prologue loads; I4 overtakes I3; I8 overtakes I7) |
| instructions completed before an older instruction | 0 | 4 |

**About the course's 3-cycle answer.** Two things keep the measured span above 3
cycles. First, in this benchmark the operands come from five loads through the single
load/store unit, one per cycle (R4 arrives in cycle 7, R10 in cycle 8). Second, and more
fundamental, the front end renames only 2 instructions per cycle, so the last pair (I7, I8)
cannot enter the window before the fourth dispatch cycle. The sheet assumes every
instruction is in the window at cycle 1.

The preloaded run removes the first effect (registers already hold the operands, see
`SHARED_Mandatory_Test_Programs/SHEET4_RENAMING_TEST.md` section 7): Policy C with 4 ALUs
issues I1-I8 in **5 cycles** (3-7) against **6** for Policy B. I4 still issues before I3 and
I8 before I7. The remaining gap to 3 cycles is the 2-wide front end.

## Correctness evidence

* Final architectural state of `sheet4_q2_rename8_before` on every configuration
  (S, A, B, Au, Bu, C, Cu and all sweeps) equals the golden ISS: R5 = 7, R7 = 10,
  R8 = 108, R11 = 11, R12 = 31, R6 = 41, R4 = 76. Memory is unchanged.
* The software-renamed version `sheet4_q2_rename8_after` gives the same values for
  the logical destinations (R13 = 10 holds the new R7, R14 = 76 the new R4).
* Bubble sort (`bubble_sort_lec_unrenamed`, Lecture 4 BB1 with the R3 WAW/WAR)
  runs in 494 cycles on Policy C, the same as the hand-renamed version: hardware
  renaming removes the false dependences automatically. Both sort the array to
  `[1, 3, 7, 12, 19, 42, 55, 88]`.
* Counter `renamed` (dump `P` lines) = 14: every instruction with a destination
  was given a new physical register. (The `war_removed` / `waw_removed`
  counters are partial: they only see WAR inside one dispatch pair and WAW
  against a destination still being computed, so the trace above is the
  evidence to use.)
* Logs: `M3_Register_Renaming_and_Out_of_Order/outputs/simulation/m3_sim_results.log`
  and `regress.py` output. Golden model comparison: **PASS**.
