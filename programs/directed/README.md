# Directed tests

14 directed tests (the 10 planned ones plus 4 extra stress tests). Every test passes on M1, Policies A, B, C, and A, B, C in unit-latency mode, compared with the golden ISS.

Run: `python SHARED_Mandatory_Test_Programs/regression/regress.py -s directed`

| test | what it stresses | M1 | A | B | C (cycles) |
|---|---|---|---|---|---|
| [test_01_RAW_dependency](test_01_RAW_dependency.md) | RAW (true) dependences between and inside issue groups, int and FP, through every unit: AL... | 17 | 15 | 15 | 17 |
| [test_02_WAR_dependency](test_02_WAR_dependency.md) | WAR (anti) dependences. The later write must never be seen by the earlier read, inside a p... | 22 | 18 | 17 | 20 |
| [test_03_WAW_dependency](test_03_WAW_dependency.md) | WAW (output) dependences across units of different latency. The younger write must be the ... | 23 | 26 | 25 | 18 |
| [test_04_back_to_back_dependent_ops](test_04_back_to_back_dependent_ops.md) | long chain of back-to-back dependent ALU operations (every result feeds the next instructi... | 22 | 19 | 19 | 22 |
| [test_05_dual_integer_ALU_issue](test_05_dual_integer_ALU_issue.md) | independent integer pairs that should dual-issue on ALU0 + ALU1, all integer operations, n... | 21 | 10 | 10 | 13 |
| [test_06_functional_unit_conflict](test_06_functional_unit_conflict.md) | resource conflicts -- two FP ops, two memory ops and an FP/LSU mix back to back; only one ... | 24 | 21 | 19 | 21 |
| [test_07_load_store_sequence](test_07_load_store_sequence.md) | memory ordering -- store then load to the same and to different addresses, back-to-back st... | 23 | 21 | 20 | 23 |
| [test_08_branch_taken_and_flush](test_08_branch_taken_and_flush.md) | taken branches of every kind; the wrong-path instructions after each one must never change... | 36 | 25 | 25 | 34 |
| [test_09_branch_not_taken](test_09_branch_not_taken.md) | branches that are not taken (fall through), including branches on values that were just co... | 18 | 13 | 13 | 13 |
| [test_10_HALT_and_pipeline_drain](test_10_HALT_and_pipeline_drain.md) | HALT must wait for slow in-flight work (FMUL, loads) to finish, a HALT on a wrong path mus... | 15 | 14 | 13 | 21 |
| [test_11_r0_hardwired](test_11_r0_hardwired.md) | R0 is hard-wired to zero and creates no dependences; F0 is a normal writable FP register. | 19 | 17 | 15 | 20 |
| [test_12_mispredict_both_ways](test_12_mispredict_both_ways.md) | mispredictions in both directions for static prediction: forward taken (predicted not take... | 30 | 19 | 19 | 27 |
| [test_13_fp_edge_cases](test_13_fp_edge_cases.md) | simplified binary32 FP edge cases: signs, cancellation to zero, overflow saturation and lo... | 21 | 21 | 20 | 23 |
| [test_14_window_pressure](test_14_window_pressure.md) | a long-latency FP chain followed by many independent integer operations and loads/stores -... | 27 | 26 | 25 | 26 |
