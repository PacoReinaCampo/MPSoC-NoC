#!/usr/bin/env bash
set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
or1k_root=${OR1K_ROOT:-/opt/or1k}
target=${TARGET:-or1k-elf}
output_dir=${OUTPUT_DIR:-"$script_dir/operations-build"}

usage() {
    cat <<EOF
Usage: ${0##*/} [all|build|simulate|debug]
Build the OpenRISC C and C++ examples and check the instructions in each ELF.
all (default) also runs the programs in Or1ksim and checks remote GDB.
Override paths with OR1K_ROOT, GCC_PREFIX, GDB_PREFIX, SIM_PREFIX or OUTPUT_DIR.
EOF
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

gcc_prefix=${GCC_PREFIX:-"$or1k_root/gcc"}
gdb_prefix=${GDB_PREFIX:-"$or1k_root/gdb"}
sim_prefix=${SIM_PREFIX:-"$or1k_root/sim"}
gcc=$(find_tool "$gcc_prefix/bin/$target-gcc" "$script_dir/or1k-gcc/bin/$target-gcc")
gxx=$(find_tool "$gcc_prefix/bin/$target-g++" "$script_dir/or1k-gcc/bin/$target-g++")
objdump=$(find_tool "$gdb_prefix/bin/$target-objdump" "$script_dir/or1k-gdb/bin/$target-objdump")
binutils_bin=${objdump%/*}
binutils_prefix=${binutils_bin%/*}
export PATH="$binutils_bin:$PATH"

if [[ $mode != build ]]; then
    sim=$(find_tool "$sim_prefix/bin/$target-sim" \
        "$script_dir/or1k-isa-simulator/bin/$target-sim" \
        "$script_dir/or1k-isa-simulator/build/sim")
fi
if [[ $mode == all || $mode == debug ]]; then
    gdb=$(find_tool "$gdb_prefix/bin/$target-gdb" \
        "$script_dir/or1k-gdb/bin/$target-gdb" "$script_dir/or1k-gdb/build/gdb/gdb")
fi

mkdir -p -- "$output_dir"
output_dir=$(realpath -- "$output_dir")
work_dir=$(mktemp -d -- "$output_dir/.toolchain-operations.XXXXXXXX")
trap 'rm -rf -- "$work_dir"' EXIT

cat > "$work_dir/start.S" <<'ASM'
    .section .vectors, "ax"
    .org 0x100
    .global _start
_start:
    l.movhi r1, hi(__stack_top)
    l.ori r1, r1, lo(__stack_top)
    l.jal main
    l.nop
    l.or r3, r11, r0
    l.nop 0x1

    .irp offset,0x200,0x300,0x400,0x500,0x600
    .org \offset
    l.j unexpected_exception
    l.nop
    .endr

    .org 0x700
#ifdef PROBE_ORVDX
    /* Recover only when EPCR0 identifies the optional vector instruction. */
    l.mfspr r7,r0,32
    l.movhi r8,hi(orvdx_instruction)
    l.ori r8,r8,lo(orvdx_instruction)
    l.sfne r7,r8
    l.bf unexpected_exception
    l.nop
    l.movhi r7,hi(orvdx_unavailable)
    l.ori r7,r7,lo(orvdx_unavailable)
    l.mtspr r0,r7,32
    l.rfe
#else
    l.j unexpected_exception
    l.nop
#endif

    .irp offset,0x800,0x900,0xa00,0xb00,0xc00,0xd00,0xe00
    .org \offset
    l.j unexpected_exception
    l.nop
    .endr

    .text
unexpected_exception:
    l.ori r3,r0,1
    l.nop 0x1
1:  l.j 1b
    l.nop

#ifdef PROBE_ORVDX
    .global orvdx_add
    .type orvdx_add, @function
orvdx_add:
    l.ori r11,r0,1
orvdx_instruction:
    lv.add.b r6,r3,r4
    l.sw 0(r5),r6
    l.jr r9
    l.nop
orvdx_unavailable:
    l.or r11,r0,r0
    l.jr r9
    l.nop
    .size orvdx_add, . - orvdx_add
#endif
ASM

cat > "$work_dir/console.c" <<'C'
void console_write(const char *text)
{
    while (*text) {
        register unsigned int character __asm__("r3") = (unsigned char)*text++;
        __asm__ volatile ("l.nop 0x4" : : "r"(character));
    }
}
C

cat > "$work_dir/operations.ld" <<'LD'
OUTPUT_ARCH(or1k)
ENTRY(_start)

PHDRS
{
    text PT_LOAD FLAGS(5);
    data PT_LOAD FLAGS(6);
}

SECTIONS
{
    . = 0;
    .vectors : { KEEP(*(.vectors)) } :text
    .text : { *(.text .text.*) } :text
    .rodata : { *(.rodata .rodata.*) } :text
    . = ALIGN(4096);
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

cat > "$work_dir/sim.cfg" <<'CFG'
section cpu
  cfgr = 0x20
end
section memory
  type     = unknown
  baseaddr = 0x00000000
  size     = 0x00010000
end
CFG

flags=(-B"$binutils_prefix/$target/bin/" -ffreestanding -fno-builtin -fno-pie
       -fno-stack-protector -mhard-mul -g -Og -Wall -Wextra -Werror)
link_flags=(-nostdlib -static -no-pie -Wl,-T,"$work_dir/operations.ld")
"$gcc" "${flags[@]}" -c "$work_dir/start.S" -o "$work_dir/start.o"
"$gcc" "${flags[@]}" -DPROBE_ORVDX -c "$work_dir/start.S" -o "$work_dir/vector-start.o"
"$gcc" "${flags[@]}" -std=c11 -c "$work_dir/console.c" -o "$work_dir/console.o"

build_example() {
    local family=$1 language=$2 compiler=$3 standard=$4
    local startup extension elf dump instruction
    local -a instructions
    startup="$work_dir/start.o"
    case $family in
        vector)
            startup="$work_dir/vector-start.o"
            extension=-morvdx
            instructions=(l.mul lv.add.b)
            ;;
        matrix)
            extension=-morwdx
            instructions=(lw.madds.h)
            ;;
        tensor)
            extension=-morydx
            instructions=(ly.adds.b ly.max.b)
            ;;
    esac
    elf="$work_dir/$family-operations-$language.elf"
    dump="${elf%.elf}.dump"
    "$compiler" "${flags[@]}" "$standard" "$extension" "${link_flags[@]}" \
        "$script_dir/$family-operations.$language" "$startup" "$work_dir/console.o" -o "$elf"
    "$objdump" -d "$elf" > "$dump"
    for instruction in "${instructions[@]}"; do
        if ! grep -Eq "[[:space:]]${instruction//./[.]}([[:space:]]|$)" "$dump"; then
            printf '%s does not contain %s\n' "${dump##*/}" "$instruction" >&2
            return 1
        fi
    done
    printf 'Verified instructions in %s\n' "${elf##*/}"
}

simulate_elf() {
    local family=$1 elf=$2 expected
    printf '\nSimulating %s\n' "${elf##*/}"
    timeout 30s "$sim" -q -f "$work_dir/sim.cfg" --nosrv "$elf" |
        sed '/^Seeding random generator with value 0x[[:xdigit:]]\{8\}$/d' |
        tee "$work_dir/stdout"
    case $family in
        vector) expected='PASS vector operations \((ORBIS32 and ORVDX32|ORBIS32, ORVDX32 illegal instruction)\)' ;;
        matrix) expected='PASS matrix multiplication \(ORWDX32\)' ;;
        tensor) expected='PASS tensor broadcast and max reduction \(ORYDX32\)' ;;
    esac
    if ! grep -Exq "$expected" "$work_dir/stdout" || grep -q '^FAIL' "$work_dir/stdout"; then
        printf 'Missing success marker for %s\n' "${elf##*/}" >&2
        return 1
    fi
}

