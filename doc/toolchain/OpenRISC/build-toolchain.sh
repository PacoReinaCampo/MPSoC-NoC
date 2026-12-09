#!/usr/bin/env bash

if (( $# != 0 )); then
    if [[ $# == 1 && $1 == --help ]]; then
        printf 'Usage: %s [--help]\n' "${0##*/}"
        exit 0
    fi
    printf 'Usage: %s [--help]\n' "${0##*/}" >&2
    exit 2
fi

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P) || exit 1
export REPO_ROOT=${REPO_ROOT:-"$script_dir/../../../WorkPath/ISA"}
# Each component uses its default prefix under OR1K_ROOT.
unset -v PREFIX GCC_PREFIX GDB_PREFIX

bash "$script_dir/build-or1k-gdb.sh" &&
bash "$script_dir/build-or1k-gcc.sh" &&
bash "$script_dir/build-or1k-isa-sim.sh" &&
bash "$script_dir/build-or1k-tests.sh" &&
bash "$script_dir/build-sail-or1k.sh"
