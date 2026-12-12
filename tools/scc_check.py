"""Check the 68k SCC mix (SccMixFrame, AmiMSX_FM_v4.asm) against
tools/scc_synth.py.

Reads the perf.bin of an SCCMIX check build (-DSCCMIX -DPERF -DFMXREC
-DPSXREC) run with the SCC and the Sound mix: each frame SccMixFrame records
its frame count, N, the five phases and the SCC register page (00h-AFh);
PsxFrame records each output frame's FM column, which in SCC mode is the SCC
alone. Every recorded frame is replayed through Scc from its own registers
and phases and compared, sample for sample, with that column. (Frames the
ring had no room for have no output record; they are skipped.)

Optionally writes a WAV of the SCC as the Amiga mixed it.

--rate 48000 for a MIX48 check build (the SCC's K from the rate); --recsz the
PSXREC output size (-DPSXRECSZ, default 4 MB), as psx_check.py.

Usage: python tools/scc_check.py <perf.bin> [--plus] [--period 227] [--rate 48000]
       [--stereo] [--wav out.wav]
"""
import argparse, os, struct, sys, wave
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scc_synth as sc
from psx_check import parse as psx_parse, E_SIZE, O_SIZE

REC = 1048576
FR = 200


def scc_frames(path, osz=O_SIZE):
    b = open(path, "rb").read()
    end = len(b) - (24 + E_SIZE + osz)
    blk = b[end - REC:end]
    out = []
    for i in range(0, REC - FR + 1, FR):
        f, n = struct.unpack(">HH", blk[i:i + 4])
        if n == 0:
            break
        ph = list(struct.unpack(">5I", blk[i + 4:i + 24]))
        out.append((f, n, ph, blk[i + 24:i + FR]))
    return out


def model(rec, period, plus, rate=None):
    f, n, ph, regs = rec
    s = sc.Scc(period, plus, rate)
    w = s.write_plus if plus else s.write
    for off in range(0xB0 if plus else 0x90):
        w(off, regs[off])
    s.phase = list(ph)
    return np.array(s.frame(n), dtype=np.int64)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("bin")
    ap.add_argument("--plus", action="store_true")
    ap.add_argument("--period", type=int, default=227)
    ap.add_argument("--rate", type=int)
    ap.add_argument("--recsz", type=int, default=O_SIZE)
    ap.add_argument("--stereo", action="store_true")
    ap.add_argument("--wav")
    a = ap.parse_args()
    recs = scc_frames(a.bin, a.recsz)
    _, _, frames = psx_parse(a.bin, a.stereo, a.recsz)
    print(f"{len(recs)} SCC frames recorded, {len(frames)} output frames")
    j = ok = bad = skipped = loud = 0
    first_bad = None
    pcm = []
    for k, fr in enumerate(frames):
        col = fr[0][:, 0]
        while j < len(recs):
            m = model(recs[j], a.period, a.plus, a.rate)
            j += 1
            if len(m) == len(col) and np.array_equal(m, col):
                ok += 1
                loud += bool(np.any(col))
                break
            if len(m) == len(col) and first_bad is None and np.any(col):
                d = np.nonzero(m != col)[0]
                first_bad = (k, recs[j - 1][0], len(d), int(d[0]), int(m[d[0]]), int(col[d[0]]))
            skipped += 1
        else:
            bad += 1
        pcm.append(col)
    print(f"identical: {ok} frames ({loud} with sound); skipped records: {skipped}; "
          f"output frames with no match: {bad}")
    if first_bad:
        print("first mismatch (output frame, rec frame, samples off, first at, model, amiga):",
              first_bad)
    if a.wav and pcm:
        x = np.concatenate(pcm).astype(np.float64)
        x = np.clip(x / max(1, np.abs(x).max()) * 30000, -32768, 32767).astype("<i2")
        w = wave.open(a.wav, "wb")
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(a.rate or round(sc.PAULA_CLOCK / a.period))
        w.writeframes(x.tobytes())
        w.close()
        print(f"{a.wav}: {len(x) / (a.rate or sc.PAULA_CLOCK / a.period):.1f} s")


if __name__ == "__main__":
    main()
