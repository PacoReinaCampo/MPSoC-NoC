#!/usr/bin/env bash
# Check segmented memory and elementwise addition on a vector, a matrix, and a tensor.
set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P) || exit 1
export REPO_ROOT=${REPO_ROOT:-"$script_dir/../../../WorkPath/ISA"}

if [[ ${1:-} == --help ]]; then
    cat <<'HELP'
Usage: test-riscv-vwy.sh [--help]
Defaults: REPO_ROOT is the parent of this script's directory, and RISCV_ROOT
is /opt/riscv. Set GCC_PREFIX, GDB_PREFIX, or SIM_PREFIX to override tool
locations. Set TEST_TIMEOUT to change the 60s limit per profile.
If the riscv-tests headers are unavailable, use the built-in bare-metal
harness. Print each compiler, disassembler, and simulator result,
including the matrix and tensor read back from Spike.
Set KEEP_BUILD=1 to retain the test files and logs.
HELP
    exit 0
fi
if (( $# != 0 )); then
    printf 'Usage: %s [--help]\n' "${0##*/}" >&2
    exit 2
fi

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
repo_root=$(cd -- "${REPO_ROOT:-$script_dir/..}" && pwd -P)
riscv_root=${RISCV_ROOT:-/opt/riscv}
source_dir="$repo_root/riscv-tests"
gcc_prefix=${GCC_PREFIX:-$riscv_root/gcc}
gdb_prefix=${GDB_PREFIX:-$riscv_root/gdb}
sim_prefix=${SIM_PREFIX:-$riscv_root/sim}
target=riscv64-unknown-elf
gcc="$gcc_prefix/bin/$target-gcc"
gdb="$gdb_prefix/bin/$target-gdb"
spike="$sim_prefix/bin/spike"

printf 'RISC-V V/W/Y segmented-memory smoke test\n'
printf '  GCC   %s\n  GDB   %s\n  Spike %s\n' "$gcc" "$gdb" "$spike"

missing_tool=0
for tool in "$gcc" "$gdb" "$spike"; do
    if [[ ! -f $tool || ! -x $tool ]]; then
        printf '[FAIL] Executable unavailable: %s\n' "$tool" >&2
        missing_tool=1
    fi
done
if (( missing_tool )); then
    printf 'Summary: 0 profiles run.\n' >&2
    exit 1
fi

build_dir=$(mktemp -d "${TMPDIR:-/tmp}/riscv-vwy-test.XXXXXXXX")
cleanup() {
    local status=$?
    if (( status == 0 )) && [[ ${KEEP_BUILD:-0} != 1 ]]; then
        rm -rf -- "$build_dir"
    else
        printf 'Build directory retained at %s\n' "$build_dir" >&2
    fi
}
trap cleanup EXIT

if [[ -f $source_dir/env/p/riscv_test.h && -f $source_dir/env/p/link.ld
      && -f $source_dir/isa/macros/scalar/test_macros.h ]]; then
    printf '  Harness: riscv-tests (%s)\n' "$source_dir"
    harness_flags=(-DUSE_RISCV_TESTS -I"$source_dir/env/p"
        -I"$source_dir/isa/macros/scalar" -T"$source_dir/env/p/link.ld")
else
    printf '  Harness: built-in bare-metal startup\n'
    harness_flags=(-mno-relax -T"$build_dir/segment.ld")
    cat > "$build_dir/segment.ld" <<'LD'
OUTPUT_ARCH(riscv)
ENTRY(_start)

PHDRS
{
    code PT_LOAD FLAGS(5);
    data PT_LOAD FLAGS(6);
}

SECTIONS
{
    . = 0x80000000;
    .text : { *(.text.init) *(.text .text.*) } :code
    . = ALIGN(4096);
    .tohost : { KEEP(*(.tohost)) } :data
    .data : { *(.data .data.*) } :data
}
LD
fi

# The W and Y segment fields hold two operands in row-major order.
cat > "$build_dir/segment.S" <<'ASM'
#ifdef USE_RISCV_TESTS
#include "riscv_test.h"
#include "test_macros.h"
RVTEST_RV64UV
RVTEST_CODE_BEGIN
#else
#define TESTNUM gp
    .section .text.init, "ax"
    .balign 4
    .globl _start
_start:
    la t0, trap_handler
    csrw mtvec, t0
    li t0, (1 << 9)          # mstatus.VS = Initial
    csrs mstatus, t0
    csrwi vcsr, 0
#endif

.globl algebra_test
.type algebra_test, @function
algebra_test:
    li TESTNUM, 2
    li a1, (LAYERS * ROWS * COLS)
    SET_LENGTH a0, a1, e8, m1, tu, mu
    bne a0, a1, fail

    li TESTNUM, 3
    la a0, input
    LOAD_SEGMENT REG8, (a0)
    ADD_ELEMENTS REG8, REG9, REG8
    la a0, result
    STORE_SEGMENT REG8, (a0)

    la a1, expected
#if defined(PROFILE_V)
    la a2, result_end
1:
    lbu t0, 0(a0)
    lbu t1, 0(a1)
    bne t0, t1, fail
    addi a0, a0, 1
    addi a1, a1, 1
    bne a0, a2, 1b
#else
    li a2, LAYERS
.Lcheck_layer:
    li a3, ROWS
.Lcheck_row:
    li a4, COLS
.Lcheck_column:
    lbu t0, 0(a0)           # Sum for this coordinate.
    lbu t1, 0(a1)
    bne t0, t1, fail
    lbu t0, 1(a0)           # The second segment field stays unchanged.
    lbu t1, 1(a1)
    bne t0, t1, fail
    addi a0, a0, 2
    addi a1, a1, 2
    addi a4, a4, -1
    bnez a4, .Lcheck_column
    addi a3, a3, -1
    bnez a3, .Lcheck_row
    addi a2, a2, -1
    bnez a2, .Lcheck_layer
#endif
.size algebra_test, . - algebra_test

#ifdef USE_RISCV_TESTS
    TEST_PASSFAIL
RVTEST_CODE_END
#else
    li TESTNUM, 0
    j report_result
    .balign 4
trap_handler:
    li TESTNUM, 4
fail:
report_result:
    fence
    slli t0, TESTNUM, 1
    ori t0, t0, 1
    la t1, tohost
    sd t0, 0(t1)
1:  j 1b

    .section .tohost, "aw"
    .balign 8
    .globl tohost, fromhost
tohost:
    .dword 0
fromhost:
    .dword 0
#endif

.data
.balign 16
input:
#if defined(PROFILE_V)
    .byte 1, 9, 2, 8, 3, 7, 4, 6
#elif defined(PROFILE_W)
    .byte 1, 10, 2, 20, 3, 30
    .byte 4, 40, 5, 50, 6, 60
#elif defined(PROFILE_Y)
    # Layer 0
    .byte 1, 12, 2, 15, 3, 19
    .byte 4, 24, 5, 30, 6, 37
    # Layer 1
    .byte 7, 45, 8, 54, 9, 64
    .byte 10, 75, 11, 87, 12, 100
#else
#error Missing V, W, or Y test profile
#endif
.if (. - input) != (2 * LAYERS * ROWS * COLS)
    .error "Input size does not match the profile dimensions"
.endif

expected:
#if defined(PROFILE_V)
    .byte 10, 9, 10, 8, 10, 7, 10, 6
#elif defined(PROFILE_W)
    .byte 11, 10, 22, 20, 33, 30
    .byte 44, 40, 55, 50, 66, 60
#elif defined(PROFILE_Y)
    .byte 13, 12, 17, 15, 22, 19
    .byte 28, 24, 35, 30, 43, 37
    .byte 52, 45, 62, 54, 73, 64
    .byte 85, 75, 98, 87, 112, 100
#endif
.if (. - expected) != (2 * LAYERS * ROWS * COLS)
    .error "Expected result size does not match the profile dimensions"
.endif

#ifdef USE_RISCV_TESTS
RVTEST_DATA_BEGIN
#else
    .globl begin_signature, end_signature
begin_signature:
#endif
result:
    .space (2 * LAYERS * ROWS * COLS)
result_end:
#ifdef USE_RISCV_TESTS
RVTEST_DATA_END
#else
end_signature:
#endif
ASM

print_grid() {
    local signature=$1 layers=$2 rows=$3 columns=$4
    local layer row column value index=0
    local -a bytes=()

    # The signature contains one line per byte; the sum is the first field.
    mapfile -t bytes < "$signature" || return 1
    if (( ${#bytes[@]} < 2 * layers * rows * columns )); then
        return 1
    fi
    for ((layer = 0; layer < layers; layer++)); do
        if (( layers > 1 )); then
            printf '         Layer %d\n' "$layer"
        fi
        for ((row = 0; row < rows; row++)); do
            printf '         ['
            for ((column = 0; column < columns; column++)); do
                value=${bytes[index]}
                if [[ ! $value =~ ^[0-9A-Fa-f]{2}$ ]]; then
                    printf '\n'
                    return 1
                fi
                printf ' %d' "$((16#$value))"
                index=$((index + 2))
            done
            printf ' ]\n'
        done
    done
}

test_profile() {
    local profile=$1 march=$2 set_length=$3 load=$4 add=$5 store=$6 register=$7
    local layers=$8 rows=$9 columns=${10}
    local elements=$((layers * rows * columns))
    local elf="$build_dir/$profile.elf"
    local log="$build_dir/$profile.gcc"
    local disassembly="$build_dir/$profile.gdb"
    local signature="$build_dir/$profile.signature"
    local mnemonic missing=0 status shape
    local -a signature_args=()
    case $profile in
        V) shape="vector [$columns]" ;;
        W) shape="matrix [$rows x $columns]" ;;
        Y) shape="tensor [$layers x $rows x $columns]" ;;
    esac
    if [[ $profile != V ]]; then
        signature_args=("+signature=$signature" "+signature-granularity=1")
    fi

    printf '\n[%s] %s  %s\n' "$profile" "$march" "$shape"
    if "$gcc" -march="$march" -mabi=lp64d -static -mcmodel=medany \
        -nostdlib -nostartfiles -g "${harness_flags[@]}" \
        -DSET_LENGTH="$set_length" -DLOAD_SEGMENT="$load" \
        -DADD_ELEMENTS="$add" -DSTORE_SEGMENT="$store" \
        -DREG8="${register}8" -DREG9="${register}9" -D"PROFILE_$profile" \
        -DLAYERS="$layers" -DROWS="$rows" -DCOLS="$columns" \
        "$build_dir/segment.S" -o "$elf" >"$log" 2>&1; then
        printf '  [PASS] GCC   Compiled and linked %s\n' "${elf##*/}"
        cat -- "$log"
    else
        status=$?
        printf '  [FAIL] GCC   Compilation or linking failed (exit %s)\n' "$status" >&2
        cat -- "$log" >&2
        return 1
    fi

    if "$gdb" -nx -batch "$elf" -ex 'disassemble /r algebra_test' \
        < /dev/null >"$disassembly" 2>&1; then
        for mnemonic in "$set_length" "$load" "$add" "$store"; do
            if ! awk -v mnemonic="$mnemonic" '
                /:[[:space:]]/ {
                    line = $0
                    sub(/^[[:space:]]+/, "", line)
                    sub(/^[^:]*:[[:space:]]+/, "")
                    i = 1
                    while (i <= NF && $i ~ /^[[:xdigit:]]+$/) i++
                    if ($i == mnemonic) {
                        print "         " line
                        found = 1
                    }
                }
                END { exit !found }
            ' "$disassembly"; then
                printf '  [FAIL] GDB   Missing instruction %s\n' "$mnemonic" >&2
                missing=1
            fi
        done
        if (( missing )); then
            cat -- "$disassembly" >&2
            return 1
        fi
        printf '  [PASS] GDB   Decoded all four instructions above\n'
    else
        status=$?
        printf '  [FAIL] GDB   Disassembly failed (exit %s)\n' "$status" >&2
        cat -- "$disassembly" >&2
        return 1
    fi

    log="$build_dir/$profile.spike"
    printf '         Spike running (timeout %s)\n' "$test_timeout"
    if timeout "$test_timeout" "$spike" --isa="$march" --priv=msu "${signature_args[@]}" "$elf" \
        < /dev/null >"$log" 2>&1; then
        cat -- "$log"
        if [[ $profile == V ]]; then
            printf '  [PASS] Spike Verified VL=4 and 8 result bytes: 10 9 10 8 10 7 10 6\n'
        else
            printf '         Elementwise sum from Spike memory\n'
            if [[ ! -r $signature ]] || ! print_grid "$signature" "$layers" "$rows" "$columns"; then
                printf '  [FAIL] Spike Result signature is missing or invalid\n' >&2
                return 1
            fi
            printf '  [PASS] Spike Verified all %d coordinates of the %s\n' "$elements" "$shape"
        fi
    else
        status=$?
        if (( status == 124 )); then
            printf '  [FAIL] Spike Timed out after %s\n' "$test_timeout" >&2
        else
            printf '  [FAIL] Spike Simulation failed (exit %s)\n' "$status" >&2
        fi
        cat -- "$log" >&2
        return 1
    fi
}

test_timeout=${TEST_TIMEOUT:-60s}
passed=0
failed=0
while read -r profile march set_length load add store register layers rows columns; do
    if test_profile "$profile" "$march" "$set_length" "$load" "$add" "$store" "$register" \
        "$layers" "$rows" "$columns"; then
        printf 'PASS %s (%s)\n' "$profile" "$march"
        passed=$((passed + 1))
    else
        printf 'FAIL %s (%s)\n' "$profile" "$march" >&2
        failed=$((failed + 1))
    fi
done <<'PROFILES'
V rv64gcv vsetvli vlseg2e8.v vadd.vv vsseg2e8.v v 1 1 4
W rv64gc_xw wsetwli wlseg2e8.w wadd.ww wsseg2e8.w w 1 2 3
Y rv64gc_xy ysetyli ylseg2e8.y yadd.yy ysseg2e8.y y 2 2 3
PROFILES

printf '\nSummary: %d passed, %d failed (%d profiles)\n' "$passed" "$failed" "$((passed + failed))"
(( failed == 0 ))
