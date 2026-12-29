# policy_b_mixed_latency.s -- generated from scripts/build_benchmarks.py (same program and data)
# Data directives (read by regression/run_prog.py, ignored by the assembler):
#   .word <word_index> <value>
.word 0 0x3FC00000
.word 1 0x40100000
.word 2 0x40400000
.word 3 0x41180000

        ADDI R1, R0, 10
        ADDI R2, R0, 4
        ADDI R10, R0, 0
        FLW  F0, 0(R10)        # F0 = 1.5
        FLW  F1, 4(R10)        # F1 = 2.25
        FLW  F2, 8(R10)        # F2 = 3.0
        FADD F3, F0, F1        # older, 3-cycle FP ALU -> 3.75
        ADD  R3, R1, R2        # younger independent, 1-cycle Int ALU -> 14 (completes BEFORE FADD under Policy B!)
        SUB  R4, R1, R2        # younger independent, 1-cycle Int ALU -> 6  (completes BEFORE FADD under Policy B!)
        MUL  R5, R3, R4        # 14 * 6 = 84
        FMUL F5, F3, F2        # depends on F3 (RAW) -> 11.25
        FADD F6, F0, F1        # writes F6 (3.75) -> WAW with next FLW F6
        FLW  F6, 12(R10)       # overwrites F6 with 9.5 (Policy B must protect WAW!)
        FSW  F5, 16(R10)       # word 4 = 11.25
        FSW  F6, 20(R10)       # word 5 = 9.5
        HALT

