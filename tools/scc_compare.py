"""Check the software SCC (tools/scc_synth.py) against openMSX.

Renders each SCC voice alone from a tools/snd_capture.py write log (Konami
SCC cartridge), the registers taken once an MSX frame as the 68k does, at
Paula's rate (N a frame, following the frame rate as FMXFrame's N does), and
compares it with openMSX's own recording of that channel, band-limited to the
same rate. Prints per voice the phase-blind metrics of tools/psg_compare.py
(loudness envelope correlation, level, spectral distance, added energy) and
the pitch: the median ratio of the strongest spectral peak, model over
openMSX, in cents.

--levels fits openMSX's full mix as a * (PSG channels) + b * (SCC channels):
b / a is the SCC's device volume over the PSG's (scc_synth.SCC_VOLUME /
PSG_VOLUME).

--rate renders at a run-time rate (MIX48/AHI: 48000) instead of Paula's;
--grid HZ then compares both on that grid (the render and openMSX
band-limited to it: 15625 puts a 48 kHz render beside a Paula-rate one, like
for like, as the envelope window and the spectra are in samples).

Pitch: besides the coarse peak ratio, "fine" is the median of the strongest
peak's frequency, model over openMSX, both refined by a parabola on the log
spectrum (0.34 s windows), and "old Paula" the pitch AmiMSX's Paula SCC gives
the same notes (TocaSCC: the period P straight to AUDxPER, so 3546895 / (32 x
P) for 3579545 / (32 x (P + 1))), the median over the stretch's frames with
the voice sounding.

Usage: python tools/scc_compare.py <capture prefix> [--period 227] [--rate 48000]
       [--grid 15625] [--from s] [--secs s] [--start s] [--levels]
"""
import argparse, glob, wave
import numpy as np
from scipy.signal import resample
import scc_synth as sc
from psg_compare import metrics, fmt, hp, load

FRAME = 313 * 228 / sc.Z80             # seconds an MSX (PAL) frame


def scc_writes(prefix):
    w = []
    for l in open(prefix + "_writes.txt"):
        k, t, a, v = l.split()
        if k == "S":
            w.append((float(t), int(a), int(v)))
    by = {}
    for t, off, v in sc.decode_konami(w):
        by.setdefault(int(t / FRAME), []).append((off, v))
    return by


def render(by, period, t0, t1, only=None, rate=None):
    """Samples from time t0 to t1 (s): every frame's writes, then its N
    samples (N from the running total, as FMXFrame's N follows the frame
    rate)."""
    fs = rate or sc.PAULA_CLOCK / period
    s = sc.Scc(period, rate=rate)
    out, done = [], 0
    f = 0
    while f * FRAME < t1:
        for off, v in by.get(f, []):
            s.write(off, v)
        n = round((f + 1) * FRAME * fs) - done
        done += n
        if (f + 1) * FRAME > t0:
            out += s.frame(n, only=only)
        else:
            s.frame(n, only=only)           # (phases run on)
        f += 1
    skip = int(round(t0 * fs)) - (done - len(out))
    return np.array(out[max(0, skip):], dtype=np.float64), fs


