# test_06: resource conflicts -- two FP ops, two memory ops and an FP/LSU mix
# back to back; only one FPU and one LSU exist.
.float 0 1.25
.float 1 3.0
FLW  F1, 0(R0)
FLW  F2, 4(R0)          # LSU + LSU
FADD F3, F1, F2
FMUL F4, F1, F2         # FPU + FPU
FSUB F5, F2, F1
FADD F6, F1, F1
ADDI R2, R0, 1
ADDI R3, R0, 2          # ALU + ALU (allowed)
ADDI R4, R0, 3
ADDI R5, R0, 4
SW   R2, 8(R0)
SW   R3, 12(R0)
LW   R6, 8(R0)
LW   R7, 12(R0)
FSW  F3, 16(R0)
FSW  F4, 20(R0)
FSW  F5, 24(R0)
FSW  F6, 28(R0)
HALT
