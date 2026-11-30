"""AmiMSX big RTG menu: Juan's logo redrawn at the screen's resolution.

    python -I tools/bigmenu_art.py [PREVIEW_DIR]

Writes Gfx/hires_msxlogo_1080.bin and _720.bin: the logo (351x45, 3 planes, the menu's pens) at
the size the menu kit would make by blocks (2 x 4 screen pixels a pixel of his at 1920x1080,
1 x 2 at 1280x720), as planar data (planes one after the other, rows of whole words, as an
Image's ImageData). PREVIEW_DIR (default build/art) gets a .png of each, plain blocks beside it.

The same idea as the other emulators' big-menu logos (AmiGameBoy, AmiMasterGear, AmiPCEngine):
Juan's own pixels at screen size with the corners rounded. His white letters (with his light blue
edge pixels counted as half covered) and the red dot are blown up to the block size and blurred a
little (sigma 0.45 of a block, across and down: a stroke one pixel of his wide stays solid), then
cut at half: straight edges stay where they were, his one-pixel steps become curves. The pixels
just outside the cut (coverage 0.25 to 0.5) take his light blue, the edge colour he used.
"""
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GFX = os.path.join(ROOT, "Gfx")
# the menu screen's first 8 colours (GadToolsBox ScreenColors, 4-bit)
PAL = [(170, 170, 170), (0, 0, 0), (255, 255, 255), (102, 136, 187), (187, 68, 85), (85, 221, 85),
       (0, 68, 221), (136, 34, 204)]
GREY, K, W, LB, RED = range(5)
LW, LH = 351, 45
SIZES = {"1080": (2, 4), "720": (1, 2)}


def planar_in(path, w, h, d=3):
    b = open(path, "rb").read()
    bpr = (w + 15) // 16 * 2
    assert len(b) == bpr * h * d, len(b)
    idx = np.zeros((h, w), np.uint8)
    for p in range(d):
        for y in range(h):
            row = b[(p * h + y) * bpr:(p * h + y + 1) * bpr]
            for x in range(w):
                if row[x >> 3] >> (7 - (x & 7)) & 1:
                    idx[y, x] |= 1 << p
    return idx


def planar_out(px, depth=3):
    h, w = px.shape
    bpr = (w + 15) // 16 * 2
    out = bytearray(bpr * h * depth)
    for p in range(depth):
        for y in range(h):
            base = (p * h + y) * bpr
            for x in range(w):
                if px[y, x] >> p & 1:
                    out[base + (x >> 3)] |= 0x80 >> (x & 7)
    return bytes(out)


def blur1(a, s, axis):
    r = int(s * 3) + 1
    k = np.exp(-0.5 * (np.arange(-r, r + 1) / s) ** 2)
    k /= k.sum()
    return np.apply_along_axis(lambda v: np.convolve(np.pad(v, r, mode="edge"), k, "valid"), axis, a)


def up(mask, sx, sy):
    return np.repeat(np.repeat(np.asarray(mask, float), sy, 0), sx, 1)


def smooth(cov, sx, sy):
    return blur1(blur1(cov, 0.45 * sx, 1), 0.45 * sy, 0)


def logo(sx, sy):
    idx = planar_in(os.path.join(GFX, "AmiMSX_Logo.raw"), LW, LH)
    px = np.repeat(np.repeat(idx, sy, 0), sx, 1)        # his pixels as blocks (grey, black as he had)
    white = (idx == W) + 0.5 * (idx == LB)
    red = (idx == RED).astype(float)
    cw = smooth(up(white, sx, sy), sx, sy)
    cr = smooth(up(red, sx, sy), sx, sy)
    area = (px == K) | (px == W) | (px == LB) | (px == RED)  # redraw only inside his black panel
    out = px.copy()
    out[area] = K
    out[area & (cw >= 0.25)] = LB
    out[area & (cw >= 0.5)] = W
    out[area & (cr >= 0.5)] = RED
    return out, px


def image(a):
    h, w = a.shape
    im = Image.new("RGB", (w, h))
    im.putdata([PAL[v] for v in a.flatten()])
    return im


def main():
    prev = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "build", "art")
    os.makedirs(prev, exist_ok=True)
    for n, (sx, sy) in SIZES.items():
        a, blocks = logo(sx, sy)
        assert a.shape == (LH * sy, LW * sx) and a.max() < 8
        f = os.path.join(GFX, "hires_msxlogo_%s.bin" % n)
        open(f, "wb").write(planar_out(a))
        image(a).save(os.path.join(prev, "hires_msxlogo_%s.png" % n))
        image(blocks).save(os.path.join(prev, "blocks_msxlogo_%s.png" % n))
        print(f, a.shape[1], "x", a.shape[0])


if __name__ == "__main__":
    main()
