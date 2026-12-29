# test_14: a long-latency FP chain followed by many independent integer
# operations and loads/stores -- fills the reservation stations and the ROB,
# and separates in-order from out-of-order completion.
.float 0 1.0001
ADDI R1, R0, 64
FLW  F1, 0(R0)
FMUL F2, F1, F1
FMUL F3, F2, F1
FMUL F4, F3, F1
FMUL F5, F4, F1
ADDI R2, R0, 1
ADDI R3, R0, 2
ADD  R4, R2, R3
ADD  R5, R4, R4
ADDI R6, R5, 1
ADD  R7, R6, R5
SW   R7, 0(R1)
LW   R8, 0(R1)
ADD  R9, R8, R7
ADDI R10, R9, 3
SW   R10, 4(R1)
ADD  R11, R10, R2
FSW  F5, 8(R1)
SW   R11, 12(R1)
HALT
