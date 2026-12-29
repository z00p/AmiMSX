"""SCC read-back test (6.3): a 128 KB Konami SCC cartridge that prints what
reads of 8000h-9FFFh return with the SCC switched out and in, by plain loads
and by LDIR/LDDR/LDI, among them Bun Ga Rua's LD (9800h),0 + LDIR to 9801h.
Each line on the screen is a letter and 8 bytes. Run it in openMSX (-romtype
KonamiSCC) and AmiMSX and compare the screens.
Usage: python tools/make_sccreadtest.py <out.rom>   (name it ...[KonamiSCC].rom)"""
import sys
b, lab, fix = [], {}, []
ORG = 0x4010


def e(*x): b.extend(x)
def w(v): return (v & 255, v >> 8)
def L(n): lab[n] = ORG + len(b)
def call(n):
    e(0xCD, 0, 0); fix.append((len(b) - 2, n))


def poke(a, v): e(0x3E, v, 0x32, *w(a))           # LD A,v / LD (a),A
def ldir(s, d, n, op=0xB0): e(0x21, *w(s), 0x11, *w(d), 0x01, *w(n), 0xED, op)


def show(c, a, n=8):                                # letter, n bytes from a
    e(0x3E, ord(c), 0xCD, 0xA2, 0)
    e(0x21, *w(a), 0x06, n); call("dump")


RAM = 0xC100
e(0x3E, 0, 0xCD, 0x5F, 0)                           # CHGMOD 0
e(0xDB, 0xA8, 0x47, 0xE6, 0x0C, 0x07, 0x07, 0x4F, 0x78, 0xE6, 0xCF, 0xB1, 0xD3, 0xA8)  # page 2: this slot
for p, v in ((0x7000, 1), (0x9000, 2), (0xB000, 3)):
    poke(p, v)
show("A", 0x9800)                                  # SCC out: ROM bank 2
poke(0x9000, 0x3F)                                  # SCC in (ROM: bank 15)
show("B", 0x97F8)                                  # the ROM below it
for i in range(8):
    poke(0x9800 + i, 0x11 * (i + 1) & 255)
show("C", 0x9800)                                  # waves read back
poke(0x9878, 0x5A)
ldir(0x9878, RAM, 16); show("D", RAM, 16)          # waves into the write-only part
ldir(0x9807, RAM + 7, 8, 0xB8); show("E", RAM)     # LDDR out of the waves
ldir(0x9900, RAM, 8); show("F", RAM)               # a mirror
e(0x21, *w(0x9802), 0x11, *w(RAM), 0x01, 4, 0)      # LDI twice, LDD
e(0xED, 0xA0, 0xED, 0xA0, 0xED, 0xA8); show("G", RAM)
poke(0x8000, 0x77); poke(0x97FF, 0x77)              # stores in ROM (97FFh: a bank number)
poke(0x9000, 0x3F)
show("H", 0x8000); show("I", 0x9000); show("J", 0x97F8)
show("K", 0x9800)                                  # still there
poke(0x9000, 2); show("L", 0x9800); show("M", 0x9000)  # out: ROM again
poke(0x9000, 0x3F); show("N", 0x9800)              # and in
e(0x21, *w(0x9800), 0x36, 0); ldir(0x9800, 0x9801, 0x8E)  # Bun Ga Rua's stop
show("O", 0x9800); show("P", 0x9878)
ldir(0x9880, RAM, 16); show("Q", RAM, 16)
ldir(0x9000, RAM, 0x900); show("R", RAM + 0x7FC); show("S", RAM + 0x87C)  # across both
poke(0x9000, 0xBF); show("T", 0x9801); show("U", 0x8000)
poke(0x9000, 0x3E); show("V", 0x9801)
L("end"); e(0x18, 0xFE)
L("dump")
e(0x7E, 0xE5, 0xC5); call("hex"); e(0xC1, 0xE1, 0x23, 0x10, 0xF5)
e(0x3E, 13, 0xCD, 0xA2, 0, 0x3E, 10, 0xCD, 0xA2, 0, 0xC9)
L("hex"); e(0xF5, 0x0F, 0x0F, 0x0F, 0x0F); call("nib"); e(0xF1)
L("nib"); e(0xE6, 15, 0xC6, 0x90, 0x27, 0xCE, 0x40, 0x27, 0xC3, 0xA2, 0)
for i, n in fix:
    b[i], b[i + 1] = w(lab[n])
rom = bytearray((k * 7 + (k >> 8) * 3 + (k >> 13) * 29) & 255 for k in range(0x20000))
rom[0:16] = bytes([0x41, 0x42, *w(ORG)] + [0] * 12)
rom[16:16 + len(b)] = bytes(b)
assert len(b) < 0x1FF0
open(sys.argv[1], "wb").write(rom)
