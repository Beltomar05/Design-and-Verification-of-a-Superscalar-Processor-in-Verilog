# Mandatory Test 1 — Sheet 4 Question 1 (12-Instruction Dependency Test)

**Authoritative sources:** `course_sheet_programs/Sheet4.pdf` (p. 1, Q1) and `course_sheet_programs/Sheet 4 Notes.pdf` (pp. 1–2).  
**Assembled benchmark:** [`benchmarks/sheet4_q1_dep12.hex`](benchmarks/sheet4_q1_dep12.hex) (golden ISS verified in [`benchmarks/benchmarks_golden.json`](benchmarks/benchmarks_golden.json)).

## 1. Specified Course-Sheet Machine Model
- **2 Integer ALUs** (`I ALU 1`, `I ALU 2`)
- **1 Floating-Point ALU** (`FP ALU`)
- **1-cycle latency** per instruction (unit-latency scheduling exercise — see `COURSE_LATENCY_ASSUMPTIONS.md`!)

## 2. Exact 12-Instruction Program (Verbatim from `Sheet4.pdf` p. 1)

| # | Course Instruction | Type / FU | Reads | Writes |
|---|---|---|---|---|
| I1 | `R4  <- R4 + R7` | Integer | `R4`, `R7` | `R4` |
| I2 | `R5  <- R14 f+ R11` | FP | `R14`, `R11` | `R5` |
| I3 | `R2  <- R4 * 2` | Integer | `R4` | `R2` |
| I4 | `R0  <- R2 - 3` | Integer | `R2` | `R0` |
| I5 | `R10 <- R5 f+ R7` | FP | `R5`, `R7` | `R10` |
| I6 | `R3  <- R4 - 5` | Integer | `R4` | `R3` |
| I7 | `R15 <- R3 + R1` | Integer | `R3`, `R1` | `R15` |
| I8 | `R12 <- R10 f* R5` | FP | `R10`, `R5` | `R12` |
| I9 | `R16 <- R15 + R9` | Integer | `R15`, `R9` | `R16` |
| I10 | `R6  <- R16 + R9` | Integer | `R16`, `R9` | `R6` |
| I11 | `R8  <- R14 + 8` | Integer | `R14` | `R8` |
| I12 | `R20 <- R8 - 1` | Integer | `R8` | `R20` |

## 3. Complete Dependency Analysis (`Sheet 4 Notes.pdf` p. 1)

### RAW (True Data Dependencies) — 8 Registers / 10 Edges
| Register | Producer -> Consumer(s) |
|---|---|
| `R4` | `I1 -> I3`, `I1 -> I6` |
| `R5` | `I2 -> I5`, `I2 -> I8` |
| `R2` | `I3 -> I4` |
| `R10` | `I5 -> I8` |
| `R3` | `I6 -> I7` |
| `R15` | `I7 -> I9` |
| `R16` | `I9 -> I10` |
| `R8` | `I11 -> I12` |

- **WAR (Anti-Dependencies):** **None** — no register read by an earlier instruction is written by a later instruction.
- **WAW (Output Dependencies):** **None** — all 12 destinations (`R4, R5, R2, R0, R10, R3, R15, R12, R16, R6, R8, R20`) are distinct.

## 4. Reference Execution Tables (`Sheet 4 Notes.pdf` p. 2 — 1-Cycle Latency)

### Part (b): In-Order Issue — **7 Cycles**
| Cycle | I ALU 1 | I ALU 2 | FP ALU | Why Next Instruction Stalls |
|---:|---|---|---|---|
| 1 | `I1` | — | `I2` | `I3` needs `R4` from `I1` (blocks all behind) |
| 2 | `I3` | — | — | `I4` needs `R2` from `I3` |
| 3 | `I4` | `I6` | `I5` | `I7` needs `R3` from `I6` |
| 4 | `I7` | — | `I8` | `I9` needs `R15` from `I7` |
| 5 | `I9` | — | — | `I10` needs `R16` from `I9` |
| 6 | `I10` | `I11` | — | `I12` needs `R8` from `I11` |
| 7 | `I12` | — | — | Complete |

### Part (c): Out-of-Order Issue — **5 Cycles**
| Cycle | I ALU 1 | I ALU 2 | FP ALU | Notes |
|---:|---|---|---|---|
| 1 | `I1` | `I11` | `I2` | `I11` is independent and jumps ahead |
| 2 | `I3` | `I6` | `I5` | `I12` is ready but both Int ALUs are busy |
| 3 | `I4` | `I7` | `I8` | `I8` needs `I5` and `I2`, both complete |
| 4 | `I9` | `I12` | — | `I12` executes once an Int ALU opens |
| 5 | `I10` | — | — | Complete |

