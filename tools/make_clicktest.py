"""Key click test (6.3): a 16 KB cartridge that prints port C (AAh) after the
PPI's bit set/reset writes (ABh), then plays the 1-bit key click output: a
tone by AAh, the same by ABh, then ABh writes that must stay silent (CAPS,
cassette, a mode word). Compare the screen and the sound with openMSX.
Usage: python tools/make_clicktest.py <out.rom>"""
import sys
b, lab, fix = [], {}, []
ORG = 0x4010


def e(*x): b.extend(x)
def w(v): return (v & 255, v >> 8)
def L(n): lab[n] = ORG + len(b)
def call(n): e(0xCD, 0, 0); fix.append((len(b) - 2, n))


def out(p, v): e(0x3E, v, 0xD3, p)


def wait(n):                                        # n frames
    e(0xFB, 0x06, n, 0x76, 0x10, 0xFD, 0xF3)


def tone(p, hi, lo, half, n):                       # n periods: out hi, wait, out lo, wait
    e(0x11, *w(n))
    top = len(b)
    for v in (hi, lo):
        out(p, v); e(0x06, half, 0x10, 0xFE)
    e(0x1B, 0x7A, 0xB3, 0xC2, *w(ORG + top))


e(0x3E, 0, 0xCD, 0x5F, 0, 0xF3)                     # CHGMOD 0, DI
out(0xAA, 0x50)
T = (0x0F, 0x0E, 0x0D, 0x0C, 0x0B, 0x0A, 0x09, 0x08, 0x07, 0x06, 0x01, 0x00, 0x7F, 0x82, 0x1E)
e(0x21, 0, 0xC1)
for v in T:                                         # all read with interrupts off
    out(0xAB, v); e(0xDB, 0xAA, 0x77, 0x23)
for k in range(len(T)):
    e(0x3A, k, 0xC1); call("hex"); e(0x3E, 32, 0xCD, 0xA2, 0)
e(0xF3)
out(0xAA, 0x50); wait(60)
tone(0xAA, 0xD0, 0x50, 125, 400); wait(30)          # about 1 kHz
tone(0xAB, 0x0F, 0x0E, 250, 200); wait(30)          # about 500 Hz
tone(0xAA, 0xF8, 0x58, 250, 200); wait(30)          # with CAPS and a row too
tone(0xAB, 0x0D, 0x0C, 250, 200)                    # CAPS: silent
tone(0xAB, 0x0B, 0x0A, 250, 200)                    # cassette output
wait(30)
out(0xAB, 0x0F); wait(20); out(0xAA, 0x50); wait(20)  # one long click
L("end"); e(0x18, 0xFE)
L("hex"); e(0xF5, 0x0F, 0x0F, 0x0F, 0x0F); call("nib"); e(0xF1)
L("nib"); e(0xE6, 15, 0xC6, 0x90, 0x27, 0xCE, 0x40, 0x27, 0xC3, 0xA2, 0)
for i, n in fix:
    b[i], b[i + 1] = w(lab[n])
rom = bytearray(b"\xff" * 0x4000)
rom[0:16] = bytes([0x41, 0x42, *w(ORG)] + [0] * 12)
rom[16:16 + len(b)] = bytes(b)
open(sys.argv[1], "wb").write(rom)
