# test_09: branches that are not taken (fall through), including branches on
# values that were just computed or just loaded.
.word 0 5
ADDI R1, R0, 4
ADDI R2, R0, 0
BEQ  R1, R0, BAD        # not taken
ADDI R2, R2, 1
BNE  R1, R1, BAD        # not taken
ADDI R2, R2, 2
LW   R3, 0(R0)
BLT  R3, R1, BAD        # 5 < 4 ? not taken (depends on the load)
ADDI R4, R3, -10
BGEZ R4, BAD            # -5 >= 0 ? not taken (depends on the ALU op)
ADDI R2, R2, 4
SW   R2, 4(R0)
HALT
BAD: ADDI R2, R0, -1
SW   R2, 4(R0)
HALT
