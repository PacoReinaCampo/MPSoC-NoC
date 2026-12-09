#!/usr/bin/env bash
# Simulate installed RISC-V Tests with Spike.
set -euo pipefail

if [[ ${1:-} == --help ]]; then
    cat <<'EOF'
Usage: simulate-riscv-tests.sh [test-pattern]
Defaults: RISCV_ROOT is /opt/riscv, PREFIX is /opt/riscv/tests, and SIM_PREFIX
is /opt/riscv/sim. TEST_TIMEOUT defaults to 60s per test.
Run all tests in the installed isa directory and any installed benchmarks.
Pass a quoted shell pattern, such as '*_counters', to select tests by filename.
EOF
    exit 0
fi
if (( $# > 1 )) || [[ ${1:-} == -* ]]; then
    printf 'Usage: %s [test-pattern]\n' "${0##*/}" >&2
    exit 2
fi

riscv_root=${RISCV_ROOT:-/opt/riscv}
prefix=${PREFIX:-$riscv_root/tests}
sim_prefix=${SIM_PREFIX:-$riscv_root/sim}
test_timeout=${TEST_TIMEOUT:-60s}
test_pattern=${1:-*}
test_dir="$prefix/share/riscv-tests"
spike="$sim_prefix/bin/spike"

if [[ ! -x $spike ]]; then
    printf 'Build Spike first, or set SIM_PREFIX (checked %s).\n' "$spike" >&2
    exit 1
fi

# Match the Spike profiles used by the ISA and benchmark Makefiles.
spike_options() {
    local test=$1 name=${1##*/} xlen=64 architecture=gc extension= priv=msu
    local extensions=ziccid_zfh_zicboz_svnapot_zicntr_zba_zbb_zbkb_zbkx_zbc_zbs_zicond_zicclsm_zacas_zabha_zalasr
    local counters=0

    if [[ $name == *_counters ]]; then
        counters=1
        name=${name%_counters}
    fi

    case $name in
        rv32*) xlen=32 ;;
        *.riscv)
            # Benchmarks use the same filenames for RV32 and RV64.
            local elf_class
            read -r elf_class < <(od -An -j4 -N1 -tu1 -- "$test") || return 1
            case $elf_class in
                1) xlen=32 ;;
                2) xlen=64 ;;
                *) return 1 ;;
            esac
            ;;
    esac

    case $name in
        *.riscv|rv??uv-*) architecture=gcv ;;
        rv??me-*) architecture=e; priv=m ;;
        rv??uq-*) architecture=gqc ;;
        rv??up-p-padd_b_no_carry) architecture=gcp ;;
        rv??ui-p-add-o|rv??mo-p-mo) extension=rvo ;;
        rv??uzabhlrsc-p-lrsc_disabled) extension=zabha ;;
        rv??uzabhlrsc-*|rv??uzibi-*|rv??uzilx-*|rv??uzkne-*|rv??uzknh-*)
            extension=${name#rv??u}
            extension=${extension%%-*}
            ;;
        rv??uzbp-*) architecture=gcb; extension=zbp ;;
        rv??uzvkned-*) architecture=gcv; extension=zvkned ;;
        rv??uxn-*|rv??uxu-*)
            extension=${name#rv??u}
            extension=${extension%%-*}
            priv=mu
            ;;
        rv64mxt-p-transaction) extension=xt ;;
        rv??ux*-*|rv??mxx-*)
            extension=${name#rv???}
            extension=${extension%%-*}
            ;;
        *)
            if [[ $name == rv??up-* ]]; then
                architecture+=p
            fi
            if [[ $xlen == 64 ]]; then
                architecture+=h
            fi
            extension=$extensions
            if [[ $name == hypervisor-svadu-* ]]; then
                extension+=_svadu
            fi
            ;;
    esac
    if (( counters )) && [[ "_${extension}_" != *_zicntr_* ]]; then
        extension=${extension:+${extension}_}zicntr
    fi
    options=("--isa=rv$xlen$architecture${extension:+_$extension}" "--priv=$priv")
}

shopt -s nullglob
passed=0
failed=0
for test in "$test_dir"/isa/{rv32*,rv64*,hypervisor-*} "$test_dir"/benchmarks/*.riscv; do
    name=${test##*/}
    [[ -f $test && $name != *.dump && $name == $test_pattern ]] || continue

    if ! spike_options "$test"; then
        printf '[FAIL] %s (could not read ELF class)\n' "$name" >&2
    elif output=$(ulimit -c 0; exec timeout -k 1s "$test_timeout" "$spike" "${options[@]}" "$test" 2>&1); then
        printf '[PASS] %s\n' "$name"
        if [[ -n $output ]]; then
            printf '%s\n' "$output"
        fi
        ((passed += 1))
        continue
    else
        status=$?
        if (( status == 124 || status == 137 )); then
            printf '[FAIL] %s (timed out after %s)\n' "$name" "$test_timeout" >&2
        else
            printf '[FAIL] %s (Spike exit %s)\n' "$name" "$status" >&2
        fi
        if [[ -n $output ]]; then
            printf '%s\n' "$output" >&2
        fi
    fi
    ((failed += 1))
done

if (( passed + failed == 0 )); then
    printf 'No RISC-V tests matching %s in %s. Run build-riscv-tests.sh first.\n' \
        "$test_pattern" "$test_dir" >&2
    exit 1
fi
printf 'RISC-V Tests: %d passed, %d failed\n' "$passed" "$failed"
test "$failed" -eq 0
