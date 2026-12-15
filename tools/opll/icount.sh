#!/bin/bash
# 68k instructions the engine (check build: +8 a sample) runs a chip sample, counted
# under qemu-m68k (one instruction a block, -d exec): a run of N1 samples less a run
# of N0 samples of the same log, / (N1 - N0). WSL; build.sh first.
#   tools/opll/icount.sh log.bin [N0 N1]      (default 20000 22000)
L=$1; case "$L" in /*) ;; *) L="$PWD/$L" ;; esac
N0=${2:-20000}; N1=${3:-22000}
cd "${OUT:-$HOME/opll}"
cnt() { qemu-m68k-static -one-insn-per-tb -d nochain,exec -D /dev/stderr ./opll_qemu "$L" /dev/null $1 2>&1 >/dev/null | grep -c "^Trace"; }
a=$(cnt $N0); b=$(cnt $N1)
python3 -c "print('$(basename $L): %.1f instructions a chip sample (samples $N0-$N1)' % (($b-$a)/($N1-$N0)))"
