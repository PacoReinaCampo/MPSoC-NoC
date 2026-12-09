#!/usr/bin/env bash
set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
riscv_root=${RISCV_ROOT:-/opt/riscv}
target=${TARGET:-riscv64-unknown-elf}
output_dir=${OUTPUT_DIR:-"$script_dir/operations-build"}

usage() {
    cat <<HELP
Usage: ${0##*/} [all|build|simulate|debug]
Build and disassemble the six RISC-V C and C++ examples (V, Xw and Xy).
all (default) also checks the results in Spike and remote debugging in GDB.
Override paths with RISCV_ROOT, GCC_PREFIX, GDB_PREFIX, SIM_PREFIX, OPENOCD or OUTPUT_DIR.
HELP
}

mode=${1:-all}
if (( $# > 1 )); then
    usage >&2
    exit 2
fi
case $mode in
    all|build|simulate|debug) ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
esac

find_tool() {
    local candidate
    for candidate in "$@"; do
        if [[ -f $candidate && -x $candidate ]]; then
            realpath -- "$candidate"
            return
        fi
    done
    printf 'Executable not found: %s\n' "$@" >&2
    return 1
}

gcc_prefix=${GCC_PREFIX:-"$riscv_root/gcc"}
gdb_prefix=${GDB_PREFIX:-"$riscv_root/gdb"}
sim_prefix=${SIM_PREFIX:-"$riscv_root/sim"}
gcc=$(find_tool "$gcc_prefix/bin/$target-gcc" "$script_dir/riscv-gcc/bin/$target-gcc")
gxx=$(find_tool "$gcc_prefix/bin/$target-g++" "$script_dir/riscv-gcc/bin/$target-g++")
objdump=$(find_tool "$gdb_prefix/bin/$target-objdump" \
    "$script_dir/riscv-gdb/bin/$target-objdump" "$gcc_prefix/bin/$target-objdump")
binutils_bin=${objdump%/*}
binutils_prefix=${binutils_bin%/*}
export PATH="$binutils_bin:$PATH"

if [[ $mode != build ]]; then
    spike=$(find_tool "$sim_prefix/bin/spike" \
        "$script_dir/riscv-isa-simulator/bin/spike" "$script_dir/riscv-isa-simulator/build/spike")
fi
if [[ $mode == all || $mode == debug ]]; then
    gdb=$(find_tool "$gdb_prefix/bin/$target-gdb" \
        "$script_dir/riscv-gdb/bin/$target-gdb" "$script_dir/riscv-gdb/build/gdb/gdb")
    if ! OPERATIONS_OPENOCD=$(command -v "${OPENOCD:-openocd}"); then
        printf '%s\n' 'OpenOCD is required for debugging. Set OPENOCD to its executable or add it to PATH.' >&2
        exit 1
    fi
    export OPERATIONS_OPENOCD
fi

mkdir -p -- "$output_dir"
output_dir=$(realpath -- "$output_dir")
work_dir=$(mktemp -d -- "$output_dir/.toolchain-operations.XXXXXXXX")
trap 'rm -rf -- "$work_dir"' EXIT

# Bare-metal entry point and Spike's Host-Target Interface (HTIF).
cat > "$work_dir/start.S" <<'ASM'
    .section .text.start, "ax"
    .globl _start
_start:
    la sp, __stack_top
    la t0, trap_handler
    csrw mtvec, t0
    li t0, (1 << 9)           # mstatus.VS = Initial
    csrs mstatus, t0
    call main
    j report_result

    .balign 4
trap_handler:
    li a0, 2
report_result:
    slli a0, a0, 1
    ori a0, a0, 1
    la t0, tohost
    sd a0, 0(t0)
1:  j 1b
ASM

cat > "$work_dir/console.c" <<'C'
#define HTIF_MAILBOX __attribute__((section(".tohost"), aligned(8)))

volatile unsigned long tohost HTIF_MAILBOX = 0;
volatile unsigned long fromhost HTIF_MAILBOX = 0;

int console_write(const char *text)
{
    enum { SYS_WRITE = 64, STDOUT_FD = 1 };
    unsigned long length = 0;
    while (text[length] != '\0')
        ++length;

    _Alignas(64) volatile unsigned long request[8] = {
        SYS_WRITE, STDOUT_FD, (unsigned long)text, length
    };

    __sync_synchronize();
    tohost = (unsigned long)request;
    while (fromhost == 0)
        ;
    __sync_synchronize();
    fromhost = 0;

    return request[0] == length ? 0 : 1;
}
C

cat > "$work_dir/operations.ld" <<'LD'
OUTPUT_ARCH(riscv)
ENTRY(_start)

PHDRS
{
    text PT_LOAD FLAGS(5);
    data PT_LOAD FLAGS(6);
}

SECTIONS
{
    . = 0x80000000;
    .text : { KEEP(*(.text.start)) *(.text .text.*) } :text
    .rodata : { *(.rodata .rodata.*) } :text
    . = ALIGN(4096);
    .tohost : { KEEP(*(.tohost)) } :data
    .data : { *(.data .data.*) } :data
    .bss (NOLOAD) : {
        *(.bss .bss.*)
        *(COMMON)
        . = ALIGN(16);
        . += 4096;
        __stack_top = .;
    } :data
}
LD

flags=(-B"$binutils_prefix/$target/bin/" -mabi=lp64d -mcmodel=medany -mno-relax
       -msmall-data-limit=0 -ffreestanding -fno-builtin -fno-pie
       -fno-stack-protector -g -Og -Wall -Wextra -Werror)
link_flags=(-nostdlib -static -no-pie -Xlinker -T -Xlinker "$work_dir/operations.ld")
objects=("$work_dir/start.o" "$work_dir/console.o")

"$gcc" "${flags[@]}" -march=rv64gc -c "$work_dir/start.S" -o "${objects[0]}"
"$gcc" "${flags[@]}" -march=rv64gc -std=c11 -c "$work_dir/console.c" -o "${objects[1]}"

build_example() {
    local family=$1 language=$2 compiler=$3 standard=$4 isa=$5
    shift 5
    local elf="$work_dir/$family-operations-$language.elf" dump instruction
    dump="${elf%.elf}.dump"
    "$compiler" "${flags[@]}" -march="$isa" "$standard" "${link_flags[@]}" \
        "$script_dir/$family-operations.$language" "${objects[@]}" -o "$elf"
    "$objdump" -d "$elf" > "$dump"
    for instruction in "$@"; do
        if ! grep -Eq "[[:space:]]${instruction//./[.]}([[:space:]]|$)" "$dump"; then
            printf '%s does not contain %s\n' "${dump##*/}" "$instruction" >&2
            return 1
        fi
    done
    printf 'Verified instructions in %s\n' "${elf##*/}"
}

simulate_elf() {
    local isa=$1 elf=$2 expected=$3
    printf '\nSimulating %s (%s)\n' "${elf##*/}" "$isa"
    timeout 30s "$spike" --isa="$isa" "$elf" | tee "$work_dir/stdout"
    if ! printf '%s\n' "$expected" | cmp -s - "$work_dir/stdout"; then
        printf 'Expected success marker for %s: %s\n' "${elf##*/}" "$expected" >&2
        return 1
    fi
}

debug_elf() (
    local isa=$1 elf=$2
    local spike_pid rbb_port= attempt
    printf '\nDebugging %s\n' "${elf##*/}"

    "$spike" --isa="$isa" --halted --rbb-port=0 "$elf" \
        >"$work_dir/spike-debug.log" 2>&1 &
    spike_pid=$!
    trap 'kill "$spike_pid" 2>/dev/null || true; wait "$spike_pid" 2>/dev/null || true' EXIT

    for attempt in {1..100}; do
        rbb_port=$(sed -nE \
            's/^Listening for remote bitbang connection on port ([0-9]+)\.$/\1/p' \
            "$work_dir/spike-debug.log")
        [[ -n $rbb_port ]] && break
        kill -0 "$spike_pid" 2>/dev/null || break
        sleep 0.1
    done
    if [[ -z $rbb_port ]]; then
        printf '%s\n' 'Spike did not open its remote bitbang port.' >&2
        cat "$work_dir/spike-debug.log" >&2
        exit 1
    fi

    export OPERATIONS_OPENOCD_CONFIG="$work_dir/openocd.cfg"
    export OPERATIONS_OPENOCD_LOG="$work_dir/openocd.log"
    cat >"$OPERATIONS_OPENOCD_CONFIG" <<CFG
gdb_port pipe
tcl_port disabled
telnet_port disabled
adapter driver remote_bitbang
if {[llength [info commands remote_bitbang_host]]} {
    remote_bitbang_host 127.0.0.1
    remote_bitbang_port $rbb_port
} else {
    remote_bitbang host 127.0.0.1
    remote_bitbang port $rbb_port
}
jtag newtap riscv cpu -irlen 5 -expected-id 0xdeadbeef
target create riscv.cpu riscv -chain-position riscv.cpu
init
halt
CFG

    : >"$OPERATIONS_OPENOCD_LOG"
    # OpenOCD 0.11 uses legacy packets to single-step this target.
    if ! timeout 45s "$gdb" -nx -batch \
        -ex 'set remote verbose-resume-packet off' \
        -ex 'set remotetimeout 10' \
        -ex 'target extended-remote | "$OPERATIONS_OPENOCD" -f "$OPERATIONS_OPENOCD_CONFIG" -l "$OPERATIONS_OPENOCD_LOG"' \
        -ex 'break *main' \
        -ex 'continue' \
        -ex 'set $breakpoint_pc = $pc' \
        -ex 'stepi' \
        -ex 'printf "Single-step advanced PC: %d\n", $pc != $breakpoint_pc' \
        -ex 'backtrace' \
        -ex 'disconnect' \
        "$elf" | tee "$work_dir/gdb.log"; then
        tail -n 30 "$OPERATIONS_OPENOCD_LOG" "$work_dir/spike-debug.log" >&2
        exit 1
    fi
    if ! grep -Eq '^Breakpoint 1, .*main' "$work_dir/gdb.log" ||
       ! grep -Fxq 'Single-step advanced PC: 1' "$work_dir/gdb.log"; then
        printf 'GDB did not stop and single-step at main in %s\n' "${elf##*/}" >&2
        exit 1
    fi
)

for family in vector matrix tensor; do
    case $family in
        vector)
            isa=rv64gcv
            instructions=(mulw vsetivli vle8.v vadd.vv vse8.v)
            expected='PASS vector operations (RV64GC and RVV)'
            ;;
        matrix)
            isa=rv64gc_xw
            instructions=(wsetwli wle32.w wmul.wx wmacc.wx wse32.w)
            expected='PASS matrix multiplication (Xw)'
            ;;
        tensor)
            isa=rv64gc_xy
            instructions=(ysetyli yle8.y ysadd.yy ymax.yy yse8.y)
            expected='PASS tensor broadcast and max reduction (Xy)'
            ;;
    esac
    build_example "$family" c "$gcc" -std=c11 "$isa" "${instructions[@]}"
    build_example "$family" cpp "$gxx" -std=c++17 "$isa" "${instructions[@]}"

    for language in c cpp; do
        elf="$work_dir/$family-operations-$language.elf"
        case $mode in all|simulate) simulate_elf "$isa" "$elf" "$expected" ;; esac
        case $mode in all|debug) debug_elf "$isa" "$elf" ;; esac
    done
done

for artifact in "$work_dir"/*.elf "$work_dir"/*.dump; do
    mv -fT -- "$artifact" "$output_dir/${artifact##*/}"
done
printf '\nRISC-V operations artifacts: %s\n' "$output_dir"
