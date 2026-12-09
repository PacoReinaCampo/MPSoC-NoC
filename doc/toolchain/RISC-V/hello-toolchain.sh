#!/usr/bin/env bash
set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
riscv_root=${RISCV_ROOT:-/opt/riscv}
target=${TARGET:-riscv64-unknown-elf}
output_dir=${OUTPUT_DIR:-"$script_dir/hello-build"}

usage() {
    printf 'Usage: %s [all|build|debug|simulate]\n' "${0##*/}"
}

mode=${1:-all}
if (( $# > 1 )); then
    usage >&2
    exit 2
fi
case $mode in
    all|build|debug|simulate) ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
esac

find_tool() {
    local candidate
    for candidate in "$@"; do
        if [[ -f $candidate && -x $candidate ]]; then
            printf '%s\n' "$candidate"
            return
        fi
    done
    printf 'Executable not found: %s\n' "$@" >&2
    return 1
}

gcc=$(find_tool "$riscv_root/gcc/bin/$target-gcc" \
    "$script_dir/riscv-gcc/bin/$target-gcc")
gxx=$(find_tool "$riscv_root/gcc/bin/$target-g++" \
    "$script_dir/riscv-gcc/bin/$target-g++")
if [[ $mode != build ]]; then
    spike=$(find_tool "$riscv_root/sim/bin/spike" \
        "$script_dir/riscv-isa-simulator/bin/spike" \
        "$script_dir/riscv-isa-simulator/build/spike")
fi
export PATH="$riscv_root/gdb/bin:$script_dir/riscv-gdb/bin:$PATH"

mkdir -p -- "$output_dir"
work_dir=$(mktemp -d -- "$output_dir/.hello-toolchain.XXXXXXXX")
trap 'rm -rf -- "$work_dir"' EXIT

# Bare-metal entry point and Spike's Host-Target Interface (HTIF).
cat > "$work_dir/start.S" <<'ASM'
    .section .text.start, "ax"
    .globl _start
_start:
    la sp, __stack_top
    call main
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

int hello_write(const char *text, unsigned long length)
{
    enum { SYS_WRITE = 64, STDOUT_FD = 1 };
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

cat > "$work_dir/hello.ld" <<'LD'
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
    .text : { *(.text.start) *(.text .text.*) } :text
    .rodata : { *(.rodata .rodata.*) } :text
    . = ALIGN(4096);
    .tohost : { KEEP(*(.tohost)) } :data
    .data : { *(.data .data.*) } :data
    .bss (NOLOAD) : {
        *(.bss .bss.* COMMON)
        . = ALIGN(16);
        . += 4096;
        __stack_top = .;
    } :data
}
LD

flags=(-march=rv64gc -mabi=lp64d -mcmodel=medany -mno-relax
       -msmall-data-limit=0 -ffreestanding -fno-pie -g -Og)
link_flags=(-nostdlib -static -no-pie -Xlinker -T -Xlinker "$work_dir/hello.ld")
objects=("$work_dir/start.o" "$work_dir/console.o")

"$gcc" "${flags[@]}" -c "$work_dir/start.S" -o "$work_dir/start.o"
"$gcc" "${flags[@]}" -std=c11 -c "$work_dir/console.c" -o "$work_dir/console.o"

"$gcc" "${flags[@]}" -std=c11 "${link_flags[@]}" "$script_dir/hello-toolchain.c" \
    "${objects[@]}" -o "$work_dir/hello-c.elf"
"$gxx" "${flags[@]}" -std=c++17 "${link_flags[@]}" "$script_dir/hello-toolchain.cpp" \
    "${objects[@]}" -o "$work_dir/hello-cpp.elf"
for elf in hello-c.elf hello-cpp.elf; do
    cp -- "$work_dir/$elf" "$work_dir/$elf.publish"
    mv -fT -- "$work_dir/$elf.publish" "$output_dir/$elf"
done

debug_elf() (
    local elf=$1
    local spike_pid rbb_port= attempt
    printf '\nDebugging %s\n' "${elf##*/}"

    "$spike" --isa=rv64gc --halted --rbb-port=0 "$elf" \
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

    export HELLO_OPENOCD_CONFIG="$work_dir/openocd.cfg"
    export HELLO_OPENOCD_LOG="$work_dir/openocd.log"
    cat >"$HELLO_OPENOCD_CONFIG" <<CFG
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

    : >"$HELLO_OPENOCD_LOG"
    # OpenOCD 0.11 uses legacy packets to single-step this target.
    if ! timeout 45s "$gdb" -nx -batch \
        -ex 'set remote verbose-resume-packet off' \
        -ex 'set remotetimeout 10' \
        -ex 'target extended-remote | "$HELLO_OPENOCD" -f "$HELLO_OPENOCD_CONFIG" -l "$HELLO_OPENOCD_LOG"' \
        -ex 'break *main' \
        -ex 'continue' \
        -ex 'stepi' \
        -ex 'backtrace' \
        -ex 'disconnect' \
        "$elf"; then
        tail -n 30 "$HELLO_OPENOCD_LOG" "$work_dir/spike-debug.log" >&2
        exit 1
    fi
)

if [[ $mode == all || $mode == simulate ]]; then
    for elf in "$work_dir/hello-c.elf" "$work_dir/hello-cpp.elf"; do
        printf '\nSimulating %s\n' "${elf##*/}"
        timeout 30s "$spike" --isa=rv64gc "$elf" | tee "$work_dir/stdout"
        printf 'Hello, ToolChain!\n' | cmp - "$work_dir/stdout"
    done
fi

if [[ $mode == all || $mode == debug ]]; then
    gdb=$(find_tool "$riscv_root/gdb/bin/$target-gdb" \
        "$script_dir/riscv-gdb/bin/$target-gdb" \
        "$script_dir/riscv-gdb/build/gdb/gdb")
    if ! HELLO_OPENOCD=$(command -v "${OPENOCD:-openocd}"); then
        printf '%s\n' 'OpenOCD is required for debugging. Set OPENOCD to its executable or add it to PATH.' >&2
        exit 1
    fi
    export HELLO_OPENOCD
    for elf in "$work_dir/hello-c.elf" "$work_dir/hello-cpp.elf"; do
        debug_elf "$elf"
    done
fi
