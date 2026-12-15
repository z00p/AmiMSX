"""Check the 68k OPLL engine (Sound/opll.s) against its spec, emu2413 1.6.4.

Compares two renders of the same binary write log (tools/opll_log.py), each
15 big-endian int16 a chip sample (49,716 Hz): the mix (emu2413's 16-bit
sum), then ch_out[0..13] (melody 1-9, BD HH SD TOM CYM):
  - the reference: tools/opll/opllref (emu2413 compiled in);
  - the engine's check build (-DOPLLCHK): tools/opll/opll_qemu under
    qemu-m68k (tools/opll/build.sh), or any other 68k run of it.
The gate is 0 differing samples. Prints the count per column and the first
difference. Plain Python (no numpy needed).

Usage: python tools/opll_check.py ref.raw got.raw [--max-report 5]
"""
import argparse, struct, sys

COLS = ["mix"] + [f"ch{i}" for i in range(1, 10)] + ["BD", "HH", "SD", "TOM", "CYM"]
FR = 30          # bytes a sample
CHUNK = 4096     # samples a comparison block
RATE = 3579545 / 72


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("ref")
    ap.add_argument("got")
    ap.add_argument("--max-report", type=int, default=5)
    a = ap.parse_args()
    fr, fg = open(a.ref, "rb"), open(a.got, "rb")
    n = 0
    bad = 0
    percol = [0] * 15
    shown = 0
    heard = [0] * 15
    while True:
        r = fr.read(FR * CHUNK)
        g = fg.read(FR * CHUNK)
        if not r and not g:
            break
        if len(r) != len(g):
            m = min(len(r), len(g)) // FR
            print(f"length differs: ref {n + len(r) // FR} samples or more, got {n + len(g) // FR}")
            r, g = r[:m * FR], g[:m * FR]
        k = len(r) // FR
        for s in range(0, k, 64):            # which columns ever sound (a coarse view)
            v = struct.unpack_from(">15h", r, s * FR)
            for c in range(15):
                if v[c]:
                    heard[c] += 1
        if r != g:
            for s in range(k):
                x, y = r[s * FR:(s + 1) * FR], g[s * FR:(s + 1) * FR]
                if x == y:
                    continue
                bad += 1
                vx, vy = struct.unpack(">15h", x), struct.unpack(">15h", y)
                for c in range(15):
                    if vx[c] != vy[c]:
                        percol[c] += 1
                if shown < a.max_report:
                    shown += 1
                    cs = [c for c in range(15) if vx[c] != vy[c]]
                    print(f"  sample {n + s} ({(n + s) / RATE:.4f} s): "
                          + ", ".join(f"{COLS[c]} ref {vx[c]} got {vy[c]}" for c in cs))
        n += k
        if len(r) < FR * CHUNK:
            break
    used = [COLS[c] for c in range(1, 15) if heard[c]]
    print(f"{n} samples ({n / RATE:.2f} s) compared; {bad} differ"
          + ("" if not bad else " (per column: " + ", ".join(
              f"{COLS[c]} {percol[c]}" for c in range(15) if percol[c]) + ")"))
    print(f"columns with sound: {', '.join(used) or 'none'}")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
