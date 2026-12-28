# ECE447 Superscalar Processor -- submission Makefile (run from FINAL_SUBMISSION/)
#
# Single-command regression:   make regress-all
# Without GNU make (Windows):  python scripts/regress.py -s all -c all
# Needs Icarus Verilog 12 (iverilog, vvp) and Python 3 (+ matplotlib for `make perf`).

PYTHON ?= python
BUILD  := build

.PHONY: help regress regress-all top m1 m2 m3 random perf tables clean
help:
	@echo "Targets:"
	@echo "  regress      - benchmarks + directed + preloaded Sheet 4 tests on M1, A, B, C (both latency modes)"
	@echo "  regress-all  - everything: + 100 random programs, every Policy C sweep, the policy-select top level"
	@echo "  top          - the single top level rtl/m3/superscalar_top.v with POLICY = 0, 1, 2"
	@echo "  m1 / m2 / m3 - the milestone testbenches (M1: 7 tests, M2: 9 tests, M3: 23 programs)"
	@echo "  random       - generate 100 new random programs and run them on every configuration"
	@echo "  perf         - performance tables and charts -> docs/performance"
	@echo "  tables       - cycle-by-cycle execution tables -> docs/cycle_tables"

regress:
	$(PYTHON) scripts/regress.py -s default -c main

regress-all:
	$(PYTHON) scripts/regress.py -s all -c all

top:
	$(PYTHON) scripts/regress.py -s default -c TA TB TC

m1:
	mkdir -p $(BUILD)
	iverilog -g2012 -I rtl/m1 -I tb -o $(BUILD)/m1.vvp rtl/m1/*.v tb/tb_scalar_cpu.v
	cd $(BUILD) && vvp -n m1.vvp | tail -4

m2:
	mkdir -p $(BUILD)
	iverilog -g2012 -I rtl/m1 -I tb -o $(BUILD)/m2.vvp rtl/m1/*.v rtl/m2/*.v tb/tb_superscalar_m2.v
	cd $(BUILD) && vvp -n m2.vvp | tail -4

m3:
	mkdir -p $(BUILD)
	iverilog -g2012 -o $(BUILD)/m3.vvp simulation/m3/eda_playground_m3_design.v simulation/m3/eda_playground_m3_testbench.v
	cd $(BUILD) && vvp -n m3.vvp | tail -3

random:
	$(PYTHON) scripts/gen_random.py -n 100
	$(PYTHON) scripts/regress.py -s random -c all

perf:
	$(PYTHON) scripts/perf.py

tables:
	$(PYTHON) scripts/pipetable.py programs/policy_b_mixed_latency.s -c A B C
	$(PYTHON) scripts/pipetable.py programs/sheet4_q1_dep12.s -c A B C Au Cu
	$(PYTHON) scripts/pipetable.py programs/preloaded/sheet4_q1_dep12_preload.s -c Au Bu Cu Cu_alu4
	$(PYTHON) scripts/pipetable.py programs/sheet4_q2_rename8_before.s -c Bu Cu_alu4
	$(PYTHON) scripts/pipetable.py programs/sheet4_q2_rename8_after.s -c Bu Cu_alu4
	$(PYTHON) scripts/pipetable.py programs/preloaded/sheet4_q2_rename8_before_preload.s -c Bu Cu_alu4
	$(PYTHON) scripts/pipetable.py programs/array64_unroll2.s -c A B C

clean:
	rm -rf $(BUILD)
