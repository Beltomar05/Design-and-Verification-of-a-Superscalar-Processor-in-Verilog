# Directed test 07 load store sequence

- **Purpose:** memory ordering -- store then load to the same and to different addresses, back-to-back stores to one address, load -> address chains.
- **Program:** [`test_07_load_store_sequence.s`](test_07_load_store_sequence.s) (ECE447-RISC32 assembly; `.word`/`.float` lines are the initial data memory)
- **Initial state:** all registers 0; data memory M[0] = 0x00000001, M[1] = 0x00000002, M[2] = 0x0000000c
- **Expected final state (golden ISS, `asm_and_sim.py`):** 16 instructions; R2 = 0x0000006f, R3 = 0x0000006f, R4 = 0x00000002, R5 = 0x000000de, R6 = 0x000000de, R7 = 0x0000006f, R8 = 0x0000014d, R9 = 0x0000000c, R11 = 0x0000000c
  - memory: M[0] = 0x0000014d, M[1] = 0x000000de, M[2] = 0x0000000c, M[3] = 0x0000000c, M[4] = 0x0000006f
- **Check:** `regress.py` compares all 16 integer and 16 FP registers, all 1024 memory words and the instruction count.
- **Actual result (RTL simulation, Icarus Verilog 12.0):**

| configuration | cycles | result |
|---|---|---|
| M1 scalar | 23 | PASS |
| Policy A | 21 | PASS |
| Policy B | 20 | PASS |
| A, unit latency | 17 | PASS |
| B, unit latency | 17 | PASS |
| Policy C | 23 | PASS |
| C, unit latency | 22 | PASS |

- **Evidence:** `python SHARED_Mandatory_Test_Programs/regression/regress.py -p SHARED_Mandatory_Test_Programs/directed_tests/test_07_load_store_sequence.s`; also in the M3 EDA Playground bundle (`M3_.../simulation/m3_sim_results.log`).
- **Status:** PASS on every configuration
