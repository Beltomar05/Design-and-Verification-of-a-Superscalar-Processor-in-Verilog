# sheet4_q2_rename8_after_preload.s -- same program and data as ../sheet4_q2_rename8_after.s, timed the course way.
# The setup prologue (base pointer + operand loads) is above the .preload line.
# The golden ISS runs it; the RTL instead starts at I1 with the registers already
# holding the prologue's results (regress.py +regs), so every operand is ready at
# cycle 1 as in 'Sheet 4 Notes.pdf'. Final state is checked against the ISS as usual.
# Data directives (read by regression/run_prog.py, ignored by the assembler):
#   .word <word_index> <value>
.word 200 0x00000004
.word 201 0x0000000A
.word 202 0x00000005
.word 203 0x00000064
.word 204 0x00000014

ADDI R15, R0, 800  # prologue base ptr (byte 800 = word 200)
LW   R1, 0(R15)
LW   R2, 4(R15)
LW   R3, 8(R15)
LW   R4, 12(R15)
LW   R10, 16(R15)

.preload
        ADDI R5,  R1,  3       # I1: R5  <- R1 + 3       (7)
        ADDI R7,  R5,  1       # I2: R7  <- R5 + 1       (8)
        ADD  R8,  R4,  R7      # I3: R8  <- R4 + R7      (108)  [reads course R0=R4]
        MULI R13, R3,  2       # I4: R13 <- R3 * 2       (10)   [R7 renamed to R13]
        ADDI R11, R1,  7       # I5: R11 <- R1 + 7       (11)
        ADD  R12, R11, R10     # I6: R12 <- R11 + R10    (31)
        ADD  R6,  R12, R13     # I7: R6  <- R12 + R13    (41)   [reads renamed R13]
        ADDI R14, R2,  66      # I8: R14 <- R2 + 66      (76)   [course R0 renamed to R14]
        HALT

