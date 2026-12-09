#!/usr/bin/env bash
# Build and install the RISC-V tensor ISA tests.
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
exec "$script_dir/build-riscv-extension-tests.sh" tensor "$@"
