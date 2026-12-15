"""Check an Accurate FM recording (-DFMACC -DFMAREC -DPERF=1) against the spec.

perf.bin ends with the record (AmiMSX_Fma_v6.asm), its length.L and "FMAR":
  tag 1: the engine started (FmaStart): the 64 bytes of FmaWrF (register r
         written since the chip's reset: byte r not 0), then the 64
         registers (Tabla7C): reset, then the written ones in FmaInOrd's
         order;
  tag 2: a frame: flags.W (1 resampler reset), N.W, M.W,
         writes.W, lines.W, S.L, P.L, T.W, 0.W; the writes (sample.W,
         register, value); M chip samples (words); N output words (FMXMix).
Checks, all exact:
  1. the chip: the writes at their samples (a binary OPLG log) through
     tools/opll/opllref (emu2413 1.6.4, its mix through the MSX's FM output
     filter; --raw for a -DOPLLRAW build: the mix itself) against the M chip
     samples;
  2. the frame arithmetic: M = ((P + (N-1) S) >> 16) - T/2 + 1, and P carried
     (P' = P + N S - M << 16) unless the resampler was reset;
  3. the resampler: the FIR (Sound/fma_fir.i) on the reference's chip samples
     against the N output words.
Also: frames, writes, the lines each frame took (the cost proxy), and with
--wav the output words as a mono WAV at the output rate.

  python tools/fmacc_check.py perf.bin [--raw] [--wav out.wav] [--log oplg.bin] [--opllref CMD]
opllref runs in WSL by default (tools/opll/build.sh builds it in ~/opll).
"""
import argparse, os, re, struct, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
INIT_ORDER = list(range(0, 8)) + list(range(0x10, 0x19)) + list(range(0x30, 0x39)) + \
    list(range(0x20, 0x29)) + [0x0E, 0x0F]
CHIP = 3579545 / 72


def fir_tables():
    txt = open(os.path.join(HERE, "..", "Sound", "fma_fir.i")).read()
    tabs = {}
    for m in re.finditer(r"^(FmaFir\w+):[^\n]*\n((?:\tDC\.W[^\n]*\n)+)", txt, re.M):
        vals = [int(v) for line in m.group(2).splitlines() for v in line.split("DC.W")[1].split(",")]
        taps = len(vals) // 64
        tabs[taps if m.group(1) != "FmaFir11" else -taps] = [vals[f * taps:(f + 1) * taps] for f in range(64)]
    return tabs


def parse(path):
    d = open(path, "rb").read()
    if d[-4:] != b"FMAR":
        sys.exit("no FMAR record at the end of " + path)
    n = struct.unpack(">I", d[-8:-4])[0]
    rec = d[-8 - n:-8]
    out, i = [], 0
    while i < len(rec):
        tag = struct.unpack(">H", rec[i:i + 2])[0]
        i += 2
        if tag == 1:
            out.append(("init", (rec[i:i + 64], rec[i + 64:i + 128])))
            i += 128
        elif tag == 2:
            fl, N, M, nw, lines, S, P, T, _ = struct.unpack(">HHHHHIIHH", rec[i:i + 22])
            i += 22
            w = [struct.unpack(">HBB", rec[i + 4 * k:i + 4 * k + 4]) for k in range(nw)]
            i += 4 * nw
            raw = struct.unpack(">%dh" % M, rec[i:i + 2 * M])
            i += 2 * M
            o = struct.unpack(">%dh" % N, rec[i:i + 2 * N])
            i += 2 * N
            out.append(("frame", dict(flags=fl, N=N, M=M, lines=lines, S=S, P=P, T=T, w=w, raw=raw, out=o)))
        else:
            sys.exit(f"bad tag {tag} at {i - 2}")
    return out


def segments(recs):
    """[(init registers, [frames])]: a new segment at each engine start."""
    segs = []
    for kind, v in recs:
        if kind == "init":
            segs.append((v, []))
        elif segs:
            segs[-1][1].append(v)
    return segs


def opll_log(init, frames, path):
    mask, regs = init
    recs, k = [], 0
    for r in INIT_ORDER:
        if mask[r]:
            recs.append((0, r, regs[r]))
    for f in frames:
        for s, r, v in f["w"]:
            recs.append((k + s, r, v))
        k += f["M"]
    with open(path, "wb") as fh:
        fh.write(b"OPLG" + struct.pack(">II", len(recs), k))
        for s, r, v in recs:
            fh.write(struct.pack(">IBBH", s, r, v, 0))
    return k


