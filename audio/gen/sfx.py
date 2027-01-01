"""Renders every sound effect: python3 sfx.py [name prefix ...]   (no names: all)"""
import sys, os, zlib as _z
import synth as S
from synth import *
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sfx')
R = lambda a, b: float(S.rng.uniform(a, b))
# ------------------------------------------------ building blocks
def mix(*parts, n=None):              # parts: (sound, gain, start seconds)
    parts = [(p[0], p[1], p[2] if len(p) > 2 else 0.0) if isinstance(p, tuple) else (p, 1.0, 0.0) for p in parts]
    L = max(len(x) + secs(s) for x, _, s in parts); two = any(x.ndim == 2 for x, _, _ in parts); o = np.zeros((L, 2) if two else L, F)
    for x, g, s in parts:
        k = max(2, len(x) // 20); x = fade(x, .00005, .003 if np.abs(x[-k:]).max() > .3 * np.abs(x).max() else min(.035, len(x) / SR * .25)); i = secs(s); o[i:i + len(x)] += (ste(x) if two else x) * g
    return o
def zap(a, b, tau, d, kind='fm', idx=3.0, ratio=1.5, itau=None, dec=None):
    n = secs(d); f = drop(a, b, tau, n); ph = cyc(f); e = expd(n, dec or d / 4)
    if kind == 'fm': x = np.sin(2 * np.pi * ph + idx * expd(n, itau or d / 5) * np.sin(2 * np.pi * ph * ratio)).astype(F)
    elif kind == 'saw': x = saw(ph, f / SR)
    elif kind == 'sq': x = pulse(ph, f / SR, 0.5) * 1.4
    else: x = sine(ph)
    return x * e
def nz(d, a, b, dec=None, att=0.0005, o=2):
    n = secs(d); return bp1(white(n) * 2, a, b, o) * expd(n, dec or d / 4, att)
def nsweep(d, f0, f1, q=2.0, env=None, mode='bp', curve=1.0):      # noise through a moving filter
    n = secs(d); u = np.linspace(0, 1, n) ** curve; x = svf(white(n) * 2, f0 * (f1 / f0) ** u, q, mode); return x * (hump(n) if env is None else env)
def hump(n, peak=0.4, p=1.5):
    u = np.linspace(0, 1, n); return (np.where(u < peak, (u / peak), (1 - u) / (1 - peak)) ** p).astype(F)
def thump(a=160, b=45, tau=0.03, d=0.25, dec=None, g=1.6): return np.tanh(zap(a, b, tau, d, 'sin', dec=dec or d / 3.5) * g)
def click(f=3000, d=0.006): return nz(d, f * 0.5, min(f * 2.5, 18000), d / 4, 0.00005)
def bell(fs, d, tau, det=0.004):      # inharmonic ring; fs: list of (Hz, gain, decay scale)
    n = secs(d); t = tt(n); o = np.zeros(n, F)
    for f, g, k in fs: o += g * (np.sin(2 * np.pi * f * t + R(0, 6)) + 0.5 * np.sin(2 * np.pi * f * (1 + det) * t)).astype(F) * np.exp(-t / (tau * k))
    return o * np.minimum(1, t / 0.0008)
def metal(f, d, tau, n=9, spread=3.5): return bell([(f * (1 + spread * (i / n) ** 1.3 + R(-.04, .04)), 1 / (1 + i * 0.35), 1 / (1 + i * 0.3)) for i in range(n)], d, tau)
def crackle(d, rate=90, a=1500, b=12000, dec=None, shape_=None):    # random sparks
    n = secs(d); o = np.zeros(n, F); k = S.rng.poisson(rate * d) + 3
    for _ in range(k):
        i = int(n * S.rng.random() ** 1.5); m = min(n - i, secs(R(0.001, 0.008))); o[i:i + m] += S.rng.choice([-1, 1]) * R(0.3, 1) * np.exp(-np.arange(m) / (m / 4)) * (S.rng.standard_normal(m) * .5 + .5)
    return bp1(o, a, b, 1) * (expd(n, dec) if dec else 1) * 2.0
def glass(d=0.6, k=14, lo=2200, hi=9000):
    o = np.zeros(secs(d), F)
    for _ in range(k):
        i = secs(S.rng.random() ** 2 * d * 0.55); m = min(len(o) - i, secs(R(0.05, 0.25))); f = R(lo, hi); t = tt(m); o[i:i + m] += R(.2, 1) * (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 1.47 * t)) * np.exp(-t / R(.01, .07))
    return o * 0.4
def growl(f, d, vowels, rate=27, rough=0.5, e=None):      # monster voice: f and vowels are curves over time
    n = secs(d); u = np.linspace(0, 1, n); ff = np.interp(u, np.linspace(0, 1, len(f)), f); w = np.convolve(white(n), np.ones(400) / 400, 'same') * 20
    ff = ff * (1 + 0.05 * w); ph = cyc(ff); sub = np.sin(2 * np.pi * np.cumsum(np.full(n, rate) * (1 + w)) / SR)
    x = (saw(ph, ff / SR) + saw(ph * 1.006 + .3, ff / SR) + 0.7 * saw(ph * 0.5, ff / SR)) * (1 - rough * 0.5 + rough * 0.5 * sub) + white(n) * rough * 1.2
    return formant(x.astype(F), vowels) * (e if e is not None else hump(n, 0.15, 0.7))
VOW = {'a': (730, 1090, 2440), 'e': (530, 1840, 2480), 'i': (270, 2290, 3010), 'o': (570, 840, 2410), 'u': (300, 870, 2240), 'r': (490, 1350, 1690), 'w': (250, 600, 2100)}
def formant(x, vowels, q=7, gains=(1, .7, .4), shift=1.0):
    n = len(x); u = np.linspace(0, 1, n); k = np.linspace(0, 1, len(vowels)); V = np.array([VOW[v] for v in vowels], float) * shift
    fc = np.stack([np.interp(u, k, V[:, i]) for i in range(3)]); y = svf(np.stack([x] * 3), fc, q, 'bp'); return (y * np.array(gains)[:, None]).sum(0).astype(F) / q * 3
def sub(f0, f1, d, e=None): n = secs(d); return sine(cyc(np.linspace(f0, f1, n))) * (hump(n) if e is None else e)
def riser(d, a, b, kind='saw', p=2.0, n_=3):
    n = secs(d); u = np.linspace(0, 1, n); f = a * (b / a) ** (u ** 1.3); o = np.zeros(n, F)
    for i in range(n_): ff = f * (1 + 0.007 * (i - n_ / 2 + .5)); o += saw(cyc(ff) + R(0, 1), ff / SR) if kind == 'saw' else np.sin(2 * np.pi * cyc(ff) + 2 * np.sin(4 * np.pi * cyc(ff))).astype(F)
    return o / n_ * (u ** p).astype(F)
def whoosh(d, lo, hi, pk=0.35, q=1.5):    # up and down like something that flies past
    n = secs(d); h = hump(n, pk, 1.0); return svf(white(n) * 2, lo * (hi / lo) ** h, q, 'bp') * h ** 1.3
