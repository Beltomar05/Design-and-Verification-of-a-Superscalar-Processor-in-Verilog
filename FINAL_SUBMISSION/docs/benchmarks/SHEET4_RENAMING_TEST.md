# Mandatory Test 2 — Sheet 4 Question 2 (8-Instruction Register Renaming Test)

**Authoritative sources:** `course_sheet_programs/Sheet4.pdf` (p. 1, Q2) and `course_sheet_programs/Sheet 4 Notes.pdf` (pp. 2–3).  
**Assembled benchmarks:** [`benchmarks/sheet4_q2_rename8_before.hex`](benchmarks/sheet4_q2_rename8_before.hex) and [`benchmarks/sheet4_q2_rename8_after.hex`](benchmarks/sheet4_q2_rename8_after.hex).

## 1. Specified Course-Sheet Machine Model
- **4 Integer ALUs** (`I ALU 1` – `I ALU 4`) — dedicated scheduling configuration (`NUM_INT_ALUS=4` in M3!).
- **1-cycle latency** per instruction (unit-latency scheduling exercise).
- Out-of-order issue with and without register renaming.

## 2. Exact 8-Instruction Program (Verbatim from `Sheet4.pdf` p. 1)

| # | Before Renaming (Course) | After Renaming (`Sheet 4 Notes.pdf` p. 3) | Rename Change |
|---|---|---|---|
| I1 | `R5  <- R1 + 3` | `R5  <- R1 + 3` | — |
| I2 | `R7  <- R5 + 1` | `R7  <- R5 + 1` | — |
| I3 | `R8  <- R0 + R7` | `R8  <- R0 + R7` | — |
| I4 | `R7  <- R3 * 2` | **`R13 <- R3 * 2`** | Second write to `R7` renamed to `R13` |
| I5 | `R11 <- R1 + 7` | `R11 <- R1 + 7` | — |
| I6 | `R12 <- R11 + R10` | `R12 <- R11 + R10` | — |
| I7 | `R6  <- R12 + R7` | **`R6  <- R12 + R13`** | Reads renamed `R13` instead of `R7` |
| I8 | `R0  <- R2 + 66` | **`R14 <- R2 + 66`** | Write to `R0` renamed to `R14` |

## 3. Complete Dependency Analysis (`Sheet 4 Notes.pdf` pp. 2–3)

### Before Renaming
| Type | Edges | Register | Notes |
|---|---|---|---|
| **RAW** | `I1 -> I2` | `R5` | True dependency |
| **RAW** | `I2 -> I3` | `R7` | True dependency (older `R7`) |
| **RAW** | `I5 -> I6` | `R11` | True dependency |
| **RAW** | `I6 -> I7` | `R12` | True dependency |
| **RAW** | `I4 -> I7` | `R7` | True dependency (most recent write `I4`, **not** `I2`!) |
| **WAR** | `(I3, I4)` | `R7` | `I3` reads `R7`, then `I4` overwrites `R7` |
| **WAR** | `(I3, I8)` | `R0` | `I3` reads `R0`, then `I8` overwrites `R0` |
| **WAW** | `(I2, I4)` | `R7` | Both `I2` and `I4` write `R7` |

### After Renaming (`R7 -> R13` at I4, `R0 -> R14` at I8)
- **Remaining dependencies (true RAW only):** `I1 -> I2 -> I3`, `I4 -> I7`, and `I5 -> I6 -> I7`.
- **WAR eliminated:** `(I3, I4)` and `(I3, I8)` gone.
- **WAW eliminated:** `(I2, I4)` gone.

## 4. Reference Execution Schedules (4 Integer ALUs, 1-Cycle Latency)

### Before Renaming (Out-of-Order Constrained by WAR & WAW) — **5 Cycles**
*(Derived from dependencies above: `I4` must wait for `I2` [WAW] & `I3` [WAR]; `I8` must wait for `I3` [WAR on `R0`].)*

