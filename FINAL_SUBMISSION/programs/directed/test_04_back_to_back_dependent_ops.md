# Directed test 04 back to back dependent ops

- **Purpose:** long chain of back-to-back dependent ALU operations (every result feeds the next instruction) plus integer multiplies and shifts.
- **Program:** [`test_04_back_to_back_dependent_ops.s`](test_04_back_to_back_dependent_ops.s) (ECE447-RISC32 assembly; `.word`/`.float` lines are the initial data memory)
- **Initial state:** all registers 0; data memory all 0
- **Expected final state (golden ISS, `asm_and_sim.py`):** 17 instructions; R1 = 0x00000001, R2 = 0x00000002, R3 = 0x00000003, R4 = 0x00000005, R5 = 0x00000002, R6 = 0x0000000a, R7 = 0xffffffe2, R8 = 0xffffffb0, R9 = 0xfffffb00, R10 = 0xfffffec0, R11 = 0x7fffff60, R13 = 0x7fffff60, R14 = 0x7fffff61, R15 = 0x7fffff60
  - memory: all 0
- **Check:** `regress.py` compares all 16 integer and 16 FP registers, all 1024 memory words and the instruction count.
- **Actual result (RTL simulation, Icarus Verilog 12.0):**

| configuration | cycles | result |
|---|---|---|
| M1 scalar | 22 | PASS |
| Policy A | 19 | PASS |
| Policy B | 19 | PASS |
| A, unit latency | 19 | PASS |
| B, unit latency | 19 | PASS |
| Policy C | 22 | PASS |
| C, unit latency | 22 | PASS |

- **Evidence:** `python SHARED_Mandatory_Test_Programs/regression/regress.py -p SHARED_Mandatory_Test_Programs/directed_tests/test_04_back_to_back_dependent_ops.s`; also in the M3 EDA Playground bundle (`M3_.../simulation/m3_sim_results.log`).
- **Status:** PASS on every configuration