def dirt(x, g=2.5): return shape(pad0(x), lambda y: np.tanh(y * g), 2)[:len(x)] / np.tanh(g) 
def pad0(x): return np.concatenate([x, np.zeros((2048,) + x.shape[1:], F)])
def boomy(d=1.0, size=1.0):
    n = secs(d); body = svf(white(n) * 2, 120 + 5000 * np.exp(-tt(n) / (0.05 * size)) + 300 * np.exp(-tt(n) / (.3 * size)), 0.7) * expd(n, 0.16 * size)
    return mix((thump(190 / size ** .4, 34, 0.045 * size, min(d, .7 * size), g=2.4), 1.1), (dirt(body * 2, 2.5), .8), (click(2500, .01), .7), (nz(d, 30, 140, .2 * size), .7))
_ir = {}
def room(x, size=0.5, amt=0.25, tail=None, bright=7000, lo=1.0):
    k = (size, bright, lo)
    if k not in _ir: st = S.rng; S.seed(99); _ir[k] = ir(size, lo, 0.45, 0.008, 1.2, bright); S.rng = st
    x = ste(x); w = conv(x, _ir[k], loop=False) * amt * 0.35; w[:len(x)] += x; return w[:len(x) + secs(tail if tail is not None else size * .8)]
def sides(x, ms=9, g=0.35):           # cheap stereo from mono, keeps the low end in the middle
    d = secs(ms / 1000); y = hp1(x, 400); a = np.concatenate([np.zeros(d, F), y])[:len(x)] * g; return np.stack([x + a, x - a], 1)
def arp(ms, d, step, dec, kind='sq', f=6000):    # notes in semitones from C5
    o = []
    for i, m in enumerate(ms):
        h = mtof(72 + m); n = secs(d); t = cyc(h, n); x = (pulse(t, h / SR) * .6 + sine(t) * .6 + .25 * sine(t * 2.0)) if kind == 'sq' else (np.sin(2 * np.pi * t + 1.6 * expd(n, dec * .4) * np.sin(4 * np.pi * t)).astype(F) if kind == 'fm' else saw(t, h / SR) * .5 + saw(t * 1.006 + .3, h / SR) * .5)
        o.append((x * expd(n, dec, .002), 1.0, i * step))
    return lp1(mix(*o), f)
def rev(x): return x[::-1].copy()
def glitch(d, k=10):                  # random digital pieces
    o = np.zeros(secs(d), F); p = 0
    while p < len(o) - 400:
        m = secs(R(.008, .035)); f = 2 ** R(6.5, 12.5); c = S.rng.integers(4); s = zap(f, f * R(.3, 2), .02, m / SR, ['fm', 'sq', 'saw', 'sin'][c], R(1, 8), R(.5, 4), dec=m / SR) if c < 4 else 0
        s = fade(s, .0005, .002); m = min(len(s), len(o) - p); o[p:p + m] += s[:m] * R(.4, 1); p += m
    return crush(o, 5, 3) 
# ------------------------------------------------ the library: name -> (variations, function of v)
L = {}
def sfx(name, k=3):
    def w(fn): L[name] = (k, fn); return fn
    return w
@sfx('pulse', 5)
def _(v): return room(sides(dirt(mix((zap(2300 + 150 * v, 210, .022, .15, idx=4, ratio=1.41, dec=.04), .9), (zap(900, 110, .02, .12, 'sq', dec=.03), .5), (thump(260, 70, .018, .12), .9), (click(4200), .9), (nz(.06, 2500, 11000, .012), .5)), 2)), .3, .25)
@sfx('pulse_alt', 3)
def _(v): return room(sides(dirt(mix((zap(3200, 90, .07, .5, idx=6, ratio=.5 + .02 * v, dec=.14), 1), (zap(1600, 60, .06, .4, 'saw', dec=.1), .6), (boomy(.5, .6), .9), (click(3500), 1)), 2.4)), .7, .35)
@sfx('shatter', 4)
def _(v): return room(sides(dirt(mix((boomy(.5, .62), 1.1), (nz(.2, 700, 9000, .035), 1.1), (zap(700, 60, .03, .25, 'saw', dec=.05), .7), (glass(.5, 16), .55, .012), (click(2600, .012), 1.2)), 2.6)), .5, .3)
@sfx('shatter_alt', 3)
def _(v): return room(sides(dirt(mix((boomy(.8, .9), 1.1), (glass(.9, 34, 1500, 8000), .8, .01), (nz(.4, 500, 8000, .07), .9), (zap(1400, 50, .05, .4, 'sq', dec=.1), .5), (rev(nz(.1, 3000, 9000, .03)), .4)), 2.6)), .9, .35)
@sfx('rail', 3)
def _(v): return room(sides(dirt(mix((click(5000, .012), 1.4), (nz(.5, 1200, 14000, .05), 1.0), (thump(330, 38, .03, .6, g=2.6), 1.2), (zap(5200, 130, .1, .9, 'saw', dec=.22), .5), (zap(1900, 65, .16, 1.1, idx=7, ratio=2.01, dec=.3), .6), (crackle(.9, 60, dec=.3), .5)), 2.4)), 1.4, .45)
@sfx('rail_alt', 2)
def _(v): return room(sides(dirt(mix((boomy(1.1, 1.2), 1.1), (zap(7000, 50, .2, 1.3, idx=9, ratio=1.007, dec=.35), .8), (nz(.7, 900, 14000, .1), .9), (crackle(1.2, 120, dec=.4), .6)), 2.6)), 1.8, .5)
@sfx('rail_charge', 2)
def _(v): return sides(mix((riser(.9, 110, 1760, 'fm', 1.2), .7), (riser(.9, 220, 3520, 'saw', 2), .3), (crackle(.9, 120) * np.linspace(0, 1, secs(.9), dtype=F), .5)))
@sfx('singularity', 3)
def _(v): return room(sides(dirt(mix((rev(nz(.16, 200, 3000, .05)), .7), (zap(70, 420, .25, .8, 'saw', dec=.2), .35, .1), (thump(120, 27, .12, .9, g=2.5), 1.3, .12), (zap(900, 55, .2, .8, idx=8, ratio=.51, dec=.25), .6, .12), (nsweep(.7, 2500, 90, 3), .8, .1)), 2)), 1.5, .45)
@sfx('singularity_alt', 2)
def _(v): return room(sides(dirt(mix((rev(boomy(.6, .7)), .8), (boomy(1.2, 1.5), 1.1, .55), (zap(50, 900, .4, 1.0, idx=6, ratio=1.5, dec=.4), .5, .55), (glass(1.0, 20, 800, 4000), .3, .55)), 2.2)), 2.0, .5)
@sfx('singularity_charge', 2)
def _(v): return sides(mix((riser(1.0, 40, 160, 'saw', 1), .8), (nsweep(1.0, 100, 2400, 4, np.linspace(0, 1, secs(1.0), dtype=F) ** 2), .8), (sub(30, 60, 1.0), .7)))
@sfx('saw', 4)
def _(v): return room(sides(dirt(mix((metal(780 + 40 * v, .55, .12), .5), (zap(1500, 300, .05, .3, 'saw', dec=.06), .6), (thump(220, 60, .02, .16), .9), (whoosh(.35, 600, 5000, .15), .9), (click(5000), 1)), 2)), .5, .3)
@sfx('saw_alt', 3)
def _(v):
    n = secs(.8); t = tt(n); am = (.5 + .5 * np.sign(np.sin(2 * np.pi * (34 * t - 14 * t * t)))).astype(F); return room(sides(dirt(mix((metal(520, .9, .3), .5), (zap(340, 900, .2, .8, 'saw', dec=.3) * am, .8), (boomy(.5, .6), .8), (nz(.5, 3000, 12000, .12) , .5)), 2.4)), .8, .35)
