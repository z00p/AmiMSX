#!/bin/bash
# Build the OPLL engine's PC tools (run in WSL: gcc, m68k-linux-gnu-gcc, qemu-m68k):
#   opll_mktab  writes Sound/opll_tab.i from emu2413's own tables
#   opllref     the C reference (emu2413 1.6.4 at 49,716 Hz) on a binary write log
#   opll_qemu   the 68k engine (check build, -DOPLLCHK) in a Linux m68k driver
#   opllref_exact, opllref_fast, opll_qemu_exact, opll_qemu_fast: the same with
#               the silent-channel skips (-DOPLL_SKIP=1/2, -DOPLLSKIP=1/2)
#   opll_qemu_raw  the engine without the MSX's FM output filter (-DOPLLRAW),
#               to check against opllref -r (emu2413's own mix)
# Output in $OUT (default ~/opll). The repository's vasm (tools/vasmm68k_mot.exe)
# needs Windows; set VASM to a Linux vasmm68k_mot (e.g. /opt/amiga/bin/vasmm68k_mot).
set -e
cd "$(dirname "$0")/../.."
OUT=${OUT:-$HOME/opll}
VASM=${VASM:-/opt/amiga/bin/vasmm68k_mot}
mkdir -p "$OUT"
gcc -O2 -w -Itools/emu2413 -o "$OUT/opll_mktab" tools/opll/opll_mktab.c -lm
if [ "$1" = tab ]; then "$OUT/opll_mktab" > Sound/opll_tab.i; fi
gcc -O2 -w -Itools/emu2413 -o "$OUT/opllref" tools/opll/opllref.c -lm
"$VASM" -quiet -devpac -nocase -m68020 -Felf -DOPLLCHK -o "$OUT/qemu_glue.o" tools/opll/qemu_glue.s
m68k-linux-gnu-gcc -O2 -static -o "$OUT/opll_qemu" tools/opll/opll_qemu.c "$OUT/qemu_glue.o"
"$VASM" -quiet -devpac -nocase -m68020 -Felf -DOPLLCHK -DOPLLRAW -o "$OUT/qemu_glue_raw.o" tools/opll/qemu_glue.s
m68k-linux-gnu-gcc -O2 -static -o "$OUT/opll_qemu_raw" tools/opll/opll_qemu.c "$OUT/qemu_glue_raw.o"
for v in 1:exact 2:fast; do
  gcc -O2 -w -Itools/emu2413 -DOPLL_SKIP=${v%%:*} -o "$OUT/opllref_${v#*:}" tools/opll/opllref.c -lm
  "$VASM" -quiet -devpac -nocase -m68020 -Felf -DOPLLCHK -DOPLLSKIP=${v%%:*} -o "$OUT/qemu_glue_${v#*:}.o" tools/opll/qemu_glue.s
  m68k-linux-gnu-gcc -O2 -static -o "$OUT/opll_qemu_${v#*:}" tools/opll/opll_qemu.c "$OUT/qemu_glue_${v#*:}.o"
done
echo "built in $OUT"
