#!/usr/bin/env bash
# Build and install the OpenRISC tensor tests.
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
exec "$script_dir/build-or1k-extension-tests.sh" tensor "$@"
