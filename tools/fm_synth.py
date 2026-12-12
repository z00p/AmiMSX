"""MSX-Music (YM2413 / OPLL) model for AmiMSX's wavetable FM ("option 2" in
Docs/sound_fm_moonsound.md), written the way the 68k code will do it, so it
doubles as the spec and the reference for the Amiga routines.

How it works:
- Each instrument is turned into K one-cycle tables (256 signed bytes), one per
  modulator level: the carrier's steady-state output, computed with the chip's
  own log-sine / exp method at 256 points a cycle (feedback included).
- Envelopes run once a video frame (50 or 60 Hz), with per-rate step tables
  taken from the chip's envelope rules.
- A voice plays its table at the note's pitch; its volume (carrier envelope +
  volume register + key scaling) picks one of 64 gain steps (0.75 dB).
- Nine voices are summed into one output stream.
- Rhythm mode (5.4): bass drum and tom-tom are table voices at twice the gain;
  hi-hat, snare and cymbal come from the chip's own phase bits and noise.
- The 2x mix (5.4) plays a table with its top octaves filtered out when the
  note would fold them down, and has the carrier's vibrato, stepped each frame.
Not modelled (yet): the AM LFO (tremolo), vibrato outside the 2x mix or of
the modulator alone, the modulator's envelope inside a cycle, the damp before
a key-on.

The built-in instrument data and the log-sine/exp tables follow emu2413 by
Mitsutaka Okazaki (MIT licence, https://github.com/digital-sound-antiques/emu2413).

Usage:
  python tools/fm_synth.py render <regs.txt> <out.wav> [--rate 11025] [--fps 50]
      regs.txt: lines "frame reg value [time]" (hex reg/value), as logged from openMSX;
      with a time column, writes are placed by emulated time
  python tools/fm_synth.py tables <out.bin>     built-in tables for the 68k
  python tools/fm_synth.py demo <out.wav>       a scale on each built-in instrument
  python tools/fm_synth.py fmxdat Sound --rate 48000
      (MIX48) only the rate's own rhythm rows and constants: Sound/fmx48k.dat
      and fmx48k.i (fmx.dat and fmx.i are left as they are)
"""
import argparse, math, struct, sys, wave
from math import gcd

FS = 3579545 / 72            # chip sample rate, 49716 Hz

# --- emu2413 built-in YM2413 instruments (1-15; 0 is the user instrument) ---
PATCHES = [
    [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],  # 0: User
    [0x71, 0x61, 0x1e, 0x17, 0xd0, 0x78, 0x00, 0x17],  # 1: Violin
    [0x13, 0x41, 0x1a, 0x0d, 0xd8, 0xf7, 0x23, 0x13],  # 2: Guitar
    [0x13, 0x01, 0x99, 0x00, 0xf2, 0xc4, 0x21, 0x23],  # 3: Piano
    [0x11, 0x61, 0x0e, 0x07, 0x8d, 0x64, 0x70, 0x27],  # 4: Flute
    [0x32, 0x21, 0x1e, 0x06, 0xe1, 0x76, 0x01, 0x28],  # 5: Clarinet
    [0x31, 0x22, 0x16, 0x05, 0xe0, 0x71, 0x00, 0x18],  # 6: Oboe
    [0x21, 0x61, 0x1d, 0x07, 0x82, 0x81, 0x11, 0x07],  # 7: Trumpet
    [0x33, 0x21, 0x2d, 0x13, 0xb0, 0x70, 0x00, 0x07],  # 8: Organ
    [0x61, 0x61, 0x1b, 0x06, 0x64, 0x65, 0x10, 0x17],  # 9: Horn
    [0x41, 0x61, 0x0b, 0x18, 0x85, 0xf0, 0x81, 0x07],  # A: Synthesizer
    [0x33, 0x01, 0x83, 0x11, 0xea, 0xef, 0x10, 0x04],  # B: Harpsichord
    [0x17, 0xc1, 0x24, 0x07, 0xf8, 0xf8, 0x22, 0x12],  # C: Vibraphone
    [0x61, 0x50, 0x0c, 0x05, 0xd2, 0xf5, 0x40, 0x42],  # D: Synth bass
    [0x01, 0x01, 0x55, 0x03, 0xe9, 0x90, 0x03, 0x02],  # E: Acoustic bass
    [0x41, 0x41, 0x89, 0x03, 0xf1, 0xe4, 0xc0, 0x13],  # F: Electric guitar
]
NAMES = ["User", "Violin", "Guitar", "Piano", "Flute", "Clarinet", "Oboe", "Trumpet",
         "Organ", "Horn", "Synthesizer", "Harpsichord", "Vibraphone", "Synth bass",
         "Acoustic bass", "Electric guitar"]

ML = [1, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 20, 24, 24, 30, 30]   # x2
KL_DB2 = [0, 18, 24, 27.75, 30, 32.25, 33.75, 35.25, 36, 37.5, 38.25, 39, 39.75, 40.5, 41.25, 42]
EG_STEP_TABLES = [[0, 1, 0, 1, 0, 1, 0, 1], [0, 1, 0, 1, 1, 1, 0, 1],
                  [0, 1, 1, 1, 0, 1, 1, 1], [0, 1, 1, 1, 1, 1, 1, 1]]

# log-sine (first quarter) and exp tables, as in the chip
LOGSIN = [round(-math.log2(math.sin((x + 0.5) * math.pi / 256 / 2)) * 256) for x in range(256)]
EXP = [round((2 ** (x / 256) - 1) * 1024) for x in range(256)]

TABLEN = 256
# modulator attenuation (0.375 dB units, on top of the patch's TL) for each table
MOD_LEVELS = [0, 4, 8, 12, 18, 26, 40, 127]
VOLSTEPS = 64                 # gain steps of 0.75 dB
PASSES = 3                    # table build: 2 cycles settle the feedback, the 3rd is kept
# Paula output locked to the PAL frame (313 lines x 227 colour clocks): 227
# samples a frame at period 313 (11,332 Hz), or 313 at period 227 (15,625 Hz)
PAULA_CLOCK = 3546895
MODES = {227: 313, 313: 227, 226: 313, 312: 227,  # (226, 312: N as FMXSetN evens it;
         190: 313, 262: 227}                      #  190, 262: a 60 Hz display)          # samples per frame: Paula period
