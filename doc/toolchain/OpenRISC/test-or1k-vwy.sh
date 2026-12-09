#!/usr/bin/env bash
# Check interleaved memory and elementwise addition on a vector, a matrix, and a tensor.
set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P) || exit 1

if [[ ${1:-} == --help && $# == 1 ]]; then
    cat <<'HELP'
Usage: test-or1k-vwy.sh [--help]
Defaults: REPO_ROOT is ../../../WorkPath/ISA relative to this script and
OR1K_ROOT is /opt/or1k. Set GCC_PREFIX, GDB_PREFIX, or SIM_PREFIX to override
tool locations. Set TEST_TIMEOUT to change the 60s limit per profile.
If the or1k-tests simulator configuration is unavailable, use the built-in
bare-metal configuration. Print the GCC, GDB, and Or1ksim results, including
the matrix and tensor read back from Or1ksim.
ORVDX32 tests the illegal-instruction exception and uses scalar addition for
the vector result. Set KEEP_BUILD=1 to retain the test files and logs.
HELP
    exit 0
fi
if (( $# != 0 )); then
    printf 'Usage: %s [--help]\n' "${0##*/}" >&2
    exit 2
fi

repo_root=${REPO_ROOT:-"$script_dir/../../../WorkPath/ISA"}
or1k_root=${OR1K_ROOT:-/opt/or1k}
source_dir="$repo_root/or1k-tests"
gcc_prefix=${GCC_PREFIX:-$or1k_root/gcc}
gdb_prefix=${GDB_PREFIX:-$or1k_root/gdb}
sim_prefix=${SIM_PREFIX:-$or1k_root/sim}
target=or1k-elf
gcc="$gcc_prefix/bin/$target-gcc"
gdb="$gdb_prefix/bin/$target-gdb"
sim="$sim_prefix/bin/$target-sim"

printf 'OpenRISC V/W/Y interleaved-memory smoke test\n'
printf '  GCC      %s\n  GDB      %s\n  Or1ksim  %s\n' "$gcc" "$gdb" "$sim"

missing_tool=0
for tool in "$gcc" "$gdb" "$sim"; do
    if [[ ! -f $tool || ! -x $tool ]]; then
        printf '[FAIL] Executable unavailable: %s\n' "$tool" >&2
        missing_tool=1
    fi
done
if (( missing_tool )); then
    printf 'Summary: 0 profiles run.\n' >&2
    exit 1
fi

build_dir=$(mktemp -d "${TMPDIR:-/tmp}/or1k-vwy-test.XXXXXXXX")
cleanup() {
    local status=$?
    if (( status == 0 )) && [[ ${KEEP_BUILD:-0} != 1 ]]; then
        rm -rf -- "$build_dir"
    else
        printf 'Build directory retained at %s\n' "$build_dir" >&2
    fi
}
trap cleanup EXIT

sim_config="$source_dir/native/etc/or1ksim/sim.cfg"
if [[ -r $sim_config ]]; then
    printf '  Simulator configuration: or1k-tests (%s)\n' "$sim_config"
else
    printf '  Simulator configuration: built-in bare-metal\n'
    sim_config="$build_dir/sim.cfg"
    cat > "$sim_config" <<'CFG'
section memory
  type     = unknown
  baseaddr = 0x00000000
  size     = 0x00010000
end
CFG
fi

cat > "$build_dir/segment.ld" <<'LD'
OUTPUT_ARCH(or1k)
ENTRY(_start)

PHDRS
{
    code PT_LOAD FLAGS(5);
    data PT_LOAD FLAGS(6);
}

SECTIONS
{
    . = 0x100;
    .text.start : { *(.text.start) } :code
    . = 0x700;
    .text.illegal : { *(.text.illegal) } :code
    . = 0x800;
    .text : { *(.text .text.*) } :code
    .rodata : { *(.rodata .rodata.*) } :code
    . = ALIGN(4096);
    .data : { *(.data .data.*) } :data
    .bss (NOLOAD) : {
        *(.bss .bss.* COMMON)
        . = ALIGN(16);
        . += 4096;
        __stack_top = .;
    } :data
}
LD

cat > "$build_dir/segment.S" <<'ASM'
    .section .text.start, "ax"
    .global _start
_start:
    l.movhi r1, hi(__stack_top)
    l.ori r1, r1, lo(__stack_top)
    l.jal main
    l.nop
    l.or r3, r11, r0
    l.nop 0x1
1:  l.j 1b
    l.nop

    .section .text.illegal, "ax"
#ifdef PROFILE_V
    /* Only the probe is allowed to take the illegal-instruction exception. */
    l.mfspr r5, r0, 0x20
    l.movhi r6, hi(vdx_probe)
    l.ori r6, r6, lo(vdx_probe)
    l.sfne r5, r6
    l.bf unexpected
    l.nop
    l.addi r5, r5, 4
    l.mtspr r0, r5, 0x20
    l.ori r11, r0, 1
    l.rfe
#endif
unexpected:
    l.movhi r3, 0xbaaa
    l.ori r3, r3, 0xaaad
    l.nop 0x2
    l.ori r3, r0, 1
    l.nop 0x1

    .text
#ifdef PROFILE_V
    .global vdx_probe
    .type vdx_probe, @function
vdx_probe:
    lv.add.b r11, r3, r4
    l.jr r9
    l.nop
    .size vdx_probe, . - vdx_probe
#endif

#if defined(PROFILE_W) || defined(PROFILE_Y)
    .global job_agent_entry
    .type job_agent_entry, @function
job_agent_entry:
    l.lwz r1, 4(r3)
    l.j job_agent
    l.nop
    .size job_agent_entry, . - job_agent_entry
#endif
ASM

cat > "$build_dir/segment.c" <<'C'
/* The inputs and expected interleaved outputs match the RISC-V smoke test. */
#if defined(PROFILE_V)
static const unsigned char input[] = {1, 9, 2, 8, 3, 7, 4, 6};
static const unsigned char expected[] = {10, 9, 10, 8, 10, 7, 10, 6};
extern unsigned vdx_probe(unsigned, unsigned);
#elif defined(PROFILE_W)
#include <or1k-wdx.h>
static const unsigned char input[] = {
    1, 10, 2, 20, 3, 30,
    4, 40, 5, 50, 6, 60
};
static const unsigned char expected[] = {
    11, 10, 22, 20, 33, 30,
    44, 40, 55, 50, 66, 60
};
#elif defined(PROFILE_Y)
#include <or1k-ydx.h>
static const unsigned char input[] = {
    1, 12, 2, 15, 3, 19,
    4, 24, 5, 30, 6, 37,
    7, 45, 8, 54, 9, 64,
    10, 75, 11, 87, 12, 100
};
static const unsigned char expected[] = {
    13, 12, 17, 15, 22, 19,
    28, 24, 35, 30, 43, 37,
    52, 45, 62, 54, 73, 64,
    85, 75, 98, 87, 112, 100
};
#endif

enum { ELEMENTS = LAYERS * ROWS * COLS };
_Static_assert(sizeof input == 2 * ELEMENTS, "input size");
_Static_assert(sizeof expected == sizeof input, "expected result size");
static unsigned char result[sizeof input];

#ifdef PROFILE_V
static void add_elements(void)
{
    for (unsigned i = 0; i < sizeof input; i += 2) {
        result[i] = input[i] + input[i + 1];
        result[i + 1] = input[i + 1];
    }
}
#endif

#if defined(PROFILE_W) || defined(PROFILE_Y)
struct slice { unsigned row; unsigned *stack_top; };
struct axis { unsigned extent, stride; };
struct buffer { const void *base; unsigned type, rank; const struct axis *shape; };
struct completion { unsigned status, fault; };
struct agent {
    void (*entry)(const struct slice *);
    const struct slice *arg;
    volatile struct completion *completion;
};
struct job {
    unsigned version, buffers;
    const struct buffer *buffer_table;
    unsigned agents;
    const struct agent *agent_table;
};

extern void job_agent_entry(const struct slice *);
#ifdef PROFILE_Y
enum { AGENTS = ROWS, TENSOR_COLS = 2 };
_Static_assert(LAYERS * TENSOR_COLS == sizeof (__or1k_tensor_t), "packed tensor size");
#else
enum { AGENTS = 1 };
#endif
static unsigned stacks[AGENTS][128] __attribute__((aligned(16)));
static const struct slice slices[AGENTS] = {
    {0, stacks[0] + 128},
#ifdef PROFILE_Y
    {1, stacks[1] + 128}
#endif
};
#ifdef PROFILE_Y
static const struct axis shape[] = {
    {LAYERS, 2 * ROWS * COLS}, {ROWS, 2 * COLS}, {COLS, 2}
};
static const struct buffer buffers[] = {
    {input, 0, 3, shape}, {input + 1, 0, 3, shape}, {result, 0, 3, shape}
};
#else
static const struct axis shape[] = {
    {LAYERS, 2 * ROWS * COLS}, {ROWS, 2 * COLS}, {COLS, 2}, {2, 1}
};
static const struct buffer buffers[] = {{input, 0, 4, shape}, {result, 0, 4, shape}};
#endif
static volatile struct completion completions[AGENTS];
static const struct agent agents[AGENTS] = {
    {job_agent_entry, &slices[0], &completions[0]},
#ifdef PROFILE_Y
    {job_agent_entry, &slices[1], &completions[1]}
#endif
};
static const struct job job = {
    1, sizeof buffers / sizeof buffers[0], buffers, AGENTS, agents
};

void job_agent(const struct slice *slice)
{
#ifdef PROFILE_W
    (void)slice;
    /* One GPR holds four byte lanes. The tail uses two lanes. */
    for (unsigned i = 0; i < ELEMENTS; i += 4) {
        unsigned lanes = ELEMENTS - i < 4 ? ELEMENTS - i : 4;
        unsigned a = 0, b = 0;
        for (unsigned lane = 0; lane < lanes; ++lane) {
            unsigned index = 2 * (i + lane);
            a |= (unsigned)input[index] << (8 * lane);
            b |= (unsigned)input[index + 1] << (8 * lane);
        }
        unsigned sum = __or1k_lw_add_b(a, b);
        for (unsigned lane = 0; lane < lanes; ++lane) {
            unsigned index = 2 * (i + lane);
            result[index] = sum >> (8 * lane);
            result[index + 1] = input[index + 1];
        }
    }
#else
    unsigned j = slice->row;
    for (unsigned first = 0; first < COLS; first += TENSOR_COLS) {
        unsigned cols = COLS - first < TENSOR_COLS ? COLS - first : TENSOR_COLS;
        __or1k_tensor_t a = 0, b = 0;
        for (unsigned i = 0; i < LAYERS; ++i)
            for (unsigned k = 0; k < cols; ++k) {
                unsigned index = 2 * ((i * ROWS + j) * COLS + first + k);
                unsigned shift = 8 * (i * TENSOR_COLS + k);
                a |= (__or1k_tensor_t)input[index] << shift;
                b |= (__or1k_tensor_t)input[index + 1] << shift;
            }
        __or1k_tensor_t sum = __or1k_ly_add_b(a, b);
        for (unsigned i = 0; i < LAYERS; ++i)
            for (unsigned k = 0; k < cols; ++k) {
                unsigned index = 2 * ((i * ROWS + j) * COLS + first + k);
                unsigned shift = 8 * (i * TENSOR_COLS + k);
                result[index] = sum >> shift;
                result[index + 1] = input[index + 1];
            }
    }
#endif
}
#endif

__attribute__((noinline)) int algebra_test(void)
{
#ifdef PROFILE_V
    if (vdx_probe(0x04030201, 0x06070809) != 1)
        return 2;
    add_elements();
#elif defined(PROFILE_W)
    unsigned id = __or1k_lw_launch(&job);
    if (!id || __or1k_lw_poll(id) > __OR1K_MATRIX_SUCCESS ||
        __or1k_lw_wait(id) != __OR1K_MATRIX_SUCCESS)
        return 2;
    if (completions[0].status != __OR1K_MATRIX_SUCCESS || completions[0].fault)
        return 3;
#elif defined(PROFILE_Y)
    unsigned id = __or1k_ly_launch(&job);
    if (!id || __or1k_ly_poll(id) > __OR1K_TENSOR_SUCCESS ||
        __or1k_ly_wait(id) != __OR1K_TENSOR_SUCCESS)
        return 2;
    for (unsigned i = 0; i < AGENTS; ++i)
        if (completions[i].status != __OR1K_TENSOR_SUCCESS || completions[i].fault)
            return 3;
#endif

    for (unsigned i = 0; i < sizeof result; ++i)
        if (result[i] != expected[i])
            return 4;
    return 0;
}

static void report(unsigned value)
{
    register unsigned argument __asm__("r3") = value;
    __asm__ volatile ("l.nop 0x2" : : "r" (argument));
}

int main(void)
{
    int status = algebra_test();
    if (status) {
        report(0xbaaaaaad);
        return status;
    }
    for (unsigned i = 0; i < sizeof result; ++i)
        report(result[i]);
    report(0x8000000d);
    return 0;
}
C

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

read_signature() {
    local log=$1 elements=$2 signature=$3
    local size=$((2 * elements)) value
    local -a words=()

    mapfile -t words < <(sed -n 's/^report(0x\([0-9A-Fa-f]\{1,8\}\));$/\1/p' "$log")
    if (( ${#words[@]} != size + 1 )) || [[ ${words[size]} != 8000000d ]]; then
        return 1
    fi
    for value in "${words[@]:0:size}"; do
        if (( 16#$value > 255 )); then
            return 1
        fi
        printf '%02x\n' "$((16#$value))"
    done > "$signature"
}

test_profile() {
    local profile=$1 extension=$2 layers=$3 rows=$4 columns=$5
    shift 5
    local elements=$((layers * rows * columns))
    local elf="$build_dir/$profile.elf"
    local log="$build_dir/$profile.gcc"
    local disassembly="$build_dir/$profile.gdb"
    local signature="$build_dir/$profile.signature"
    local mnemonic missing=0 status shape value
    local -a symbols=(-ex 'disassemble /r algebra_test')
    local -a bytes=()
    case $profile in
        V) shape="vector [$columns]"; symbols+=(-ex 'disassemble /r vdx_probe') ;;
        W) shape="matrix [$rows x $columns]"; symbols+=(-ex 'disassemble /r job_agent') ;;
        Y) shape="tensor [$layers x $rows x $columns]"; symbols+=(-ex 'disassemble /r job_agent') ;;
    esac

    printf '\n[%s] OR%sDX32  %s\n' "$profile" "$profile" "$shape"
    if "$gcc" -B"$gdb_prefix/$target/bin/" "-m$extension" -O2 -g \
        -ffreestanding -fno-pie -no-pie -Wall -Wextra -Werror -static -nostdlib \
        -D"PROFILE_$profile" -DLAYERS="$layers" -DROWS="$rows" -DCOLS="$columns" \
        -T"$build_dir/segment.ld" "$build_dir/segment.S" "$build_dir/segment.c" \
        -o "$elf" >"$log" 2>&1; then
        printf '  [PASS] GCC   Compiled and linked %s\n' "${elf##*/}"
        cat -- "$log"
    else
        status=$?
        printf '  [FAIL] GCC   Compilation or linking failed (exit %s)\n' "$status" >&2
        cat -- "$log" >&2
        return 1
    fi

    if "$gdb" -nx -batch "$elf" "${symbols[@]}" < /dev/null >"$disassembly" 2>&1; then
        for mnemonic in "$@"; do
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
        printf '  [PASS] GDB   Decoded the instructions above\n'
    else
        status=$?
        printf '  [FAIL] GDB   Disassembly failed (exit %s)\n' "$status" >&2
        cat -- "$disassembly" >&2
        return 1
    fi

    log="$build_dir/$profile.or1ksim"
    printf '         Or1ksim running (timeout %s)\n' "$test_timeout"
    if timeout "$test_timeout" "$sim" -q -f "$sim_config" "$elf" \
        < /dev/null >"$log" 2>&1; then
        if ! read_signature "$log" "$elements" "$signature"; then
            printf '  [FAIL] Or1ksim Result signature is missing or invalid\n' >&2
            cat -- "$log" >&2
            return 1
        fi
        if [[ $profile == V ]]; then
            mapfile -t bytes < "$signature" || return 1
            printf '  [PASS] Or1ksim Verified the ORVDX32 exception and %d scalar result bytes:' "${#bytes[@]}"
            for value in "${bytes[@]}"; do
                printf ' %d' "$((16#$value))"
            done
            printf '\n'
        else
            printf '         Elementwise sum from Or1ksim memory\n'
            if ! print_grid "$signature" "$layers" "$rows" "$columns"; then
                printf '  [FAIL] Or1ksim Result signature is missing or invalid\n' >&2
                return 1
            fi
            printf '  [PASS] Or1ksim Verified all %d coordinates of the %s\n' "$elements" "$shape"
        fi
    else
        status=$?
        if (( status == 124 )); then
            printf '  [FAIL] Or1ksim Timed out after %s\n' "$test_timeout" >&2
        else
            printf '  [FAIL] Or1ksim Simulation failed (exit %s)\n' "$status" >&2
        fi
        cat -- "$log" >&2
        return 1
    fi
}

test_timeout=${TEST_TIMEOUT:-60s}
passed=0
failed=0
while read -r profile extension layers rows columns mnemonics; do
    read -r -a instructions <<< "$mnemonics"
    if test_profile "$profile" "$extension" "$layers" "$rows" "$columns" "${instructions[@]}"; then
        printf 'PASS %s (OR%sDX32)\n' "$profile" "$profile"
        passed=$((passed + 1))
    else
        printf 'FAIL %s (OR%sDX32)\n' "$profile" "$profile" >&2
        failed=$((failed + 1))
    fi
done <<'PROFILES'
V orvdx 1 1 4 lv.add.b
W orwdx 1 2 3 lw.add.b lw.launch lw.poll lw.wait
Y orydx 2 2 3 ly.add.b ly.launch ly.poll ly.wait
PROFILES

printf '\nSummary: %d passed, %d failed (%d profiles)\n' "$passed" "$failed" "$((passed + failed))"
(( failed == 0 ))