debug_elf() (
    local elf=$1 sim_pid gdb_port attempt
    printf '\nDebugging %s\n' "${elf##*/}"
    gdb_port=$(python3 - <<'PY'
import socket

with socket.socket() as sock:
    sock.bind(("127.0.0.1", 0))
    print(sock.getsockname()[1])
PY
)
    "$sim" -q -f "$work_dir/sim.cfg" --srv="$gdb_port" "$elf" \
        > "$work_dir/sim-debug.log" 2>&1 &
    sim_pid=$!
    trap 'kill "$sim_pid" 2>/dev/null || true; wait "$sim_pid" 2>/dev/null || true' EXIT
    for attempt in {1..100}; do
        grep -Fxq "Listening for RSP on port $gdb_port" "$work_dir/sim-debug.log" && break
        kill -0 "$sim_pid" 2>/dev/null || break
        sleep 0.1
    done
    if ! grep -Fxq "Listening for RSP on port $gdb_port" "$work_dir/sim-debug.log"; then
        printf 'Or1ksim did not open its GDB port.\n' >&2
        cat "$work_dir/sim-debug.log" >&2
        exit 1
    fi
    timeout 45s "$gdb" -nx -batch \
        -ex 'set remotetimeout 10' \
        -ex "target remote 127.0.0.1:$gdb_port" \
        -ex 'break *main' -ex 'continue' -ex 'stepi' -ex 'backtrace' \
        -ex 'disconnect' "$elf" | tee "$work_dir/gdb.log"
    if ! grep -Eq '^Breakpoint 1, .*main' "$work_dir/gdb.log"; then
        printf 'GDB did not stop at main in %s\n' "${elf##*/}" >&2
        exit 1
    fi
)

for family in vector matrix tensor; do
    build_example "$family" c "$gcc" -std=c11
    build_example "$family" cpp "$gxx" -std=c++17
done

for family in vector matrix tensor; do
    for language in c cpp; do
        elf="$work_dir/$family-operations-$language.elf"
        case $mode in all|simulate) simulate_elf "$family" "$elf" ;; esac
        case $mode in all|debug) debug_elf "$elf" ;; esac
    done
done

for artifact in "$work_dir"/*.elf "$work_dir"/*.dump; do
    mv -fT -- "$artifact" "$output_dir/${artifact##*/}"
done
printf '\nOpenRISC operations artifacts: %s\n' "$output_dir"
