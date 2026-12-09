#!/usr/bin/env bash
# Build and install the OpenRISC vector tests.
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
exec "$script_dir/build-or1k-extension-tests.sh" vector "$@"