def run_ref(log, cmd, unfiltered=False):
    raw = log + ".ref"
    r = " -r" if unfiltered else ""
    if cmd:
        subprocess.run(cmd.split() + r.split() + [log, raw], check=True, stdout=subprocess.DEVNULL)
    else:
        wl = lambda p: "/mnt/" + p[0].lower() + p[2:].replace("\\", "/")
        subprocess.run(["wsl", "-d", "Debian", "--", "bash", "-c",
                        f"~/opll/opllref{r} '{wl(log)}' '{wl(raw)}' > /dev/null"], check=True,
                       env=dict(os.environ, MSYS_NO_PATHCONV="1"))
    d = open(raw, "rb").read()
    os.remove(raw)
    w = struct.unpack(">%dh" % (len(d) // 2), d)
    return w[0::15]                          # the mix (then the 14 channel outputs)


def fir_frame(tabs, hist, x, f):
    T, S, P, N = f["T"], f["S"], f["P"], f["N"]
    key = -T if S > 0x40000 else T          # period 313's table (11.3 kHz) by its step
    tab = tabs[key]
    buf = list(hist) + list(x)
    y = []
    p = P
    for j in range(N):
        i, ph = p >> 16, (p >> 10) & 63
        acc = sum(buf[i - T // 2 + 1 + t] * c for t, c in enumerate(tab[ph]))
        v = acc >> 14
        y.append(max(-32767, min(32767, v)))
        p += S
    return y, buf[len(buf) - T:]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("perf")
    ap.add_argument("--wav")
    ap.add_argument("--log", help="also keep the chip's write log (OPLG, segment 0) for OpllTime")
    ap.add_argument("--opllref", help="command for opllref (default: WSL ~/opll/opllref)")
    ap.add_argument("--raw", action="store_true", help="the build has -DOPLLRAW (no output filter)")
    a = ap.parse_args()
    recs = parse(a.perf)
    segs = segments(recs)
    tabs = fir_tables()
    bad = 0
    allout, rate = [], None
    for si, (init, frames) in enumerate(segs):
        nf = len(frames)
        nw = sum(len(f["w"]) for f in frames)
        log = os.path.join(tempfile.gettempdir(), f"fmacc_seg{si}.bin")
        total = opll_log(init, frames, log)
        ref = run_ref(log, a.opllref, a.raw) if total else ()
        if a.log and si == 0:
            import shutil
            shutil.copy(log, a.log)
        os.remove(log)
        got = [s for f in frames for s in f["raw"]]
        dchip = sum(1 for x, y in zip(ref, got) if x != y) + abs(len(ref) - len(got))
        # frame arithmetic and the resampler, on the reference's samples
        darith = dout = 0
        first = None
        hist, k, prevP = None, 0, None
        for fi, f in enumerate(frames):
            T, S, N, M, P = f["T"], f["S"], f["N"], f["M"], f["P"]
            if f["flags"] & 1 or hist is None:
                hist = [0] * T
                if P != (T // 2) << 16:
                    darith += 1
            elif prevP is not None and P != prevP:
                darith += 1
            if N and M != ((P + (N - 1) * S) >> 16) - T // 2 + 1:
                darith += 1
            x = ref[k:k + M]
            k += M
            y, hist = fir_frame(tabs, hist, x, f)
            prevP = (P + N * S - (M << 16)) & 0xffffffff
            nd = sum(1 for u, v in zip(y, f["out"]) if u != v)
            if nd and first is None:
                first = (fi, nd)
            dout += nd
            allout += f["out"]
            rate = rate or CHIP * 65536 / S
        lines = [f["lines"] for f in frames]
        print(f"segment {si}: {nf} frames, {nw} writes, {total} chip samples "
              f"({total / CHIP:.2f} s), output {sum(f['N'] for f in frames)} samples at {rate or 0:.1f} Hz, "
              f"T {frames[0]['T'] if frames else '-'}")
        print(f"  chip (emu2413 1.6.4): {total} samples compared, {dchip} differ")
        print(f"  frame arithmetic (M, P carried): {darith} frames wrong")
        print(f"  resampler (FIR on the reference): {sum(f['N'] for f in frames)} outputs compared, {dout} differ"
              + (f" (first: frame {first[0]}, {first[1]})" if first else ""))
        if lines:
            ls = sorted(lines)
            print(f"  lines a frame (cost proxy): median {ls[len(ls) // 2]}, mean {sum(ls) / len(ls):.1f}, "
                  f"max {ls[-1]}")
        bad += dchip + darith + dout
    if a.wav and allout:
        import wave
        w = wave.open(a.wav, "wb")
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(round(rate))
        w.writeframes(struct.pack("<%dh" % len(allout), *allout))
        w.close()
        print("wrote", a.wav)
    print("PASS" if not bad else "FAIL")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
