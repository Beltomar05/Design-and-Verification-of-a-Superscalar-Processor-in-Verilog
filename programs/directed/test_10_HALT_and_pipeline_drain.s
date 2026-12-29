# test_10: HALT must wait for slow in-flight work (FMUL, loads) to finish,
# a HALT on a wrong path must not stop the machine, and instructions after
# the real HALT must not change any state.
.float 0 1.5
.float 1 2.5
FLW  F1, 0(R0)
FLW  F2, 4(R0)
ADDI R1, R0, 1
BNE  R1, R0, GO         # taken: the HALT below is on the wrong path
HALT
SW   R1, 0(R0)
GO:  FMUL F3, F1, F2
FMUL F4, F3, F3
FSW  F4, 8(R0)
LW   R5, 8(R0)
HALT
SW   R1, 12(R0)
ADDI R6, R0, 9
