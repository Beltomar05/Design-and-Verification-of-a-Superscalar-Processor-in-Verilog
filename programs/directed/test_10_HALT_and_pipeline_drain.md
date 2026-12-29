# Directed test 10 HALT and pipeline drain

- **Purpose:** HALT must wait for slow in-flight work (FMUL, loads) to finish, a HALT on a wrong path must not stop the machine, and instructions after the real HALT must not change any state.
- **Program:** [`test_10_HALT_and_pipeline_drain.s`](test_10_HALT_and_pipeline_drain.s) (ECE447-RISC32 assembly; `.word`/`.float` lines are the initial data memory)
- **Initial state:** all registers 0; data memory M[0] = 0x3fc00000, M[1] = 0x40200000
- **Expected final state (golden ISS, `asm_and_sim.py`):** 8 instructions; R1 = 0x00000001, R5 = 0x41610000, F1 = 0x3fc00000, F2 = 0x40200000, F3 = 0x40700000, F4 = 0x41610000
  - memory: M[0] = 0x3fc00000, M[1] = 0x40200000, M[2] = 0x41610000
- **Check:** `regress.py` compares all 16 integer and 16 FP registers, all 1024 memory words and the instruction count.
- **Actual result (RTL simulation, Icarus Verilog 12.0):**

| configuration | cycles | result |
|---|---|---|
| M1 scalar | 15 | PASS |
| Policy A | 14 | PASS |
| Policy B | 13 | PASS |
| A, unit latency | 10 | PASS |
| B, unit latency | 10 | PASS |
| Policy C | 21 | PASS |
| C, unit latency | 15 | PASS |

- **Evidence:** `python SHARED_Mandatory_Test_Programs/regression/regress.py -p SHARED_Mandatory_Test_Programs/directed_tests/test_10_HALT_and_pipeline_drain.s`; also in the M3 EDA Playground bundle (`M3_.../simulation/m3_sim_results.log`).
- **Status:** PASS on every configuration
