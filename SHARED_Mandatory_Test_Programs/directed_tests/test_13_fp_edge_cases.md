# Directed test 13 fp edge cases

- **Purpose:** simplified binary32 FP edge cases: signs, cancellation to zero, overflow saturation and long dependent chains.
- **Program:** [`test_13_fp_edge_cases.s`](test_13_fp_edge_cases.s) (ECE447-RISC32 assembly; `.word`/`.float` lines are the initial data memory)
- **Initial state:** all registers 0; data memory M[0] = 0xbfc00000, M[1] = 0x40100000, M[2] = 0x3e000000, M[3] = 0x7149f2ca
- **Expected final state (golden ISS, `asm_and_sim.py`):** 16 instructions; F1 = 0xbfc00000, F2 = 0x40100000, F3 = 0x3e000000, F4 = 0x7149f2ca, F5 = 0xc0580000, F6 = 0xbed80000, F8 = 0x3f400000, F9 = 0x7f7fffff, F10 = 0x7f7fffff, F11 = 0xbf400000
  - memory: M[0] = 0xbfc00000, M[1] = 0x40100000, M[2] = 0x3e000000, M[3] = 0x7149f2ca, M[4] = 0xc0580000, M[6] = 0x7f7fffff, M[7] = 0x7f7fffff, M[8] = 0xbf400000
- **Check:** `regress.py` compares all 16 integer and 16 FP registers, all 1024 memory words and the instruction count.
- **Actual result (RTL simulation, Icarus Verilog 12.0):**

| configuration | cycles | result |
|---|---|---|
| M1 scalar | 21 | PASS |
| Policy A | 21 | PASS |
| Policy B | 20 | PASS |
| A, unit latency | 16 | PASS |
| B, unit latency | 16 | PASS |
| Policy C | 23 | PASS |
| C, unit latency | 18 | PASS |

- **Evidence:** `python SHARED_Mandatory_Test_Programs/regression/regress.py -p SHARED_Mandatory_Test_Programs/directed_tests/test_13_fp_edge_cases.s`; also in the M3 EDA Playground bundle (`M3_.../simulation/m3_sim_results.log`).
- **Status:** PASS on every configuration
