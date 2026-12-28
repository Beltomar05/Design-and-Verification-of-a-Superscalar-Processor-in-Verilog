# 15-Minute Live Demo Checklist

All six members must be able to explain any part of the design (spec section 9).

## Suggested running order (about 12 minutes + questions)

1. **Configuration (1 min).** M1 scalar baseline; M2 `superscalar_cpu_m2` with `POLICY` 0 (A) / 1 (B);
   M3 `superscalar_cpu_m3` (Policy C). Parameters: `UNIT_LATENCY_MODE`, `NUM_INT_ALUS`, `WINDOW_SIZE`,
   `ROB_SIZE`, `BTFN`.
2. **Run a program (2 min).** EDA Playground: paste
   `M3_Register_Renaming_and_Out_of_Order/outputs/simulation/eda_playground_m3_design.v` and
   `..._testbench.v`. Use Icarus Verilog 12.0, options `-Wall -g2012`, tick "Open EPWave after run",
   and set `ONLY = 6` (policy_b_mixed_latency) in the testbench. Locally:
   `python SHARED_Mandatory_Test_Programs/regression/regress.py -p SHARED_Mandatory_Test_Programs/programs/policy_b_mixed_latency.s`.
3. **Expected vs actual (1 min).** The PASS line means all 32 registers, all memory words and the
   instruction count equal the golden ISS (`asm_and_sim.py`).
4. **Waveform (2 min).** In EPWave add, under `dut_c`: `n_disp` (instructions dispatched per cycle),
   `fsel_v` / `lsel_v` (FP and load/store issue), `fp_out_v` (FP result), `c0` / `c1` (commits this
   cycle), `rob_head`, `rob_cnt` and `flush`. Show two commits in one cycle and an integer result
   that appears before the older FADD's `fp_out_v`. (Icarus does not dump arrays such as `ax_v`.)
5. **Hazards (2 min).** `M2_.../Policy_A_B_Comparison.md`: Policy A holds `ADD R3` until the FADD
   finishes; Policy B lets it finish first; the WAW on F6 is protected in both.
6. **Renaming and in-order commit (2 min).** `M3_.../RENAMING_EVIDENCE.md`: I4 `MULI R7` gets P40 and
   issues before I3 reads the old R7 (P39); commit stays in program order.
7. **Performance (2 min).** `M4_.../performance/results.md` and `speedup.png`: suite IPC
   0.719 / 0.846 / 0.959 / 1.029 for M1 / A / B / C.
8. **One design decision in detail (1 min).** For example, the static predictor: with not-taken
   prediction Policy C drops to IPC 0.728, below Policy A.
9. **Limitations (1 min).** Static prediction only; recovery at commit; loads cannot pass older
   stores; Policy C's deeper pipeline loses on very short programs.

## Checklist

- [ ] Identify the selected policy and explain the configuration.
- [ ] Run a short program in the simulator.
- [ ] Show expected versus actual architectural register/memory results.
- [ ] Show a waveform with relevant pipeline/issue activity.
- [ ] Explain a RAW/WAR/WAW or resource-conflict example.
- [ ] Demonstrate dual issue and identify both functional units.
- [ ] Demonstrate register renaming and in-order commit.
- [ ] Show actual performance counters and explain CPI/IPC.
- [ ] State limitations honestly and explain one design trade-off.
- [ ] Every one of the six members can explain their own part and the integrated design.
