# Array Loop Benchmark (`x[i] = x[i] + s`) — Plain, Unrolled ×2, Unrolled ×4

**Authoritative sources:** `course_sheet_programs/Sheet4.pdf` (pp. 3–4, Q4), `Sheet 4 Notes_Part 2.pdf` (pp. 4–9), and `5_6-VLIW Processors.pdf` (Slides 7–30).  
**Assembled benchmarks:** [`benchmarks/array64_plain.hex`](benchmarks/array64_plain.hex), [`benchmarks/array64_unroll2.hex`](benchmarks/array64_unroll2.hex), [`benchmarks/array64_unroll4.hex`](benchmarks/array64_unroll4.hex).

> **CRITICAL DISTINCTION:** VLIW static schedule cycle counts below are **NOT** superscalar dynamic execution results. Actual superscalar cycles, CPI, IPC, and speedup must be measured separately on our M1/M2/M3 Verilog processors!

## 1. Course VLIW Reference Results (Static Compiler Scheduling — Reference Only)

### Sheet 4 Question 4 (`600` Double-Word Elements, 5-Slot VLIW: `2 Mem, 2 FP, 1 Int/Br`, `LDD=+1, ADF=+2, Int=+0`)
| Version | Unroll Order | Iterations | Cycles/Iter | Total VLIW Cycles | Cycles/Elem | Source |
|---|---:|---:|---:|---:|---:|---|
| Rolled (plain) | 1 | 600 | 6 | 3,600 | 6.00 | `Sheet 4 Notes_Part 2.pdf` p. 9 |
| Unrolled ×2 (renamed `F0/F4, F6/F8`) | 2 | 300 | 6 | 1,800 | 3.00 | `Sheet 4 Notes_Part 2.pdf` pp. 7, 9 |
| Unrolled ×4 (renamed `F0/F4 .. F14/F16`) | 4 | 150 | 7 | 1,050 | 1.75 | `Sheet 4 Notes_Part 2.pdf` pp. 8, 9 |

### VLIW Lecture Slides (`960` Elements — `5_6-VLIW Processors.pdf` Slides 7–28)
- Plain: `960 × 6 = 5,760` cyc (Slides 7–11)
- Unrolled ×2: `480 × 6 = 2,880` cyc (Slides 13–16)
- Unrolled ×3: `320 × 7 = 2,240` cyc (Slides 17–20)
- Unrolled ×6 *(Slide 21 heading typo says "8", body/Slides 22–24 are ×6)*: `160 × 8 = 1,280` cyc
- Unrolled ×8: `120 × 9 = 1,080` cyc (Slides 25–28)

## 2. Project `ECE447-RISC32` 64-Element Benchmark Implementations

- **Array:** 64 IEEE-754 binary32 floats (`64 × 4B = 256B`, DMEM words `0..63`): `x[i] = (i + 1) * 0.5` (`0.5, 1.0, ..., 32.0`)
- **Scalar `s`:** `2.5` (stored at DMEM word `200`, byte addr `800`, loaded into `F2`)
- **Downward traversal:** `R1` starts at `252` (`&x[63]`) and terminates via **`BGEZ R1, LOOP`**, matching Sheet 4 Q4 & VLIW lecture!
- **Register-limit note for ×4:** `ECE447-RISC32` provides 16 FP registers (`F0..F15`), so Q4's `F16` is mapped to **`F15`** (`F0/F4`, `F6/F8`, `F10/F12`, `F14/F15`).

### Golden ISS Verification Summary (`scripts/build_benchmarks.py`)
All 3 variants produce **bit-for-bit identical 64-element final memory** (`x[0] = 3.0`, ..., `x[63] = 34.5`):

| Variant | IMEM Words | Loop Iters | Dynamic Instrs Retired | Loop Branches (Taken) | Overhead Saved vs Plain |
|---|---:|---:|---:|---:|---:|
| `array64_plain.hex` | 9 | 64 | **323** | 64 (63) | baseline |
| `array64_unroll2.hex` | 12 | 32 | **259** | 32 (31) | **−64 instrs (−19.8%)** |
| `array64_unroll4.hex` | 18 | 16 | **227** | 16 (15) | **−96 instrs (−29.7%)** |

*(Dynamic instruction count drops strictly because `ADDI R1` and `BGEZ` run 64 → 32 → 16 times; actual superscalar cycle/CPI/IPC/speedup results will be measured in M2–M4 RTL simulation!)*
