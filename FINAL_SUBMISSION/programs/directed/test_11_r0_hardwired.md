# Directed test 11 r0 hardwired

- **Purpose:** R0 is hard-wired to zero and creates no dependences; F0 is a normal writable FP register.
- **Program:** [`test_11_r0_hardwired.s`](test_11_r0_hardwired.s) (ECE447-RISC32 assembly; `.word`/`.float` lines are the initial data memory)
- **Initial state:** all registers 0; data memory M[0] = 0x0000004d, M[1] = 0x40600000
- **Expected final state (golden ISS, `asm_and_sim.py`):** 11 instructions; R3 = 0x00000001
  - memory: M[0] = 0x0000004d
- **Check:** `regress.py` compares all 16 integer and 16 FP registers, all 1024 memory words and the instruction count.
- **Actual result (RTL simulation, Icarus Verilog 12.0):**

| configuration | cycles | result |
|---|---|---|
| M1 scalar | 19 | PASS |
| Policy A | 17 | PASS |
| Policy B | 15 | PASS |
| A, unit latency | 11 | PASS |
| B, unit latency | 11 | PASS |
| Policy C | 20 | PASS |
| C, unit latency | 18 | PASS |

- **Evidence:** `python SHARED_Mandatory_Test_Programs/regression/regress.py -p SHARED_Mandatory_Test_Programs/directed_tests/test_11_r0_hardwired.s`; also in the M3 EDA Playground bundle (`M3_.../simulation/m3_sim_results.log`).
- **Status:** PASS on every configuration
