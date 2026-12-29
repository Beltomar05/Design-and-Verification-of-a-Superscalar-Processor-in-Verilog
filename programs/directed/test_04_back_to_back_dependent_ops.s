# test_04: long chain of back-to-back dependent ALU operations (every result
# feeds the next instruction) plus integer multiplies and shifts.
ADDI R1, R0, 1
ADDI R2, R1, 1
ADD  R3, R2, R1
ADD  R4, R3, R2
SUB  R5, R4, R3
MUL  R6, R5, R4
MULI R7, R6, -3
ADD  R8, R7, R6
ADD  R8, R8, R8
ADD  R8, R8, R8
SLLI R9, R8, 4
SRAI R10, R9, 2
SRLI R11, R10, 1
SLT  R12, R11, R10
XOR  R13, R12, R11
OR   R14, R13, R1
AND  R15, R14, R13
HALT
