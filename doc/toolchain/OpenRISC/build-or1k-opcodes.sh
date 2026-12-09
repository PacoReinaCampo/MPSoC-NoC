#!/usr/bin/env bash
# Build OpenRISC Opcodes and install it under the OpenRISC toolchain root.
set -euo pipefail

if [[ ${1:-} == --help ]]; then
    cat <<'EOF'
Usage: build-or1k-opcodes.sh [--help]
Defaults: REPO_ROOT is the parent of this script's directory, RISCV_ROOT is
/opt/or1k, PREFIX is /opt/or1k/opcodes, and JOBS is 8.
Set KEEP_BUILD=1 to keep the temporary build directory.
EOF
    exit 0
fi
if (( $# != 0 )); then
    printf 'Usage: %s [--help]\n' "${0##*/}" >&2
    exit 2
fi

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
repo_root=$(cd -- "${REPO_ROOT:-$script_dir/..}" && pwd -P)
or1k_root=${RISCV_ROOT:-/opt/or1k}
source_dir="$repo_root/or1k-opcodes"
prefix=${PREFIX:-$or1k_root/opcodes}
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

build_dir=$(mktemp -d "${TMPDIR:-/tmp}/or1k-opcodes-build.XXXXXXXX")
stage="$build_dir/stage"
staged_prefix="$stage$prefix"
printf 'Building OpenRISC Opcodes in %s\n' "$build_dir"
cleanup() {
    local status=$?
    if (( status == 0 )) && [[ ${KEEP_BUILD:-0} != 1 ]]; then
        rm -rf -- "$build_dir"
    else
        printf 'Build directory retained at %s\n' "$build_dir" >&2
    fi
}
trap cleanup EXIT

package="$staged_prefix/lib/or1k-opcodes"
artifacts="$staged_prefix/share/or1k-opcodes"
mkdir -p -- "$package" "$artifacts" "$staged_prefix/bin"
cp -a -- "$source_dir/src" "$source_dir/extensions" "$package/"
cp -- "$source_dir"/{arg_lut.csv,causes.csv,csrs.csv,csrs32.csv,encoding.h} "$package/"
cat > "$staged_prefix/bin/or1k_opcodes" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
bin_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
export PYTHONPATH="$bin_dir/../lib/or1k-opcodes/src${PYTHONPATH:+:$PYTHONPATH}"
exec python3 -m or1k_opcodes "$@"
EOF
chmod +x "$staged_prefix/bin/or1k_opcodes"

cd -- "$artifacts"
"$staged_prefix/bin/or1k_opcodes" -c -go -chisel -sverilog -rust -latex \
    -spinalhdl 'rv*' 'unratified/rv*'
test -s encoding.out.h
test -s instr_dict.json

shopt -s dotglob
cp -a -- "$staged_prefix"/* "$prefix/"
printf 'Installed OpenRISC Opcodes in %s\n' "$prefix"
