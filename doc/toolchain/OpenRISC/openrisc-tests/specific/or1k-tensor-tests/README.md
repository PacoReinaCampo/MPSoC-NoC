# OpenRISC tensor tests

This suite has 94 cases, one per mnemonic or reserved encoding in the GreenCard
ORYDX32 and ORYDX64 instruction tables. Both tables describe the same opcode
patterns. The supported toolchain builds big-endian OpenRISC ELF32 executables.

Fixtures check descriptor validation and dispatch, non-retiring status polling, result visibility, agent faults, and handle retirement.

## Build and report

Run `build-or1k-tensor-tests.sh` and `report-or1k-tensor-tests.py` from ToolChain/OpenRISC.
Set `PREFIX` to an absolute writable installation root if needed. The default is
`/opt/or1k/tests`. The installed layout contains `share/or1k-tensor-tests/isa`
with one ELF and disassembly per case, alongside `sim.cfg`, `manifest.json`
and the trace reference. Source fixtures are in `native/or1k` and the assembly
test list is `native/or1ksim_or1k.tests`.

Use `--test-pattern` to select specific files. The reporter validates the ELF
word at `test_insn` and uses the common `report-or1k-tests.py` runner for traces,
model instruction and cycle counts, host timings, and remote GDB. Trace reference
counts apply to matching ELF images and simulator configuration. They were
recorded in a passing run and checked in a separate run.
