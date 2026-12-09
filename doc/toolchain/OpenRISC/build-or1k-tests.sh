#!/usr/bin/env bash
# Build OpenRISC Tests and install it under the OpenRISC toolchain root.
set -euo pipefail

if [[ ${1:-} == --help ]]; then
    cat <<'EOF'
Usage: build-or1k-tests.sh [--help]
Defaults: REPO_ROOT is ../../../WorkPath/ISA relative to this script, OR1K_ROOT is
/opt/or1k, PREFIX is /opt/or1k/tests, and JOBS is 8.
Set GCC_PREFIX, GDB_PREFIX, or NEWLIB_DIR to override tool locations.
By default, build freestanding assembly tests for Or1ksim in delay-slot mode.
Set BUILD_LIBC_TESTS=1 to also build the C tests with OpenRISC Newlib.
The default Newlib fallback is /opt/or1k-elf-gcc/or1k-elf.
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
source_dir="$repo_root/or1k-tests"
prefix=${PREFIX:-$or1k_root/tests}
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

build_dir=$(mktemp -d "${TMPDIR:-/tmp}/or1k-tests-build.XXXXXXXX")
stage="$build_dir/stage"
staged_prefix="$stage$prefix"
printf 'Building OpenRISC Tests in %s\n' "$build_dir"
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
compiler_flags=()
newlib_dir=
if [[ ${BUILD_LIBC_TESTS:-0} == 1 ]] &&
    [[ -n ${NEWLIB_DIR:-} || $("$gcc" -print-file-name=libc.a) == libc.a ]]; then
    newlib_dir=${NEWLIB_DIR:-/opt/or1k-elf-gcc/or1k-elf}
    if [[ ! -f $newlib_dir/include/or1k-asm.h || ! -f $newlib_dir/lib/libc.a ]]; then
        printf 'Set NEWLIB_DIR to an OpenRISC Newlib installation (checked %s).\n' "$newlib_dir" >&2
        exit 1
    fi
    newlib_dir=$(realpath -- "$newlib_dir")
    # Make uses CC as a shell command. Pass paths through the environment.
    export OR1K_TEST_NEWLIB="$newlib_dir"
    compiler_flags+=('-isystem "$$OR1K_TEST_NEWLIB/include"' '-B"$$OR1K_TEST_NEWLIB/lib/"')
fi
export OR1K_TEST_GCC="$gcc"
export OR1K_TEST_BINUTILS="$gdb_prefix/$target/bin/"

# The native Makefile writes build/ and libsupport.a inside its tree.
rsync -a --exclude=/build/ --exclude='*.o' --exclude='*.a' -- \
    "$source_dir/native/" "$build_dir/native/"
cd -- "$build_dir/native"
board=or1ksim_or1k
make_options=("TARGET=$board" "CROSS_COMPILE=$target-")
# Use GDB's delay-slot macros when the compiler has no target headers.
export OR1K_ASM_INCLUDE="$repo_root/or1k-gdb/sim/testsuite/or1k"
make -j"$jobs" "${make_options[@]}" \
    'CC="$$OR1K_TEST_GCC" -B"$$OR1K_TEST_BINUTILS" -ffreestanding -nodefaultlibs -idirafter "$$OR1K_ASM_INCLUDE"' all-asm
if [[ ${BUILD_LIBC_TESTS:-0} == 1 ]]; then
    # Older Newlib crt0 needs _init and _fini from its matching GCC CRT files.
    if [[ -n $newlib_dir ]] &&
        "$objdump" -t "$newlib_dir/lib/crt0.o" | awk '/\*UND\*[[:space:]].*[[:space:]]_init$/ { found=1 } END { exit !found }' &&
        [[ $("$gcc" -print-file-name=crti.o) == crti.o ]]; then
        legacy_gcc="$newlib_dir/../bin/$target-gcc"
        if [[ ! -x $legacy_gcc ]]; then
            printf '%s\n' 'Use Newlib with a compatible crt0.o or provide its matching GCC next to the target directory.' >&2
            exit 1
        fi
        legacy_crti=$("$legacy_gcc" -print-file-name=crti.o)
        if [[ ! -f $legacy_crti || ! -f ${legacy_crti%/*}/crtn.o ]]; then
            printf '%s\n' 'The legacy OpenRISC toolchain needs crti.o and crtn.o.' >&2
            exit 1
        fi
        export OR1K_TEST_LEGACY_CRT="$build_dir/legacy-crt"
        mkdir -p -- "$OR1K_TEST_LEGACY_CRT"
        cp -- "$legacy_crti" "${legacy_crti%/*}/crtn.o" "$OR1K_TEST_LEGACY_CRT/"
        export OR1K_TEST_CRT_SPECS="$build_dir/or1k-crt.specs"
        cat > "$OR1K_TEST_CRT_SPECS" <<'EOF'
*startfile:
crt0.o%s crti.o%s crtbegin.o%s

*endfile:
crtend.o%s crtn.o%s
EOF
        compiler_flags+=('-B"$$OR1K_TEST_LEGACY_CRT/"' '-specs="$$OR1K_TEST_CRT_SPECS"')
    fi
    # Legacy Newlib defines putchar as a function-like macro in stdio.h.
    sed -i 's/^extern int putchar (int c);$/extern int (putchar) (int c);/' include/support.h
    c_tests=()
    while IFS= read -r test_source; do
        [[ $test_source == *.c ]] || continue
        if [[ -f $test_source ]]; then
            c_tests+=("$test_source")
        else
            printf 'Skipping missing test source %s from %s.tests.\n' "$test_source" "$board" >&2
        fi
    done < "$board.tests"
    make -j"$jobs" "${make_options[@]}" "CC=\"\$\$OR1K_TEST_GCC\" -B\"\$\$OR1K_TEST_BINUTILS\" ${compiler_flags[*]}" "CTESTS=${c_tests[*]}" all-c
fi

install -Dm644 "etc/or1ksim/sim.cfg" "$staged_prefix/share/or1k-tests/sim.cfg"
dest="$staged_prefix/share/or1k-tests/isa"
while IFS= read -r -d '' elf; do
    installed="$dest/${elf##*/}"
    install -Dm644 "$elf" "$installed"
    "$objdump" -d -S "$elf" > "$installed.dump"
done < <(find build -type f -executable -print0)
test -s "$dest/or1k-basic"

shopt -s dotglob
cp -a -- "$staged_prefix"/* "$prefix/"
printf 'Installed OpenRISC Tests in %s\n' "$prefix"
