#!/usr/bin/env bash
# Simulate installed OpenRISC Tests with Or1ksim.
set -euo pipefail

if [[ ${1:-} == --help ]]; then
    cat <<'EOF'
Usage: simulate-or1k-tests.sh [test-pattern]
Defaults: OR1K_ROOT is /opt/or1k, PREFIX is /opt/or1k/tests, and SIM_PREFIX
is /opt/or1k/sim. TEST_TIMEOUT defaults to 60s per test.
Run all installed ISA tests by default. Pass a quoted shell pattern, such as
'or1k-basic' or 'or1k-lsu*', to select tests by filename.
EOF
    exit 0
fi
if (( $# > 1 )) || [[ ${1:-} == -* ]]; then
    printf 'Usage: %s [test-pattern]\n' "${0##*/}" >&2
    exit 2
fi

or1k_root=${OR1K_ROOT:-/opt/or1k}
prefix=$(realpath -m -- "${PREFIX:-$or1k_root/tests}")
sim_prefix=$(realpath -m -- "${SIM_PREFIX:-$or1k_root/sim}")
test_timeout=${TEST_TIMEOUT:-60s}
test_pattern=${1:-*}
test_dir="$prefix/share/or1k-tests"
sim_config="$test_dir/sim.cfg"
sim="$sim_prefix/bin/or1k-elf-sim"

if [[ ! -x $sim ]]; then
    printf 'Build Or1ksim first, or set SIM_PREFIX (checked %s).\n' "$sim" >&2
    exit 1
fi
if [[ ! -r $sim_config ]]; then
    printf 'Run build-or1k-tests.sh first (missing %s).\n' "$sim_config" >&2
    exit 1
fi

# Keep simulator device files out of the installation and the current directory.
work_dir=$(mktemp -d "$(realpath -m -- "${TMPDIR:-/tmp}")/or1k-tests-sim.XXXXXXXX")
trap 'rm -rf -- "$work_dir"' EXIT
cd -- "$work_dir"

shopt -s nullglob
passed=0
failed=0
# Prefer the current flat layout if both installation layouts are present.
for test in "$test_dir"/isa/or1k-* "$test_dir"/isa/or1k/or1k-*; do
    name=${test##*/}
    [[ -f $test && $name != *.dump && $name == $test_pattern ]] || continue
    if [[ $test == "$test_dir"/isa/or1k/* && -f $test_dir/isa/$name ]]; then
        continue
    fi

    # Or1ksim prints the guest exit status in non-quiet mode.
    if output=$(timeout -k 1s "$test_timeout" "$sim" -f "$sim_config" --nosrv "$test" 2>&1); then
        if grep -Eq '^exit\((0|0x0+)\)$' <<< "$output" &&
            ! grep -Fq 'report(0xbaaaaaad)' <<< "$output"; then
            printf '[PASS] %s\n' "$name"
            ((passed += 1))
            continue
        fi
        printf '[FAIL] %s (guest test failed or did not report a successful exit)\n' "$name" >&2
    else
        status=$?
        if (( status == 124 || status == 137 )); then
            printf '[FAIL] %s (timed out after %s)\n' "$name" "$test_timeout" >&2
        else
            printf '[FAIL] %s (Or1ksim exit %s)\n' "$name" "$status" >&2
        fi
    fi
    if [[ -n $output ]]; then
        printf '%s\n' "$output" >&2
    fi
    ((failed += 1))
done

if (( passed + failed == 0 )); then
    printf 'No OpenRISC tests matching %s in %s. Run build-or1k-tests.sh first.\n' \
        "$test_pattern" "$test_dir" >&2
    exit 1
fi
printf 'OpenRISC Tests: %d passed, %d failed\n' "$passed" "$failed"
test "$failed" -eq 0
