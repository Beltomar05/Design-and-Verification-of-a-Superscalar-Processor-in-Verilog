# Directed test 01 RAW dependency

- **Purpose:** RAW (true) dependences between and inside issue groups, int and FP, through every unit: ALU->ALU, load->ALU, FPU->FPU, FPU->store data
- **Program:** [`test_01_RAW_dependency.s`](test_01_RAW_dependency.s) (ECE447-RISC32 assembly; `.word`/`.float` lines are the initial data memory)
- **Initial state:** all registers 0; data memory M[0] = 0x00000007, M[1] = 0x3fc00000
- **Expected final state (golden ISS, `asm_and_sim.py`):** 10 instructions; R1 = 0x00000005, R2 = 0x00000008, R3 = 0x0000000d, R4 = 0x00000007, R5 = 0x00000014, F1 = 0x3fc00000, F2 = 0x40400000, F3 = 0x40900000
  - memory: M[0] = 0x00000007, M[1] = 0x3fc00000, M[2] = 0x40900000, M[3] = 0x00000014
- **Check:** `regress.py` compares all 16 integer and 16 FP registers, all 1024 memory words and the instruction count.
- **Actual result (RTL simulation, Icarus Verilog 12.0):**

| configuration | cycles | result |
|---|---|---|
| M1 scalar | 17 | PASS |
| Policy A | 15 | PASS |
| Policy B | 15 | PASS |
| A, unit latency | 10 | PASS |
| B, unit latency | 10 | PASS |
| Policy C | 17 | PASS |
| C, unit latency | 12 | PASS |

- **Evidence:** `python SHARED_Mandatory_Test_Programs/regression/regress.py -p SHARED_Mandatory_Test_Programs/directed_tests/test_01_RAW_dependency.s`; also in the M3 EDA Playground bundle (`M3_.../simulation/m3_sim_results.log`).
- **Status:** PASS on every configuration
