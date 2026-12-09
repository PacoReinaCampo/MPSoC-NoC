#!/usr/bin/env bash
# Build RISC-V GCC and install it under the RISC-V toolchain root.
set -euo pipefail

if [[ ${1:-} == --help ]]; then
    cat <<'EOF'
Usage: build-riscv-gcc.sh [--help]
Defaults: REPO_ROOT is ../../../WorkPath/ISA relative to this script, RISCV_ROOT is
/opt/riscv, PREFIX is /opt/riscv/gcc, and JOBS is 8.
Set GDB_PREFIX to override the Binutils prefix or KEEP_BUILD=1 to keep the build.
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
source_dir="$repo_root/riscv-gcc"
prefix=${PREFIX:-$riscv_root/gcc}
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

build_dir=$(mktemp -d "${TMPDIR:-/tmp}/riscv-gcc-build.XXXXXXXX")
stage="$build_dir/stage"
staged_prefix="$stage$prefix"
printf 'Building RISC-V GCC in %s\n' "$build_dir"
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
gdb_prefix=${GDB_PREFIX:-$riscv_root/gdb}
binutils_tools="$gdb_prefix/$target/bin"
if [[ ! -x $binutils_tools/as || ! -x $binutils_tools/ld ]]; then
    printf '%s\n' 'Build GDB and Binutils first, or set GDB_PREFIX to their prefix.' >&2
    exit 1
fi
binutils_tools=$(realpath -- "$binutils_tools")
export PATH="$gdb_prefix/bin:$PATH"

# Copy the current checkout, including local changes and untracked sources.
# GNU GCC can then configure out of tree even after an in-tree build.
snapshot="$build_dir/source"
mkdir -p -- "$snapshot" "$build_dir/build"
git -C "$source_dir" ls-files --cached --others --exclude-standard --deduplicate -z \
    | (
        cd -- "$source_dir"
        while IFS= read -r -d '' file; do
            if [[ -f $file || -L $file ]]; then printf '%s\0' "$file"; fi
        done
    ) \
    | rsync -a --from0 --files-from=- -- "$source_dir/" "$snapshot/"

cd -- "$build_dir/build"
CFLAGS='-O1 -g0' CXXFLAGS='-O1 -g0' "$snapshot/configure" \
    --target="$target" --prefix="$prefix" \
    --with-arch=rv64gc --with-abi=lp64d --with-build-time-tools="$binutils_tools" \
    --enable-languages=c,c++ --with-newlib --without-headers \
    --disable-hosted-libstdcxx --disable-bootstrap --disable-multilib \
    --disable-nls --disable-shared --disable-threads --disable-libssp \
    --disable-libquadmath --disable-libgomp --disable-libsanitizer \
    --disable-libatomic --without-isl
make -j"$jobs" all-gcc all-target-libgcc
make DESTDIR="$stage" install-gcc install-target-libgcc

# Let GCC find the matching Binutils without requiring a PATH change at run time.
mkdir -p -- "$staged_prefix/$target/bin"
for tool in ar as ld nm objcopy objdump ranlib readelf strip; do
    test -x "$binutils_tools/$tool"
    ln -s -- "$binutils_tools/$tool" "$staged_prefix/$target/bin/$tool"
done
test -x "$staged_prefix/bin/$target-gcc"
test -x "$staged_prefix/bin/$target-g++"

shopt -s dotglob
cp -a -- "$staged_prefix"/* "$prefix/"
printf 'Installed RISC-V GCC in %s\n' "$prefix"
