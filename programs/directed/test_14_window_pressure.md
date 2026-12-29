# Directed test 14 window pressure

- **Purpose:** a long-latency FP chain followed by many independent integer operations and loads/stores -- fills the reservation stations and the ROB, and separates in-order from out-of-order completion.
- **Program:** [`test_14_window_pressure.s`](test_14_window_pressure.s) (ECE447-RISC32 assembly; `.word`/`.float` lines are the initial data memory)
- **Initial state:** all registers 0; data memory M[0] = 0x3f800347
- **Expected final state (golden ISS, `asm_and_sim.py`):** 20 instructions; R1 = 0x00000040, R2 = 0x00000001, R3 = 0x00000002, R4 = 0x00000003, R5 = 0x00000006, R6 = 0x00000007, R7 = 0x0000000d, R8 = 0x0000000d, R9 = 0x0000001a, R10 = 0x0000001d, R11 = 0x0000001e, F1 = 0x3f800347, F2 = 0x3f80068e, F3 = 0x3f8009d5, F4 = 0x3f800d1c, F5 = 0x3f801063
  - memory: M[0] = 0x3f800347, M[16] = 0x0000000d, M[17] = 0x0000001d, M[18] = 0x3f801063, M[19] = 0x0000001e
- **Check:** `regress.py` compares all 16 integer and 16 FP registers, all 1024 memory words and the instruction count.
- **Actual result (RTL simulation, Icarus Verilog 12.0):**

| configuration | cycles | result |
|---|---|---|
| M1 scalar | 27 | PASS |
| Policy A | 26 | PASS |
| Policy B | 25 | PASS |
| A, unit latency | 19 | PASS |
| B, unit latency | 19 | PASS |
| Policy C | 26 | PASS |
| C, unit latency | 20 | PASS |

- **Evidence:** `python SHARED_Mandatory_Test_Programs/regression/regress.py -p SHARED_Mandatory_Test_Programs/directed_tests/test_14_window_pressure.s`; also in the M3 EDA Playground bundle (`M3_.../simulation/m3_sim_results.log`).
- **Status:** PASS on every configuration
