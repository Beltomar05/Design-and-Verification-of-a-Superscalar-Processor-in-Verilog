# bubble_sort_lec_unrenamed.s -- generated from scripts/build_benchmarks.py (same program and data)
# Data directives (read by regression/run_prog.py, ignored by the assembler):
#   .word <word_index> <value>
.word 0 0x0000002A
.word 1 0x00000007
.word 2 0x00000013
.word 3 0x00000003
.word 4 0x00000058
.word 5 0x0000000C
.word 6 0x00000037
.word 7 0x00000001

        ADDI R10, R0, 7        # outer pass counter (N-1 = 7)
    OUTER:
        ADDI R6, R0, 0         # r6 = i
        ADDI R4, R0, 7         # r4 = last
        ADDI R7, R0, 0         # r7 = &a[0]
    L2:
        ADDI R3, R7, 0         # BB1 I1: move r3, r7
        LW   R8, 0(R3)         # BB1 I2: load r8, (r3)      [a[i]]
        ADDI R3, R3, 4         # BB1 I3: add  r3, r3, #4    [WAW I1, WAR I2]
        LW   R9, 0(R3)         # BB1 I4: load r9, (r3)      [a[i+1]]
        BLT  R8, R9, L3        # BB1 I5: ble  r8, r9, L3 (part 1: <)
        BEQ  R8, R9, L3        # BB1 I5: ble  r8, r9, L3 (part 2: ==)
        ADDI R3, R7, 0         # BB2 I1: move r3, r7
        SW   R9, 0(R3)         # BB2 I2: store r9, (r3)     [a[i] := r9]
        ADDI R3, R3, 4         # BB2 I3: add  r3, r3, #4
        SW   R8, 0(R3)         # BB2 I4: store r8, (r3)     [a[i+1] := r8]
        ADDI R5, R5, 1         # BB2 I5: change++
    L3:
        ADDI R6, R6, 1         # BB3 I1: i++
        ADDI R7, R7, 4         # BB3 I2: r7 := r7 + 4
        BLT  R6, R4, L2        # BB3 I3: blt r6, r4, L2
        ADDI R10, R10, -1      # outer--
        BNE  R10, R0, OUTER
        HALT

