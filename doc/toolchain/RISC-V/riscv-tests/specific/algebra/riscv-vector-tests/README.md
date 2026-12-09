# RISC-V Vector Tests

This suite covers the instruction mnemonics in the GreenCard `rv-v` and
`rv-vk` opcode tables. The checked-in catalogue preserves the variable fields,
match, mask and extension memberships from both tables. Each unique mnemonic
generates one physical-mode ELF for the selected XLEN. Identical encodings from
umbrella extensions share a case, and distinct encodings of the same mnemonic
run as consecutive variants in that case.

## Build

Use GNU Make 4.3 or newer, Python 3, RISC-V GCC and RISC-V objdump.
An out-of-tree build keeps the source checkout clean.

```sh
mkdir build
cd build
../configure --prefix=/opt/riscv/tests --with-xlen=64
make -j8
make install
```

Set `RISCV_GCC` or `RISCV_OBJDUMP` at configure time to select specific tools,
or use `build-riscv-vector-tests.sh` from the ToolChain directory. Set XLEN
to 32 there for RV32. ELF files, objdump output and a manifest are installed
under `share/riscv-vector-tests/isa`.

## Test format

Generated assembly and suite Makefrags appear in `build/generated`. Tests
use the `riscv-tests` physical harness, including its tohost exit protocol,
and use catalogue-defined instruction parcels for both 32- and 48-bit forms.
The shared generator writes the same fixtures for RV32 and RV64.

Run `report-riscv-vector-tests.py` from ToolChain. It verifies the target
opcode bytes in each ELF, then measures the fixture using the shared
`report-riscv-tests.py` engine. The suite CSV uses the general report's columns,
and the JSON uses the same schema with an additional `extension_suite` field
and per-test `fixture` details.

The shared engine records timed runs, instruction traces, counters, HTIF
results, and Sail/GDB diagnostics when the configured tools provide them.
Use `--test` for a mnemonic glob or `--test-pattern` for an ELF filename glob.
Use `--build-only` to verify the installed ELF encodings without a simulator,
or `--skip-sail` to run only Spike. Timing runs use one job by default.
Use `--jobs` to trade timing isolation for a faster suite-wide run. For RV32,
use `--xlen 32` and a separate output directory. The RV32 simulator profile reports 64-bit memory indices as
skipped after checking their ELF encodings.

JSON fixture coverage is `semantic` when the fixture checks an expected
result and `smoke` when it checks execution. Semantic fixtures include integer
and floating-point operations, bit manipulation, memory addressing and segment
layouts, and AES AddRoundKey. Full result fixtures can be added in
`isa/generate-tests.py`.

Run V, W and Y with their own Spike profiles. The GreenCard descriptions
share load and store encodings across these families. W/Y are project
extensions and use the project's patched Spike.
