#!/usr/bin/env bash
# Build an OpenRISC extension suite and install it under the toolchain root.
set -euo pipefail

family=$1
shift
suite=or1k-$family-tests

if [[ ${1:-} == --help ]]; then
    cat <<HELP
Usage: build-$suite.sh [--help]
Defaults: REPO_ROOT is ../../../WorkPath/ISA relative to this script, OR1K_ROOT is
/opt/or1k, PREFIX is /opt/or1k/tests, and JOBS is 8.
Set GCC_PREFIX or GDB_PREFIX to override tool locations.
Build freestanding ELF32 assembly tests for Or1ksim in delay-slot mode.
Set KEEP_BUILD=1 to keep the temporary build directory.
HELP
    exit 0
fi
if (( $# != 0 )); then
    printf 'Usage: build-%s.sh [--help]\n' "$suite" >&2
    exit 2
fi

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
repo_root=$(cd -- "${REPO_ROOT:-$script_dir/../../../WorkPath/ISA}" && pwd -P)
or1k_root=${OR1K_ROOT:-/opt/or1k}
source_dir="$repo_root/$suite/native"
prefix=${PREFIX:-$or1k_root/tests}
jobs=${JOBS:-8}

if [[ $prefix != /* || ! $jobs =~ ^[1-9][0-9]*$ ]]; then
    printf '%s\n' 'Use an absolute PREFIX and a positive integer JOBS.' >&2
    exit 2
fi
prefix=$(realpath -m -- "$prefix")
if [[ $prefix == / || ! -f $source_dir/manifest.json ]]; then
    printf 'Check the installation prefix and source directory %s.\n' "$source_dir" >&2
    exit 2
fi
mkdir -p -- "$prefix"
if [[ ! -w $prefix ]]; then
    printf 'The current user needs write access to %s.\n' "$prefix" >&2
    exit 1
fi

build_dir=$(mktemp -d "${TMPDIR:-/tmp}/$suite-build.XXXXXXXX")
stage="$build_dir/stage/share/$suite"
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

target=or1k-elf
gcc_prefix=$(realpath -m -- "${GCC_PREFIX:-$or1k_root/gcc}")
gdb_prefix=$(realpath -m -- "${GDB_PREFIX:-$or1k_root/gdb}")
gcc="$gcc_prefix/bin/$target-gcc"
objdump="$gdb_prefix/bin/$target-objdump"
if [[ ! -x $gcc || ! -x $objdump ]]; then
    printf '%s\n' 'Build OpenRISC GCC and Binutils first, or set GCC_PREFIX and GDB_PREFIX.' >&2
    exit 1
fi
export PATH="$gcc_prefix/bin:$gdb_prefix/bin:$PATH"
export OR1K_TEST_GCC="$gcc"
export OR1K_TEST_BINUTILS="$gdb_prefix/$target/bin/"

rsync -a --exclude=/build/ --exclude='*.o' --exclude='*.a' -- "$source_dir/" "$build_dir/native/"
cd -- "$build_dir/native"
make -j"$jobs" "TARGET=or1ksim_or1k" "CROSS_COMPILE=$target-" \
    'CC="$$OR1K_TEST_GCC" -B"$$OR1K_TEST_BINUTILS" -ffreestanding -nodefaultlibs' all-asm

install -Dm644 etc/or1ksim/sim.cfg "$stage/sim.cfg"
install -Dm644 manifest.json "$stage/manifest.json"
if [[ -f trace-reference.json ]]; then
    install -Dm644 trace-reference.json "$stage/trace-reference.json"
fi
while IFS= read -r -d '' elf; do
    installed="$stage/isa/${elf##*/}"
    install -Dm644 "$elf" "$installed"
    "$objdump" -d -S "$elf" > "$installed.dump"
done < <(find build -type f -executable -print0)
python3 "$script_dir/report-or1k-extension-tests.py" "$family" "$stage" "$objdump"

dest="$prefix/share/$suite"
mkdir -p -- "$dest"
(
    flock -x 9
    cp -a -- "$stage/isa" "$stage/sim.cfg" "$dest/"
    if [[ -f $stage/trace-reference.json ]]; then
        install -m 644 -- "$stage/trace-reference.json" "$dest/.trace-reference.json"
        mv -f -- "$dest/.trace-reference.json" "$dest/trace-reference.json"
    fi
    install -m 644 -- "$stage/manifest.json" "$dest/.manifest.json"
    mv -f -- "$dest/.manifest.json" "$dest/manifest.json"
) 9>"$dest/.install.lock"
printf 'Installed %s in %s\n' "$suite" "$dest"
