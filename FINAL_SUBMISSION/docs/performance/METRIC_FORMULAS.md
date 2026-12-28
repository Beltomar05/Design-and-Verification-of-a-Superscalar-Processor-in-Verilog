# Performance Metric Formulas (ECE447 Official Reference)

Sources: `ECE447_Project_Specification.pdf` Section 6, `2-Computer Performance.pdf` (Slides 1–12), `sheet1.pdf`, and `sheet2.pdf`.

| Metric | Formula | Units / Notes |
|---|---|---|
| **Average CPI** | `CPI = Total_Cycles / N_committed` *(or weighted `sum(CPI_i * IC_i) / N`)* | Cycles per committed instruction |
| **IPC** | `IPC = N_committed / Total_Cycles = 1 / CPI` | Instructions per cycle (scalar max ≤ 1.0; 2-way max ≤ 2.0) |
| **Program Execution Time (PET)** | `PET = Total_Cycles * T_clk = (N_committed * CPI) / f_CPU` | Seconds (`T_clk = 1 / f_CPU`) |
| **MIPS Rate** | `MIPS = f_CPU / (CPI * 10^6)` | Million instructions per second |
| **Speedup vs M1 Scalar** | `Speedup = PET_M1 / PET_PolicyX = Cycles_M1 / Cycles_PolicyX` | Valid when comparing at identical clock frequency `f_CPU` |
| **Stall Breakdown** | `stall_data_hazard`, `stall_structural`, `stall_branch_flush`, `stall_inorder_comp` | Exact RTL hardware counter values |
| **Functional Unit Utilization** | `Util(FU) = (FU_busy_cycles / Total_Cycles) * 100%` | Tracked per unit (`ALU0`, `ALU1`, `FP_ALU`, `LSU`) |
| **Amdahl's Law (Enhancement)** | `Speedup_overall = 1 / ((1 - f_enh) + f_enh / S_enh)` | Explains diminishing returns when a bottleneck remains serial |
| **Amdahl's Law (Parallel Width `N`)** | `Speedup(N) = 1 / ((1 - f) + f / N)` | Upper bound as `N -> inf` is `1 / (1 - f)` |

> **Reporting Rule:** Use ONLY actual committed instruction counts and actual RTL simulation cycles (never static VLIW schedules or unsimulated estimates).
