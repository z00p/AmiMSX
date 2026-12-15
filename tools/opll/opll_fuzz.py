"""A random YM2413 write log (binary, tools/opll_log.py's format) to stress the
68k OPLL engine against emu2413 where game logs don't reach: every register
including the mirrors, the custom instrument with feedback, AM and PM, rhythm
mode switched on and off (all five drums), key-on during release and damp,
all 16 instruments in all octaves, and the test register (0Fh) in short bursts.

  python tools/opll/opll_fuzz.py out.bin [--seconds 60] [--seed 1] [--sparse]

--sparse: for the silent-channel skips (Sound/opll.s, OPLLSKIP) - bursts of
writes with long gaps (up to seconds): notes keyed on and off with fast and
slow releases, so carriers fall silent and stay so; the custom instrument
with percussive or sustained modulators, feedback, AM and PM; volume and
instrument writes while silent; rhythm mode toggled; test register bursts.
"""
import argparse, random, struct

RATE = 3579545 / 72


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--seconds", type=float, default=60)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--sparse", action="store_true")
    a = ap.parse_args()
    rnd = random.Random(a.seed)
    end = int(a.seconds * RATE)
    if a.sparse:
        return sparse(a, rnd, end)
    w = []
    k = 0
    test_until = None
    while True:
        k += int(rnd.expovariate(1 / 150))          # ~330 writes a second
        if k >= end:
            break
        if test_until is not None and k >= test_until:
            w.append((k, 0x0F, 0))
            test_until = None
        p = rnd.random()
        if p < 0.10:                                  # custom instrument
            r, v = rnd.randrange(8), rnd.randrange(256)
        elif p < 0.30:                                # F-number low
            r, v = 0x10 + rnd.randrange(9), rnd.randrange(256)
        elif p < 0.55:                                # key, sus, block, F-number bit 8
            r, v = 0x20 + rnd.randrange(9), rnd.randrange(64)
        elif p < 0.70:                                # instrument, volume
            r, v = 0x30 + rnd.randrange(9), rnd.randrange(256)
        elif p < 0.85:                                # rhythm: mostly on, drums keyed
            v = rnd.randrange(64) | (0x20 if rnd.random() < 0.8 else 0)
            r = 0x0E
        elif p < 0.87 and test_until is None:         # test register, briefly
            r, v = 0x0F, rnd.choice([1, 2, 4, 8, 5, 10, 15, rnd.randrange(16)])
            test_until = k + rnd.randrange(50, 2000)
        elif p < 0.95:                                # mirrors (19h-1Fh, 29h-2Fh, 39h-3Fh)
            r = rnd.choice([0x10, 0x20, 0x30]) + rnd.randrange(9, 16)
            v = rnd.randrange(256)
        else:                                         # anything, unused registers too
            r, v = rnd.randrange(0x40), rnd.randrange(256)
        w.append((k, r, v))
    with open(a.out, "wb") as f:
        f.write(b"OPLG" + struct.pack(">II", len(w), end))
        for k, r, v in w:
            f.write(struct.pack(">IBBH", k, r, v, 0))
    print(f"{a.out}: {len(w)} writes, {end} samples ({a.seconds} s), seed {a.seed}")


def sparse(a, rnd, end):
    w = []
    k = 0
    while True:
        gap = rnd.expovariate(1 / 0.25) if rnd.random() < 0.9 else rnd.uniform(1.5, 5)
        k += max(1, int(gap * RATE))
        if k >= end:
            break
        for _ in range(rnd.randrange(1, 7)):          # a burst: same or close samples
            k += rnd.choice([0, 0, 0, 1, 2, rnd.randrange(1, 300)])
            p = rnd.random()
            ch = rnd.randrange(9)
            if p < 0.30:                                  # a note: F-number, key on/off
                w.append((k, 0x10 + ch, rnd.randrange(256)))
                w.append((k, 0x20 + ch, rnd.randrange(32) | (0x10 if rnd.random() < 0.6 else 0)))
            elif p < 0.45:                                # key off only
                w.append((k, 0x20 + ch, rnd.randrange(16)))
            elif p < 0.60:                                # instrument / volume (often while silent)
                w.append((k, 0x30 + ch, rnd.choice([0, 0, rnd.randrange(16)]) << 4 | rnd.randrange(16)))
            elif p < 0.78:                                # the custom instrument
                r = rnd.randrange(8)
                if r == 0 or r == 1:                      # AM PM EG KR ML: often percussive
                    v = rnd.randrange(256) & (0xDF if rnd.random() < 0.6 else 0xFF)
                elif r == 3:                              # KL, waves, FB
                    v = rnd.randrange(256)
                elif r in (6, 7):                         # SL RR: fast or slow releases
                    v = rnd.randrange(16) << 4 | rnd.choice([15, 12, 8, 4, 1, 0, rnd.randrange(16)])
                else:
                    v = rnd.randrange(256)
                w.append((k, r, v))
            elif p < 0.88:                                # rhythm mode on/off, drums
                w.append((k, 0x0E, rnd.randrange(64) | (0x20 if rnd.random() < 0.5 else 0)))
            elif p < 0.92:                                # test register, briefly
                w.append((k, 0x0F, rnd.choice([1, 2, 4, 8, 5, rnd.randrange(16)])))
                k += rnd.randrange(20, 3000)
                w.append((k, 0x0F, 0))
            else:                                         # anything
                w.append((k, rnd.randrange(0x40), rnd.randrange(256)))
    w = [x for x in w if x[0] < end]
    with open(a.out, "wb") as f:
        f.write(b"OPLG" + struct.pack(">II", len(w), end))
        for k, r, v in w:
            f.write(struct.pack(">IBBH", k, r, v, 0))
    print(f"{a.out}: {len(w)} writes, {end} samples ({a.seconds} s), seed {a.seed}, sparse")


if __name__ == "__main__":
    main()
