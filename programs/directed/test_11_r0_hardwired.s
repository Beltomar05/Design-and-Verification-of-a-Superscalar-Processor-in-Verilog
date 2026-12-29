# test_11: R0 is hard-wired to zero and creates no dependences; F0 is a
# normal writable FP register.
.word 0 77
.float 1 3.5
ADDI R0, R0, 55
ADD  R2, R0, R0
LW   R0, 0(R0)
ADDI R3, R0, 1
SW   R0, 4(R0)
FLW  F0, 4(R0)
FLW  F0, 8(R0)          # word 2 is 0 -> F0 = 0.0
FLW  F0, 4(R0)
FADD F1, F0, F0
BEQ  R0, R2, OK
ADDI R4, R0, 99
OK: FSW F1, 12(R0)
HALT
