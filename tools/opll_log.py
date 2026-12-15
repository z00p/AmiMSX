"""A YM2413 register log (text) to the binary write log of the OPLL engine's tools.

Text formats:
  - tools/snd_capture.py's write log: lines "F <seconds> <reg> <value>" (decimal);
    other lines are skipped;
  - with --hex, fm54's "<seconds> <reg hex> <value hex>".

Binary (big-endian, for the Amiga too): "OPLG", u32 writes, u32 end sample,
then 8 bytes a write: u32 chip sample, u8 register, u8 value, u16 0.
A write at time t is applied before chip sample k, the first with
k * 72 / 3579545 >= t (as the stage 0 harness, fm-stage0/harness/opllrender.c).

  python tools/opll_log.py log.txt out.bin --end 75 [--hex] [--from 15] [--channel 0]

--end t: the end sample (time t).
--from t: (timing logs) drop the time before t: the writes before it are
  applied at sample 0, in order, and every later write moves back by t.
--channel c: (timing logs) only one melody channel's writes (10h+c, 20h+c,
  30h+c) and the global ones (00h-0Fh).
"""
import argparse, math, struct

CLK = 3579545.0


def sample_of(t):
    k = max(0, math.ceil(t * CLK / 72.0))
    while k > 0 and (k - 1) * 72.0 / CLK >= t:
        k -= 1
    while k * 72.0 / CLK < t:
        k += 1
    return k


def read(path, hexfmt):
    w = []
    for line in open(path):
        p = line.split()
        try:
            if hexfmt:
                if len(p) != 3:
                    continue
                t, r, v = float(p[0]), int(p[1], 16), int(p[2], 16)
            else:
                if len(p) != 4 or p[0] != "F":
                    continue
                t, r, v = float(p[1]), int(p[2]), int(p[3])
        except ValueError:
            continue
        w.append((t, r & 0x3F, v & 0xFF))
    return w


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("log")
    ap.add_argument("out")
    ap.add_argument("--end", type=float, required=True)
    ap.add_argument("--hex", action="store_true")
    ap.add_argument("--from", dest="t0", type=float, default=0.0)
    ap.add_argument("--channel", type=int)
    a = ap.parse_args()
    w = read(a.log, a.hex)
    if a.channel is not None:
        c = a.channel
        w = [x for x in w if x[1] < 0x10 or x[1] in (0x10 + c, 0x20 + c, 0x30 + c)]
    k0 = sample_of(a.t0) if a.t0 > 0 else 0
    end = sample_of(a.end) - k0
    recs = []
    for t, r, v in w:
        k = max(0, sample_of(t) - k0)
        if k >= end:
            break
        recs.append(struct.pack(">IBBH", k, r, v, 0))
    with open(a.out, "wb") as f:
        f.write(b"OPLG" + struct.pack(">II", len(recs), end))
        f.write(b"".join(recs))
    print(f"{a.out}: {len(recs)} writes, {end} samples ({end / (CLK / 72):.2f} s)")


if __name__ == "__main__":
    main()
