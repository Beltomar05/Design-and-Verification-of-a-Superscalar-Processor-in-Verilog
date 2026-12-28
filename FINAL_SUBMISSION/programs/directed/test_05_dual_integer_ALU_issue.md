# Directed test 05 dual integer ALU issue

- **Purpose:** independent integer pairs that should dual-issue on ALU0 + ALU1, all integer operations, negative values and shifts by register.
- **Program:** [`test_05_dual_integer_ALU_issue.s`](test_05_dual_integer_ALU_issue.s) (ECE447-RISC32 assembly; `.word`/`.float` lines are the initial data memory)
- **Initial state:** all registers 0; data memory all 0
- **Expected final state (golden ISS, `asm_and_sim.py`):** 16 instructions; R1 = 0xffffff9c, R2 = 0x00000007, R3 = 0x000003e8, R4 = 0x00000003, R5 = 0xfffffee9, R6 = 0x000003e5, R7 = 0x00000388, R8 = 0x00000007, R9 = 0xffffff9b, R10 = 0x00000038, R11 = 0x1ffffff3, R12 = 0xfffffff3, R13 = 0x00000001, R15 = 0xfffe7960
  - memory: all 0
- **Check:** `regress.py` compares all 16 integer and 16 FP registers, all 1024 memory words and the instruction count.
- **Actual result (RTL simulation, Icarus Verilog 12.0):**

| configuration | cycles | result |
|---|---|---|
| M1 scalar | 21 | PASS |
| Policy A | 10 | PASS |
| Policy B | 10 | PASS |
| A, unit latency | 10 | PASS |
| B, unit latency | 10 | PASS |
| Policy C | 13 | PASS |
| C, unit latency | 13 | PASS |

- **Evidence:** `python SHARED_Mandatory_Test_Programs/regression/regress.py -p SHARED_Mandatory_Test_Programs/directed_tests/test_05_dual_integer_ALU_issue.s`; also in the M3 EDA Playground bundle (`M3_.../simulation/m3_sim_results.log`).
- **Status:** PASS on every configuration
