# Performance results (Milestone 4)

Every number below comes from an RTL simulation whose final registers and memory matched the golden ISS (`asm_and_sim.py`). Regenerate with `python M4_Evaluation_Demo_and_Report/outputs/scripts/perf.py`.

Latencies: integer ALU 1, load 2, FP 3 cycles (UNIT_LATENCY_MODE = 0). Policy C defaults: 2 integer ALUs, 8-entry window, 16-entry ROB, backward-taken prediction.

![IPC](ipc.png)

![Speed-up](speedup.png)

![Stalls](stalls.png)

![Sweeps](sweeps.png)

## Cycles, IPC and speed-up over M1

| benchmark | instructions | M1 scalar cycles / IPC / speed-up | Policy A cycles / IPC / speed-up | Policy B cycles / IPC / speed-up | Policy C cycles / IPC / speed-up |
|---|---|---|---|---|---|
| sheet4_q1_dep12 | 21 | 26 / 0.808 / 1.00x | 23 / 0.913 / 1.13x | 19 / 1.105 / 1.37x | 26 / 0.808 / 1.00x |
| sheet4_q2_rename8_before | 14 | 19 / 0.737 / 1.00x | 14 / 1.000 / 1.36x | 13 / 1.077 / 1.46x | 16 / 0.875 / 1.19x |
| sheet4_q2_rename8_after | 14 | 19 / 0.737 / 1.00x | 14 / 1.000 / 1.36x | 13 / 1.077 / 1.46x | 16 / 0.875 / 1.19x |
| policy_b_mixed_latency | 15 | 20 / 0.750 / 1.00x | 18 / 0.833 / 1.11x | 17 / 0.882 / 1.18x | 18 / 0.833 / 1.11x |
| bubble_sort_lec_unrenamed | 524 | 740 / 0.708 / 1.00x | 583 / 0.899 / 1.27x | 518 / 1.012 / 1.43x | 494 / 1.061 / 1.50x |
| bubble_sort_lec_renamed | 524 | 740 / 0.708 / 1.00x | 583 / 0.899 / 1.27x | 518 / 1.012 / 1.43x | 494 / 1.061 / 1.50x |
| array64_plain | 323 | 518 / 0.624 / 1.00x | 516 / 0.626 / 1.00x | 451 / 0.716 / 1.15x | 394 / 0.820 / 1.31x |
| array64_unroll2 | 259 | 326 / 0.794 / 1.00x | 292 / 0.887 / 1.12x | 259 / 1.000 / 1.26x | 235 / 1.102 / 1.39x |
| array64_unroll4 | 227 | 262 / 0.866 / 1.00x | 228 / 0.996 / 1.15x | 195 / 1.164 / 1.34x | 174 / 1.305 / 1.51x |
| **whole suite** | 1921 | 2670 / 0.719 / 1.00x | 2271 / 0.846 / 1.18x | 2003 / 0.959 / 1.33x | 1867 / 1.029 / 1.43x |

CPI = cycles / instructions:

| benchmark | M1 scalar | Policy A | Policy B | Policy C |
|---|---|---|---|---|
| sheet4_q1_dep12 | 1.238 | 1.095 | 0.905 | 1.238 |
| sheet4_q2_rename8_before | 1.357 | 1.000 | 0.929 | 1.143 |
| sheet4_q2_rename8_after | 1.357 | 1.000 | 0.929 | 1.143 |
| policy_b_mixed_latency | 1.333 | 1.200 | 1.133 | 1.200 |
| bubble_sort_lec_unrenamed | 1.412 | 1.113 | 0.989 | 0.943 |
| bubble_sort_lec_renamed | 1.412 | 1.113 | 0.989 | 0.943 |
| array64_plain | 1.604 | 1.598 | 1.396 | 1.220 |
| array64_unroll2 | 1.259 | 1.127 | 1.000 | 0.907 |
| array64_unroll4 | 1.154 | 1.004 | 0.859 | 0.767 |

## Stalls by cause

M1, A, B count **stall cycles** (A/B: a cycle in which an issue slot was blocked by that cause; branch = taken-branch flushes). Policy C counts **lost dispatch slots** (2 per cycle): a data dependence never stalls C's front end, it fills the window, so C's data column is "window full" (ROB or reservation stations).

