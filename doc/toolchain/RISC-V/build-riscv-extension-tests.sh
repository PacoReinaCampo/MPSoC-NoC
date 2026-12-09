#!/usr/bin/env bash
# Build the extension ISA tests with the split RISC-V toolchain.
set -euo pipefail

family=$1
shift
suite=riscv-$family-tests

if [[ ${1:-} == --help ]]; then
    cat <<EOF
Usage: build-$suite.sh [--help]
Defaults: REPO_ROOT is the nearest source checkout, then code/WorkPath/ISA.
RISCV_ROOT is /opt/riscv, PREFIX is /opt/riscv/tests, JOBS is 8, and XLEN is 64.
Set GCC_PREFIX or GDB_PREFIX to override tool locations.
Set KEEP_BUILD=1 to retain the build directory.
Install the ELF files, dumps, and manifest in share/$suite/isa.
EOF
    exit 0
fi
if (( $# != 0 )); then
    printf 'Usage: build-%s.sh [--help]\n' "$suite" >&2
    exit 2
fi

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
default_repo_root="$script_dir/.."
if [[ ! -f $default_repo_root/$suite/configure ]]; then
    default_repo_root="$script_dir/../../../WorkPath/ISA"
fi
repo_root=$(cd -- "${REPO_ROOT:-$default_repo_root}" && pwd -P)
source_dir="$repo_root/$suite"
riscv_root=${RISCV_ROOT:-/opt/riscv}
prefix=${PREFIX:-$riscv_root/tests}
jobs=${JOBS:-8}
xlen=${XLEN:-64}

if [[ $prefix != /* || ! $jobs =~ ^[1-9][0-9]*$ || ! $xlen =~ ^(32|64)$ ]]; then
    printf '%s\n' 'Use an absolute PREFIX, a positive integer JOBS, and XLEN=32 or 64.' >&2
    exit 2
fi
prefix=$(realpath -m -- "$prefix")
if [[ $prefix == / || ! -x $source_dir/configure ]]; then
    printf 'Check the installation prefix and source directory %s.\n' "$source_dir" >&2
    exit 2
fi

target=riscv64-unknown-elf
gcc_prefix=${GCC_PREFIX:-$riscv_root/gcc}
gdb_prefix=${GDB_PREFIX:-$riscv_root/gdb}
gcc="$gcc_prefix/bin/$target-gcc"
objdump="$gdb_prefix/bin/$target-objdump"
if [[ ! -x $gcc || ! -x $objdump ]]; then
    printf '%s\n' 'Build GCC and GDB first or set GCC_PREFIX and GDB_PREFIX.' >&2
    exit 1
fi
dest="$prefix/share/$suite/isa"
mkdir -p -- "$dest"
if [[ ! -w $dest ]]; then
    printf 'The current user needs write access to %s.\n' "$dest" >&2
    exit 1
fi

build_dir=$(mktemp -d "${TMPDIR:-/tmp}/$suite-build.XXXXXXXX")
printf 'Building %s in %s\n' "$suite" "$build_dir"
cleanup() {
    local status=$?
    if (( status == 0 )) && [[ ${KEEP_BUILD:-0} != 1 ]]; then
        rm -rf -- "$build_dir"
    else
        printf 'Build directory retained at %s\n' "$build_dir" >&2
    fi
}
trap cleanup EXIT

export PATH="$gcc_prefix/bin:$gdb_prefix/bin:$PATH"
cd -- "$build_dir"
"$source_dir/configure" --prefix="$prefix" --with-xlen="$xlen"
make -j"$jobs" "RISCV_GCC=$gcc" "RISCV_OBJDUMP=$objdump --disassemble-all --disassemble-zeroes --section=.text --section=.text.init" isa
make DESTDIR="$build_dir/stage" install
staged="$build_dir/stage$dest"

# Publish the manifest after the ELF and dump files.
(
    flock -x 9
    find "$staged" -maxdepth 1 -type f ! -name 'manifest-*.json' \
        -exec install -m 644 -t "$dest" -- {} +
    install -m 644 "$staged/manifest-rv$xlen.json" "$dest/.manifest-rv$xlen.json"
    mv -f -- "$dest/.manifest-rv$xlen.json" "$dest/manifest-rv$xlen.json"
) 9>"$dest/.install.lock"
printf 'Installed %s in %s\n' "$suite" "$dest"
