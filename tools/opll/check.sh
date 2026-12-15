#!/bin/bash
# Bit-exact check of the 68k OPLL engine against emu2413 1.6.4 (WSL; build.sh first).
#   tools/opll/check.sh log.bin [log.bin...]
# Each log (tools/opll_log.py) is rendered by opllref and by the engine under qemu-m68k;
# tools/opll_check.py compares the mix and the 14 channel outputs. Gate: "0 differ".
set -e
R=$(cd "$(dirname "$0")/../.." && pwd)
OUT=${OUT:-$HOME/opll}
cd "$OUT"
for L in "$@"; do
  case "$L" in /*) ;; *) L="$OLDPWD/$L" ;; esac
  n=$(basename "$L" .bin)
  echo "== $n"
  ./opllref "$L" "${n}_ref.raw"
  /usr/bin/time -f "qemu %e s" qemu-m68k-static ./opll_qemu "$L" "${n}_68k.raw"
  python3 "$R/tools/opll_check.py" "${n}_ref.raw" "${n}_68k.raw"
  rm -f "${n}_ref.raw" "${n}_68k.raw"
done
