#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

# The curl bootstrapper is retired (ADR-0009): it must refuse and point at
# the live ISO installer instead of downloading anything.
out=$(bash "$ROOT/setup/bootstrap.sh" 2>&1) && { echo "bootstrap unexpectedly succeeded"; exit 1; }
[[ $out == *"live ISO"* ]] || { echo "bootstrap does not point at the ISO: $out"; exit 1; }
echo "ok - retired bootstrap refuses"
