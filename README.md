# COMP3005-TrackA-Extension2
Computer Organization Semester Project - LHI / LLO constant pair

**Track:** A (ISA extension) · **Extension:** #2 LHI / LLO constant pair · **Board:** Sipeed Tang Nano 9K

## Team
| Member | GitHub |
|--------|--------|
| Kudret Umutlu | KUYAKyazilim |
| Yakup | sibertailor |

## Layout
```
isa/        isa.json — single source of truth for encodings
sw/umasm/   assembler, disassembler
sw/workbench/core/  CPU model
sw/workbench/ui/    panes
sw/workbench/tests.yaml
logisim/    core.circ, extension cone, test vectors, screenshots
rtl/        core, extension, peripherals (keypad, 7seg, counters)
tb/         self-checking testbenches and trace dumper
constr/     board.cst, design.sdc
results/    CSV and generated tables used in the report
docs/       design document, AI usage declaration
```

Makefile targets: `asm sim cosim logisim-test synth flash test` · `./run.sh` prints every table in the report.
