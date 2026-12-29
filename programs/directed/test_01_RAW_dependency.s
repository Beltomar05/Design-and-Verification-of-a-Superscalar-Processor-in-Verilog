# test_01: RAW (true) dependences between and inside issue groups, int and FP,
# through every unit: ALU->ALU, load->ALU, FPU->FPU, FPU->store data
.word 0 7
.float 1 1.5
ADDI R1, R0, 5
ADDI R2, R1, 3          # RAW R1 (same issue group: must not dual-issue)
ADD  R3, R2, R1         # RAW R2, R1
LW   R4, 0(R0)          # R4 = 7
ADD  R5, R4, R3         # load-use RAW
FLW  F1, 4(R0)
FADD F2, F1, F1         # FP load-use RAW
FMUL F3, F2, F1         # FPU->FPU RAW (3-cycle producer)
FSW  F3, 8(R0)          # FPU->store-data RAW
SW   R5, 12(R0)
HALT
