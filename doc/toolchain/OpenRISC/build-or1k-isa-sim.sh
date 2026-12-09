#!/usr/bin/env bash
# Build Or1ksim and install it under the OpenRISC toolchain root.
set -euo pipefail

if [[ ${1:-} == --help ]]; then
    cat <<'EOF'
Usage: build-or1k-isa-sim.sh [--help]
Defaults: REPO_ROOT is ../../../WorkPath/ISA relative to this script, OR1K_ROOT is
/opt/or1k, PREFIX is /opt/or1k/sim, and JOBS is 8.
Requires libbsd development files if the host C library lacks strlcat.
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
or1k_root=${OR1K_ROOT:-/opt/or1k}
source_dir="$repo_root/or1k-isa-sim"
prefix=${PREFIX:-$or1k_root/sim}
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

build_dir=$(mktemp -d "${TMPDIR:-/tmp}/or1k-isa-sim-build.XXXXXXXX")
stage="$build_dir/stage"
staged_prefix="$stage$prefix"
printf 'Building Or1ksim in %s\n' "$build_dir"
cleanup() {
    local status=$?
    if (( status == 0 )) && [[ ${KEEP_BUILD:-0} != 1 ]]; then
        rm -rf -- "$build_dir"
    else
        printf 'Build directory retained at %s\n' "$build_dir" >&2
    fi
}
trap cleanup EXIT

# Automake may regenerate configure during the build.
snapshot="$build_dir/source"
rsync -a --exclude=/.git --exclude=/autom4te.cache/ -- "$source_dir/" "$snapshot/"
cd -- "$build_dir"

# Older host C libraries provide strlcat through libbsd.
read -r -a host_cc <<< "${CC:-cc}"
export LIBS=${LIBS:-}
if ! printf '#include <string.h>\nint main(void) { char s[2] = ""; return strlcat(s, "a", sizeof s) != 1; }\n' |
    "${host_cc[@]}" -Werror=implicit-function-declaration -x c - -o strlcat-probe 2>/dev/null; then
    sed -i '/^#include <string\.h>$/a #include <bsd/string.h>' \
        "$snapshot/argtable2/argtable2.c"
    LIBS="${LIBS:+$LIBS }-lbsd"
fi

CFLAGS="${CFLAGS:--O2 -g0}" CXXFLAGS="${CXXFLAGS:--O2 -g0}" \
    "$snapshot/configure" --target=or1k-elf --prefix="$prefix"
make -j"$jobs"
make -j1 DESTDIR="$stage" install
test -x "$staged_prefix/bin/or1k-elf-sim"

shopt -s dotglob
cp -a -- "$staged_prefix"/* "$prefix/"
printf 'Installed Or1ksim in %s\n' "$prefix"
