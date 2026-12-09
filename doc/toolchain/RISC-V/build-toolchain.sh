#!/usr/bin/env bash

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P) || exit 1
export REPO_ROOT=${REPO_ROOT:-"$script_dir/../../../WorkPath/ISA"}

bash "$script_dir/build-riscv-opcodes.sh" &&
bash "$script_dir/build-riscv-gdb.sh" &&
bash "$script_dir/build-riscv-gcc.sh" &&
bash "$script_dir/build-riscv-isa-sim.sh" &&
bash "$script_dir/build-riscv-tests.sh" &&
bash "$script_dir/build-sail-riscv.sh"
