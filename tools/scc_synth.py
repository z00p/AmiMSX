"""Software SCC (Konami K051649) for the Sound mix: the spec for the 68k code.

The 68k mixer (AmiMSX_FM_v4.asm, SccMixFrame) follows this step for step, in
the same integer arithmetic. Behaviour follows openMSX's SCC.cc:
- five voices, each a 32-byte signed wave loop; on the plain SCC voice 5
  plays wave 4 (it has no wave of its own), the SCC+ has five waves;
- a voice steps one wave byte every P+1 Z80 clocks (P = the 12-bit period),
  so its tone is 3579545 / (32 * (P+1)) Hz; P <= 8 stops it (openMSX: no
  step), here silence;
- a voice's output is (wave * volume) >> 4 (volume 0-15), and only while its
  bit in the enable register is set.

Once a frame, as the 68k reads the registers (SCC writes go straight into
memory, with no handler to time them), each voice gets:
- a 32-entry table, TAB[i] = (((wave[i] * vol) >> 4) * GAIN) >> 4, in FM mix
  units;
- a phase step, STEPK // (P + 1): the phase is 32 bits and its top 5 bits
  are the wave position, so it wraps by itself. A step of 2^31 or more (a
  tone at or above the output's Nyquist frequency) is silence, as an
  ideal band-limited output would have it.
Per output sample: phase += step, out += TAB[phase >> 27] (point sampling).

Levels: openMSX's SCC per-channel output is ((wave * vol) >> 4) / 128 of the
device's full scale; the PSG's is 1.0 at full volume, mixed at device volume
PSG_VOLUME, the SCC at SCC_VOLUME (openMSX's ROM cartridge default, checked
against its own mix by tools/scc_compare.py --levels). So a step of
(wave * vol) >> 4 is PSG_FULL * SCC_VOLUME / PSG_VOLUME / 128 mix units:
GAIN / 16.
"""
from psg_synth import PSG_FULL

Z80 = 3579545
PAULA_CLOCK = 3546895
PSG_VOLUME = 21000
SCC_VOLUME = 9000
GAIN = round(PSG_FULL * SCC_VOLUME / PSG_VOLUME / 128 * 16)


def step_k(period):
    """The 64-bit phase step factor for Paula period 'period' (227 or 313):
    the step for wave period P is step_k // (P + 1)."""
    return round((1 << 27) * Z80 * period / PAULA_CLOCK)


def step_k_rate(rate):
    """(MIX48, AHI) The factor for a run-time rate in Hz (48000): 2^27 x Z80
    / rate, rounded half up, as the 68k works it out at FMXInit (SccKRate:
    three 32/32 divisions). About 1.0e10 at 48 kHz: the step is exact to
    within 1 part in 2.4e6 for every period, so the pitch is right to 0.001
    cent."""
    return ((1 << 27) * Z80 + rate // 2) // rate


def s8(v):
    return v - 256 if v & 0x80 else v


class Scc:
    """The SCC's registers in AmiMSX's layout, and the five voices."""

    def __init__(s, period=227, plus=False, rate=None):
        s.k = step_k_rate(rate) if rate else step_k(period)
        s.rate = rate or PAULA_CLOCK / period
        s.plus = plus
        s.wave = [[0] * 32 for _ in range(5)]
        s.per = [0] * 5
        s.vol = [0] * 5
        s.en = 0
        s.phase = [0] * 5

    # --- register writes (offset in the SCC's 256-byte register page) ---
    def write(s, off, v):
        """A write in SCC (plain) mode at 9800h + off."""
        off &= 0xFF
        if off < 0x80:
            s.wave[off >> 5][off & 31] = s8(v)
        elif off < 0xA0:
            s._fv(off & 0x0F, v)

    def write_plus(s, off, v):
        """A write in SCC+ mode at B800h + off."""
        off &= 0xFF
        if off < 0xA0:
            s.wave[off >> 5][off & 31] = s8(v)
        elif off < 0xC0:
            s._fv(off & 0x0F, v)

    def _fv(s, r, v):
        if r < 10:
            c = r >> 1
            if r & 1:
                s.per[c] = (s.per[c] & 0xFF) | ((v & 15) << 8)
            else:
                s.per[c] = (s.per[c] & 0xF00) | v
        elif r < 15:
            s.vol[r - 10] = v & 15
        else:
            s.en = v

    # --- once a frame ---
    def setup(s):
        """Per voice: (table, step) or None for a silent voice."""
        out = []
        for c in range(5):
            w = s.wave[c] if (s.plus or c < 4) else s.wave[3]
            p, vol = s.per[c], s.vol[c]
            if not (s.en >> c) & 1 or vol == 0 or p <= 8:
                out.append(None)
                continue
            step = s.k // (p + 1)
            if step >= 1 << 31:
                out.append(None)
                continue
            out.append(([(((x * vol) >> 4) * GAIN) >> 4 for x in w], step))
        return out

    def frame(s, n, mix=None, only=None):
        """n samples of the five voices (or voice 'only'), added to 'mix'."""
        if mix is None:
            mix = [0] * n
        for c, v in enumerate(s.setup()):
            if v is None or (only is not None and c != only):
                continue
            tab, step = v
            ph = s.phase[c]
            for i in range(n):
                ph = (ph + step) & 0xFFFFFFFF
                mix[i] += tab[ph >> 27]
            s.phase[c] = ph
        return mix


def decode_konami(writes):
    """Memory writes (time, addr, value) from tools/snd_capture.py ('S'
    lines) on a Konami SCC cartridge -> SCC register writes (time, off,
    value): 9800h-98FFh while bank register 9000h-97FFh holds 3Fh."""
    bank, out = 0, []
    for t, a, v in writes:
        if 0x9000 <= a < 0x9800:
            bank = v
        elif 0x9800 <= a < 0x9900 and (bank & 0x3F) == 0x3F:
            out.append((t, a & 0xFF, v))
    return out