def peak_cents(I, M, fs):
    W = 4096
    h = np.hanning(W)
    r = []
    for i in range(0, min(len(I), len(M)) - W, W // 2):
        A = np.abs(np.fft.rfft(I[i:i + W] * h))
        B = np.abs(np.fft.rfft(M[i:i + W] * h))
        if A.max() < 1e3 or B.max() < 1e3:
            continue
        a, b = A.argmax(), B.argmax()
        if a > 2 and b > 2:
            r.append(1200 * np.log2(b / a))
    return (np.median(r), np.mean(np.abs(r) < 25)) if r else (float("nan"), 0)


def fine_cents(I, M, fs):
    W = 1 << int(round(np.log2(fs * 0.34)))
    h = np.hanning(W)

    def peak(X, k):
        y = np.log(X[k - 1:k + 2] + 1e-9)
        d = y[0] - 2 * y[1] + y[2]
        return k + (0.5 * (y[0] - y[2]) / d if d < 0 else 0.0)
    r = []
    for i in range(0, min(len(I), len(M)) - W, W // 2):
        A = np.abs(np.fft.rfft(I[i:i + W] * h))
        B = np.abs(np.fft.rfft(M[i:i + W] * h))
        a = int(A.argmax())
        if a < 3 or a > len(A) - 4 or A[a] < 1e3:
            continue
        b = a - 3 + int(B[a - 3:a + 4].argmax())
        if B[b] < 0.3 * B.max() or b < 2:
            continue
        r.append(1200 * np.log2(peak(B, b) / peak(A, a)))
    return (float(np.median(r)), len(r)) if r else (float("nan"), 0)


def old_paula_cents(by, c, t0, t1):
    """The Paula SCC's error for voice c's notes in t0..t1 (median, worst)."""
    s = sc.Scc()
    r = []
    f = 0
    while f * FRAME < t1:
        for off, v in by.get(f, []):
            s.write(off, v)
        if f * FRAME >= t0 and (s.en >> c) & 1 and s.vol[c] and s.per[c] > 8:
            p = s.per[c]
            r.append(1200 * np.log2(sc.PAULA_CLOCK / p / (sc.Z80 / (p + 1))))
        f += 1
    return (float(np.median(r)), float(min(r))) if r else (float("nan"), float("nan"))


def chan_file(prefix, kind, c):
    return glob.glob(f"{glob.escape(prefix)}-*{kind}-ch{c}_0001.wav")[0]


def levels(prefix, start):
    mix, mr = load(prefix + "_mix.wav")
    w = wave.open(prefix + "_mix.wav")
    if w.getnchannels() == 2:
        mix = mix.reshape(-1, 2).mean(1)
    k = min(len(mix), int(40 * mr))
    cols = []
    for kind, n in (("PSG", 3), ("SCC", 5)):
        acc = 0
        for c in range(1, n + 1):
            x, r = load(chan_file(prefix, kind, c))
            seg = x[:int(k / mr * r)]
            y = resample(seg, int(len(seg) * mr / r))[:k]
            acc = acc + np.pad(y, (0, k - len(y)))
        cols.append(hp(acc, mr))
    A = np.stack(cols, 1)
    m = hp(mix[:k], mr)
    # openMSX's mix lags the channel files a little (its resampler): align
    from scipy.signal import correlate
    c = correlate(m, A.sum(1), mode="full", method="fft")
    mid = len(A) - 1
    lag = int(np.argmax(c[mid - 4000:mid + 4001])) - 4000
    print(f"mix lag {lag} samples at {mr} Hz")
    if lag > 0:
        m, A = m[lag:], A[:len(A) - lag]
    elif lag < 0:
        m, A = m[:lag], A[-lag:]
    (a, b), *_ = np.linalg.lstsq(A, m, rcond=None)
    fit = A @ [a, b]
    print(f"mix fit: PSG {a:.4f}, SCC {b:.4f}: SCC / PSG volume {b / a:.3f} "
          f"(x {sc.PSG_VOLUME} = {b / a * sc.PSG_VOLUME:.0f}); "
          f"fit corr {np.corrcoef(fit, m)[0, 1]:.4f}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("prefix")
    ap.add_argument("--period", type=int, default=227)
    ap.add_argument("--rate", type=int, help="(MIX48) a run-time rate")
    ap.add_argument("--grid", type=float, help="compare on this rate's grid")
    ap.add_argument("--from", dest="t0", type=float, default=20)
    ap.add_argument("--secs", type=float, default=20)
    ap.add_argument("--start", type=float, default=15.0,
                    help="capture start time (snd_capture --from)")
    ap.add_argument("--levels", action="store_true")
    a = ap.parse_args()
    if a.levels:
        levels(a.prefix, a.start)
        return
    by = scc_writes(a.prefix)
    t0, t1 = a.start + a.t0, a.start + a.t0 + a.secs
    for c in range(5):
        ref, rr = load(chan_file(a.prefix, "SCC", c + 1))
        m, fs = render(by, a.period, t0, t1, only=c, rate=a.rate)
        seg = ref[int(a.t0 * rr):int((a.t0 + a.secs) * rr) + rr]
        if a.grid:
            m = resample(m, int(round(len(m) * a.grid / fs)))
            fs = a.grid
        # openMSX channel files: ((wave * vol) >> 4) * 256
        ideal = resample(seg, int(len(seg) * fs / rr)) / 256 * sc.GAIN / 16
        k = min(len(m), len(ideal))
        I, M = hp(ideal[:k], fs), hp(m[:k], fs)
        if (I ** 2).mean() < 1:
            print(f"scc{c + 1}: silent in this stretch"
                  + ("" if (M ** 2).mean() < 1 else " (model NOT silent)"))
            continue
        cents, ok = peak_cents(I, M, fs)
        fine, nw = fine_cents(I, M, fs)
        om, ow = old_paula_cents(by, c, t0, t1)
        print(f"scc{c + 1}: " + fmt(metrics(I, M, fs))
              + f"  pitch {cents:+.1f} cents ({ok:.0%} of windows within 25),"
              f" fine {fine:+.2f} ({nw} windows), old Paula {om:+.1f} (worst {ow:+.1f})")


if __name__ == "__main__":
    main()
