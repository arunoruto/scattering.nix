#!/usr/bin/env bash
# Run one ADDA variant N times on this machine and count the distinct result digests.
# Usage: bench/repeat.sh adda|adda-estimate [N]
set -euo pipefail
pkg=$1 n=${2:-20}
here=$(cd "$(dirname "$0")" && pwd)
adda=$(nix build --no-link --print-out-paths "$here/..#$pkg")/bin/adda
py=$(nix build --no-link --print-out-paths "$here/..#python")/bin/python
cd "$(mktemp -d)"
for _ in $(seq "$n"); do
  OMP_NUM_THREADS=1 "$adda" -shape sphere -size 2 -lambda 1 -m 1.6 0.01 -grid 16 -dir run >/dev/null
  "$py" "$here/digest.py" run/mueller run/CrossSec-Y | sha256sum | cut -c1-16
  rm -rf run
done | sort | uniq -c
