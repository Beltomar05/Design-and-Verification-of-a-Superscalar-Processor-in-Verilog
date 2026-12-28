# array64_unroll4.s -- generated from scripts/build_benchmarks.py (same program and data)
# Data directives (read by regression/run_prog.py, ignored by the assembler):
#   .word <word_index> <value>
.word 0 0x3F000000
.word 1 0x3F800000
.word 2 0x3FC00000
.word 3 0x40000000
.word 4 0x40200000
.word 5 0x40400000
.word 6 0x40600000
.word 7 0x40800000
.word 8 0x40900000
.word 9 0x40A00000
.word 10 0x40B00000
.word 11 0x40C00000
.word 12 0x40D00000
.word 13 0x40E00000
.word 14 0x40F00000
.word 15 0x41000000
.word 16 0x41080000
.word 17 0x41100000
.word 18 0x41180000
.word 19 0x41200000
.word 20 0x41280000
.word 21 0x41300000
.word 22 0x41380000
.word 23 0x41400000
.word 24 0x41480000
.word 25 0x41500000
.word 26 0x41580000
.word 27 0x41600000
.word 28 0x41680000
.word 29 0x41700000
.word 30 0x41780000
.word 31 0x41800000
.word 32 0x41840000
.word 33 0x41880000
.word 34 0x418C0000
.word 35 0x41900000
.word 36 0x41940000
.word 37 0x41980000
.word 38 0x419C0000
.word 39 0x41A00000
.word 40 0x41A40000
.word 41 0x41A80000
.word 42 0x41AC0000
.word 43 0x41B00000
.word 44 0x41B40000
.word 45 0x41B80000
.word 46 0x41BC0000
.word 47 0x41C00000
.word 48 0x41C40000
.word 49 0x41C80000
.word 50 0x41CC0000
.word 51 0x41D00000
.word 52 0x41D40000
.word 53 0x41D80000
.word 54 0x41DC0000
.word 55 0x41E00000
.word 56 0x41E40000
.word 57 0x41E80000
.word 58 0x41EC0000
.word 59 0x41F00000
.word 60 0x41F40000
.word 61 0x41F80000
.word 62 0x41FC0000
.word 63 0x42000000
.word 200 0x40200000

        ADDI R2, R0, 800
        FLW  F2, 0(R2)
        ADDI R1, R0, 252       # 64 elements / 4 = 16 iterations
    LOOP:
        FLW  F0, 0(R1)
        FLW  F6, -4(R1)
        FLW  F10, -8(R1)
        FLW  F14, -12(R1)
        FADD F4, F0, F2
        FADD F8, F6, F2
        FADD F12, F10, F2
        FADD F15, F14, F2      # F15 used in place of Q4's F16 (F0..F15 limit)
        FSW  F4, 0(R1)
        FSW  F8, -4(R1)
        FSW  F12, -8(R1)
        FSW  F15, -12(R1)
        ADDI R1, R1, -16
        BGEZ R1, LOOP
        HALT

