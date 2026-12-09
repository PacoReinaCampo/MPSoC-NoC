#!/usr/bin/env bash
# Build RISC-V Tests and install it under the RISC-V toolchain root.
set -euo pipefail

if [[ ${1:-} == --help ]]; then
    cat <<'EOF'
Usage: build-riscv-tests.sh [--help]
Defaults: REPO_ROOT is the nearest supported source checkout (the parent of
this script's directory, then code/WorkPath/ISA), RISCV_ROOT is /opt/riscv,
PREFIX is /opt/riscv/tests, and JOBS is 8.
Set GCC_PREFIX, GDB_PREFIX, or OPCODES_SOURCE to override tool locations.
Set XLEN=32 for RV32. By default, build freestanding ISA tests, including
the RV64 counter-instrumented cases, under share/riscv-tests/isa.
With a target C library, set BUILD_LIBC_TESTS=1 for the virtual-memory harness
or BUILD_BENCHMARKS=1 for benchmarks (which also require libm).
Set PACKED_NATIVE=1 to use native P mnemonics in the repository P suite.
Set KEEP_BUILD=1 to keep the temporary build directory.
EOF
    exit 0
fi
if (( $# != 0 )); then
    printf 'Usage: %s [--help]\n' "${0##*/}" >&2
    exit 2
fi

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
default_repo_root="$script_dir/.."
if [[ ! -f $default_repo_root/riscv-tests/configure && -f $script_dir/../../../WorkPath/ISA/riscv-tests/configure ]]; then
    default_repo_root="$script_dir/../../../WorkPath/ISA"
fi
repo_root=$(cd -- "${REPO_ROOT:-$default_repo_root}" && pwd -P)
riscv_root=${RISCV_ROOT:-/opt/riscv}
source_dir="$repo_root/riscv-tests"
prefix=${PREFIX:-$riscv_root/tests}
jobs=${JOBS:-8}

if [[ $prefix != /* || ! $jobs =~ ^[1-9][0-9]*$ ]]; then
    printf '%s\n' 'Use an absolute PREFIX and a positive integer JOBS.' >&2
    exit 2
fi
prefix=$(realpath -m -- "$prefix")
if [[ $prefix == / || ! -d $source_dir ]]; then
    printf 'Check the installation prefix and source directory %s.\n' "$source_dir" >&2
    exit 2
fi
mkdir -p -- "$prefix"
if [[ ! -w $prefix ]]; then
    printf 'The current user needs write access to %s.\n' "$prefix" >&2
    exit 1
fi

build_dir=$(mktemp -d "${TMPDIR:-/tmp}/riscv-tests-build.XXXXXXXX")
stage="$build_dir/stage"
staged_prefix="$stage$prefix"
printf 'Building RISC-V Tests in %s\n' "$build_dir"
cleanup() {
    local status=$?
    if (( status == 0 )) && [[ ${KEEP_BUILD:-0} != 1 ]]; then
        rm -rf -- "$build_dir"
    else
        printf 'Build directory retained at %s\n' "$build_dir" >&2
    fi
}
trap cleanup EXIT

target=riscv64-unknown-elf
gcc_prefix=${GCC_PREFIX:-$riscv_root/gcc}
gdb_prefix=${GDB_PREFIX:-$riscv_root/gdb}
opcodes_source=${OPCODES_SOURCE:-$repo_root/riscv-opcodes}
xlen=${XLEN:-64}

if [[ $xlen != 32 && $xlen != 64 ]]; then
    printf '%s\n' 'Set XLEN to 32 or 64.' >&2
    exit 2
fi
gcc="$gcc_prefix/bin/$target-gcc"
objdump="$gdb_prefix/bin/$target-objdump"
if [[ ! -x $gcc || ! -x $objdump || ! -d $opcodes_source/extensions ]]; then
    printf '%s\n' 'Build GCC and GDB first and point OPCODES_SOURCE to riscv-opcodes.' >&2
    exit 1
fi
if [[ ! -f $source_dir/env/p/riscv_test.h ]]; then
    git -C "$source_dir" submodule update --init --recursive -- env
fi

export PATH="$gcc_prefix/bin:$gdb_prefix/bin:$PATH"
cd -- "$build_dir"
"$source_dir/configure" --prefix="$prefix" --target="$target" --with-xlen="$xlen"
make_options=("RISCV_PREFIX=$gcc_prefix/bin/$target-" "RISCV_GCC=$gcc"
    "RISCV_NM=$gdb_prefix/bin/$target-nm" "RISCV_OPCODES=$opcodes_source"
    "RISCV_OBJDUMP=$objdump --disassemble-all --disassemble-zeroes --section=.text --section=.text.startup --section=.text.init --section=.data")
if [[ ${BUILD_LIBC_TESTS:-0} != 1 ]]; then
    # The virtual-memory harness needs standard C headers.
    mapfile -t physical_only < <(
        sed -n 's/^\([a-z0-9_]*_v_tests\)[[:space:]]*=.*/\1=/p' \
            "$source_dir/isa/rv$xlen"*/Makefrag
    )
    make_options+=("${physical_only[@]}")
fi
if [[ ${PACKED_NATIVE:-0} != 1 ]]; then
    # The repository encoder handles draft P operand spellings, such as
    # negative packed-load immediates, used by the reference fixtures.
    make_options+=("rv${xlen}up_native=")
fi
make -j"$jobs" "${make_options[@]}" isa
make -j"$jobs" "${make_options[@]}" isa-extra

dest="$staged_prefix/share/riscv-tests/isa"
mkdir -p -- "$dest"
find isa -maxdepth 1 -type f \( -executable -o -name '*.dump' \) \
    -exec install -m 644 -t "$dest" -- {} +
for suite in uv uxw uxy; do
    test -s "$dest/rv${xlen}${suite}-p-segment"
done
if [[ $xlen == 64 ]]; then
    test -s "$dest/rv64uv-p-segment_counters"
    test -s "$dest/rv64mxt-p-transaction_counters"
fi

if [[ ${BUILD_BENCHMARKS:-0} == 1 ]]; then
    make -j"$jobs" "${make_options[@]}" benchmarks
    dest="$staged_prefix/share/riscv-tests/benchmarks"
    mkdir -p -- "$dest"
    find benchmarks -maxdepth 1 -type f \( -executable -o -name '*.dump' \) \
        -exec install -m 644 -t "$dest" -- {} +
fi

shopt -s dotglob
cp -a -- "$staged_prefix"/* "$prefix/"
printf 'Installed RISC-V Tests in %s\n' "$prefix"
