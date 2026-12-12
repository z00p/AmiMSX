"""Check the 68k FMX engine against its spec (tools/fm_synth.py Synth).

Reads perf.bin from a check build (vasm -DPERF=1 -DFMXREC=1 ...), whose tail
holds: the OPLL registers at the start (64 bytes), the write and output
pointers (2 longs), the logged writes (frame.W, register, value; 64 KB) and
the output bytes (1 MB). Replays the writes through the Python model frame by
frame and compares the 8-bit output; writes a WAV of what the Amiga played.

Usage: python tools/fmx_check.py build/perf/<rom>_<tag>.bin [--wav out.wav] [--n 227]

(MIX48) --rate 48000: a MIX48 check build (-DMIX48 -DPERF=1 -DFMXREC=1), whose
output is 4 MB of frames, each N.W then the N 16-bit FM mix words (before the
PCM and the PSG); N varies (the fraction carried, MIX48JIT's turns), and each
frame is compared word for word with Synth(rate=...).frame(). --psxrec SIZE:
the build also had PSXREC (with PSXRECSZ, default 4194304), whose tail follows.
"""
import argparse, os, struct, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fm_synth as fm

WSZ, OSZ = 65536, 1048576


def parse(path, osz=OSZ, skip=0):
    global OSZ
    OSZ = osz
    d = open(path, "rb").read()
    if skip:
        d = d[:-skip]
    o = d[-OSZ:]
    w = d[-OSZ - WSZ:-OSZ]
    wp, op = struct.unpack(">II", d[-OSZ - WSZ - 8:-OSZ - WSZ])
    init = d[-OSZ - WSZ - 8 - 64:-OSZ - WSZ - 8]
    return init, w, o, wp, op


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("bin")
    ap.add_argument("--wav")
    ap.add_argument("--n", type=int, default=227)
    ap.add_argument("--voices", type=int, default=9)
    ap.add_argument("--hq", action="store_true", help="(5.4) the 68040/060 2x mix")
    ap.add_argument("--rate", type=int, help="(MIX48) the build's run-time rate")
    ap.add_argument("--psxrec", type=int, nargs="?", const=4194304, default=0,
                    help="(MIX48) PSXREC's tail follows (its PSXRECSZ)")
    a = ap.parse_args()
    if a.rate:
        return check48(a)
    init, w, o, wp, op = parse(a.bin)
    # pointers are absolute; the buffers' sizes in use come from the data:
    # writes end at the first all-zero record after data, output = whole frames
    writes = {}
    nw = 0
    for i in range(0, WSZ, 4):
        f, r, v = struct.unpack(">HBB", w[i:i + 4])
        if f == 0 and r == 0 and v == 0 and i > 0:
            break
        writes.setdefault(f, []).append((r, v))
        nw += 1
    frames = len(o.rstrip(b"\0")) // a.n + 1
    syn = fm.Synth(a.n, a.voices, a.hq)
    syn.regs = list(init)
    syn.pdirty = True
    bad, first = 0, None
    for f in range(frames):
        for r, v in writes.get(f, []):
            syn.write(r, v)
        exp = [v & 255 for v in syn.out8(syn.frame())]
        got = list(o[f * a.n:(f + 1) * a.n])
        if len(got) < a.n:
            break
        if exp != got:
            bad += 1
            if first is None:
                k = next(i for i in range(a.n) if exp[i] != got[i])
                first = (f, k, exp[k], got[k])
    print(f"{nw} writes, {frames} frames compared; {bad} frames differ"
          + (f"; first: frame {first[0]} sample {first[1]} expected {first[2]} got {first[3]}" if first else ""))
    if a.wav:
        s = [((b ^ 0x80) - 0x80) << 8 for b in o[:frames * a.n]]
        fm.write_wav(a.wav, round(fm.PAULA_CLOCK / fm.MODES[a.n]), s)
        print(f"{a.wav}: what the Amiga played")


def writes_of(w):
    writes, nw = {}, 0
    for i in range(0, WSZ, 4):
        f, r, v = struct.unpack(">HBB", w[i:i + 4])
        if f == 0 and r == 0 and v == 0 and i > 0:
            break
        writes.setdefault(f, []).append((r, v))
        nw += 1
    return writes, nw


def check48(a):
    """(MIX48) The 16-bit FM mix, frame by frame, at the run-time rate."""
    skip = (24 + 262144 + a.psxrec) if a.psxrec else 0
    init, w, o, wp, op = parse(a.bin, 4194304, skip)
    writes, nw = writes_of(w)
    frames, i = [], 0
    while i + 2 <= len(o):
        n = struct.unpack(">H", o[i:i + 2])[0]
        if n == 0 or i + 2 + 2 * n > len(o):
            break
        frames.append(struct.unpack(f">{n}h", o[i + 2:i + 2 + 2 * n]))
        i += 2 + 2 * n
    if not frames:
        sys.exit("no MIX48 frames in the recording")
    syn = fm.Synth(len(frames[0]), a.voices, rate=a.rate)
    syn.regs = list(init)
    syn.pdirty = True
    bad, first, maxd, ns, heard = 0, None, 0, set(), 0
    for f, got in enumerate(frames):
        for r, v in writes.get(f, []):
            syn.write(r, v)
        syn.n = len(got)
        ns.add(syn.n)
        exp = syn.frame()
        if any(got):
            heard += 1
        if list(exp) != list(got):
            bad += 1
            d = [abs(x - y) for x, y in zip(exp, got)]
            maxd = max(maxd, max(d))
            if first is None:
                k = next(j for j in range(len(got)) if exp[j] != got[j])
                first = (f, k, exp[k], got[k])
    print(f"{nw} writes, {len(frames)} frames ({heard} with sound) at {a.rate} Hz, N {min(ns)}-{max(ns)}"
          f" ({len(ns)} values), K8 {syn.K8}; {bad} frames differ"
          + (f" (largest difference {maxd}); first: frame {first[0]} sample {first[1]}"
             f" expected {first[2]} got {first[3]}" if first else ""))
    if a.wav:
        s = [max(-32768, min(32767, v * 2)) for fr in frames for v in fr]
        fm.write_wav(a.wav, a.rate, s)
        print(f"{a.wav}: the Amiga's FM mix")


if __name__ == "__main__":
    main()
