# test_08: taken branches of every kind; the wrong-path instructions after
# each one must never change registers or memory.
ADDI R1, R0, 3
ADDI R2, R0, 0
BEQ  R1, R1, T1         # taken
ADDI R2, R2, 100        # wrong path
SW   R1, 0(R0)          # wrong path
T1:  ADDI R2, R2, 1
BNE  R1, R0, T2         # taken
ADDI R2, R2, 100
T2:  BLT  R0, R1, T3    # taken
ADDI R2, R2, 100
T3:  BGEZ R2, T4        # taken
ADDI R2, R2, 100
T4:  JMP  T5
ADDI R2, R2, 100
T5:  ADDI R3, R0, 0
LOOP: ADDI R3, R3, 1
BLT  R3, R1, LOOP       # backward taken twice, then falls through
SW   R2, 4(R0)
SW   R3, 8(R0)
HALT
