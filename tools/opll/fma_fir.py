"""Accurate FM's resampler tables: Sound/fma_fir.i.

The engine makes the YM2413's own rate (3579545 / 72 = 49,716 Hz); these
polyphase FIR tables take it to the output rate (AmiMSX_Fma_v6.asm, FmaFrame):

    output j at p = P0 + j * S (16.16, chip samples), i = p >> 16,
    phase f = (p >> 10) & 63:
    y = (sum over t < T of x[i - T/2 + 1 + t] * C[f][t]) >> 14   (floor)

Each phase's T coefficients sum to exactly 16384 (unity gain, so the engine's
mix keeps emu2413's scale, which is FMX's voice scale). Kaiser-windowed sinc,
cut-off below the output's Nyquist:

    FmaFir15  Paula period 227 (15,625 Hz)  T 24  7.0 kHz
    FmaFir11  Paula period 313 (11,332 Hz)  T 24  5.0 kHz
    FmaFir48  48,000 Hz (MIX48, AHI)        T 16  20.0 kHz

Also the step S for the two Paula periods and FMA_SKC for any rate R:
S = (FMA_SKC + R / 2) / R, FMA_SKC = floor(3579545 * 65536 / 72).

    python tools/opll/fma_fir.py | tr -d "\r" > Sound/fma_fir.i     (the .i is LF)
Pure Python (no numpy). The checker (tools/fmacc_check.py) reads the .i file,
not this script, so the tables are fixed once made.
"""
import math

CHIP = 3579545 / 72
PAL = 3546895
PHASES = 64
ONE = 16384
TABLES = [("FmaFir15", 24, 7000.0), ("FmaFir11", 24, 5000.0), ("FmaFir48", 16, 20000.0)]
BETA = 7.0


def i0(x):
    s, t, k = 1.0, 1.0, 1
    while t > 1e-12 * s:
        t *= (x / (2 * k)) ** 2
        s += t
        k += 1
    return s


def table(taps, fc):
    w = fc / CHIP                      # cut-off, cycles a chip sample
    half = taps / 2
    rows = []
    for f in range(PHASES):
        frac = f / PHASES
        h = []
        for t in range(taps):
            d = t - taps // 2 + 1 - frac   # tap's distance from the output point
            x = 2 * w * d
            s = 2 * w * (math.sin(math.pi * x) / (math.pi * x) if x else 1.0)
            r = d / half
            win = i0(BETA * math.sqrt(1 - r * r)) / i0(BETA) if abs(r) < 1 else 0.0
            h.append(s * win)
        tot = sum(h)
        c = [round(ONE * v / tot) for v in h]
        c[taps // 2 - 1 + (f >= PHASES // 2)] += ONE - sum(c)   # exact unity
        rows.append(c)
    return rows


def main():
    print("; Accurate FM resampler tables (tools/opll/fma_fir.py; do not edit).")
    print("; Phase f (0-63) of T words: output = sum x[i-T/2+1+t] * C[f][t] >> 14.")
    skc = (3579545 * 65536) // 72
    print(f"FMA_SKC=${skc:08X}\t\t; floor(3579545 * 65536 / 72): S = (FMA_SKC + R/2) / R")
    for per in (227, 313):
        s = round(3579545 * 65536 * per / (72 * PAL))
        print(f"FMA_S{per}=${s:08X}\t\t; S at Paula period {per} (16.16 chip samples a sample)")
    for name, taps, fc in TABLES:
        print(f"{name.upper()}T={taps}")
    print("\tCNOP\t0,4")
    for name, taps, fc in TABLES:
        print(f"{name}:\t\t\t\t; T {taps}, cut-off {fc:.0f} Hz")
        for row in table(taps, fc):
            for k in range(0, taps, 8):
                print("\tDC.W\t" + ",".join(str(v) for v in row[k:k + 8]))


if __name__ == "__main__":
    main()
