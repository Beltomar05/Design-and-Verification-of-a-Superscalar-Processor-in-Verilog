# test_07: memory ordering -- store then load to the same and to different
# addresses, back-to-back stores to one address, load -> address chains.
.word 0 1
.word 1 2
.word 2 12
ADDI R2, R0, 111
SW   R2, 0(R0)
LW   R3, 0(R0)          # must see 111
LW   R4, 4(R0)          # different address (2)
ADDI R5, R0, 222
SW   R5, 4(R0)
SW   R3, 16(R0)
LW   R6, 4(R0)          # 222
LW   R7, 16(R0)         # 111
ADD  R8, R6, R7
SW   R8, 0(R0)
SW   R8, 0(R0)          # same address twice
LW   R9, 8(R0)          # R9 = 12 (an address)
LW   R10, 0(R9)         # load through a loaded address: mem[3] = 0
SW   R9, 12(R0)
LW   R11, 0(R9)         # now 12
HALT
