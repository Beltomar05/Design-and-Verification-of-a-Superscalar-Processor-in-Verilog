# test_13: simplified binary32 FP edge cases: signs, cancellation to zero,
# overflow saturation and long dependent chains.
.float 0 -1.5
.float 1 2.25
.float 2 0.125
.float 3 1e30
FLW  F1, 0(R0)
FLW  F2, 4(R0)
FLW  F3, 8(R0)
FLW  F4, 12(R0)
FMUL F5, F1, F2
FMUL F6, F5, F3
FSUB F7, F6, F6         # exactly zero
FADD F8, F1, F2
FMUL F9, F4, F4         # overflow -> saturates
FMUL F10, F9, F4
FSUB F11, F0, F8        # 0 - x
FSW  F5, 16(R0)
FSW  F7, 20(R0)
FSW  F9, 24(R0)
FSW  F10, 28(R0)
FSW  F11, 32(R0)
HALT
