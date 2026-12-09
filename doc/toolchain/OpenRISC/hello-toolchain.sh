#!/usr/bin/env bash
set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
or1k_root=${OR1K_ROOT:-/opt/or1k}
target=${TARGET:-or1k-elf}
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

gcc=$(find_tool "$or1k_root/gcc/bin/$target-gcc" \
    "$script_dir/or1k-gcc/bin/$target-gcc")
gxx=$(find_tool "$or1k_root/gcc/bin/$target-g++" \
    "$script_dir/or1k-gcc/bin/$target-g++")
if [[ $mode != build ]]; then
    sim=$(find_tool "$or1k_root/sim/bin/$target-sim" \
        "$script_dir/or1k-isa-simulator/bin/$target-sim" \
        "$script_dir/or1k-isa-simulator/build/sim")
fi
export PATH="$or1k_root/gdb/bin:$script_dir/or1k-gdb/bin:$PATH"

mkdir -p -- "$output_dir"
work_dir=$(mktemp -d -- "$output_dir/.hello-toolchain.XXXXXXXX")
trap 'rm -rf -- "$work_dir"' EXIT

# Bare-metal reset entry and Or1ksim semihosting.
cat > "$work_dir/start.S" <<'ASM'
    .section .text.start, "ax"
    .globl _start
_start:
    l.movhi r1, hi(__stack_top)
    l.ori r1, r1, lo(__stack_top)
    l.jal main
    l.nop
    l.or r3, r11, r0
    l.nop 0x1
1:  l.j 1b
    l.nop
ASM

cat > "$work_dir/console.c" <<'C'
int hello_write(const char *text, unsigned long length)
{
    for (unsigned long i = 0; i < length; ++i) {
        register unsigned long character __asm__("r3") = (unsigned char)text[i];
        __asm__ volatile ("l.nop 0x4" : : "r"(character));
    }

    return 0;
}
C

cat > "$work_dir/hello.ld" <<'LD'
OUTPUT_ARCH(or1k)
ENTRY(_start)

PHDRS
{
    text PT_LOAD FLAGS(5);
    data PT_LOAD FLAGS(6);
}

SECTIONS
{
    . = 0x100;
    .text : { *(.text.start) *(.text .text.*) } :text
    .rodata : { *(.rodata .rodata.*) } :text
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

flags=(-ffreestanding -fno-pie -g -Og)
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

if [[ $mode != build ]]; then
    cat > "$work_dir/sim.cfg" <<'CFG'
section memory
  type     = unknown
  baseaddr = 0x00000000
  size     = 0x00010000
end
CFG
fi

debug_elf() (
    local elf=$1
    local sim_pid gdb_port attempt
    printf '\nDebugging %s\n' "${elf##*/}"

    # Or1ksim uses port 0 to look up a named service. Select a free port explicitly.
    gdb_port=$(python3 - <<'PYTHON'
import socket

with socket.socket() as sock:
    sock.bind(("127.0.0.1", 0))
    print(sock.getsockname()[1])
PYTHON
)
    "$sim" -q -f "$work_dir/sim.cfg" --srv="$gdb_port" "$elf" \
        >"$work_dir/sim-debug.log" 2>&1 &
    sim_pid=$!
    trap 'kill "$sim_pid" 2>/dev/null || true; wait "$sim_pid" 2>/dev/null || true' EXIT

    for attempt in {1..100}; do
        grep -Fxq "Listening for RSP on port $gdb_port" "$work_dir/sim-debug.log" && break
        kill -0 "$sim_pid" 2>/dev/null || break
        sleep 0.1
    done
    if ! grep -Fxq "Listening for RSP on port $gdb_port" "$work_dir/sim-debug.log"; then
        printf '%s\n' 'Or1ksim did not open its GDB port.' >&2
        cat "$work_dir/sim-debug.log" >&2
        exit 1
    fi

    if ! timeout 45s "$gdb" -nx -batch \
        -ex 'set remotetimeout 10' \
        -ex "target remote 127.0.0.1:$gdb_port" \
        -ex 'break *main' \
        -ex 'continue' \
        -ex 'stepi' \
        -ex 'backtrace' \
        -ex 'disconnect' \
        "$elf"; then
        tail -n 30 "$work_dir/sim-debug.log" >&2
        exit 1
    fi
)

if [[ $mode == all || $mode == simulate ]]; then
    for elf in "$work_dir/hello-c.elf" "$work_dir/hello-cpp.elf"; do
        printf '\nSimulating %s\n' "${elf##*/}"
        # Or1ksim prints the seed even in quiet mode.
        timeout 30s "$sim" -q -f "$work_dir/sim.cfg" --nosrv "$elf" |
            sed '/^Seeding random generator with value 0x[[:xdigit:]]\{8\}$/d' | tee "$work_dir/stdout"
        printf 'Hello, ToolChain!\n' | cmp - "$work_dir/stdout"
    done
fi

if [[ $mode == all || $mode == debug ]]; then
    gdb=$(find_tool "$or1k_root/gdb/bin/$target-gdb" \
        "$script_dir/or1k-gdb/bin/$target-gdb" \
        "$script_dir/or1k-gdb/build/gdb/gdb")
    if ! command -v python3 >/dev/null; then
        printf '%s\n' 'Python 3 is required to select a GDB port.' >&2
        exit 1
    fi
    for elf in "$work_dir/hello-c.elf" "$work_dir/hello-cpp.elf"; do
        debug_elf "$elf"
    done
fi
