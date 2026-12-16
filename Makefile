VERILATOR ?= verilator
RTL := $(filter-out rtl/calculator_board_top.sv,$(wildcard rtl/*.sv))
SIM := $(wildcard sim/*.sv)
TESTS := $(basename $(notdir $(wildcard sim/*_tb.sv)))

.PHONY: test $(TESTS)
test: $(TESTS)

$(TESTS):
	mkdir -p build/$@
	$(VERILATOR) --binary --timing -Wno-fatal --top-module $@ --Mdir build/$@ $(RTL) $(SIM)
	build/$@/V$@

.PHONY: exhaustive
exhaustive:
	mkdir -p build/exhaustive
	$(VERILATOR) --binary --timing -Wno-fatal --top-module alu_exhaustive_tb --Mdir build/exhaustive rtl/alu.sv verification/alu_exhaustive_tb.sv
	build/exhaustive/Valu_exhaustive_tb
