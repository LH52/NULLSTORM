#!/usr/bin/env python3
# Draws the icon of the game: icon.png (window) and icon.ico (the .exe). Needs Pillow and numpy.
import numpy as np, struct, io
from PIL import Image, ImageDraw, ImageFilter
def draw(size):
    S = 1024; small = size <= 48; y, x = np.mgrid[0:S, 0:S] / S * 2 - 1 + 1 / S
    r = np.hypot(x, y); a = np.arctan2(y, x); img = np.zeros((S, S, 3))
    cy, mg = np.array([.05, .9, 1.]), np.array([1., .06, .6]); k = (np.clip((x * .8 + y * .75) * .9 + .5, 0, 1))[..., None]; col = cy * (1 - k) + mg * k
    img += np.array([.035, .012, .09]) * np.clip(1.3 - r, 0, 1)[..., None]
    R, w = .74, .085 if small else .05
    d = np.abs(r - R); ring = np.clip((w - d) / .012, 0, 1); glow = np.exp(-np.clip(d - w, 0, 9) / .07) * (.35 if small else .6)
    img += col * (ring + glow)[..., None] + (np.clip((w * .45 - d) / .02, 0, 1) * .75)[..., None]
    if not small:                                   # the storm: light that spirals into the hole
        sw = np.sin(a * 3 + np.log(r + .02) * 9) * .5 + .5; img += col * (sw ** 5 * np.exp(-((r - .9) / .09) ** 2) * .7)[..., None]
        img += col * (sw ** 7 * np.exp(-((r - .56) / .1) ** 2) * .28)[..., None]
    t = .15 if small else .115; s = .47               # the N: two slanted posts and a bolt
    def P(pts): return [((px - .12 * py * .6 + 1) * S / 2, (py + 1) * S / 2) for px, py in pts]
    m = Image.new("L", (S, S), 0); g = ImageDraw.Draw(m)
    h = .40
    g.polygon(P([(-h - t/2, -s), (-h + t, -s), (-h + t, s), (-h - t/2, s)]), 255); g.polygon(P([(h - t, -s), (h + t/2, -s), (h + t/2, s), (h - t, s)]), 255)
    g.polygon(P([(-h - t/2, -s), (-h + t*1.5, -s), (.14, -.06), (.06, -.02), (h + t/2, s), (h - t*1.3, s), (-.14, .06), (-.06, .02)]), 255)
    halo = np.asarray(m.filter(ImageFilter.GaussianBlur(34)), float) / 255; n = np.asarray(m, float)[..., None] / 255
    img = img + col * (halo * (.5 if small else .9))[..., None]; img = img * (1 - n) + n * (.9 + .1 * col)
    al = np.clip((1. - r) / .02, 0, 1)                # a round badge
    out = np.dstack([np.clip(img, 0, 1), al]); return Image.fromarray((out * 255).astype("uint8"), "RGBA").resize((size, size), Image.LANCZOS)
draw(256).save("icon.png")
sizes = [16, 24, 32, 48, 64, 128, 256]; data = []
for s in sizes: b = io.BytesIO(); draw(s).save(b, "PNG"); data.append(b.getvalue())
off = 6 + 16 * len(sizes); head = struct.pack("<HHH", 0, 1, len(sizes))
for s, d in zip(sizes, data): head += struct.pack("<BBBBHHII", s % 256, s % 256, 0, 0, 1, 32, len(d), off); off += len(d)
open("icon.ico", "wb").write(head + b"".join(data))