| Cycle | ALU 1 | ALU 2 | ALU 3 | ALU 4 | Reason |
|---:|---|---|---|---|---|
| 1 | `I1` | `I5` | — | — | `I4` blocked by WAR(`I3`)/WAW(`I2`); `I8` blocked by WAR(`I3`) |
| 2 | `I2` | `I6` | — | — | `I1`, `I5` done |
| 3 | `I3` | — | — | — | `I2` done; `I4` & `I8` wait for `I3` to read `R7`/`R0` |
| 4 | `I4` | `I8` | — | — | `I3` done, so `I4` and `I8` can execute |
| 5 | `I7` | — | — | — | `I4` (`R7`) & `I6` (`R12`) both done |

### After Renaming (Matches `Sheet 4 Notes.pdf` p. 3 Exactly) — **3 Cycles**
| Cycle | ALU 1 | ALU 2 | ALU 3 | ALU 4 |
|---:|---|---|---|---|
| 1 | `I1` | `I4` | `I5` | `I8` |
| 2 | `I2` | `I6` | — | — |
| 3 | `I3` | `I7` | — | — |

Critical paths `I1 -> I2 -> I3` and `I5 -> I6 -> I7` are both length 3 — optimal **40% cycle reduction** (5 → 3 cycles, **1.67× speedup**).

## 5. `ECE447-RISC32` ISA Compatibility Mapping (Verified M1 RTL Untouched!)

Because our verified `regfile_int.v` hardwires **`R0 = 0`**, while Sheet 4 Q2 treats `R0` as a writable register (`I3` reads `R0`, `I8` writes `R0`):
- **Logical mapping:** Course writable `R0` → **`R4`** (unused in Q2).
- All other registers (`R1, R2, R3, R5, R6, R7, R8, R10, R11, R12`) and renamed destinations (`R13`, `R14`) map **1-to-1 verbatim**!
- Prologue uses `R15` (unused in Q2) as base pointer to load initial values from DMEM word 200+.

## 6. Verified Golden ISS Output (`scripts/build_benchmarks.py`)

- **Initial state:** `R1=4, R2=10, R3=5, R4=100` *(course `R0`)*, `R10=20`
- **Program size:** 15 words each (6-word prologue + 8 body instrs + `HALT`), **14 instructions retired**
- **Before renaming final IRF:** `R5=7, R7=10, R8=108, R11=11, R12=31, R6=41, R4=76` *(course `R0`)*
- **After renaming final IRF:**  `R5=7, R7=8` *(older preserved)*, `R8=108, R13=10` *(latest `R7`)*, `R11=11, R12=31, R6=41, R4=100` *(older preserved)*, `R14=76` *(latest course `R0`)*
- **Architectural equivalence:** Every final logical destination matches identically!

## 7. Measured on the RTL, timed the course way (operands ready at cycle 1)

`programs/preloaded/sheet4_q2_rename8_before_preload.s`, unit latency. Tables:
`M4_Evaluation_Demo_and_Report/outputs/cycle_tables/sheet4_q2_rename8_before_preload.md`.

| Machine | I1-I8 issue cycles | span | Sheet answer |
|---|---|---|---|
| Policy B, no renaming (`Bu`, 2 ALUs, in-order) | 2-7 | **6 cycles** | 5 before renaming (OoO, 4 ALUs) |
| Policy C, hardware renaming (`Cu_alu4`, 4 ALUs) | 3-7 | **5 cycles** | 3 after renaming |

In Policy C, I4 (`MULI R7`) issues in cycle 4, before I3 (cycle 5), and I8 (`ADDI R4`)
in cycle 6, before I7 (cycle 7): the WAW and WAR hazards on R7 and the WAR on R4 are
gone, because I4 and I8 got new physical registers (P35 and P39). The sheet's 3 cycles
assumes all 8 instructions are in the window at once; with 2 instructions renamed per
cycle, I7 and I8 only arrive in cycle 5, so 5 cycles is the floor for this front end.
