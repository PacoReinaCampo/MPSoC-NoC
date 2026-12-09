#!/usr/bin/env bash
# Build Sail RISC-V and install it under the RISC-V toolchain root.
set -euo pipefail

if [[ ${1:-} == --help ]]; then
    cat <<'EOF'
Usage: build-sail-riscv.sh [--help]
Defaults: REPO_ROOT is ../../../WorkPath/ISA relative to this script, RISCV_ROOT is
/opt/riscv, PREFIX is /opt/riscv/sail, and JOBS is 8.
Requires Sail, GMP, and Z3 (bundled with Sail or available on PATH).
Set SAIL_BIN to select the Sail compiler.
Set KEEP_BUILD=1 to keep the temporary build directory.
EOF
    exit 0
fi
if (( $# != 0 )); then
    printf 'Usage: %s [--help]\n' "${0##*/}" >&2
    exit 2
fi

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
repo_root=$(cd -- "${REPO_ROOT:-$script_dir/../../../WorkPath/ISA}" && pwd -P)
riscv_root=${RISCV_ROOT:-/opt/riscv}
source_dir="$repo_root/sail-riscv"
prefix=${PREFIX:-$riscv_root/sail}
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

build_dir=$(mktemp -d "${TMPDIR:-/tmp}/sail-riscv-build.XXXXXXXX")
stage="$build_dir/stage"
staged_prefix="$stage$prefix"
printf 'Building Sail RISC-V in %s\n' "$build_dir"
cleanup() {
    local status=$?
    if (( status == 0 )) && [[ ${KEEP_BUILD:-0} != 1 ]]; then
        rm -rf -- "$build_dir"
    else
        printf 'Build directory retained at %s\n' "$build_dir" >&2
    fi
}
trap cleanup EXIT

sail_bin=${SAIL_BIN:-$(command -v sail || true)}
if [[ -z $sail_bin ]]; then
    sail_bin="$repo_root/sail/bin/sail"
fi
if [[ ! -x $sail_bin ]]; then
    printf '%s\n' 'Set SAIL_BIN to an installed Sail compiler.' >&2
    exit 1
fi
sail_bin=$(realpath -- "$sail_bin")
if [[ -x ${sail_bin%/*}/z3 ]]; then
    export PATH="${sail_bin%/*}:$PATH"
fi
if ! command -v z3 >/dev/null; then
    printf '%s\n' 'Install Z3 and put the z3 executable on PATH.' >&2
    exit 1
fi

# Sail's CMake rules generate Lean configuration files in the source tree.
snapshot="$build_dir/source"
mkdir -p -- "$snapshot"
rsync -a --exclude=/.git --exclude=/build/ -- "$source_dir/" "$snapshot/"
cmake -S "$snapshot" -B "$build_dir/build" \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$prefix" \
    -DSAIL_BIN="$sail_bin" -DDOWNLOAD_GMP=OFF -DENABLE_RISCV_TESTS=OFF
cmake --build "$build_dir/build" --parallel "$jobs" --target sail_riscv_sim
DESTDIR="$stage" cmake --install "$build_dir/build"
test -x "$staged_prefix/bin/sail_riscv_sim"

shopt -s dotglob
cp -a -- "$staged_prefix"/* "$prefix/"
printf 'Installed Sail RISC-V in %s\n' "$prefix"
