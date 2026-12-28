# Course Latency Assumptions, Policy B Mixed-Latency Test & Performance Formulas

## 1. Course-Sheet Latencies vs Our Implementation Decisions

| Model / Source | Integer ALU | FP ALU | Load / Store | Store / Commit | Status |
|---|---:|---:|---:|---|---|
| **Sheet 4 Q1 & Q2** (`Sheet4.pdf` p. 1) | 1 cyc | 1 cyc | — | 1 cyc | Idealized course scheduling exercise |
| **Sheet 4 Q3** (`Sheet4.pdf` pp. 2–3) | `G`=1, `Add`=2, `Mul`=3 | — | `L`=1 | 2 dynamic `S` units | Separate shared-FU exercise (NOT baseline) |
| **Sheet 4 Q4 / VLIW** (`Sheet4.pdf` p. 3) | 1 cyc (`+0`) | 3 cyc (`+2`) | `LDD`=2 cyc (`+1`) | 2 mem slots | Static VLIW compiler model |
| **Lecture 4 Policies A/B/C** (`4-SuperScalar` p. 32) | 1 cyc | 2 cyc (`F10,F11`) | — | 2 WB units | Textbook policy illustration |
| **Our M2/M3 RTL Decision (`UNIT_LATENCY_MODE=0`)** | **1 cyc** | **3 cyc** (`FP1..FP3`, II=1) | **2 cyc** (`LSU1..LSU2`, II=1) | Multi-port WB / ROB | **Project implementation decision** (NOT mandated by sheet) |
| **Our M2/M3 Verification Mode (`UNIT_LATENCY_MODE=1`)** | **1 cyc** | **1 cyc** | **1 cyc** | Same-cycle WB | Optional mode to reproduce Sheet 4 Q1's exact **7/5-cyc** tables |

> *Explicit disclosure:* The chosen realistic latencies (`Int=1, LSU=2, FP=3`) are **architectural implementation decisions** documented to expose genuine out-of-order completion differences between Policy A, Policy B, and Policy C. They match the VLIW lecture latency ratios while remaining distinct from Sheet 4 Q1's 1-cycle idealized exercise.

---

## 2. Dedicated Policy B Verification — Mixed-Latency Test

**Assembled benchmark:** [`benchmarks/policy_b_mixed_latency.hex`](benchmarks/policy_b_mixed_latency.hex)  
**Concept:** Inspired by `4-SuperScalar Processors.pdf` Slides 32–39 (separating **issue**, **completion**, and **commit** — per `Sheet 4 Notes.pdf` p. 1).

```asm
FADD F3, F0, F1       # Older, 3-cycle FP ALU  -> 3.75  (issues t, completes t+3)
ADD  R3, R1, R2       # Younger independent, 1-cycle Int ALU -> 14 (completes t+1!)
SUB  R4, R1, R2       # Younger independent, 1-cycle Int ALU -> 6  (completes t+1!)
MUL  R5, R3, R4       # 14 * 6 = 84
FMUL F5, F3, F2       # RAW consumer of F3 -> 11.25 (must wait for FADD!)
FADD F6, F0, F1       # Older write to F6 (3.75)
FLW  F6, 12(R10)      # Younger write to F6 (9.5) -> WAW hazard (Policy B stalls!)
```

### Expected Policy A vs Policy B Behavior (Completion != Commit!)
- **Issue:** starts executing in a functional unit.
- **Completion:** functional unit finishes producing the result.
- **Commit:** result becomes visible in the architectural register file / memory in program order (via ROB in M3; Policy B writes at completion when WAW/WAR-safe).

| Policy | `ADD R3` / `SUB R4` vs Older `FADD F3` | Result |
|---|---|---|
| **Policy A** (`POLICY=0`, in-order issue / in-order completion) | **STALLED** (`stall_inorder_comp > 0`) because `1-cyc < FADD rem_lat (3 cyc)` | Younger ops cannot finish before older `FADD` |
| **Policy B** (`POLICY=1`, in-order issue / out-of-order completion) | **ISSUED & COMPLETED FIRST** ahead of `FADD F3` (`FADD` completes 2 cycles later) | Fewer total cycles, higher IPC; `WAW` on `F6` still stalled so final `F6 = 9.5` is exact! |

**Golden ISS expected results:** `R3=14, R4=6, R5=84`; `F3=3.75, F5=11.25, F6=9.5`.

---

## 3. Official Course Performance Formulas (`2-Computer Performance.pdf`, `sheet1.pdf`, `sheet2.pdf`)

| Metric | Formula | Source |
|---|---|---|
| **Average CPI** | `CPI = Total_Cycles / N_committed`  (weighted: `sum(CPI_i * IC_i) / N`) | `2-Computer Performance.pdf` Slides 2–3, `sheet2.pdf` p. 1 |
| **IPC** | `IPC = N_committed / Total_Cycles = 1 / CPI` | Project PDF Sec. 6 |
| **Execution Time (PET)** | `PET = Total_Cycles * T_clk = (N * CPI) / f_CPU` | `2-Computer Performance.pdf` Slide 2 |
| **MIPS Rate** | `MIPS = f_CPU / (CPI * 10^6)` | `sheet2.pdf` p. 1 |
| **Speedup (vs M1 Scalar)** | `Speedup = PET_M1 / PET_PolicyX = Cycles_M1 / Cycles_PolicyX` *(same `f_CPU`)* | `2-Computer Performance.pdf` Slide 4 |
| **FU Utilization** | `Util(FU) = FU_busy_cycles / Total_Cycles * 100%` | Project PDF Sec. 6 |
| **Amdahl's Law (Enhancement)** | `Speedup_overall = 1 / ((1 - f_enh) + f_enh / S_enh)` | `2-Computer Performance.pdf` Slides 6–7 |
| **Amdahl's Law (Parallel Width `N`)** | `Speedup(N) = 1 / ((1 - f) + f / N)` *(bound as `N -> inf` is `1/(1-f)`)* | `2-Computer Performance.pdf` Slide 8 |

*All project evaluation tables MUST use actual committed instruction counts and actual RTL simulation cycles (never static VLIW counts or idealized sheet estimates).*
