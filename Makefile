# COMP3005 Track A + Extension 2 — Makefile targets required by the brief (Appendix C).
# Each target is a stub; fill in as the tools are built.

.PHONY: asm sim cosim logisim-test synth flash test

asm:
	@echo "TODO: run umasm on the program -> build/program.hex"

sim:
	@echo "TODO: run the RTL testbench (iverilog / Verilator)"

cosim:
	@echo "TODO: diff Workbench, Logisim and RTL traces"

logisim-test:
	@echo "TODO: run Logisim-evolution test vectors headless"

synth:
	@echo "TODO: one command that reproduces the bitstream"

flash:
	@echo "TODO: openFPGALoader -f (internal flash, not SRAM)"

test:
	@echo "TODO: self-checking testbenches"