| benchmark | policy | data | resource | branch | other | branches | mispredicted |
|---|---|---|---|---|---|---|---|
| sheet4_q1_dep12 | S | 0 | 0 | 0 | 0 | 0 | 0 |
| sheet4_q1_dep12 | A | 5 | 7 | 0 | 5 | 0 | 0 |
| sheet4_q1_dep12 | B | 4 | 7 | 0 | 0 | 0 | 0 |
| sheet4_q1_dep12 | C | 0 | 0 | 0 | 2 | 0 | 0 |
| sheet4_q2_rename8_before | S | 0 | 0 | 0 | 0 | 0 | 0 |
| sheet4_q2_rename8_before | A | 5 | 4 | 0 | 1 | 0 | 0 |
| sheet4_q2_rename8_before | B | 4 | 4 | 0 | 0 | 0 | 0 |
| sheet4_q2_rename8_before | C | 0 | 0 | 0 | 2 | 0 | 0 |
| sheet4_q2_rename8_after | S | 0 | 0 | 0 | 0 | 0 | 0 |
| sheet4_q2_rename8_after | A | 5 | 4 | 0 | 1 | 0 | 0 |
| sheet4_q2_rename8_after | B | 4 | 4 | 0 | 0 | 0 | 0 |
| sheet4_q2_rename8_after | C | 0 | 0 | 0 | 2 | 0 | 0 |
| policy_b_mixed_latency | S | 0 | 0 | 0 | 0 | 0 | 0 |
| policy_b_mixed_latency | A | 6 | 3 | 0 | 2 | 0 | 0 |
| policy_b_mixed_latency | B | 7 | 3 | 0 | 0 | 0 | 0 |
| policy_b_mixed_latency | C | 0 | 0 | 0 | 2 | 0 | 0 |
| bubble_sort_lec_unrenamed | S | 49 | 0 | 162 | 0 | 121 | 81 |
| bubble_sort_lec_unrenamed | A | 241 | 49 | 81 | 81 | 121 | 81 |
| bubble_sort_lec_unrenamed | B | 176 | 49 | 81 | 0 | 121 | 81 |
| bubble_sort_lec_unrenamed | C | 0 | 0 | 86 | 40 | 121 | 41 |
| bubble_sort_lec_renamed | S | 49 | 0 | 162 | 0 | 121 | 81 |
| bubble_sort_lec_renamed | A | 241 | 49 | 81 | 81 | 121 | 81 |
| bubble_sort_lec_renamed | B | 176 | 49 | 81 | 0 | 121 | 81 |
| bubble_sort_lec_renamed | C | 0 | 0 | 86 | 40 | 121 | 41 |
| array64_plain | S | 64 | 0 | 126 | 0 | 64 | 63 |
| array64_plain | A | 322 | 0 | 63 | 65 | 64 | 63 |
| array64_plain | B | 257 | 0 | 63 | 0 | 64 | 63 |
| array64_plain | C | 425 | 0 | 30 | 4 | 64 | 1 |
| array64_unroll2 | S | 0 | 0 | 62 | 0 | 32 | 31 |
| array64_unroll2 | A | 162 | 32 | 31 | 33 | 32 | 31 |
| array64_unroll2 | B | 129 | 32 | 31 | 0 | 32 | 31 |
| array64_unroll2 | C | 179 | 0 | 22 | 3 | 32 | 1 |
| array64_unroll4 | S | 0 | 0 | 30 | 0 | 16 | 15 |
| array64_unroll4 | A | 18 | 128 | 15 | 33 | 16 | 15 |
| array64_unroll4 | B | 1 | 112 | 15 | 0 | 16 | 15 |
| array64_unroll4 | C | 93 | 0 | 16 | 3 | 16 | 1 |

(other: A/B = in-order-completion stalls (only A has them), C = fetch queue empty.)


## Functional-unit utilisation (% of cycles in which the unit started an instruction)

