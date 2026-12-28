# sheet4_q1_dep12_preload.s -- same program and data as ../sheet4_q1_dep12.s, timed the course way.
# The setup prologue (base pointer + operand loads) is above the .preload line.
# The golden ISS runs it; the RTL instead starts at I1 with the registers already
# holding the prologue's results (regress.py +regs), so every operand is ready at
# cycle 1 as in 'Sheet 4 Notes.pdf'. Final state is checked against the ISS as usual.
# Data directives (read by regression/run_prog.py, ignored by the assembler):
#   .word <word_index> <value>
.word 200 0x0000000A
.word 201 0x00000006
.word 202 0x00000003
.word 203 0x00000005
.word 204 0x00000014
.word 205 0x40200000
.word 206 0x40800000
.word 207 0x3FC00000

ADDI R13, R0, 800
LW   R1, 0(R13)
LW   R4, 4(R13)
LW   R7, 8(R13)
LW   R9, 12(R13)
LW   R14, 16(R13)
FLW  F7, 20(R13)
FLW  F11, 24(R13)
FLW  F14, 28(R13)

.preload
        ADD  R4,  R4,  R7      # I1:  R4  <- R4 + R7        (6+3=9)
        FADD F5,  F14, F11     # I2:  F5  <- F14 f+ F11     (1.5+4.0=5.5)   [course R5]
        MULI R2,  R4,  2       # I3:  R2  <- R4 * 2         (9*2=18)
        ADDI R5,  R2,  -3      # I4:  R5  <- R2 - 3         (18-3=15)       [course R0]
        FADD F10, F5,  F7      # I5:  F10 <- F5 f+ F7       (5.5+2.5=8.0)   [course R10]
        ADDI R3,  R4,  -5      # I6:  R3  <- R4 - 5         (9-5=4)
        ADD  R15, R3,  R1      # I7:  R15 <- R3 + R1        (4+10=14)
        FMUL F12, F10, F5      # I8:  F12 <- F10 f* F5      (8.0*5.5=44.0)  [course R12]
        ADD  R10, R15, R9      # I9:  R10 <- R15 + R9       (14+5=19)       [course R16]
        ADD  R6,  R10, R9      # I10: R6  <- R10 + R9       (19+5=24)
        ADDI R8,  R14, 8       # I11: R8  <- R14 + 8        (20+8=28)
        ADDI R12, R8,  -1      # I12: R12 <- R8 - 1         (28-1=27)       [course R20]
        HALT

