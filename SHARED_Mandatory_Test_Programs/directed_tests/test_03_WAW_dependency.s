# test_03: WAW (output) dependences across units of different latency.
# The younger write must be the one that survives.
.float 0 1.5
.float 1 -2.0
.float 2 4.0
.word 3 99
FLW  F1, 0(R0)
FLW  F2, 4(R0)
FMUL F3, F1, F2         # 3-cycle write of F3
FLW  F3, 8(R0)          # 2-cycle write of F3 (must win)
FADD F4, F3, F1
LW   R2, 12(R0)         # 2-cycle write of R2
ADDI R2, R0, 7          # 1-cycle write of R2 (must win)
ADD  R3, R2, R2
FADD F5, F1, F1
FSUB F5, F2, F1         # FPU -> FPU WAW
FLW  F5, 0(R0)          # LSU after two FPU writes
ADDI R6, R0, 1
ADDI R6, R0, 2          # WAW inside one issue group
FSW  F5, 16(R0)
FSW  F4, 20(R0)
SW   R6, 24(R0)
HALT