| benchmark | policy | ALU0 | ALU1 (+ALU2/3) | FPU | LSU |
|---|---|---|---|---|---|
| sheet4_q1_dep12 | S | 38.5 | - | 11.5 | 30.8 |
| sheet4_q1_dep12 | A | 39.1 | 4.3 | 13.0 | 34.8 |
| sheet4_q1_dep12 | B | 47.4 | 5.3 | 15.8 | 42.1 |
| sheet4_q1_dep12 | C | 26.9 | 11.5 | 11.5 | 30.8 |
| sheet4_q2_rename8_before | S | 47.4 | - | 0.0 | 26.3 |
| sheet4_q2_rename8_before | A | 50.0 | 14.3 | 0.0 | 35.7 |
| sheet4_q2_rename8_before | B | 53.8 | 15.4 | 0.0 | 38.5 |
| sheet4_q2_rename8_before | C | 43.8 | 12.5 | 0.0 | 31.2 |
| sheet4_q2_rename8_after | S | 47.4 | - | 0.0 | 26.3 |
| sheet4_q2_rename8_after | A | 50.0 | 14.3 | 0.0 | 35.7 |
| sheet4_q2_rename8_after | B | 53.8 | 15.4 | 0.0 | 38.5 |
| sheet4_q2_rename8_after | C | 43.8 | 12.5 | 0.0 | 31.2 |
| policy_b_mixed_latency | S | 30.0 | - | 15.0 | 30.0 |
| policy_b_mixed_latency | A | 22.2 | 11.1 | 16.7 | 33.3 |
| policy_b_mixed_latency | B | 29.4 | 5.9 | 17.6 | 35.3 |
| policy_b_mixed_latency | C | 27.8 | 5.6 | 16.7 | 33.3 |
| bubble_sort_lec_unrenamed | S | 53.2 | - | 0.0 | 17.6 |
| bubble_sort_lec_unrenamed | A | 55.1 | 12.5 | 0.0 | 22.3 |
| bubble_sort_lec_unrenamed | B | 65.1 | 11.0 | 0.0 | 25.1 |
| bubble_sort_lec_unrenamed | C | 82.0 | 42.7 | 0.0 | 41.3 |
| bubble_sort_lec_renamed | S | 53.2 | - | 0.0 | 17.6 |
| bubble_sort_lec_renamed | A | 55.1 | 12.5 | 0.0 | 22.3 |
| bubble_sort_lec_renamed | B | 65.1 | 11.0 | 0.0 | 25.1 |
| bubble_sort_lec_renamed | C | 82.0 | 42.7 | 0.0 | 41.3 |
| array64_plain | S | 25.1 | - | 12.4 | 24.9 |
| array64_plain | A | 25.2 | 0.0 | 12.4 | 25.0 |
| array64_plain | B | 28.8 | 0.0 | 14.2 | 28.6 |
| array64_plain | C | 33.0 | 0.0 | 16.5 | 33.0 |
| array64_unroll2 | S | 20.2 | - | 19.6 | 39.6 |
| array64_unroll2 | A | 22.6 | 0.0 | 21.9 | 44.2 |
| array64_unroll2 | B | 25.5 | 0.0 | 24.7 | 49.8 |
| array64_unroll2 | C | 28.1 | 0.0 | 27.7 | 55.7 |
| array64_unroll4 | S | 13.0 | - | 24.4 | 49.2 |
| array64_unroll4 | A | 14.9 | 0.0 | 28.1 | 56.6 |
| array64_unroll4 | B | 17.4 | 0.0 | 32.8 | 66.2 |
| array64_unroll4 | C | 19.5 | 0.0 | 37.4 | 76.4 |

M1 has a single integer ALU (shown in the ALU0 column). Policy C's counts include wrong-path instructions that were issued and then flushed.


## Parameter sweeps (Policy C, aggregate IPC over the suite)

### Integer ALUs (Policy C)

| NUM_INT_ALUS | Q1 dep12 | Q2 before | Q2 after | mixed lat | bsort | bsort ren | array x1 | array x2 | array x4 | suite IPC |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 26 | 16 | 16 | 19 | 586 | 586 | 394 | 235 | 174 | 0.936 |
| 2 | 26 | 16 | 16 | 18 | 494 | 494 | 394 | 235 | 174 | 1.029 |
| 4 | 26 | 16 | 16 | 18 | 494 | 494 | 394 | 235 | 174 | 1.029 |

(cells are cycles)

### Instruction window (Policy C)

| WINDOW_SIZE | Q1 dep12 | Q2 before | Q2 after | mixed lat | bsort | bsort ren | array x1 | array x2 | array x4 | suite IPC |
|---|---|---|---|---|---|---|---|---|---|---|
| 4 | 26 | 16 | 16 | 18 | 494 | 494 | 394 | 235 | 189 | 1.021 |
| 8 | 26 | 16 | 16 | 18 | 494 | 494 | 394 | 235 | 174 | 1.029 |
| 16 | 26 | 16 | 16 | 18 | 494 | 494 | 394 | 235 | 174 | 1.029 |

(cells are cycles)

### Reorder buffer (Policy C)

| ROB_SIZE | Q1 dep12 | Q2 before | Q2 after | mixed lat | bsort | bsort ren | array x1 | array x2 | array x4 | suite IPC |
|---|---|---|---|---|---|---|---|---|---|---|
| 8 | 26 | 16 | 16 | 18 | 524 | 524 | 394 | 235 | 248 | 0.960 |
| 16 | 26 | 16 | 16 | 18 | 494 | 494 | 394 | 235 | 174 | 1.029 |
| 32 | 26 | 16 | 16 | 18 | 494 | 494 | 394 | 235 | 159 | 1.037 |

(cells are cycles)

### Branch prediction (Policy C)

| BTFN | Q1 dep12 | Q2 before | Q2 after | mixed lat | bsort | bsort ren | array x1 | array x2 | array x4 | suite IPC |
|---|---|---|---|---|---|---|---|---|---|---|
| not-taken | 26 | 16 | 16 | 18 | 660 | 660 | 644 | 356 | 244 | 0.728 |
| backward-taken | 26 | 16 | 16 | 18 | 494 | 494 | 394 | 235 | 174 | 1.029 |

(cells are cycles)