XO_OLD = [3, 8, 16, 63]               # cross-fade: gain index offsets per quarter
XO_NEW = [16, 8, 3, 0]                # (old table fades out, new fades in)
# 8-bit output: CLIP[(mix >> 4) + CLIPC] = mix / 64, with a soft knee above 96
CLIPC = 1152
# (5.4) 2x mix: while the step >> level is over one table entry a sample, an
# octave less of the table (FMXLevel): overtones past 23.4 kHz would fold
# straight into the audible band.
LEVELS, LEVEL_STEP = 5, 65536
# (5.4) vibrato (2x mix): the chip's F-number change by its top 3 bits and the
# LFO's 8 phases of 1024 chip samples each (6.1 Hz), from emu2413 (MIT).
PM_TABLE = [[0, 0, 0, 0, 0, 0, 0, 0], [0, 0, 1, 0, 0, 0, -1, 0], [0, 1, 2, 1, 0, -1, -2, -1],
            [0, 1, 3, 1, 0, -1, -3, -1], [0, 2, 4, 2, 0, -2, -4, -2], [0, 2, 5, 2, 0, -2, -5, -2],
            [0, 3, 6, 3, 0, -3, -6, -3], [0, 3, 7, 3, 0, -3, -7, -3]]
PM_K = round(65536 * 3579545 / 72 * 227 / (1024 * 3546895))      # phase x 65536 per sample


def _clip(y):
    v = y / 4
    if abs(v) > 96:
        v = math.copysign(96 + 31 * math.tanh((abs(v) - 96) / 31), v)
    return max(-128, min(127, round(v)))


CLIP = [_clip(y - CLIPC) for y in range(2 * CLIPC)]

# (4.7) Automatic gain: one of five output tables, x1 to x4 in 3 dB steps,
# chosen each frame from the last frame's peak (|mix >> 4|). Down at once
# while the peak would pass about 110 of 127 (into the soft knee); up a
# step after AGC_HOLD frames under about 80 at the next gain, counting only
# frames with something playing (peak >= AGC_FLOOR), so silence keeps it.
AGC_G = [2 ** (k / 2) for k in range(5)]
AGC_DOWN = [int(440 / g) for g in AGC_G]
AGC_UP = [int(320 / g) for g in AGC_G[1:]] + [0]
AGC_FLOOR, AGC_HOLD = 8, 50
CLIPS = [[_clip((y - CLIPC) * g) for y in range(2 * CLIPC)] for g in AGC_G]


# --- (5.4) rhythm mode: the fixed patches (bass drum; hi-hat / snare; tom-tom / cymbal)
DRUM_PATCHES = [
    [0x01, 0x01, 0x18, 0x0f, 0xdf, 0xf8, 0x6a, 0x6d],  # 16: Bass drum
    [0x01, 0x01, 0x00, 0x00, 0xc8, 0xd8, 0xa7, 0x68],  # 17: Hi-hat (M) / Snare (C)
    [0x05, 0x01, 0x00, 0x00, 0xf8, 0xaa, 0x59, 0x55],  # 18: Tom-tom (M) / Cymbal (C)
]
BD, HH, SD, TOM, CYM = range(5)
# drum: channel, slot, key bit in 0Eh, volume register, its nibble's shift
DRUMS = [(6, "car", 0x10, 0x36, 0), (7, "mod", 0x01, 0x37, 4), (7, "car", 0x08, 0x37, 0),
         (8, "mod", 0x04, 0x38, 4), (8, "car", 0x02, 0x38, 0)]


def drum_keys(regs):
    """The five drums' key bits (as 0Eh's): 0Eh, or their channel's own key."""
    k = regs[0x0e] & 0x1f if regs[0x0e] & 0x20 else 0
    for r, bits in ((0x26, 0x10), (0x27, 0x09), (0x28, 0x06)):
        if regs[r] & 0x10:
            k |= bits
    return k


def decode(d):
    def slot(i):
        return dict(AM=d[i] >> 7 & 1, PM=d[i] >> 6 & 1, EG=d[i] >> 5 & 1, KR=d[i] >> 4 & 1,
                    ML=d[i] & 15, KL=d[2 + i] >> 6 & 3,
                    AR=d[4 + i] >> 4, DR=d[4 + i] & 15, SL=d[6 + i] >> 4, RR=d[6 + i] & 15)
    m, c = slot(0), slot(1)
    m["TL"], c["TL"] = d[2] & 63, 0
    m["FB"], c["FB"] = d[3] & 7, 0
    m["WS"], c["WS"] = d[3] >> 3 & 1, d[3] >> 4 & 1
    return m, c


def lookup_exp(i):
    t = EXP[(i & 0xff) ^ 0xff] + 1024
    res = t >> ((i & 0x7f00) >> 8)
    return (~res if i & 0x8000 else res) << 1


def wave_log(ph, ws):
    ph &= 1023
    q, idx = ph >> 8, ph & 255
    if q & 1:
        idx = 255 - idx
    h = LOGSIN[idx]
    if q >= 2:
        h = 0xfff if ws else (h | 0x8000)
    return h


def op(ph, att, ws):
    """One operator sample: phase 0..1023, attenuation in 0.375 dB units."""
    if att >= 124:
        return 0
    return lookup_exp(wave_log(ph, ws) + (min(127, att) << 4))