## 5. `ECE447-RISC32` ISA Compatibility Mapping (Verified M1 RTL Untouched!)

Three raw Q1 details differ from `ECE447-RISC32`:
1. `I4` writes `R0` (hardwired `0` in `regfile_int.v`).
2. `I9`, `I10`, `I12` reference `R16`/`R20` (outside 16-entry `R0..R15`).
3. FP instructions (`I2, I5, I8`) share integer register names (`R5, R10, R12, R14, R11, R7`).

**Exact Bijective Mapping (zero extra dependencies, zero `R0` writes):**
- **Integer bank:** `R0 -> R5`, `R16 -> R10`, `R20 -> R12`; all others unchanged (`R1, R2, R3, R4, R6, R7, R8, R9, R14, R15`). `R13` is unused and reserved solely for the testbench/prologue memory base pointer.
- **FP bank:** `R5 -> F5`, `R10 -> F10`, `R12 -> F12`, `R14 -> F14`, `R11 -> F11`, `R7 -> F7`. (`R7` and `R14` are read-only in Q1, so splitting Int/FP banks introduces zero dependency changes.)

## 6. Verified Golden ISS Output (`scripts/build_benchmarks.py`)

- **Initial state:** `R1=10, R4=6, R7=3, R9=5, R14=20`; `F7=2.5, F11=4.0, F14=1.5`
- **Program size:** 22 words (incl. 9-word prologue + `HALT`), **21 instructions retired**
- **Expected final Integer registers:**
  - `R4=9`, `R2=18`, `R5=15` *(course `R0`)*, `R3=4`, `R15=14`, `R10=19` *(course `R16`)*, `R6=24`, `R8=28`, `R12=27` *(course `R20`)*
  - Unchanged inputs: `R1=10, R7=3, R9=5, R14=20`
- **Expected final FP registers (exact IEEE-754 binary32):**
  - `F5=5.5` (`0x40B00000`), `F10=8.0` (`0x41000000`), `F12=44.0` (`0x42300000`)
  - Unchanged inputs: `F7=2.5` (`0x40200000`), `F11=4.0` (`0x40800000`), `F14=1.5` (`0x3FC00000`)

## 7. Measured on the RTL, timed the course way (operands ready at cycle 1)

`programs/preloaded/sheet4_q1_dep12_preload.s` is the same program. The golden ISS runs the
load prologue, the RTL starts at I1 with the registers already holding those values (see
`.preload` in `regression/regress.py`). Unit latency, 2 integer ALUs, 1 FP ALU. Tables:
`M4_Evaluation_Demo_and_Report/outputs/cycle_tables/sheet4_q1_dep12_preload.md`.

| Machine | I1 issues | I12 issues | I1-I12 span | Sheet answer |
|---|---|---|---|---|
| Policy A (in-order, `Au`) | 2 | 9 | **8 cycles** | 7 (b) |
| Policy B (in-order, `Bu`) | 2 | 9 | **8 cycles** | 7 (b) |
| Policy C (out-of-order, `Cu`) | 3 | 9 | **7 cycles** | 5 (c) |

Why the RTL does not reach the sheet's numbers:

* **In-order, 8 vs 7.** In the sheet's cycle 3, I4, I6 and I5 issue together: three
  instructions in one cycle. This machine issues at most 2 per cycle, so I6 moves to the
  next cycle.
* **Out-of-order, 7 vs 5.** The sheet assumes all 12 instructions are in the window at
  cycle 1, so the independent I11 can start at cycle 1. A 2-wide front end fetches and
  renames 2 instructions per cycle: I11 and I12 only enter the window in cycle 7
  (dispatch pairs: I1-I2 in 2, I3-I4 in 3, ... I11-I12 in 7). Out-of-order issue can only
  pick from what has been fetched. Inside the window C does reorder (I6 issues in cycle 5
  together with I4, ahead of the in-order position), but the critical path
  I1 -> I6 -> I7 -> I9 -> I10 plus the late arrival of I11/I12 sets 7 cycles.
* The 5-cycle answer needs a front end at least as wide as the program (or a
  pre-filled window). This is a fetch-bandwidth limit, not a dependency-checking error;
  the final register values match the golden ISS on every policy.
