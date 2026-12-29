# test_02: WAR (anti) dependences. The later write must never be seen by the
# earlier read, inside a pair, behind a slow reader, and in a loop.
.float 0 2.0
.float 1 0.5
ADDI R1, R0, 10
ADDI R2, R0, 20
ADD  R3, R1, R2         # reads R1 ...
ADDI R1, R0, 5          # ... then overwrites it (WAR, same group)
ADD  R4, R1, R2
SUB  R2, R4, R1         # reads R2
ADDI R2, R0, 1          # WAR + WAW on R2
FLW  F1, 0(R0)
FMUL F2, F1, F1         # slow reader of F1
FLW  F1, 4(R0)          # WAR on F1 behind the slow reader
FADD F3, F2, F1
FSW  F3, 8(R0)
SW   R3, 12(R0)
SW   R4, 16(R0)
SW   R2, 20(R0)
HALT
