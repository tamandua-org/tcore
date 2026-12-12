PKGS := rtl/isa_pkg.sv rtl/tcore_pkg.sv
RTL := $(PKGS) $(filter-out $(PKGS),$(wildcard rtl/*.sv))
SIM := $(wildcard sim/*.sv)

.PHONY: lint
lint:
	@set -e; \
	if ! command -v verible-verilog-syntax >/dev/null; then \
	    for bin in "$$HOME/Library/Application Support/Zed/extensions/work/verilog/"verible-*/bin; do \
	        if [ -x "$$bin/verible-verilog-syntax" ]; then export PATH="$$bin:$$PATH"; break; fi; \
	    done; \
	fi; \
	verible-verilog-syntax $(RTL) $(SIM); \
	verible-verilog-lint --rules=parameter-name-style=localparam_style:ALL_CAPS $(RTL) $(SIM)

.PHONY: test
test:
	verilator --binary --timing -j 4 --top-module tcore_tb $(RTL) $(SIM)
	./obj_dir/Vtcore_tb