def make_tables(dump):
    """K tables of TABLEN signed bytes, and g: the table cycle is g/2 of the
    base note frequency (g = gcd of the two multipliers, x2)."""
    m, c = decode(dump)
    mm, mc = ML[m["ML"]], ML[c["ML"]]
    g = gcd(mm, mc)
    sm, sc = 1024 * (mm // g) // TABLEN, 1024 * (mc // g) // TABLEN
    tabs = []
    for lv in MOD_LEVELS:
        att_m = m["TL"] * 2 + lv
        o0 = o1 = 0
        out = []
        for n in range(TABLEN * PASSES):
            k = n % TABLEN
            fm = (o0 + o1) >> (9 - m["FB"]) if m["FB"] else 0
            mo = op(k * sm + fm, att_m, m["WS"])
            o1, o0 = o0, mo
            co = op(k * sc + 2 * (mo >> 1), 0, c["WS"])
            if n >= TABLEN * (PASSES - 1):
                out.append(max(-127, min(127, co >> 5)))
        tabs.append(out)
    return tabs, g


_LEVEL = {}


def level_table(tab, level):
    """FMXLevel: the table less `level` octaves, by the half-band filter
    (-1 0 9 16 9 0 -1) / 32 round the cycle, spread 1, 2, 4... entries."""
    if not level:
        return tab
    key = (tuple(tab), level)
    if key not in _LEVEL:
        u, d = level_table(tab, level - 1), 1 << (level - 1)
        _LEVEL[key] = [max(-128, min(127, (16 * u[i] + 9 * (u[(i + d) & 255] + u[(i - d) & 255])
                                           - u[(i + 3 * d) & 255] - u[(i - 3 * d) & 255] + 16) >> 5))
                       for i in range(TABLEN)]
    return _LEVEL[key]


def drum_tables():
    """BD's 8 tables and TOM's sine. A drum isn't inverted on the chip and
    the melody is, so they are negated here."""
    bd = [[-v for v in t] for t in make_tables(DRUM_PATCHES[0])[0]]
    tom = [max(-127, min(127, -op(k * 1024 // TABLEN, 0, 0) >> 5)) for k in range(TABLEN)]
    return bd, tom


def drum_levels(rate, twice):
    """Hi-hat, snare and cymbal at full level for a rate of `rate` samples a
    second, 8 words: [short noise * 4 + snare phase bit 8 * 2 + noise bit]
    for each. The random part of each is white on the chip up to 24.9 kHz:
    sampled slower it is scaled to keep the same level per Hz. So is the
    short-noise pattern (as flat, around its mean: it is 1 for 7 in 8 phases)
    except at 2x, where the half-band filter takes out what would fold."""
    r = math.sqrt(rate / FS)
    f = 1 if twice else r

    def pair(a, b, centre=None):
        m = (a + b) / 2
        c = m if centre is None else centre + f * (m - centre)
        return [round(c + r * (a - m)), round(c + r * (b - m))]
    v = {x: -op(x, 0, 0) for x in (0x000, 0x034, 0x0d0, 0x100, 0x200, 0x234, 0x2d0, 0x300)}
    mean = (v[0xd0] + v[0x34] + 7 * (v[0x234] + v[0x2d0])) / 16
    hh = [pair(v[0xd0], v[0x34], mean), pair(v[0x234], v[0x2d0], mean)]
    sd = [pair(v[0x100], v[0x000]), pair(v[0x200], v[0x300])]
    mean = (v[0x100] + 7 * v[0x300]) / 8
    cy = [round(mean + f * (x - mean)) for x in (v[0x100], v[0x300])]
    return [[hh[i >> 2][i & 1] for i in range(8)],
            [sd[i >> 1 & 1][i & 1] for i in range(8)],
            [cy[i >> 2] for i in range(8)]]


def short_noise():
    """[c * 64 + h]: 4 or 0; h = hi-hat phase bits 2-7, c = cymbal phase bits 3-5."""
    t = []
    for c in range(8):
        for h in range(64):
            h2, h3, h7 = h & 1, h >> 1 & 1, h >> 5 & 1
            c3, c5 = c & 1, c >> 2 & 1
            t.append(4 * ((h2 ^ h7) | (h3 ^ c5) | (c3 ^ c5)))
    return t


def bd_egs():
    """The beater's modulator envelope (chip samples) for each key-scale row:
    it attacks (rate 13) and decays to SL (rate 15) in about 1 ms."""
    m, _ = decode(DRUM_PATCHES[0])
    sl = m["SL"] << 3
    return [[124] + attack_curve(m["AR"], rl, 1.0) + list(range(2, sl + 1, 2)) for rl in range(4)]


def bd_rows(rate, n):
    """[rl][i]: the bass drum's table (k) for each of n samples at this rate."""
    rows = []
    for eg in bd_egs():
        row = []
        for i in range(n):
            e = eg[min(len(eg) - 1, int((i + 1) * FS / rate))]
            row.append(min(range(len(MOD_LEVELS)), key=lambda k: abs(MOD_LEVELS[k] - e)))
        rows.append(row)
    return rows


def bd_hit():
    """[rate][rl][i]: the bass drum's table (k) for each sample of the beater,
    far inside a frame; the voice itself plays the table for SL."""
    return [bd_rows(rate, BDHIT) for rate in drum_rates()]


def bdhit_len(rate):
    """(MIX48) The beater's samples at this rate: until every row has reached
    its last envelope entry (48 at 48 kHz; 32 at 31.25 kHz cover it too)."""
    last = max(len(eg) for eg in bd_egs()) - 1
    n = 1
    while int(n * FS / rate) < last:
        n += 1
    return n


# (MIX48) A mix rate chosen at run time (the AHI path, 48 kHz for now): the
# phase step factor and the vibrato's with 8 more fraction bits, K8 = K x 256
# (K x rate = FS x 256, about 12.73 M), divided by the rate at run time.
KC = round(FS * 65536)                # K8 = (KC + rate / 2) // rate
PMKC = round(16384 * FS)              # vibrato phase x 2^24 a sample, x rate
MIX48_RATE = 48000


def k8(rate):
    return (KC + rate // 2) // rate


def pmk8(rate):
    return (PMKC + rate // 2) // rate


def frame_nfix(rate, lines=313):
    """(MIX48) Nominal N, 16.16: rate x the Amiga frame (lines x 227 colour
    clocks of 3546895 Hz), as FMXSetN."""
    return ((rate * lines * 227) << 16) // PAULA_CLOCK


BDHIT = 32                    # samples of it (at the fastest rate)


def drum_rates():
    """The three rates the noise drums run at: 11.3 kHz, 15.6 kHz, 31.2 kHz (2x)."""
    return [PAULA_CLOCK / 313, PAULA_CLOCK / 227, 2 * PAULA_CLOCK / 227]


# --- envelopes, once a frame ---
ATTACK, DECAY, SUSTAIN, RELEASE, OFF = range(5)


def decay_inc(rh, rl, spf):
    """Average envelope increase per frame (x256) at rate rh/rl."""
    if rh == 0:
        return 0
    if rh >= 15:
        per = 2.0
    elif rh == 14:
        per = sum(EG_STEP_TABLES[rl][i] for i in (0, 2, 4, 6)) / 4 + 1
    elif rh == 13:
        per = sum(EG_STEP_TABLES[rl]) / 8
    else:
        per = sum(EG_STEP_TABLES[rl]) / 8 / (1 << (13 - rh))
    return round(per * spf * 256)


def attack_curve(rh, rl, spf, maxf=600):
    """Envelope level (0..127) at each frame of an attack from 124."""
    if rh >= 15:
        return [0]
    if rh == 0:
        return [255]                      # 255: hold (attack rate 0)
    shift = 13 - rh if rh < 12 else 0
    mask = (1 << shift) - 1
    eg, cnt, curve, acc = 124, 0, [], 0.0
    while eg > 0 and len(curve) < maxf:
        acc += spf
        while acc >= 1 and eg > 0:
            acc -= 1
            cnt = (cnt + 1) & 0xffff
            if (cnt & mask & ~3) == 0:
                if rh == 12:
                    s = 4 - EG_STEP_TABLES[rl][(cnt & 0xc) >> 1]
                elif rh == 13:
                    s = 3 - EG_STEP_TABLES[rl][(cnt & 0xc) >> 1]
                elif rh == 14:
                    s = 2 - EG_STEP_TABLES[rl][(cnt & 0xc) >> 1]
                else:
                    s = 4 if EG_STEP_TABLES[rl][(cnt >> shift) & 7] else 0
                if s > 0:
                    eg = max(0, eg - (eg >> s) - 1)
        curve.append(eg)
    if curve[-1]:
        curve.append(0)
    return curve


def tables_static():
    """The 68k's static tables (also written to Sound/fmx.dat)."""
    spf = FS / 50
    t = {}
    t["gain"] = [round(256 * 2 ** (-(2 * v) / 16)) for v in range(VOLSTEPS)]
    t["gain"][VOLSTEPS - 1] = 0
    t["dec"] = [min(32512, decay_inc(rh, rl, spf)) for rh in range(16) for rl in range(4)]   # (one frame to silence)
    t["att"] = [attack_curve(rh, rl, spf) for rh in range(16) for rl in range(4)]
    t["modlv"] = [min(range(len(MOD_LEVELS)), key=lambda i: abs(MOD_LEVELS[i] - m)) for m in range(128)]
    t["ksl"] = []
    for kl in (1, 2, 3):
        for blk in range(8):
            for f4 in range(16):
                tmp = int(KL_DB2[f4] - 6 * (7 - blk))
                t["ksl"].append(0 if tmp <= 0 else int((tmp >> (3 - kl)) / 0.375))
    return t


def step_k(period):
    """Phase step = ((fnum << block) * g * K) >> 4, in table entries x 65536 per sample."""
    return round(period * FS / (16 * PAULA_CLOCK) * 256 * 16)


class Slot:
    def __init__(s):
        s.state, s.eg, s.pos = OFF, 127 * 256, 0


class Synth:
    """Integer model of the 68k FMX engine, step for step."""

    def __init__(s, n_frame=227, max_voices=9, hq=False, rate=None):
        s.n = n_frame
        s.hq, s.hist = hq, [0] * 6    # (5.4) 2x interpolated mix (68040/060)
        s.max_voices = max_voices
        s.mix48 = rate is not None    # (MIX48) a run-time rate: no 2x mix, the
        if s.mix48:                   # band-limit levels and vibrato on the plain step
            s.hq, s.period, s.rate = False, None, rate
            s.K8, s.pmk8 = k8(rate), pmk8(rate)
        else:
            s.period = MODES[n_frame]
            s.rate = PAULA_CLOCK / s.period
            s.K = step_k(s.period)
        s.agc_k, s.agc_n = 0, 0
        s.pm, s.pmph = 0, 0           # (5.4) the vibrato LFO
        t = tables_static()
        s.gain, s.dec, s.att, s.modlv, s.kslt = t["gain"], t["dec"], t["att"], t["modlv"], t["ksl"]
        s.voltab = [[(((u ^ 0x80) - 0x80) * g) >> 4 for u in range(256)] for g in s.gain]
        s.regs = [0] * 64
        s.keyev = [0] * 9
        s.drev = 0                    # (5.4) drum key-on events, as 0Eh's bits
        s.bdtab, s.tomtab = drum_tables()
        if s.mix48:
            s.drlev = drum_levels(rate, False)
            s.bdhit = bd_rows(rate, bdhit_len(rate))
        else:
            lv = 0 if s.period == 313 else 2 if hq else 1
            s.drlev = drum_levels(drum_rates()[lv], lv == 2)
            s.bdhit = bd_hit()[lv]
        s.short = short_noise()
        s.drgi = [63] * 5
        s.drph = [0, 0, 0]            # hi-hat, snare, cymbal phase
        s.noise = 1
        # drums are twice as loud as the melody: 8 gain steps
        s.voltab2 = [[(((u ^ 0x80) - 0x80) * (2 * g)) >> 4 for u in range(256)]
                     for g in s.gain[:8]] + s.voltab[:VOLSTEPS - 8]
        s.pdirty = True
        s.tabs = {i: make_tables(PATCHES[i]) for i in range(1, 16)}
        s.ch = [dict(car=Slot(), mod=Slot(), modkey=0, prevkey=0, frac=0, idx=0, gi=63, tab=None)
                for _ in range(9)]

    def write(s, r, v):
        """OUT 7Dh: the register table, plus key-on edges and patch changes."""
        r &= 0x3f
        if r < 8:
            s.pdirty = True
        elif 0x20 <= r <= 0x28 and v & 0x10 and not s.regs[r] & 0x10:
            s.keyev[r - 0x20] = 1
        if r in (0x0e, 0x26, 0x27, 0x28):   # (5.4) a drum's key, off -> on
            was = drum_keys(s.regs)
            s.regs[r] = v
            s.drev |= drum_keys(s.regs) & ~was
        s.regs[r] = v

    def rix(s, n, sl, r):
        if r == 0:
            return 0
        fn = s.regs[0x10 + n] | (s.regs[0x20 + n] & 1) << 8
        blk = s.regs[0x20 + n] >> 1 & 7
        bf = blk << 1 | fn >> 8
        rks = bf if sl["KR"] else bf >> 2
        return min(15, r + (rks >> 2)) * 4 + (rks & 3)

    def env(s, n, e, sl, mod=False):
        if e.state == OFF:
            return
        if e.state == ATTACK:
            rate = s.rix(n, sl, sl["AR"])
            if mod and rate >= 60 and not e.pos:  # (5.4) no attack time: decays at once
                e.eg, e.state = 0, DECAY
                return s.env(n, e, sl)
            cur = s.att[rate]
            if e.pos >= len(cur):         # (4.7) a shorter curve: done
                e.eg, e.state = 0, DECAY
                return
            e.pos += 1
            v = cur[e.pos - 1]
            if v == 255:
                e.pos -= 1
            elif v == 0:
                e.eg, e.state = 0, DECAY
            else:
                e.eg = v << 8
            return
        if e.state == DECAY:
            r = sl["DR"]
        elif e.state == SUSTAIN:
            r = 0 if sl["EG"] else sl["RR"]
        else:
            r = 5 if s.regs[0x20 + n] & 0x20 else (sl["RR"] if sl["EG"] else 7)
        e.eg = min(127 * 256, e.eg + s.dec[s.rix(n, sl, r)])
        if e.state == DECAY and (e.eg >> 11) >= sl["SL"]:
            e.eg, e.state = sl["SL"] << 11, SUSTAIN   # (4.7) stop at SL
        if e.state == RELEASE and e.eg >= 127 * 256:
            e.state = OFF

    def ksl(s, n, sl):
        if not sl["KL"]:
            return 0
        fn = s.regs[0x10 + n] | (s.regs[0x20 + n] & 1) << 8
        blk = s.regs[0x20 + n] >> 1 & 7
        return s.kslt[(sl["KL"] - 1) * 128 + blk * 16 + (fn >> 5)]

    def frame(s):
        """One MSX frame: the 16-bit mix (before the 8-bit output step)."""
        if s.pdirty:
            tabs, g = make_tables(s.regs[0:8])
            if 0 in s.tabs:           # rebuilt in place (FMXUser): a held voice
                for a, t in zip(s.tabs[0][0], tabs):     # has the new contents
                    a[:] = t
                tabs = s.tabs[0][0]
            s.tabs[0] = (tabs, g)
            s.pdirty = False
        over = 2 if s.hq else 1
        if s.mix48:                   # (MIX48: 8 more fraction bits)
            s.pmph = s.pm >> 24 & 7
            s.pm = (s.pm + s.n * s.pmk8) & 0xffffffff
        else:
            s.pmph = s.pm >> 16 & 7   # (5.4) this frame's vibrato phase
            s.pm = (s.pm + s.n * PM_K) & 0xffffffff
        rhythm = s.regs[0x0e] & 0x20
        if rhythm:                    # (5.4) rhythm mode: 7-9 are the drums'
            for n in (6, 7, 8):
                s.keyev[n] = 0
                s.ch[n]["gi"] = 63
        else:
            s.drev = 0
            s.drgi = [63] * 5
        mix = [0] * (s.n * over)
        # voices to mix: all, or (lite) the max_voices loudest by last frame's
        # gain index, a key-on this frame first (as FMXSelect)
        sel = set(range(9))
        if s.max_voices < 9:
            rank = [(-1 if s.keyev[i] else c["gi"]) for i, c in enumerate(s.ch)]
            sel = set()
            for _ in range(s.max_voices):
                best = min(range(9), key=lambda i: (rank[i], i))
                if rank[best] >= 63:
                    break
                sel.add(best)
                rank[best] = 0x7FFF
        for n, c in enumerate(s.ch[:6 if rhythm else 9]):
            key = s.regs[0x20 + n] & 0x10
            if s.keyev[n]:
                for e in (c["car"], c["mod"]):
                    e.state, e.eg, e.pos = ATTACK, 124 * 256, 0
                c["modkey"], c["frac"], c["idx"] = 1, 0, 0
                c["prevkey"] = 1
                s.keyev[n] = 0
            if c["prevkey"] and not key:
                c["car"].state = RELEASE
                c["modkey"] = 0
            c["prevkey"] = key
            inst = s.regs[0x30 + n] >> 4
            m, cr = decode(PATCHES[inst] if inst else s.regs[0:8])
            if c["modkey"]:
                s.env(n, c["mod"], m, True)
            s.env(n, c["car"], cr)
            g0 = c["gi"]
            vol = s.regs[0x30 + n] & 15
            if c["car"].state == OFF:
                g1 = 63
            else:
                g1 = min(63, ((c["car"].eg >> 8) + vol * 8 + s.ksl(n, cr)) >> 1)
            c["gi"] = g1
            if g0 == 63 and g1 == 63:
                continue
            if n not in sel:
                continue
            k = s.modlv[min(127, (c["mod"].eg >> 8) + s.ksl(n, m))]
            tabs, g = s.tabs[inst]
            tab = tabs[k]
            old = c["tab"] if c["tab"] is not None else tab
            c["tab"] = tab
            step = s.step(n, g, over)
            t0, t1 = old, tab
            if s.hq or s.mix48:           # (5.4) band-limited, then vibrato
                lv = 0
                while lv < LEVELS and (step >> lv) > LEVEL_STEP:
                    lv += 1
                t1 = level_table(tab, lv)
                t0 = t1 if old is tab else list(level_table(old, lv))  # (still two passes if alike)
                if cr["PM"]:
                    step = s.vibrato(n, g)
            s.voice(mix, c, step, g0, g1, t0, t1, s.voltab)
        if rhythm and s.drums(mix, over) and not s.hq:
            top = (CLIPC - 1) * 16    # (five drums at 2x can pass the output table)
            mix = [max(-top, min(top, v)) for v in mix]
        return s.down(mix) if s.hq else mix

    def step(s, n, g, over):
        fn = s.regs[0x10 + n] | (s.regs[0x20 + n] & 1) << 8
        blk = s.regs[0x20 + n] >> 1 & 7
        if s.mix48:                   # (MIX48) K8, rounded
            return (((fn * g * s.K8) >> (11 - blk)) + 1) >> 1
        return (((fn << blk) * g * s.K) >> 4) >> (over - 1)

    def vibrato(s, n, g):
        """The 2x mix's step with this frame's vibrato."""
        fn = s.regs[0x10 + n] | (s.regs[0x20 + n] & 1) << 8
        blk = s.regs[0x20 + n] >> 1 & 7
        d = PM_TABLE[fn >> 6][s.pmph]
        if s.mix48:                   # (MIX48) the plain step's
            return s.step(n, g, 1) + (d * (1 << blk) * g * s.K8 >> 13)
        return (s.step(n, g, 1) + (d * (1 << blk) * g * s.K >> 5)) >> 1

    def quarters(s, g0, g1):
        return [min(63, g0 + ((g1 - g0) * (q + 1) >> 2)) for q in range(4)]

    def qlen(s, q):
        over = 2 if s.hq else 1
        return over * (s.n * (q + 1) // 4 - s.n * q // 4)

    def voice(s, mix, c, step, g0, g1, old, tab, vol):
        """FMXPass: one table voice (two passes while the table changes)."""
        si, sf = (step >> 16) & 255, step & 0xffff
        parts = [(tab, s.quarters(g0, g1))]
        if old is not tab:
            gq = parts[0][1]
            parts = [(old, [min(63, gq[q] + XO_OLD[q]) for q in range(4)]),
                     (tab, [min(63, gq[q] + XO_NEW[q]) for q in range(4)])]
        for t, gq in parts:
            frac, idx, i = c["frac"], c["idx"], 0
            for q in range(4):
                g = gq[q]
                vt = vol[g] if g < 63 else None      # 63: silent
                for _ in range(s.qlen(q)):
                    frac += sf
                    idx = (idx + si + (frac >> 16)) & 255
                    frac &= 0xffff
                    if vt is not None:
                        v = t[idx]
                        if s.hq:
                            v += (t[(idx + 1) & 255] - v) * (frac >> 10) >> 6
                        mix[i] += vt[v & 255]
                    i += 1
        c["frac"], c["idx"] = frac, idx

    def drum_slot(s, d, hit, key):
        """FMXDrSlot: key and envelope of one drum slot -> gain index before, now."""
        n, name, _, reg, sh = DRUMS[d]
        sl = decode(DRUM_PATCHES[n - 6])[name == "car"]
        e = s.ch[n][name]
        vol = (s.regs[reg] >> sh & 15) * 8
        g0 = s.drgi[d]
        if hit:
            e.state, e.eg, e.pos = DECAY, 0, 0    # every drum's attack (rates 10-15) is
            g0 = min(63, vol >> 1)                # over in 4 ms: full level from the start
        if not key and e.state < RELEASE:
            e.state = RELEASE
        s.env(n, e, sl, name == "mod")
        g1 = 63 if e.state == OFF else min(63, ((e.eg >> 8) + vol) >> 1)
        s.drgi[d] = g1
        return g0, g1

    def beater(s, mix, step, g0, g1, base):
        """FMXBdHit: the first millisecond's tables instead of the voice's
        (added as the difference, from phase 0 as the voice)."""
        g = s.quarters(g0, g1)[0]
        if g >= 63:
            return
        bf = (s.regs[0x26] >> 1 & 7) << 1 | s.regs[0x26] & 1
        row, vt = s.bdhit[(bf >> 2) & 3], s.voltab2[g]
        frac = idx = 0
        for i in range(len(row)):
            frac += step & 0xffff
            idx = (idx + (step >> 16) + (frac >> 16)) & 255
            frac &= 0xffff
            for sign, t in ((1, s.bdtab[row[i]]), (-1, base)):
                v = t[idx]
                if s.hq:
                    v += (t[(idx + 1) & 255] - v) * (frac >> 10) >> 6
                mix[i] += sign * vt[v & 255]

    def drums(s, mix, over):
        """FMXRhythm: the five drums; True if any was heard."""
        keys, ev = drum_keys(s.regs), s.drev
        s.drev = 0
        heard = False

        c = s.ch[6]                   # bass drum: two operators, as a channel
        hit, key = ev & 0x10, keys & 0x10
        m, _ = decode(DRUM_PATCHES[0])
        if hit:
            c["frac"], c["idx"], c["tab"] = 0, 0, None
            e = c["mod"]
            e.state, e.eg, e.pos = DECAY, 0, 0
        if key or hit:
            s.env(6, c["mod"], m, True)
        g0, g1 = s.drum_slot(BD, hit, key)
        c["modkey"] = c["prevkey"] = key
        if g0 < 63 or g1 < 63:
            heard = True
            tab = s.bdtab[s.modlv[min(127, c["mod"].eg >> 8)]]
            old = c["tab"] if c["tab"] is not None else tab
            c["tab"] = tab
            step = s.step(6, 2, over)
            if hit:
                s.beater(mix, step, g0, g1, tab)
            s.voice(mix, c, step, g0, g1, old, tab, s.voltab2)

        c = s.ch[8]                   # tom-tom: a sine (multiple 5)
        hit, key = ev & 0x04, keys & 0x04
        if hit:
            c["frac"], c["idx"] = 0, 0
        g0, g1 = s.drum_slot(TOM, hit, key)
        if g0 < 63 or g1 < 63:
            heard = True
            s.voice(mix, c, s.step(8, 10, over), g0, g1, s.tomtab, s.tomtab, s.voltab2)
        c["tab"] = None
        s.ch[7]["tab"] = None

        g = []                        # hi-hat, snare, cymbal: one loop
        for d in (HH, SD, CYM):
            bit = DRUMS[d][2]
            if d == SD and ev & bit:
                s.drph[1] = 0         # (hi-hat and cymbal keep their phase)
            g.append(s.drum_slot(d, ev & bit, keys & bit))
        for n, bit in ((7, 0x08), (8, 0x02)):
            s.ch[n]["modkey"] = s.ch[n]["prevkey"] = keys & bit
        inc_h, inc_c = s.step(7, 2, over), s.step(8, 2, over)
        ph, ps, pc = s.drph
        if all(a == 63 and b == 63 for a, b in g):
            k = s.n * over
            s.drph = [(p + i * k) & 0xffffffff for p, i in ((ph, inc_h), (ps, inc_h), (pc, inc_c))]
            return heard
        gq = [s.quarters(a, b) for a, b in g]
        st, i = s.noise, 0
        for q in range(4):
            gn = [s.gain[x[q]] for x in gq]
            lut = [sum((lv[k] * g_) >> 8 for lv, g_ in zip(s.drlev, gn)) for k in range(8)]
            for _ in range(s.qlen(q)):
                ph = (ph + inc_h) & 0xffffffff
                ps = (ps + inc_h) & 0xffffffff
                pc = (pc + inc_c) & 0xffffffff
                k = s.short[(pc >> 17 & 7) << 6 | ph >> 16 & 63]
                if ps >> 22 & 1:
                    k += 2
                bit = st & 1
                st >>= 1
                if bit:
                    st ^= 0x400100
                    k += 1
                mix[i] += lut[k]
                i += 1
        s.noise, s.drph = st, [ph, ps, pc]
        return True

    def down(s, mix):
        """(5.4) FMXDown: the 2x mix through a half-band filter."""
        x, top = s.hist + mix, (CLIPC - 1) * 16
        s.hist = x[-6:]
        out = []
        for i in range(1, 2 * s.n, 2):
            a, _, b, c, d, _, e = x[i:i + 7]
            out.append(max(-top, min(top, (9 * (b + d) + 16 * c - a - e) >> 5)))
        return out

    def out8(s, mix):
        t = CLIPS[s.agc_k]
        out = [t[(v >> 4) + CLIPC] for v in mix]
        s.agc(max((abs(v >> 4) for v in mix), default=0))
        return out

    def agc(s, p):
        k = s.agc_k
        while k > 0 and p > AGC_DOWN[k]:
            k -= 1
        if k != s.agc_k:
            s.agc_k, s.agc_n = k, 0
        elif k < 4 and p >= AGC_FLOOR:
            if p < AGC_UP[k]:
                s.agc_n += 1
                if s.agc_n >= AGC_HOLD:
                    s.agc_k, s.agc_n = k + 1, 0
            else:
                s.agc_n = 0


def write_wav(path, rate, samples):
    w = wave.open(path, "wb")
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(rate)
    w.writeframes(struct.pack("<%dh" % len(samples), *samples))
    w.close()


def frames8(syn, k=1):
    out = []
    for _ in range(k):
        out += [v << 8 for v in syn.out8(syn.frame())]
    return out


def render(regs_path, out, n_frame=227, fps=50, frames=None, max_voices=9):
    log = {}
    last = 0
    for line in open(regs_path):
        p = line.split()
        if len(p) >= 3:
            f = round(float(p[3]) * fps) if len(p) > 3 else int(p[0])   # 4th column: time (s)
            log.setdefault(f, []).append((int(p[1], 16), int(p[2], 16)))
            last = max(last, f)
    syn = Synth(n_frame, max_voices)
    out_s = []
    for f in range(frames or last + fps * 2):
        for r, v in log.get(f, []):
            syn.write(r, v)
        out_s += frames8(syn)
    write_wav(out, round(syn.rate), out_s)
    print(f"{out}: {len(out_s) / syn.rate:.1f} s at {syn.rate:.0f} Hz (8-bit Paula output)")


def demo(out, n_frame=313):
    syn = Synth(n_frame)
    out_s = []
    notes = [(172, 4), (193, 4), (217, 4), (229, 4), (258, 4), (289, 4), (325, 4), (344, 4)]
    for inst in range(1, 16):
        syn.write(0x30, inst << 4)
        for fn, blk in notes:
            syn.write(0x10, fn & 255)
            syn.write(0x20, 0x10 | blk << 1 | fn >> 8)
            out_s += frames8(syn, 12)
            syn.write(0x20, blk << 1 | fn >> 8)
            out_s += frames8(syn, 3)
        out_s += frames8(syn, 25)
    write_wav(out, round(syn.rate), out_s)
    print(f"{out}: {len(out_s) / syn.rate:.1f} s, instruments 1-15 in order")


def fmxdat_rate(folder, rate):
    """(MIX48) Sound/fmx<k>k.dat and .i: the rhythm rows for one run-time rate
    (noise drum levels, the beater's rows) and the step constants. Included
    only by MIX48 builds; fmx.dat and fmx.i are not touched."""
    import os
    os.makedirs(folder, exist_ok=True)
    n = bdhit_len(rate)
    name = f"fmx{rate // 1000}k"
    parts = [("DRLEV", b"".join(struct.pack(">8h", *d) for d in drum_levels(rate, False))),
             ("BDHIT", bytes(v for row in bd_rows(rate, n) for v in row))]
    data, inc = bytearray(), []
    for nm, b in parts:
        inc.append(f"FMX48_{nm}=\t{len(data)}\t\t; {len(b)} bytes")
        data += b
        if len(data) & 1:
            data += b"\0"
    inc.append(f"FMX48_SIZE=\t{len(data)}")
    inc.append(f"FMX48_RATE=\t{rate}\t\t; the rate these rows are for (Hz)")
    inc.append(f"FMX_BDHITN=\t{n}\t\t; beater samples (a row's length)")
    inc.append(f"FMX_KC=\t{KC}\t; K8 = (KC + rate/2) / rate: K x 256")
    inc.append(f"FMX_PMKC=\t{PMKC}\t; vibrato phase x 2^24 a sample = (PMKC + rate/2) / rate")
    open(os.path.join(folder, name + ".dat"), "wb").write(data)
    with open(os.path.join(folder, name + ".i"), "w", newline="\r\n") as fh:
        fh.write(f"; Generated by tools/fm_synth.py fmxdat --rate {rate}: offsets into {name}.dat"
                 " (MIX48 builds). Do not edit.\n" + "\n".join(inc) + "\n")
    print(f"{folder}/{name}.dat: {len(data)} bytes; {folder}/{name}.i (K8 {k8(rate)}, beater {n})")


def fmxdat(folder):
    """Sound/fmx.dat (the 68k's tables) and Sound/fmx.i (its offsets)."""
    import os
    os.makedirs(folder, exist_ok=True)
    t = tables_static()
    parts = []
    tab = bytearray()
    gs = bytearray(16)
    for i in range(1, 16):
        tabs, g = make_tables(PATCHES[i])
        gs[i] = g
        for x in tabs:
            tab += bytes(v & 255 for v in x)
    parts.append(("TAB", bytes(tab)))
    parts.append(("G", bytes(gs)))
    parts.append(("PATCH", bytes(b for p in PATCHES for b in p)))
    parts.append(("LOGSIN", struct.pack(">256H", *LOGSIN)))
    parts.append(("EXP", struct.pack(">256H", *EXP)))
    parts.append(("DEC", struct.pack(">64H", *t["dec"])))
    parts.append(("GAIN", struct.pack(">64H", *t["gain"])))
    parts.append(("KSL", bytes(t["ksl"])))
    parts.append(("MODLV", bytes(t["modlv"])))
    parts.append(("MODLEVELS", bytes(MOD_LEVELS)))
    curves, offs = bytearray(), []
    for c in t["att"]:
        offs.append(len(curves))
        curves += bytes(c)
    parts.append(("CLIP", bytes(v & 255 for t in CLIPS for v in t)))
    parts.append(("AGCDN", struct.pack(">5H", *AGC_DOWN)))
    parts.append(("AGCUP", struct.pack(">5H", *AGC_UP)))
    offs.append(len(curves))             # (4.7) the end of the last curve
    parts.append(("ATTOFF", struct.pack(">65H", *offs)))
    parts.append(("ATT", bytes(curves)))
    bd, tom = drum_tables()           # (5.4) rhythm mode
    parts.append(("DRPATCH", bytes(b for p in DRUM_PATCHES for b in p)))
    parts.append(("BDTAB", bytes(v & 255 for t in bd for v in t)))
    parts.append(("TOMTAB", bytes(v & 255 for v in tom)))
    parts.append(("DRLEV", b"".join(struct.pack(">8h", *d) for k, r in enumerate(drum_rates()) for d in drum_levels(r, k == 2))))
    parts.append(("BDHIT", bytes(v for r in bd_hit() for row in r for v in row)))
    parts.append(("SHORT", bytes(short_noise())))
    parts.append(("PMTAB", bytes(v & 255 for row in PM_TABLE for v in row)))
    data, inc = bytearray(), []
    for name, b in parts:
        inc.append(f"FMX_{name}=\t{len(data)}\t\t; {len(b)} bytes")
        data += b
        if len(data) & 1:
            data += b"\0"
    inc.append(f"FMX_SIZE=\t{len(data)}")
    inc.append(f"FMX_AGCFLOOR=\t{AGC_FLOOR}\t\t; automatic gain: peak that counts as playing")
    inc.append(f"FMX_AGCHOLD=\t{AGC_HOLD}\t\t; frames under AGCUP before a step up")
    inc.append(f"FMX_K227=\t{step_k(313)}\t\t; phase step factor, 227 samples/frame (period 313)")
    inc.append(f"FMX_K313=\t{step_k(227)}\t\t; 313 samples/frame (period 227)")
    inc.append(f"FMX_PMK=\t{PM_K}\t\t; vibrato phase x 65536 per sample (2x mix)")
    inc.append(f"FMX_LVMAX=\t{LEVELS}\t\t; band-limit levels (2x mix)")
    inc.append(f"FMX_LVSTEP=\t{LEVEL_STEP}\t\t; a level more while step >> level is over this")
    open(os.path.join(folder, "fmx.dat"), "wb").write(data)
    with open(os.path.join(folder, "fmx.i"), "w", newline="\r\n") as fh:
        fh.write("; Generated by tools/fm_synth.py fmxdat: offsets into fmx.dat. Do not edit.\n"
                 "; Built-in YM2413 instrument data from emu2413 (MIT, Mitsutaka Okazaki).\n"
                 + "\n".join(inc) + "\n")
    print(f"{folder}/fmx.dat: {len(data)} bytes; {folder}/fmx.i")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["render", "fmxdat", "demo"])
    ap.add_argument("args", nargs="*")
    ap.add_argument("--n", type=int, default=227, choices=[227, 313],
                    help="samples per frame: 227 (11.3 kHz) or 313 (15.6 kHz)")
    ap.add_argument("--fps", type=int, default=50)
    ap.add_argument("--frames", type=int)
    ap.add_argument("--voices", type=int, default=9, help="voices mixed (4: 'PSG+FM lite')")
    ap.add_argument("--rate", type=int, help="(MIX48) fmxdat: only that rate's rows (fmx48k.*)")
    a = ap.parse_args()
    if a.cmd == "render":
        render(a.args[0], a.args[1], a.n, a.fps, a.frames, a.voices)
    elif a.cmd == "demo":
        demo(a.args[0], a.n)
    elif a.rate:
        fmxdat_rate(a.args[0] if a.args else "Sound", a.rate)
    else:
        fmxdat(a.args[0] if a.args else "Sound")


if __name__ == "__main__":
    main()