@sfx('arc', 5)
def _(v): n = secs(.17); return room(sides(dirt(mix((crackle(.17, 330, 900, 13000), 1.1), (pulse(cyc(95 * (1 + .5 * np.repeat(S.rng.random(n // 300 + 1), 300)[:n])), .003, .2) * expd(n, .06), .8), (zap(4200, 1200, .03, .1, idx=9, ratio=3.3), .4), (click(3500), .8)), 3)), .3, .25)
@sfx('arc_alt', 3)
def _(v): return room(sides(dirt(mix((click(3000, .014), 1.4), (crackle(1.0, 260, 500, 13000, .25), 1.1), (boomy(.8, 1.0), .9), (nz(.8, 400, 9000, .12), .8), (zap(3800, 80, .08, .5, 'saw', dec=.1), .5)), 3)), 1.5, .45)
@sfx('swarm', 5)
def _(v): return room(sides(dirt(mix((whoosh(.38, 500, 4200 + 400 * v, .2, 2.5), 1.1), (zap(420, 1500 + 120 * v, .12, .3, idx=2, ratio=2, dec=.08), .4), (thump(200, 80, .02, .1), .8), (click(2500), .8)), 1.8)), .5, .3)
@sfx('swarm_alt', 2)
def _(v): return room(sides(dirt(mix(*[(whoosh(.4, 400, R(3000, 7000), .15, 2.5), .7, i * .045) for i in range(8)], *[(thump(210, 80, .02, .1), .7, i * .045) for i in range(8)], (boomy(.5, .6), .7)), 2)), .8, .35)
@sfx('sun', 4)
def _(v): return room(sides(dirt(mix((nsweep(.5, 3200, 240, 1, expd(secs(.5), .11), 'lp'), 1.3), (thump(150, 42, .05, .35), 1.1), (zap(620, 90, .08, .4, 'saw', dec=.1), .6), (crackle(.5, 70, 800, 7000, .2), .7)), 2.4)), .7, .35)
@sfx('sun_alt', 3)
def _(v): return room(sides(dirt(mix((rev(nz(.18, 300, 4000, .05)), .7), (boomy(1.3, 1.5), 1.2, .15), (nsweep(1.2, 5000, 150, 1, expd(secs(1.2), .3), 'lp'), 1, .15), (crackle(1.3, 70, 600, 7000, .4), .8, .15)), 2.4)), 1.6, .45)
@sfx('sun_charge', 2)
def _(v): return sides(mix((riser(1.0, 80, 640, 'saw', 1.2), .5), (nsweep(1.0, 200, 5000, 1.5, np.linspace(0, 1, secs(1.0), dtype=F) ** 1.5), 1), (crackle(1.0, 60), .3)))
@sfx('blade', 5)
def _(v): return room(sides(mix((whoosh(.24, 700, 7500 + 500 * v, .3, 1.8), 1.3), (metal(2100 + 170 * v, .5, .1, 7), .32, .03), (zap(900, 240, .06, .2, 'saw', dec=.05), .35), (thump(180, 70, .03, .12), .5, .02))), .4, .3)
@sfx('blade_alt', 3)
def _(v): return room(sides(dirt(mix((whoosh(.5, 300, 6000, .25, 1.6), 1.4), (metal(1300, .9, .25, 9), .4, .06), (zap(2600, 70, .1, .6, idx=5, ratio=1.01, dec=.15), .7, .05), (boomy(.5, .7), .7, .05)), 1.8)), .9, .35)
@sfx('chaos', 7)
def _(v):
    a = [lambda: zap(R(1500, 5000), R(50, 200), R(.02, .08), .3, 'fm', R(3, 12), R(.3, 4), dec=.07), lambda: glitch(.2), lambda: zap(80, R(900, 3000), .1, .25, 'sq', dec=.08), lambda: metal(R(300, 1500), .4, .1), lambda: growl([R(80, 300), R(60, 500)], .25, S.rng.choice(list('aeiou'), 3))]
    i = S.rng.permutation(5); return room(sides(dirt(mix((a[i[0]](), 1), (a[i[1]](), .8, .01), (thump(240, 50, .03, .25), 1), (click(R(2000, 6000)), 1)), 2.5)), .5, .35)
@sfx('chaos_alt', 4)
def _(v): return room(sides(dirt(mix((glitch(.6), .9), (boomy(.9, 1.1), 1), (growl([300, 60, 500, 40], .7, 'aiou'), .8), (zap(6000, 40, .15, .8, idx=12, ratio=R(.5, 3), dec=.2), .7)), 2.6)), 1.2, .45)
@sfx('chaos_charge', 2)
def _(v): u = np.linspace(.1, 1, secs(.9), dtype=F); return sides(mix((glitch(.9) * u[:secs(.9)], .7), (riser(.9, 60, 2400, 'fm', 1.5), .6)))
@sfx('overheat', 2)
def _(v): return room(sides(dirt(mix((nsweep(.9, 7000, 1500, 1, expd(secs(.9), .3), 'hp'), .7), (arp([6, 0, 6, 0], .09, .09, .05, 'sq', 5000), .7), (zap(900, 60, .2, .6, 'saw', dec=.2), .7), (crackle(.8, 60), .4)), 1.8)), .5, .25)
@sfx('evolve', 1)
def _(v): return room(sides(mix((riser(.5, 130, 1046, 'saw', 1.2), .5), (arp([0, 7, 12, 19, 24], .9, .05, .3, 'saw', 9000), .6, .45), (arp([24, 31, 36], .9, .06, .4, 'fm'), .35, .6), (boomy(.9, 1.1), .9, .48), (glass(.9, 20, 3000, 11000), .3, .5))), 1.8, .5)
@sfx('weapon_swap', 3)
def _(v): return sides(mix((click(2200), .8), (metal(950 + 60 * v, .15, .03, 5), .4), (zap(300, 900, .05, .13, idx=2, ratio=2, dec=.04), .5, .03), (click(3600), 1, .085), (thump(190, 90, .01, .07), .7, .085)))
# ------------------------------------------------ movement
@sfx('jump', 3)
def _(v): return sides(mix((whoosh(.22, 300, 2600, .2), 1), (zap(160, 420, .07, .2, 'sin', dec=.06), .7), (thump(150, 70, .02, .08), .7)))
@sfx('double_jump', 3)
def _(v): return room(sides(mix((whoosh(.32, 500, 6000, .2), 1), (zap(330, 1150, .07, .28, idx=2.5, ratio=2, dec=.08), .7), (thump(210, 60, .03, .14), .9), (glass(.25, 5, 3000, 8000), .25))), .5, .3)
@sfx('land', 4)
def _(v): return mix((thump(130, 52, .02, .14), 1), (nz(.09, 300, 2600, .02), .6), (metal(300 + 20 * v, .1, .02, 5), .15))
@sfx('land_hard', 3)
def _(v): return room(sides(dirt(mix((thump(150, 36, .04, .4, g=2.4), 1.2), (nz(.3, 120, 3500, .05), 1), (metal(210, .4, .09, 8), .3), (crackle(.3, 60, 500, 5000, .09), .4)), 2)), .6, .3)
@sfx('dash', 4)
def _(v): return room(sides(mix((whoosh(.34, 350, 7000, .12, 1.2), 1.5), (zap(1500 + 90 * v, 130, .05, .26, 'saw', dec=.06), .45), (thump(230, 48, .03, .2, g=2), 1), (click(3000), .4))), .6, .35)
@sfx('slide', 3)
def _(v): n = secs(.7); return sides(mix((nsweep(.7, 2600, 900, 1.2, hump(n, .1, .8)), 1), (metal(420, .7, .2, 10) * (S.rng.random(n).astype(F) * .5 + .5), .25), (crackle(.6, 90, 2500, 12000), .5), (nz(.6, 60, 260, .2), .8)))
@sfx('wallrun', 3)
def _(v): n = secs(.6); return sides(mix((zap(220, 440, .2, .6, 'saw', dec=.3) * hump(n, .2), .35), (nsweep(.6, 900, 3800, 2.5, hump(n, .3)), 1), (crackle(.5, 50, 3000, 12000), .4)))
@sfx('walljump', 3)
def _(v): return room(sides(mix((whoosh(.3, 400, 5200, .15), 1.1), (thump(240, 60, .025, .16, g=2), 1), (zap(260, 900, .05, .2, idx=3, ratio=1.5, dec=.06), .6), (click(2200), .7))), .4, .3)
@sfx('grapple_fire', 3)
def _(v): return sides(mix((zap(700, 2600, .06, .22, 'saw', dec=.07), .5), (crackle(.2, 140, 2000, 12000), .4), (thump(260, 90, .015, .1), 1), (click(3800), 1), (whoosh(.25, 1200, 7000, .3, 3), .8)))
@sfx('grapple_hit', 3)
def _(v): return room(sides(dirt(mix((metal(620 + 50 * v, .5, .1), .7), (thump(200, 70, .02, .14), 1), (zap(2400, 500, .04, .2, idx=4, ratio=1.5), .5), (click(4200), 1.2)), 1.8)), .6, .35)
@sfx('slam', 3)
def _(v): return room(sides(dirt(mix((boomy(1.2, 1.35), 1.3), (thump(110, 26, .09, 1.0, g=3), 1), (crackle(1.0, 90, 300, 6000, .3), .7), (zap(700, 40, .07, .5, 'saw', dec=.12), .6)), 2.6)), 1.3, .4)
@sfx('punch', 3)
def _(v): return sides(mix((whoosh(.19, 300, 3200, .35), 1.3), (thump(140, 80, .03, .09), .5)))
@sfx('punch_hit', 4)
def _(v): return room(sides(dirt(mix((thump(210, 42, .028, .3, g=2.8), 1.3), (nz(.12, 400, 5000, .022), 1.2), (click(1800, .012), 1.2), (zap(500, 70, .03, .18, 'sq', dec=.04), .5)), 3)), .5, .3)
@sfx('parry', 3)
def _(v): return room(sides(mix((bell([(1318, 1, 1), (1976, .8, .8), (2637, .6, .7), (3951, .5, .5), (5274, .3, .4)], 1.2, .3), .6), (metal(1750, .8, .18), .4), (boomy(.5, .7), .8), (click(5000, .01), 1.4), (nsweep(.5, 1000, 9000, 2), .5))), 1.4, .5)
@sfx('focus_on', 1)
def _(v): return room(sides(mix((zap(900, 60, .25, 1.0, idx=3, ratio=.5, dec=.4), .8), (nsweep(.9, 7000, 180, 2), 1), (sub(70, 35, 1.0), .9))), 1.5, .5)
@sfx('focus_off', 1)
def _(v): return room(sides(mix((riser(.35, 80, 900, 'fm', .8), .7), (nsweep(.4, 200, 7000, 1.5), .9), (thump(150, 60, .03, .15), .6, .33))), .7, .35)
@sfx('hurt', 4)
def _(v): return sides(dirt(mix((thump(240, 55, .04, .3, g=2.6), 1.2), (zap(700, 90, .05, .25, 'sq', dec=.06), .7), (nz(.15, 500, 5000, .03), 1), (glitch(.14), .5, .02)), 3))
@sfx('heal', 2)
def _(v): return room(sides(mix((arp([0, 4, 7, 12], .5, .055, .14, 'fm', 7000), .6), (nsweep(.6, 1500, 8000, 3), .3))), 1, .45)
@sfx('shield_break', 2)
def _(v): return room(sides(dirt(mix((glass(1.0, 46, 1400, 9000), 1), (boomy(.5, .7), .8), (zap(2400, 120, .1, .6, 'saw', dec=.14), .5), (click(4000, .01), 1)), 1.8)), 1.1, .4)
@sfx('revive', 1)
def _(v): return room(sides(mix((rev(boomy(1.0, 1.2)), .8), (boomy(1.3, 1.5), 1, .98), (arp([-12, 0, 7, 12, 19, 24], 1.6, .03, .6, 'saw', 8000), .6, .98), (riser(1.0, 55, 880, 'saw', 2), .5))), 2.4, .6)
@sfx('step', 6)
def _(v): return mix((thump(140, 75, .01, .05), .8), (nz(.05, 700, 5000, .01), .7), (metal(700 + 60 * v, .06, .012, 4), .12))
# ------------------------------------------------ enemies
@sfx('enemy_shoot', 5)
def _(v): return dirt(mix((zap(760 - 40 * v, 130, .05, .26, idx=5, ratio=.75, dec=.07), 1), (thump(190, 70, .02, .12), .8), (nz(.08, 800, 5000, .018), .5)), 2)
@sfx('enemy_charge', 3)
def _(v): return mix((riser(.7, 90, 520, 'fm', 1), .8), (crackle(.7, 70), .3), (riser(.7, 180, 1040, 'saw', 2), .3))
@sfx('enemy_leap', 3)
def _(v): return mix((growl([180, 420, 260], .38, 'uai'), 1), (whoosh(.35, 300, 3000, .3), .8))
@sfx('enemy_spawn', 4)
def _(v): return mix((rev(nz(.3, 300, 6000, .09)), .6), (zap(60, 700, .15, .5, idx=6, ratio=1.5, dec=.13), .8, .22), (thump(170, 45, .04, .3), 1, .28), (crackle(.5, 60, dec=.15), .5, .28))
@sfx('enemy_die', 6)
def _(v): return dirt(mix((thump(230, 48, .035, .28, g=2.4), 1), (nz(.3, 300, 7000, .05), .9), (zap(R(700, 1300), 60, .05, .35, 'saw', dec=.07), .7), (glitch(.22), .5, .02), (glass(.4, 9, 1800, 7000), .35, .02)), 2.4)
@sfx('enemy_die_big', 3)
def _(v): return room(sides(dirt(mix((boomy(1.1, 1.3), 1.1), (growl([190, 110, 45], .9, 'aou'), .8), (glitch(.6), .4, .08), (glass(.9, 20, 900, 5000), .4, .03), (zap(900, 35, .15, .9, 'saw', dec=.2), .6)), 2.6)), 1.2, .35)
@sfx('laser_sight', 2)
def _(v): n = secs(.6); return sine(cyc(np.linspace(1400, 2100, n))) * (.5 + .5 * np.sign(np.sin(2 * np.pi * np.cumsum(np.linspace(8, 30, n)) / SR))).astype(F) * hump(n, .8, .5)
@sfx('shield_hit', 4)
def _(v): return mix((bell([(900 + 70 * v, 1, 1), (1430, .6, .8), (2310, .5, .6), (3700, .3, .4)], .35, .07), .7), (click(3500), .8), (zap(1800, 700, .03, .15, idx=3, ratio=2.3), .5))
@sfx('explode_small', 5)
def _(v): return sides(dirt(mix((boomy(.55, .65), 1.2), (crackle(.5, 70, 700, 8000, .13), .5)), 2.5))
@sfx('explode_big', 4)
def _(v): return room(sides(dirt(mix((boomy(1.5, 1.7), 1.3), (thump(95, 25, .1, 1.1, g=3), 1), (crackle(1.4, 80, 300, 7000, .45), .7), (nz(1.3, 150, 2500, .28), .7)), 2.8)), 1.8, .4)
@sfx('mite_bite', 4)
def _(v): return mix((click(3000), 1), (zap(1700, 500, .015, .06, 'sq', dec=.018), .7), (click(2200), .9, .035))
@sfx('mite_die', 7)
def _(v): return mix((zap(1500 + 180 * v, 260, .018, .1, idx=3, ratio=1.7, dec=.025), .9), (nz(.07, 1200, 9000, .014), .9), (thump(260, 90, .012, .07), .7))
@sfx('teleport', 3)
def _(v): return room(sides(mix((riser(.16, 300, 3000, 'fm', 1), .7), (zap(3500, 120, .06, .4, idx=5, ratio=1.33, dec=.1), .8, .15), (nsweep(.4, 6000, 500, 3), .7, .12), (glitch(.15), .4, .1))), .7, .4)
@sfx('summon', 2)
def _(v): return room(sides(mix((growl([60, 90, 140], .9, 'uoa', 19), 1), (rev(nz(.8, 200, 5000, .25)), .6), (thump(130, 35, .07, .5), 1, .8), (bell([(311, 1, 1), (440, .8, 1), (622, .6, .8)], 1.2, .4), .3, .1))), 1.4, .45)
# ------------------------------------------------ bosses
def roar(f, d, vs, v): return dirt(mix((growl(f, d, vs, 23, .7), 1.2), (growl([x * .5 for x in f], d, vs, 17, .5), 1), (nsweep(d, 400, 1400, 1.5, hump(secs(d), .2, .8)), .6), (sub(f[0] * .5, 32, d, hump(secs(d), .15, .6)), .9)), 2.8)
@sfx('boss_roar', 4)
def _(v): return room(sides(roar([[90, 170, 130, 60], [140, 95, 180, 50], [60, 220, 190, 70], [110, 80, 70, 40]][v], 2.0, ['oaau', 'aeau', 'uaio', 'raou'][v], v)), 2.6, .5)
@sfx('boss_charge', 2)
def _(v): return room(sides(dirt(mix((riser(1.5, 45, 700, 'saw', 1.3, 5), .8), (nsweep(1.5, 150, 6000, 2, np.linspace(0, 1, secs(1.5), dtype=F) ** 2), .9), (crackle(1.5, 90) * np.linspace(0, 1, secs(1.5), dtype=F), .5), (sub(30, 75, 1.5), .8)), 1.8)), 1, .3)
def beam(d, f): n = secs(d); ff = np.full(n, f) * (1 + .01 * np.sin(2 * np.pi * 6 * tt(n))); x = sum(saw(cyc(ff * k) + R(0, 1), ff * k / SR) for k in (1, 1.008, .992, 2.01, .5)); e = adsr(n, .01, .3, .75, .25); return dirt(svf(x, 2600 + 1800 * np.sin(2 * np.pi * 11 * tt(n)), 2.5) * e * .7 + bp1(white(n), 2500, 9000) * e * .5, 2.6)
@sfx('boss_laser', 3)
def _(v): return room(sides(mix((beam(.9, 92 + 9 * v), 1), (zap(4800, 90, .07, .5, idx=6, ratio=1.5), .8), (boomy(.6, .9), .8))), 1.2, .35)
@sfx('boss_beam', 2)
def _(v): return room(sides(mix((beam(2.2, 65 + 8 * v), 1.2), (beam(2.2, 131 + 16 * v), .5), (boomy(1, 1.4), .8), (crackle(2.2, 70), .5))), 1.5, .35)
@sfx('boss_slam', 3)
def _(v): return room(sides(dirt(mix((boomy(1.8, 2.1), 1.4), (thump(85, 22, .14, 1.5, g=3.4), 1.1), (metal(90, 1.5, .4, 14, 9), .5), (crackle(1.6, 90, 200, 5000, .5), .7)), 3)), 2.4, .45)
@sfx('boss_hurt', 4)
def _(v): return room(sides(mix((roar([200 + 30 * v, 120], .5, 'ao', v), 1), (metal(330, .6, .15), .4), (boomy(.5, .8), .7))), .9, .35)
@sfx('boss_phase', 2)
def _(v): return room(sides(mix((rev(boomy(.9, 1.2)), .8), (boomy(2.0, 2.2), 1.2, .88), (roar([70, 210, 180, 40], 1.9, 'uaao', v), 1, .88), (glass(1.2, 30, 800, 6000), .4, .9))), 2.8, .5)
@sfx('boss_die', 2)
def _(v):
    p = [(roar([180, 230, 120, 30], 2.8, 'aaou', v), 1.0, 0)] + [(boomy(.8, 1.0), .7, t) for t in (.25, .62, .9, 1.25, 1.5, 1.7, 1.86)] + [(rev(nz(1.0, 200, 8000, .3)), .9, 1.1), (boomy(2.6, 2.8), 1.6, 2.1), (thump(80, 20, .3, 2.4, g=3.5), 1.3, 2.1), (glass(2.0, 60, 700, 9000), .6, 2.12), (crackle(2.6, 70, 200, 7000, .9), .8, 2.1)]; return room(sides(dirt(mix(*p), 2)), 3.2, .5)
@sfx('boss_eye', 2)
def _(v): return room(sides(mix((bell([(466, 1, 1), (659, .9, 1), (932, .7, .8), (1318, .6, .6), (1865, .3, .5)], 1.5, .45), .6), (growl([300, 520, 410], .8, 'iui', 31), .6), (nsweep(.5, 800, 6000, 5), .6))), 1.6, .5)
# ------------------------------------------------ world
@sfx('jump_pad', 3)
def _(v): return room(sides(mix((zap(110, 1300, .13, .5, idx=3, ratio=1, dec=.16), .9), (thump(190, 45, .04, .3, g=2.3), 1.1), (whoosh(.5, 300, 6000, .25), .9))), .7, .35)
@sfx('boost', 3)
def _(v): return room(sides(mix((riser(.3, 200, 1400, 'saw', .6), .5), (whoosh(.55, 500, 8000, .2, 1.3), 1.3), (thump(200, 50, .04, .25), .9))), .7, .35)
@sfx('portal_open', 1)
def _(v): return room(sides(mix((riser(1.0, 55, 440, 'fm', 1), .7), (arp([0, 7, 14, 19, 24], 1.4, .09, .5, 'saw', 7000), .45, .9), (boomy(1.2, 1.5), .9, .95), (nsweep(1.7, 300, 5000, 3), .8))), 2.4, .55)
@sfx('portal_enter', 1)
def _(v): n = secs(1.3); return room(sides(mix((whoosh(1.3, 150, 9000, .5, 1.2), 1.4), (zap(2500, 50, .3, 1.3, idx=7, ratio=1.01, dec=.4), .6), (sub(90, 30, 1.3), 1), (riser(.6, 100, 2000, 'saw', 1.5), .5))), 1.8, .5)
@sfx('event_warn', 1)
def _(v): return room(sides(dirt(mix(*[(zap(466, 440, .3, .38, 'saw', dec=.5), .6, i * .42) for i in range(3)], *[(zap(233, 220, .3, .38, 'sq', dec=.5), .7, i * .42) for i in range(3)], *[(thump(150, 45, .04, .3), .8, i * .42) for i in range(3)]), 2)), 1.4, .45)
@sfx('gravity_flip', 1)
def _(v): a = mix((sub(140, 28, .9, hump(secs(.9), .6, .7)), 1.2), (nsweep(.9, 4000, 120, 3), 1), (zap(1800, 60, .3, .9, idx=5, ratio=1.5, dec=.4), .5)); return room(sides(mix((a, 1), (boomy(.9, 1.4), 1, .85), (rev(a)[:secs(.6)], .6, .88))), 1.8, .5)
@sfx('meteor', 3)
def _(v): return room(sides(dirt(mix((nsweep(1.0, 3500, 300, 3, np.linspace(.05, 1, secs(1.0), dtype=F) ** 2), 1), (zap(1800, 300, .5, 1.0, 'sin', dec=1) * np.linspace(0, 1, secs(1.0), dtype=F), .3), (boomy(1.5, 1.8), 1.4, .98), (crackle(1.3, 90, 300, 6000, .4), .7, .98)), 2.4)), 1.6, .4)
@sfx('collapse', 2)
def _(v): return room(sides(dirt(mix((nz(2.0, 30, 500, .7), 1.2), *[(boomy(.7, R(.7, 1.3)), R(.4, .9), R(0, 1.3)) for _ in range(7)], (metal(70, 2, .7, 16, 12), .5), (crackle(2, 120, 200, 4000, .8), .8)), 2.2)), 1.8, .4)
@sfx('laser_hum', 2)
def _(v): n = secs(1.4); x = sum(saw(cyc(f, n, R(0, 1)), f / SR) for f in (110, 110.7, 164.8, 220.4)); return lp1(x * .3, 1400) * (.75 + .25 * np.sin(2 * np.pi * 7.1 * tt(n))).astype(F) * hump(n, .35, .6)
@sfx('glass', 4)
def _(v): return sides(mix((glass(.7, 26, 1800, 10000), 1), (click(5000, .01), 1), (nz(.15, 3000, 14000, .03), .6)))
# ------------------------------------------------ interface. C minor colours
@sfx('ui_hover', 3)
def _(v): return sides(mix((zap(1800 + 120 * v, 2100, .01, .045, 'sin', dec=.012), .8), (click(6000, .003), .4)))
@sfx('ui_click', 2)
def _(v): return sides(mix((arp([12, 19], .12, .03, .03, 'sq', 7000), .7), (thump(220, 90, .012, .07), 1), (click(3500), .8)))
@sfx('ui_back', 2)
def _(v): return sides(mix((arp([12, 5], .12, .035, .03, 'sq', 5000), .7), (thump(180, 70, .012, .07), .9)))
@sfx('ui_buy', 1)
def _(v): return room(sides(mix((arp([0, 7, 12, 16, 24], .4, .04, .1, 'fm', 9000), .7), (metal(3100, .4, .08, 6), .25, .05), (thump(170, 55, .03, .2), 1))), .9, .4)
@sfx('ui_deny', 1)
def _(v): return sides(dirt(mix((zap(155, 147, .1, .12, 'sq', dec=.09), 1), (zap(116, 104, .1, .2, 'sq', dec=.09), 1, .11)), 2))
@sfx('ui_open', 1)
def _(v): return room(sides(mix((nsweep(.4, 400, 6000, 2), .8), (arp([0, 7, 12], .5, .04, .12, 'saw', 5000), .4, .04), (thump(140, 45, .04, .2), .9))), .8, .35)
@sfx('card_common', 2)
def _(v): return room(sides(mix((arp([0, 7], .4, .05, .1, 'fm'), .7), (whoosh(.2, 800, 5000, .3), .6), (thump(180, 70, .02, .1), .8))), .6, .35)
@sfx('card_rare', 2)
def _(v): return room(sides(mix((arp([0, 7, 12, 15, 19], .7, .05, .2, 'fm', 9000), .7), (whoosh(.4, 600, 8000, .4), .6), (thump(170, 50, .04, .25), 1), (glass(.5, 10, 4000, 11000), .2, .1))), 1.3, .45)
@sfx('card_legendary', 1)
def _(v): return room(sides(mix((riser(.35, 260, 1046, 'saw', 1), .4), (arp([-12, 0, 4, 7, 12, 16, 19, 24, 28], 1.5, .035, .5, 'saw', 9000), .6, .32), (arp([24, 28, 31, 36], 1.2, .09, .35, 'fm', 11000), .4, .5), (boomy(1.3, 1.5), 1, .32), (glass(1.2, 26, 4000, 12000), .25, .35))), 2.4, .6)
@sfx('card_corrupt', 1)
def _(v): return room(sides(dirt(mix((growl([70, 110, 52], 1.1, 'uao', 21), 1), (arp([0, 1, 6, 13], 1.0, .07, .3, 'saw', 3500), .6), (glitch(.5), .4, .1), (boomy(.9, 1.3), .9)), 2)), 1.8, .5)
@sfx('reroll', 2)
def _(v): return sides(mix(*[(arp([S.rng.choice([0, 3, 5, 7, 10, 12, 15, 19])], .1, .1, .03, 'sq', 7000), .6, i * .045) for i in range(8)], (whoosh(.45, 500, 6000, .6), .7), (click(3000), 1, .37), (thump(200, 70, .02, .1), 1, .37)))
@sfx('countdown', 1)
def _(v): return room(sides(mix((arp([0], .25, .1, .07, 'sq', 6000), .8), (thump(160, 60, .02, .12), 1), (click(3000), .7))), .8, .35)
# ------------------------------------------------ feedback
@sfx('hit', 6)
def _(v): return mix((click(4200 + 300 * v, .008), 1.2), (zap(1900 + 90 * v, 650, .008, .045, 'sq', dec=.011), .8), (thump(320, 120, .008, .05), .7))
@sfx('hit_crit', 3)
def _(v): return sides(mix((click(5500, .007), 1.2), (bell([(2093, 1, 1), (3140, .6, .7), (4186, .6, .6), (6279, .3, .4)], .32, .07), .7), (thump(300, 90, .012, .08), .9), (zap(3600, 1400, .01, .06, 'sq', dec=.014), .5)))
@sfx('kill', 5)
def _(v): return sides(dirt(mix((thump(250, 50, .026, .22, g=2.8), 1.2), (click(2600, .012), 1.1), (nz(.14, 900, 8000, .024), .9), (crackle(.2, 90, 1500, 9000, .05), .5)), 2.6))
@sfx('kill_tone', 2)
def _(v): return room(sides(arp([0, 12], .35, .0, .08, 'fm' if v else 'sq', 7000)), .6, .35)
@sfx('pickup_health', 2)
def _(v): return sides(mix((arp([0, 4, 7], .25, .045, .07, 'fm', 8000), .8), (thump(190, 80, .02, .08), .5)))
@sfx('pickup_focus', 2)
def _(v): return sides(mix((arp([7, 14, 19], .25, .035, .06, 'sq', 5000), .6), (nsweep(.25, 1000, 7000, 3), .5)))
@sfx('pickup_credits', 4)
def _(v): return sides(mix((arp([12 + [0, 2, 3, 7][v], 24], .16, .035, .045, 'fm', 10000), .7), (click(6000, .004), .5)))
@sfx('rank_up', 1)
def _(v): return room(sides(mix((arp([0, 7, 12, 19], .6, .04, .2, 'saw', 8000), .7), (boomy(.6, .9), .8), (whoosh(.5, 500, 9000, .3), .7))), 1.2, .45)
@sfx('overdrive_start', 1)
def _(v): return room(sides(dirt(mix((riser(.28, 90, 1400, 'saw', .8, 5), .7), (boomy(1.5, 1.8), 1.3, .26), (arp([-24, -12, 0, 7, 12], 1.5, 0, .6, 'saw', 7000), .7, .26), (growl([110, 260, 220, 90], 1.1, 'uaae', 30), .5, .26), (nsweep(1.3, 9000, 300, 1.5, expd(secs(1.3), .4)), .7, .26)), 2)), 2, .45)
@sfx('overdrive_end', 1)
def _(v): return room(sides(mix((zap(1400, 45, .3, 1.1, 'saw', dec=.4), .6), (nsweep(1.0, 6000, 150, 2), .9), (thump(120, 35, .08, .5), 1))), 1.2, .4)
@sfx('low_health', 1)
def _(v): h = lambda a: lp1(thump(95, 38, .03, .22, g=3.5), 600) * a; return mix((h(1.0), 1), (h(.75), 1, .2))
@sfx('room_clear', 1)          # longer version comes from the stinger, this is the impact under it
def _(v): return room(sides(mix((boomy(1.6, 1.8), 1.2), (glass(1.3, 30, 2000, 10000), .35), (nsweep(1.6, 8000, 200, 1.2, expd(secs(1.6), .5)), .6))), 2.2, .45)
@sfx('wind', 1)                # loop: speed of the player
def _(v): n = secs(4.0); i = np.arange(n); w = S.rng.standard_normal(n).astype(F); x = feq(w, (30, -40), (120, -6), (400, 0), (900, -4), (3000, -14), (12000, -34)); y = feq(S.rng.standard_normal(n).astype(F), (30, -40), (150, -8), (500, 0), (1100, -4), (3500, -14), (12000, -34)); m = (.8 + .2 * np.sin(2 * np.pi * 3 * i / n)).astype(F); return np.stack([x * .8 + y * .5, x * .5 + y * .8], 1) * m[:, None]
# ------------------------------------------------ extras that the weapons and upgrades ask for
def piano(ms, d=1.6):                 # struck strings with stretched overtones
    o = np.zeros(secs(d), F); t = tt(len(o))
    for m in ms:
        f = mtof(m)
        for k in range(1, 9): o += np.sin(2 * np.pi * f * k * (1 + .0004 * k * k) * t + R(0, 6)).astype(F) * np.exp(-t * (1.6 + k * .9)) / k ** 1.1
    return mix((o * .4, 1), (nz(.03, 500, 3000, .006), .5))
@sfx('pickup', 3)
def _(v): return sides(mix((arp([7, 12 + 2 * v], .2, .04, .05, 'fm', 8000), .8), (whoosh(.15, 1500, 7000, .3), .4)))
@sfx('achievement', 1)
def _(v): return room(sides(mix((arp([0, 7, 12, 19, 24], .9, .07, .3, 'fm', 10000), .6), (arp([-12, 0, 7, 14, 19], 1.6, .0, .6, 'saw', 7000), .6, .35), (boomy(1.0, 1.2), .9, .35), (glass(1.0, 20, 4000, 12000), .25, .4))), 1.8, .5)
@sfx('boss_shot', 3)
def _(v): return room(sides(dirt(mix((zap(520, 60, .07, .45, idx=7, ratio=.75, dec=.13), 1), (boomy(.5, .7), .8), (zap(1900, 200, .04, .25, 'saw', dec=.06), .5)), 2.4)), .9, .35)
@sfx('boss_immune', 3)
def _(v): return room(sides(mix((metal(430 + 40 * v, .6, .13, 11, 5), .7), (bell([(1250, 1, 1), (1890, .6, .7)], .4, .08), .4), (click(3000), .8), (thump(260, 110, .015, .1), .6))), .7, .35)
@sfx('zap', 4)
def _(v): return sides(dirt(mix((crackle(.22, 240, 1000, 13000, .06), 1), (zap(3600, 500, .03, .18, idx=8, ratio=2.7, dec=.04), .7), (click(4000), .8)), 2.5))
@sfx('thunder', 3)
def _(v): return room(sides(dirt(mix((click(2500, .02), 1.5), (crackle(.5, 300, 400, 12000, .1), 1.3), (boomy(1.6, 1.8), 1.1, .02), (nz(1.6, 60, 900, .45), 1, .05)), 3)), 1.8, .45)
@sfx('freeze', 3)
def _(v): return room(sides(mix((glass(.6, 30, 3000, 12000), 1), (nsweep(.5, 3000, 9000, 3), .6), (bell([(1760, 1, 1), (2637, .7, 1), (4435, .5, .7)], .8, .18), .35))), 1.0, .45)
@sfx('ghost', 3)
def _(v): return room(sides(mix((growl([420, 640, 380], .8, 'uiu', 9, .1), .8), (nsweep(.8, 900, 3000, 6), .8))), 1.5, .6)
@sfx('glitch', 5)
def _(v): return sides(glitch(.25))
@sfx('graze', 4)
def _(v): return sides(mix((whoosh(.16, 1500, 9000, .4, 2), 1.2), (bell([(3136, 1, 1), (4699, .5, .7)], .15, .03), .35, .05)))
@sfx('laser', 4)
def _(v): return room(sides(dirt(mix((zap(2800, 420, .06, .3, 'saw', dec=.08), .8), (zap(1400, 200, .06, .3, idx=4, ratio=2.02, dec=.08), .8), (thump(220, 70, .02, .12), .6)), 2)), .5, .3)
@sfx('mark', 2)
def _(v): return sides(mix((arp([19, 24], .15, .045, .035, 'sq', 8000), .8), (click(4500), .6)))
@sfx('void', 3)
def _(v): return room(sides(dirt(mix((rev(nz(.25, 100, 2500, .08)), .8), (zap(300, 32, .12, .7, idx=6, ratio=.51, dec=.2), 1, .22), (growl([90, 60], .6, 'uo', 19), .6, .22)), 2)), 1.3, .5)
@sfx('sonic', 2)
def _(v): return room(sides(dirt(mix((click(1500, .02), 1.5), (boomy(.9, 1.1), 1.2), (whoosh(.8, 200, 7000, .08, .9), 1.3)), 2.4)), 1.2, .4)
@sfx('star', 3)
def _(v): return room(sides(mix(*[(bell([(mtof(84 + m), 1, 1), (mtof(96 + m), .5, .6)], .4, .1), .4, i * .03) for i, m in enumerate([0, 7, 12, 15 + v])])), 1.0, .5)
@sfx('steam', 2)
def _(v): return room(sides(mix((nz(.9, 2500, 13000, .25, .02), 1), (boomy(.5, .8), .9), (crackle(.6, 90), .4))), .9, .35)
@sfx('bass', 3)
def _(v): n = secs(.7); u = tt(n); w = .5 + .5 * np.cos(2 * np.pi * 9 * u); f = drop(110, 55, .05, n); x = saw(cyc(f), f / SR) + saw(cyc(f * 1.01) + .3, f / SR); return sides(dirt(mix((svf(x, 200 + 3500 * w ** 2, 3) * expd(n, .3), 1), (thump(160, 45, .03, .4), 1)), 3))
@sfx('execute', 3)
def _(v): return room(sides(dirt(mix((whoosh(.16, 1000, 9000, .8), 1.2), (metal(1500, .7, .14, 10), .5, .13), (boomy(.6, .9), 1.1, .13), (nz(.15, 500, 7000, .03), 1.1, .13)), 2.2)), .9, .35)
@sfx('jackpot', 1)
def _(v): return room(sides(mix(*[(arp([[12, 16, 19, 24][i % 4]], .12, .1, .04, 'sq', 8000), .5, i * .06) for i in range(14)], *[(bell([(R(3000, 6000), 1, 1), (R(5000, 9000), .6, .6)], .2, .05), .3, R(.1, 1.2)) for _ in range(22)], (arp([0, 4, 7, 12, 16], 1.0, 0, .4, 'saw', 8000), .5, .84), (boomy(.9, 1.1), .8, .84))), 1.2, .4)
@sfx('rewind', 1)
def _(v): a = mix((glitch(.8), .5), (zap(2500, 120, .2, .9, 'saw', dec=.35), .6), (nsweep(.9, 8000, 300, 2), .8)); return room(sides(mix((rev(a), 1), (boomy(.5, .8), .9, .88))), 1, .4)
@sfx('chaos_dice', 3)
def _(v): return sides(mix(*[(bell([(R(1200, 2600), 1, 1), (R(2600, 4200), .7, .6)], .06, .012), R(.5, 1), t) for t in np.cumsum(S.rng.uniform(.02, .09, 8))], *[(thump(300, 160, .01, .04), .5, i * .07) for i in range(5)]))
@sfx('chaos_reel', 3)
def _(v): return sides(mix((click(2600), 1), (arp([[0, 4, 7][v]], .09, .1, .025, 'sq', 7000), .7)))
@sfx('chaos_bust', 1)
def _(v): return room(sides(dirt(mix(*[(zap(mtof(58 - i), mtof(57.4 - i), .1, .2 if i < 3 else .6, 'saw', dec=.15 if i < 3 else .3), .8, i * .17) for i in range(4)]), 1.6)), .7, .3)
@sfx('chaos_piano', 3)
def _(v): return room(sides(dirt(mix((piano([36, 37, 43, 48, 49, 54, 61, 66, 72, 73], 2.2), 1), (boomy(.7, 1.1), 1), (crackle(.6, 60, 300, 4000, .2), .6)), 1.8)), 1.6, .4)
@sfx('chaos_fish', 3)
def _(v): return sides(mix((nz(.08, 500, 5000, .014), 1.2), (thump(420, 130, .02, .1), 1), (zap(500, 1100, .03, .12, 'sin', dec=.04), .7, .05), (whoosh(.14, 500, 3000), .5)))
@sfx('rail_perfect', 1)
def _(v): return room(sides(mix((bell([(2093, 1, 1), (3136, .8, .8), (4186, .5, .6)], .7, .16), .6), (click(5000), .8))), .9, .45)
@sfx('rail_ready', 1)
def _(v): return sides(mix((click(3800), .8), (arp([24], .1, .1, .025, 'sq', 9000), .6)))
@sfx('saw_bounce', 4)
def _(v): return sides(mix((metal(1250 + 130 * v, .3, .06, 8), .6), (click(4500), 1), (thump(280, 120, .01, .06), .5)))
@sfx('saw_cut', 4)
def _(v): n = secs(.14); return sides(dirt(mix((nz(.14, 1500, 10000, .05) * (.5 + .5 * np.sign(np.sin(2 * np.pi * 75 * tt(n)))).astype(F), 1.2), (thump(200, 80, .02, .1), .8)), 2.5))
@sfx('blade_hit', 4)
def _(v): return sides(dirt(mix((nz(.13, 1200, 9000, .022), 1.2), (whoosh(.12, 2000, 9000, .15), .9), (thump(230, 60, .02, .15), 1), (metal(2400, .2, .04, 5), .25)), 2.2))
@sfx('swarm_lock', 2)
def _(v): return sides(arp([19, 19], .06, .05, .02, 'sq', 9000))
@sfx('singularity_pull', 2)
def _(v): n = secs(.9); return sides(mix((nsweep(.9, 200, 1800, 3, (np.linspace(0, 1, n) ** 1.5).astype(F)), 1.1), (sub(38, 75, .9), .9), (crackle(.9, 50) * np.linspace(0, 1, n, dtype=F), .3)))
# ------------------------------------------------ render
LOOPS = {'wind'}
DEEP = {'low_health', 'boss_slam', 'land', 'step', 'singularity', 'focus_on'}
def punch(x):                        # loudest 50 ms, as the ear hears it
    k = kweight(pad0(ste(x))); w = secs(.05); c = np.cumsum((k ** 2).sum(1), dtype=np.float64); return 10 * np.log10((c[w:] - c[:-w]).max() / w + 1e-12)
def finish(name, x):
    x = x.astype(F)
    if name not in LOOPS:
        x = hp1(x, 24, 1); e = np.abs(x) if x.ndim == 1 else np.abs(x).max(1); k = np.nonzero(e > e.max() * .0025)[0]; x = fade(x[:k[-1] + 1], .0002, min(.06, len(x) / SR * .2))
        X = np.abs(np.fft.rfft(ste(x).mean(1), smooth_n(len(x)))) ** 2; f = np.fft.rfftfreq(smooth_n(len(x)), 1 / SR)
        if name not in DEEP and X[f < 150].sum() > .5 * X.sum(): x = pad2(x, lambda y: feq(y, (40, -4), (110, -3.5), (260, 0), (1500, 2), (4500, 5), (12000, 4)))      # leave the sub to the music, cut through it with the crack
        e = np.abs(x) if x.ndim == 1 else np.abs(x).max(1); m = e.max()
        if len(x) > 2000 and e[:secs(.004)].max() > .3 * m: w = 1 + .7 * np.exp(-tt(len(x)) / .009); x = x * (w if x.ndim == 1 else w[:, None])          # harder attack
    g = db(-9 - punch(x)); x = x * g
    return limit(x, .93, .03, loop=name in LOOPS)
def render(name):
    k, fn = L[name]; tot = 0
    for v in range(k):
        S.seed(_z.crc32(('%s%d' % (name, v)).encode())); x = finish(name, fn(v)); save(os.path.join(OUT, '%s_%d.wav' % (name, v)), x); tot += len(x) * (1 if x.ndim == 1 else 2) * 2
    return name, k, tot
if __name__ == '__main__':
    from multiprocessing import Pool
    w = sys.argv[1:]; names = [n for n in L if not w or any(n.startswith(a) for a in w)]
    if not w:
        keep = {'%s_%d.wav' % (n, v) for n in L for v in range(L[n][0])} | {f.replace('.import', '') for f in os.listdir(OUT) if f.startswith('st_')}
        for f in os.listdir(OUT):
            if f.replace('.import', '') not in keep: os.remove(os.path.join(OUT, f))
    T = 0
    with Pool(2) as p:
        for n, k, t in p.imap_unordered(render, names): T += t; print(n, k, t // 1000, 'kB', flush=True)
    print('total %.1f MB wav' % (T / 1e6), sum(L[n][0] for n in names), 'files')
