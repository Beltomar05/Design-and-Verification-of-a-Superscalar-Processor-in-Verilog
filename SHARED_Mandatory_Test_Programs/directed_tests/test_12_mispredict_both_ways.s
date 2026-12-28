# test_12: mispredictions in both directions for static prediction:
# forward taken (predicted not taken) and backward not taken (predicted taken
# by BTFN), with dependent work queued behind each branch.
ADDI R1, R0, 3
ADDI R2, R0, 0
BEQ  R1, R1, F1
ADDI R2, R2, 100
F1:  ADDI R2, R2, 1
ADDI R3, R0, 0
B1:  ADDI R3, R3, 1
ADD  R2, R2, R3
BLT  R3, R1, B1         # exits on the 3rd test: backward not taken
BGEZ R2, F2             # forward taken
ADDI R2, R2, 1000
F2:  MULI R4, R2, 3
SW   R4, 0(R0)
HALT
