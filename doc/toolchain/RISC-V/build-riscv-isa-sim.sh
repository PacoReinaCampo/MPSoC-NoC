#!/usr/bin/env bash
# Build Spike and install it under the RISC-V toolchain root.
set -euo pipefail

if [[ ${1:-} == --help ]]; then
    cat <<'EOF'
Usage: build-riscv-isa-sim.sh [--help]
Defaults: REPO_ROOT is ../../../WorkPath/ISA relative to this script, RISCV_ROOT is
/opt/riscv, PREFIX is /opt/riscv/sim, and JOBS is 8.
Set CXX to select the host C++ compiler.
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
source_dir="$repo_root/riscv-isa-sim"
prefix=${PREFIX:-$riscv_root/sim}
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

build_dir=$(mktemp -d "${TMPDIR:-/tmp}/riscv-isa-sim-build.XXXXXXXX")
stage="$build_dir/stage"
staged_prefix="$stage$prefix"
printf 'Building Spike in %s\n' "$build_dir"
cleanup() {
    local status=$?
    if (( status == 0 )) && [[ ${KEEP_BUILD:-0} != 1 ]]; then
        rm -rf -- "$build_dir"
    else
        printf 'Build directory retained at %s\n' "$build_dir" >&2
    fi
}
trap cleanup EXIT

if [[ ! -d $source_dir/berkeley-softfloat-3/source ]]; then
    git -C "$source_dir" submodule update --init --recursive -- berkeley-softfloat-3
fi

cd -- "$build_dir"
# Some hosts have Boost.Regex built against a newer libstdc++ than the default g++.
if [[ -z ${CXX:-} ]] && command -v g++-12 >/dev/null &&
    ! printf 'int main() {}\n' | g++ -x c++ - -Wl,--no-as-needed -lboost_regex -o boost-link >/dev/null 2>&1 &&
    printf 'int main() {}\n' | g++-12 -x c++ - -Wl,--no-as-needed -lboost_regex -o boost-link >/dev/null 2>&1; then
    export CXX=g++-12
fi
CFLAGS="${CFLAGS:--O2 -g0}" CXXFLAGS="${CXXFLAGS:--O2 -g0}" \
    "$source_dir/configure" --prefix="$prefix"
make -j"$jobs" spike

# Link the remaining tools serially to limit peak memory use.
make -j1 DESTDIR="$stage" install
test -x "$staged_prefix/bin/spike"

shopt -s dotglob
cp -a -- "$staged_prefix"/* "$prefix/"
printf 'Installed Spike in %s\n' "$prefix"
