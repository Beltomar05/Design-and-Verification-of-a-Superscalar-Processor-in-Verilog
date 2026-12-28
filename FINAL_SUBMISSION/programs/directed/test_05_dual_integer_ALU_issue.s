# test_05: independent integer pairs that should dual-issue on ALU0 + ALU1,
# all integer operations, negative values and shifts by register.
ADDI R1, R0, -100
ADDI R2, R0, 7
ADDI R3, R0, 1000
ADDI R4, R0, 3
ADD  R5, R1, R2
SUB  R6, R3, R4
AND  R7, R1, R3
OR   R8, R2, R4
XOR  R9, R1, R2
SLL  R10, R2, R4
SRL  R11, R1, R4
SRA  R12, R1, R4
SLT  R13, R1, R2
SLT  R14, R2, R1
MUL  R15, R1, R3
MULI R5, R5, 3
HALT
