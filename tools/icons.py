#!/usr/bin/env python3
"""icons.py <raw dir> : cuts the raw weapon pictures out, adds a glow in the weapon's colour, writes ui/weapons/<id>.png"""
import sys, re, pathlib, numpy as np
from PIL import Image, ImageFilter
if len(sys.argv) > 2:          # icons.py <raw dir> enemies : portraits
    here = pathlib.Path(__file__).parent.parent / "ui/enemies"; here.mkdir(exist_ok=True)
    for f in sorted(pathlib.Path(sys.argv[1]).glob("*.png")):
        im = Image.open(f).convert("RGBA"); m = np.asarray(im)[..., 3] > 60; ys, xs = np.where(m)
        if xs.min() == 0 or ys.min() == 0 or xs.max() == im.width - 1 or ys.max() == im.height - 1: print("touches the edge:", f.stem)
        im = im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)); k = 250 / max(im.size); im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
        o = Image.new("RGBA", (270, 270)); c = Image.new("RGBA", o.size); c.alpha_composite(im, ((270 - im.width) // 2, 262 - im.height if im.height > 120 else (270 - im.height) // 2))
        rim = Image.new("RGBA", o.size, (200, 225, 255, 0)); rim.putalpha(c.getchannel("A").filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1)).point(lambda v: int(v * .7))); rim.alpha_composite(c); rim.save(here / f.name, optimize=True)
    sys.exit()
root = pathlib.Path(__file__).parent.parent; raw = pathlib.Path(sys.argv[1]); out = root / "ui/weapons"; out.mkdir(exist_ok=True)
db = (root / "weapons/weapon_db.gd").read_text(); W, H, TILT = 640, 400, 14
for i, c in re.findall(r'"(\w+)": \{"path".*?"color": Color\(([^)]*)\)', db):
    f = raw / f"{i}.png"
    if not f.exists(): continue
    a = np.asarray(Image.open(f).convert("RGBA")).astype(float) / 255; rgb, al = a[..., :3], a[..., 3:]
    rgb = np.clip(rgb * 1.25, 0, 1); al = np.maximum(al, rgb.max(2, keepdims=True) * (al < .99)); rgb = np.where(al > .003, rgb / np.maximum(al, .003), 0)          # light that was only added gets its own alpha
    im = Image.fromarray((np.clip(np.concatenate([rgb, al], 2), 0, 1) * 255).astype("uint8")).rotate(0 if i in ("blade",) else TILT, Image.BICUBIC, expand=True)
    m = np.asarray(im)[..., 3] > 60; ys, xs = np.where(m); im = im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    k = min((W - 70) / im.width, (H - 70) / im.height); im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    can = Image.new("RGBA", (W, H)); can.alpha_composite(im, ((W - im.width) // 2, (H - im.height) // 2))
    col = [int(float(x) * 255) for x in c.split(",")[:3]]; sh = can.getchannel("A")
    rim = sh.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.2)); glow = sh.filter(ImageFilter.GaussianBlur(20)).point(lambda v: int(v * .55))
    o = Image.new("RGBA", (W, H), (*col, 0)); o.putalpha(glow); e = Image.new("RGBA", (W, H), (*[min(255, int(x * .6 + 90)) for x in col], 0)); e.putalpha(rim.point(lambda v: int(v * .9))); o.alpha_composite(e); o.alpha_composite(can); o.save(out / f"{i}.png", optimize=True)
