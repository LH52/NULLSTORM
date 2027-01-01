"""Instruments, patterns and the mixing desk. A Track is a loop: everything wraps around, so the seam cannot be heard"""
import os, time
import synth as S
from synth import *
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'music')
R = lambda a, b: float(S.rng.uniform(a, b))
VEL = {'X': 1.12, 'x': .9, 'o': .55, '-': .28, '.': 0}
CH = {'m': (0, 3, 7), 'M': (0, 4, 7), 'm7': (0, 3, 7, 10), 'M7': (0, 4, 7, 11), 'm9': (0, 3, 7, 10, 14), 'M9': (0, 4, 7, 11, 14), 's4': (0, 5, 7), 's2': (0, 2, 7), '5': (0, 7, 12), '7': (0, 4, 7, 10), '7b9': (0, 4, 7, 10, 13), '9': (0, 4, 7, 10, 14), '13': (0, 4, 10, 14, 21), 'd': (0, 3, 6), 'm6': (0, 3, 7, 9)}
def line(bars, roots=None, base=0, vel=1.0):
    """bars: strings like '0:3 _1 7:2! 12/w _8' -> [(step, length, midi, vel, shape)]. n[:length][/shape][!accent][~slide]; _k rests k steps; roots: added per bar; every bar is checked"""
    o = []; p = 0
    for b, t in enumerate(bars):
        r = base + (roots[b] if roots is not None else 0); q = 0
        for k in t.split():
            if k[0] == '_': q += float(k[1:] or 1); continue
            a = k.endswith('!'); k = k.rstrip('!'); g = k.endswith('~'); k = k.rstrip('~'); k, _, sh = k.partition('/'); k, _, l = k.partition(':'); l = float(l or 1)
            for m in k.split('+'): o.append((p + q, l, r + int(m), vel * (1.2 if a else .9), sh + ('~' if g else '')))
            q += l
        assert abs(q - 16 * max(1, round(q / 16))) < 1e-6, 'bar %d has %g steps: %s' % (b, q, t)
        p += int(round(q))
    return o
def shift(ns, d, v=1.0, top=94): return [(a, l, m + d if m + d <= top else m + d - 12, w * v, s) for a, l, m, w, s in ns]      # never shrill
def chords(prog, base, pat, inv=0, lo=None):       # pat: 'step:len ...' per bar, prog: [(root, kind)] per bar
    o = []
    for b, (r, k) in enumerate(prog):
        for t in (pat[b % len(pat)] if isinstance(pat, list) else pat).split():
            a, _, l = t.partition(':')
            for i in CH[k]:
                m = base + r + i
                if lo is not None: m = lo + (m - lo) % 12
                o.append((b * 16 + float(a), float(l), m, 1.0, ''))
    return o
def arps(prog, base, pat, step=1, length=.9, span=3, acc=(0,)):    # pat: indexes into the chord, spread over octaves; '.' rests. It runs on through the bars, so odd lengths move against the beat
    o = []; k = 0; p = pat.split(); N = int(len(prog) * 16 / step)
    for i in range(N):
        t = p[i % len(p)]; 
        if t == '.': continue
        r, c = prog[int(i * step // 16)]; c = CH[c]; j = int(t); m = base + r + c[j % len(c)] + 12 * (j // len(c)); m -= 12 * (m > 98); o.append((i * step, length * step, m, 1.1 if (i % 16) in acc else .8, ''))
    return o
def near(x):                           # closest length with a fast FFT; the tempo moves by less than 0.1 %
    a = smooth_n(int(x)); b = a; k = int(x)
    while True:
        k -= max(1, (a - int(x)) // 64); b = smooth_n(k)
        if b < x: break
    r = a if a - x < x - b else b; return r
class Track:
    def __init__(s, name, bpm, key, bars=32, stems=4, swing=0.0, seed_=1):
        S.seed(seed_ * 1000 + 17); s.name = name; s.bpm = bpm; s.key = key; s.bars = bars; s.n = near(bars * 240 / bpm * SR); s.st = s.n / (bars * 16); s.swing = swing
        s.stem = [np.zeros((s.n, 2), F) for _ in range(stems)]; s.rev = [np.zeros((s.n, 2), F) for _ in range(stems)]; s.dly = [np.zeros((s.n, 2), F) for _ in range(stems)]; s.kicks = []; s.t0 = time.time(); s.duckc = {}
        s.irs = ir(2.2, 1, .4, .018, 1.3, 8500); s.dtime = 3; s.dfb = .45; s.log = []
    def at(s, step): i = int(step // 1); f = step + (s.swing if i % 2 and step == i else 0); return int(round(f * s.st))
    def buf(s): return np.zeros((s.n, 2), F)
    def put(s, b, x, i, g=1.0):
        x = ste(x); i %= s.n
        while len(x):
            m = min(len(x), s.n - i); b[i:i + m] += x[:m] * g; x = x[m:]; i = 0
    def drum(s, snds, bars, g=1.0, hum=0.0012, key=False):    # bars: list of 16 (or 32) letter strings
        b = s.buf(); snds = snds if isinstance(snds, list) else [snds]
        for k, t in enumerate(bars):
            t = t.replace(' ', ''); assert len(t) in (16, 32), t; d = 16 / len(t)
            for i, c in enumerate(t):
                reps = [(0, .9)] if c in VEL else [(0, .8), (1 / 3, .6), (2 / 3, .75)] if c == '3' else [(0, .85), (.5, .65)]
                if c in VEL: reps = [(0, VEL[c])]
                for o, v in reps:
                    if v <= 0: continue
                    p = s.at(k * 16 + i * d + o * d); s.put(b, snds[S.rng.integers(len(snds))], p + secs(R(0, hum)), v * R(.93, 1.04) * g)
                    if key: s.kicks.append((p, v))
        return b
    def duck(s, depth=.7, rel=.5):        # gain curve of the side chain; rel in beats
        k = (depth, rel)
        if k not in s.duckc:
            L = int(s.st * 4 * rel * 1.3); u = np.arange(L) / (s.st * 4 * rel); w = np.clip(1 - u, 0, 1) ** 1.4; a = secs(.002); w[:a] *= np.linspace(.0, 1, a); w = np.concatenate([w]); g = np.zeros(s.n, F)
            for p, v in s.kicks:
                i = np.arange(p, p + L) % s.n; g[i] = np.maximum(g[i], w * min(1, v + .1))
            s.duckc[k] = (1 - depth * g).astype(F)
        return s.duckc[k][:, None]
    def add(s, stem, x, lv, name='', rev=0.0, dly=0.0, duck=0.0, rel=.5, hpf=0, rms=False):
        """lv: loudness in LUFS while it sounds: that is how the mix is made"""
        x = ste(x)
        if hpf: x = hp(x, hpf)
        l = 20 * np.log10(np.sqrt((x ** 2).mean() * 2) + 1e-9) if rms else lufs(x); x = x * db(min(lv - l, 60)); s.log.append((stem, name, lv, float(np.abs(x).max()))); os.environ.get('V') and print('   %-12s cpu %.0fs peak %.2f' % (name, time.process_time(), np.abs(x).max()), flush=True)
        if duck: x = x * s.duck(duck, rel)
        s.stem[stem] += x
        if rev: s.rev[stem] += x * rev
        if dly: s.dly[stem] += x * dly
    def render(s, target=-9.5, widths=None, stemeq=None, tilt=None, out=True):
        st = []
        for i in range(len(s.stem)):
            x = s.stem[i]
            if s.dly[i].any(): e = echo(s.dly[i], s.st * s.dtime, s.dfb); x = x + e * s.duck(.45, .5); s.rev[i] += e * .25
            if s.rev[i].any(): w = conv(hp(s.rev[i], 180), s.irs) * .5; x = x + w * s.duck(.5, .6)
            x = mono_low(hp(x, 28), 120); st.append(x)
        # one master for the sum, its gain goes to every layer: the layers add up to the limited mix
        mixd = sum(st); eq = tilt or [(7000, 0), (13000, -3.5)]
        if eq: st = [feq(x, *eq) for x in st]; mixd = sum(st)
        st, mixd = s.master(st, mixd, target)
        s.report(st, mixd)
        if out:
            for i, x in enumerate(st): save(os.path.join(OUT, '%s_%d.wav' % (s.name, i) if len(st) > 1 else s.name + '.wav'), x)
        return st, mixd
    def master(s, st, m, target):
        m0 = lufs(m); g0 = target - m0
        for _ in range(5):
            y = m * db(g0); c = np.maximum(np.abs(y).max(1), 0); e = follow(_blk(c), .006, .12); l = 20 * np.log10(e + 1e-6); gc = S._curve(10 ** (-np.maximum(0, l + 7) * .4 / 20), len(m)); z = y * gc[:, None]
            lg = limit_gain(np.abs(z).max(1), .94, .05); z = z * lg[:, None]; d = target - lufs(z); g0 += d * 1.1
            if abs(d) < .15: break
        G = (db(g0) * gc * lg)[:, None]
        o = []
        for x in st:
            y = x * G; p = np.abs(y).max(1)
            if p.max() > .97: y = y * limit_gain(p, .96, .05)[:, None]     # a layer alone may be louder than the sum
            o.append(y.astype(F))
        s.redu = float(20 * np.log10(lg.min())), float(20 * np.log10((gc * lg).mean())); return o, sum(o)
    def report(s, st, m):
        b = [20, 60, 120, 250, 500, 1000, 2000, 4000, 8000, 16000]; X = np.abs(np.fft.rfft(m.mean(1))) ** 2; f = np.fft.rfftfreq(len(m), 1 / SR); t = X.sum(); e = [10 * np.log10(X[(f >= b[i]) & (f < b[i + 1])].sum() / t) for i in range(9)]
        c = lambda x: float(np.corrcoef(x[:, 0], x[:, 1])[0, 1]); print('%s %.1fs  LUFS mix %.1f  stems %s  cumulative %s  peak %.2f crest %.1f corr %.2f  lim max/mean %.1f/%.1f' % (s.name, s.n / SR, lufs(m), ' '.join('%.1f' % lufs(x) for x in st), ' '.join('%.1f' % lufs(sum(st[:i + 1])) for i in range(len(st))), np.abs(m).max(), 20 * np.log10(np.abs(m).max() / np.sqrt((m ** 2).mean())), c(m), *s.redu))
        print('  bands 20-60-120-250-500-1k-2k-4k-8k-16k: ' + ' '.join('%.0f' % v for v in e), ' (%.0fs render)' % (time.time() - s.t0), flush=True)
def _blk(c): return S._blocks(c.astype(F))
# ================================================================ drums
def norm(x): return x / np.abs(x).max()
def kick(f=48, punch=1.0, d=.34, drive=2.2, tail=.1, knock=.5):
    n = secs(d); t = tt(n); fr = f + 170 * punch * np.exp(-t / .018) + 1100 * np.exp(-t / .0028); x = sine(cyc(fr) + .0) * (np.exp(-t / tail) * .9 + .25 * np.exp(-t / .03)); x = np.tanh(x * drive) / np.tanh(drive)
    x += knock * zapn(210, 120, .02, n, .02) + hp1(white(n), 2800) * np.exp(-t / .0022) * 1.3 + bp1(white(n), 800, 4000) * np.exp(-t / .006) * .6; return fade(norm(sat(x, 1.4)), .0002, .04)
def zapn(a, b, tau, n, dec): t = tt(n); return (sine(cyc(b + (a - b) * np.exp(-t / tau))) * np.exp(-t / dec)).astype(F)
def snare(f=188, d=.34, bright=1.0, tail=.085, body=1.0, drive=2.0, room_=.25):
    n = secs(d); t = tt(n); x = body * (zapn(f * 1.9, f, .012, n, .055) + .55 * zapn(f * 2.6, f * 1.52, .01, n, .038)); w = white(n)
    x += bp1(w, 900, 12000, 1) * np.exp(-t / tail) * 1.5 * bright + hp1(white(n), 3500) * np.exp(-t / (tail * 1.7)) * .5 * bright + bp1(white(n), 1500, 9000) * np.exp(-t / .004) * 2.6
    x = norm(np.tanh(x * drive)); h = ir(.35, .8, .6, .002, 1.2, 9000); y = conv(x, h, loop=False) * room_ * .5; y[:n] += x[:, None]; return fade(norm(y), .0001, .08)
def clap(d=.3):
    n = secs(d); t = tt(n); e = sum(np.where(t >= o, np.exp(-(t - o) / .006), 0) for o in (0, .011, .021)) * .8 + np.where(t > .03, np.exp(-(t - .03) / .07), 0); x = np.stack([bp1(white(n), 900, 7000) * e, bp1(white(n), 900, 7000) * e], 1); return fade(norm(np.tanh(x * 3)), .0002, .05).astype(F)
def hat(tau=.028, d=None, tone=1.0, lo=6800):
    n = secs(d or tau * 6); t = tt(n); m = sum(pulse(cyc(f * 2.02 * tone, n, R(0, 1)), f * 2.02 * tone / SR) for f in (205.3, 304.4, 369.6, 522.7, 540, 800)) * .3; x = hp1(m * 1.2 + white(n) * 1.1, lo) * (np.exp(-t / tau) + .4 * np.exp(-t / .004)); return fade(norm(x), .0002, .01)
def ride(d=.7): n = secs(d); t = tt(n); x = sum(np.sin(2 * np.pi * f * t + R(0, 6)) * g for f, g in ((3120, .3), (4217, .3), (5430, .22), (6790, .2), (8420, .15), (10130, .08))) * np.exp(-t / .22) + hp1(white(n), 6500) * np.exp(-t / .12) * 1.1; return fade(norm(x.astype(F)), .0002, .1)
def crash(d=2.4, tau=.6):
    n = secs(d); t = tt(n); o = []
    for c in range(2): o.append(hp1(white(n), 2600, 1) * (np.exp(-t / tau) + .6 * np.exp(-t / .06)) + sum(np.sin(2 * np.pi * R(2500, 11000) * t) for _ in range(14)).astype(F) * .05 * np.exp(-t / (tau * .6)))
    return fade(norm(np.stack(o, 1).astype(F)), .0003, .3)
def tom(f=95, d=.4): n = secs(d); return fade(norm(np.tanh(2 * (zapn(f * 2.1, f, .035, n, .13) + bp1(white(n), 300, 4000) * np.exp(-tt(n) / .012)))), .0003, .05)
def rim(): n = secs(.07); return fade(norm(zapn(1750, 1650, .01, n, .012) + .6 * zapn(820, 800, .01, n, .01) + bp1(white(n), 2000, 9000) * np.exp(-tt(n) / .003)), .0001, .01)
def shaker(): n = secs(.09); u = tt(n); return bp1(white(n), 5000, 14000) * (np.minimum(u / .025, 1) * np.exp(-np.maximum(u - .025, 0) / .018)).astype(F) * 2
def impact(d=3.0, f=38): n = secs(d); t = tt(n); x = np.tanh(3 * zapn(170, f, .09, n, .7)) + lp1(white(n), 900) * np.exp(-t / .35) * 1.5 + hp1(white(n), 2500) * np.exp(-t / .5) * .35; return fade(norm(x), .0005, .5)
def rise(n, lo=300, hi=9000, p=2.0, tone=None):    # noise and a rising tone, stops dead at its end
    u = np.linspace(0, 1, n); o = []
    for c in range(2): o.append(svf(white(n), lo * (hi / lo) ** u, 1.4, 'bp') * u ** p)
    x = np.stack(o, 1)
    if tone: f = tone * 2 ** (u * 2); x += ste(saw(cyc(f), f / SR) + saw(cyc(f * 1.01), f / SR)) * (.12 * u ** p)[:, None]
    return fade(x.astype(F), .01, .004)
def downer(n, hi=8000, lo=150): u = np.linspace(0, 1, n); return fade(np.stack([svf(white(n), hi * (lo / hi) ** u, 1.2, 'bp') * (1 - u) ** 1.5 for _ in range(2)], 1).astype(F), .002, .05)
def drumbus(x, drive=1.5, amt=.5, thr=-14): c = comp(sat(x, 2.2), -24, 8, .002, .07, 8); return sat(comp(x, thr, 3, .012, .08) * (1 - amt * .4) + c * amt * .6, drive)
# ================================================================ synthesizers
def groups(ns, tail, cap=40):
    g = {}
    for e in ns: g.setdefault(round(e[1] * 8), []).append(e)
    for k, v in g.items():
        c = max(2, min(cap, int(420 / max(k / 8, .5))))         # long notes in small batches: memory
        for i in range(0, len(v), c): yield v[i:i + c]
def glides(ns):                        # where a note with ~ came from
    o = {}; p = None
    for e in sorted(ns, key=lambda e: e[0]): o[id(e)] = p[2] if p is not None and e[4].endswith('~') else e[2]; p = e
    return o
def poly(tr, ns, wave='saw', uni=5, det=.12, width=.9, a=.004, d=.3, s=.7, r=.08, fc=3000, env=0, dec=.15, q=.8, kt=.3, mode='lp', drive=0.0, vib=0, vr=5.5, sub=0.0, pw=.5, o24=False, gl=.05, noise_=0.0, drift=0.0, lfo=None, fade_=True):
    """subtractive synthesizer with real moving filters. ns: notes of line(); lfo: function(steps) -> factor of the cutoff"""
    b = tr.buf(); gd = glides(ns); rl = secs(r)
    for v in groups(ns, rl, 32):
        L = int(v[0][1] * tr.st) + rl; M = len(v); t = tt(L)[None]; m = np.array([e[2] for e in v], float)[:, None]; m0 = np.array([gd[id(e)] for e in v], float)[:, None]; vel = np.array([e[3] for e in v], F)[:, None]
        f = mtof(m + (m0 - m) * np.exp(-t / gl))
        if vib: f = f * (1 + vib * .01 * np.sin(2 * np.pi * vr * t + S.rng.random((M, 1)) * 6) * np.clip((t - .12) / .2, 0, 1))
        X = np.zeros((2, M, L), F)
        for u in range(uni):
            c = 0 if uni == 1 else (u / (uni - 1) * 2 - 1); fu = f * 2 ** (c * det / 12 + drift * S.rng.standard_normal((M, 1)) / 12); ph = np.cumsum(fu, -1) / SR + S.rng.random((M, 1)) * (1 if uni > 1 else 0); dt = (fu / SR).astype(F)
            w = saw(ph, dt) if wave == 'saw' else pulse(ph, dt, pw) * 1.5 if wave == 'sq' else tri(ph) if wave == 'tri' else sine(ph); g = (1 - .35 * abs(c)) / uni ** .5; pn = (c if u % 2 else -c) * width * np.pi / 4 + np.pi / 4; X[0] += w * (g * np.cos(pn)); X[1] += w * (g * np.sin(pn))
        if sub: X += sine(np.cumsum(f * .5, -1) / SR)[None] * sub
        if noise_: X += S.rng.standard_normal(X.shape).astype(F) * noise_
        if fc:
            cut = fc * (mtof(m) / 261.6) ** kt + env * vel * np.exp(-t / dec)
            if lfo: st = np.array([e[0] for e in v])[:, None] + t * SR / tr.st; cut = cut * lfo(st)
            cut = np.clip(cut, 40, 19000).astype(F); C = np.concatenate([cut, cut]); Y = svf(X.reshape(2 * M, L), C, q, mode, drive); 
            if o24: Y = svf(Y, C, .7, mode)
            X = Y.reshape(2, M, L)
        e = adsr(L, a, d, s, r); X = X * e * vel
        for i, k in enumerate(v): tr.put(b, X[:, i].T, tr.at(k[0]))
    return b
def fm(tr, ns, ratio=2.0, idx=3.0, idec=.15, a=.002, d=.4, s=0.0, r=.1, fb=0.0, det=.03, ratio2=None, idx2=0.0, imin=0.0, vib=0, trem=0):
    b = tr.buf(); rl = secs(r)
    for v in groups(ns, rl):
        L = int(v[0][1] * tr.st) + rl; t = tt(L)[None]; f = mtof(np.array([e[2] for e in v], float))[:, None]; vel = np.array([e[3] for e in v], F)[:, None]; X = []
        for c in (-1, 1):
            ph = 2 * np.pi * (f * (1 + c * det / 12 * .06) * t + (vib * .0005 * f * np.sin(2 * np.pi * 5.2 * t))); I = idx * vel * np.exp(-t / idec) + imin; y = np.sin(ph * ratio + fb * np.sin(ph * ratio)) * I
            if ratio2: y = y + np.sin(ph * ratio2) * idx2 * vel * np.exp(-t / (idec * .3))
            X.append(np.sin(ph + y) * (1 - trem * (.5 + .5 * c * np.sin(2 * np.pi * 4.6 * t))))
        X = np.stack(X).astype(F) * adsr(L, a, d, s, r) * vel
        for i, k in enumerate(v): tr.put(b, X[:, i].T, tr.at(k[0]))
    return b
def subbass(tr, ns, drive=1.3, r=.03, a=.004, h2=.0):
    b = tr.buf(); ns = [(a, l, m + 12 * (m < 26), v, s) for a, l, m, v, s in ns]      # nothing below 36 Hz
    for v in groups(ns, 0):
        L = int(v[0][1] * tr.st) + secs(r); t = tt(L)[None]; gd = glides(ns)
        for k in v: m0 = gd.get(id(k), k[2]); f = mtof(k[2] + (m0 - k[2]) * np.exp(-t[0] / .04)); p = cyc(f); tr.put(b, (np.sin(2 * np.pi * p) + h2 * np.sin(4 * np.pi * p)).astype(F) * adsr(L, a, 9, 1, r) * k[3], tr.at(k[0]))
    return sat(b, drive)
def formants(x, vow, step=None, q=6, mix=1.0, gains=(1, .8, .5), shift=1.0):   # vow: curve of 3 centre frequencies (n,3)
    o = sum(svfl(x, vow[:, i] * shift, q, 'bp') * gains[i] for i in range(3)); return o * mix + x * (1 - mix)
VOW = {'a': (730, 1090, 2440), 'e': (530, 1840, 2480), 'i': (290, 2290, 3010), 'o': (500, 840, 2410), 'u': (320, 760, 2240), 'r': (490, 1350, 1690)}
def vowel_curve(tr, seq, smooth=.1):   # seq: [(step, 'a')...]
    n = tr.n; x = np.zeros((n, 3), F); k = sorted(seq); 
    for i, (st, v) in enumerate(k): a = int(st * tr.st); x[a:] = VOW[v]
    w = max(3, secs(smooth)); c = np.cumsum(np.concatenate([x[-w:], x]), 0, dtype=np.float64); return ((c[w:] - c[:-w]) / w).astype(F)
def neuro(tr, ns, r=.02, drive=2.2, hp_=110):
    """talking, growling bass: the shape letter of a note picks the patch. w wobble, y yoi, g FM growl, z zap, m metal, r reese, t triplet wobble, s scream, k knock"""
    b = tr.buf(); gd = glides(ns); rl = secs(r); by = {}
    for e in ns: by.setdefault((e[4].rstrip('~') or 'r', round(e[1] * 8)), []).append(e)
    for (sh, _), lst in by.items():
        for z in range(0, len(lst), 24):
            v = lst[z:z + 24]; M = len(v); L = int(v[0][1] * tr.st) + rl; t = tt(L)[None]; u = np.clip(t * SR / (L - rl), 0, 1); m = np.array([e[2] for e in v], float)[:, None]; m0 = np.array([gd[id(e)] for e in v], float)[:, None]; f = mtof(m + (m0 - m) * np.exp(-t / .03)); st = t * SR / tr.st
            if sh == 'z': f = f * (1 + 5 * np.exp(-t / .018))
            ph = np.cumsum(f, -1) / SR; dt = (f / SR).astype(F); P = 2 * np.pi * ph
            R3 = sum(saw(ph * k + S.rng.random((M, 1)), dt * k) for k in (1, 1.007, .993)) * .5
            if sh == 'w': w = .5 - .5 * np.cos(2 * np.pi * st / 2); X = svf(R3 + np.sin(P + 2 * w * np.sin(2 * P)).astype(F), 150 + 3800 * w ** 2, 2.2)
            elif sh == 't': w = .5 - .5 * np.cos(2 * np.pi * st * .75); X = svf(R3 + np.sin(P + 3 * w * np.sin(P * 3)).astype(F), 180 + 4800 * w ** 2, 2.5)
            elif sh == 'y': X = sum(svf(np.tanh(R3 * 2), a + (c - a) * np.clip(np.sin(np.pi * u), 0, 1) ** 1.3, 7, 'bp') * g for a, c, g in ((300, 760, 1.3), (620, 1900, 1.1), (2200, 2900, .7))) * 1.2 + np.sin(P).astype(F) * .5
            elif sh == 'g': w = .5 - .5 * np.cos(2 * np.pi * st / 1.5); X = np.sin(P + (1.5 + 5 * w) * np.sin(P * 1.0 + 1.8 * np.sin(P * 2)) + .8 * w * np.sin(P * 7)).astype(F)
            elif sh == 'z': X = np.sin(P + 4 * np.exp(-t / .06) * np.sin(P * .5)).astype(F) + svf(R3, 400 + 5000 * np.exp(-t / .05), 2) * .8
            elif sh == 'm': X = np.sin(P + 5 * np.exp(-t / .09) * np.sin(P * 3.51) + 2 * np.sin(P * 1.005)).astype(F) * (.4 + .6 * np.exp(-t / .12))
            elif sh == 's': w = u; X = svf(np.tanh(3 * R3), 500 + 5500 * np.sin(np.pi * u) ** 2, 6, 'bp') * 2 + np.sin(P * 4 + 3 * np.sin(P * 4.03)).astype(F) * .5
            elif sh == 'k': X = (np.sin(P + 6 * np.exp(-t / .02) * np.sin(P * 1.41)) * np.exp(-t / .07)).astype(F)
            else: X = svf(R3, 500 + 1600 * np.sin(np.pi * u), 1.5)
            X = np.tanh(X * 1.4) * adsr(L, .002, 9, 1, r) * np.array([e[3] for e in v], F)[:, None]
            for i, k in enumerate(v): tr.put(b, X[i].astype(F), tr.at(k[0]))
    m = b[:, 0]; m = ott(shape(m, lambda y: .6 * np.tanh(y * drive) + .4 * np.sin(y * drive * 1.7), 4), .55); n = len(m); i = np.arange(n); k = round(n / SR * .37)
    m = .55 * m + .45 * svfl(m, (900 * 2 ** (1.6 * np.sin(2 * np.pi * k * i / n))).astype(F), .7, 'notch'); m = hp(m, hp_); lo = lp(m, 260); hi = m - lo; return ste(lo) + chorus(hi, 7, 2.2, .5, .7)
def reese(tr, ns, lfo=.12, drive=2.0, det=.17, fc=(260, 1500), hp_=90, r=.03):
    x = poly(tr, ns, 'saw', 4, det, .5, .004, 9, 1, r, 0, gl=.06); n = tr.n; i = np.arange(n); k = max(1, round(n / SR * lfo)); w = .5 - .5 * np.cos(2 * np.pi * k * i / n)
    x = sat(x, drive, 4); x = svfl(x, (fc[0] * (fc[1] / fc[0]) ** w).astype(F), 1.3); x = svfl(x, (500 * 2 ** (1.5 * np.sin(2 * np.pi * (2 * k + 1) * i / n))).astype(F), .6, 'notch'); return hp(ott(sat(x, 1.8, 4), .45), hp_)
def acid(tr, ns, fc=300, env=3200, dec=.11, q=7, drive=3.0, lfo=None, wave='saw'):
    x = poly(tr, ns, wave, 1, 0, 0, .002, .25, .35, .012, fc, env, dec, q, .2, drive=.35, lfo=lfo, gl=.035); m = x[:, 0]; return ste(shape(m / (np.abs(m).max() + 1e-6), lambda y: np.tanh(y * drive * 1.5 + .2), 4))
def guitar(tr, ns, gain=14, takes=2, tone=1.0, lead=False):
    """distorted guitars: plucked strings into an overdriven amp and a cabinet, played twice and panned. shape m = palm mute"""
    out = tr.buf()
    for k in range(takes):
        x = np.zeros((tr.n, 2), F); gate = np.zeros(tr.n, F)
        for v in groups(ns, 0, 32):
            for mute in (0, 1):
                w = [e for e in v if ('m' in e[4]) == bool(mute)]
                if not w: continue
                L = int(w[0][1] * tr.st) + secs(.02); t = tt(L)[None]; M = len(w); f = mtof(np.array([e[2] for e in w], float) + S.rng.normal(0, .035, M))[:, None]; f = f * (1 + .004 * np.exp(-t / .03) + (.006 * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - .15) * 5, 0, 1) if lead else 0)); ph = np.cumsum(f, -1) / SR + S.rng.random((M, 1)); dt = (f / SR).astype(F)
                X = saw(ph, dt) * .8 + pulse(ph, dt, .13) * .5; X = svf(X, (220 + 1500 * np.exp(-t / .035)) if mute else (900 + 4200 * np.exp(-t / .4)), .8); X = X * (np.exp(-t / .1) if mute else np.exp(-t / 2.5)) + S.rng.standard_normal((M, L)).astype(F) * np.exp(-t / .004) * .3; X = X * adsr(L, .001, 9, 1, .012) * np.array([e[3] for e in w], F)[:, None]
                for i, e in enumerate(w): p = tr.at(e[0]) + secs(R(0, .007) * (k > 0)); tr.put(x, X[i].astype(F), p)
        m = feq(x[:, 0], (40, -30), (90, -10), (200, -4), (700, 2), (1200, 4), (4000, 2), (9000, -12)); g = follow(S._blocks(np.abs(m)), .001, .03); gt = S._curve(np.clip((20 * np.log10(g + 1e-6) + 46) / 10, 0, 1), tr.n)
        y = shape(m, lambda z: np.tanh(np.tanh(z * gain + .18) * 2.2) - .2, 4) * gt; y = feq(y, (40, -40), (75, -8), (105, 3), (200, 1), (420, -5), (800, -3), (1500, 1), (2500, 5 * tone), (3800, 4 * tone), (5200, -5), (7000, -20), (10000, -40), (20000, -70)); out += pan(y, 0 if takes == 1 else (-.85 if k == 0 else .85))
    return out
def choir(tr, ns, vows='a', rate=16, r=.35, a=.12, det=.16, air=.05):
    x = poly(tr, ns, 'saw', 6, det, 1.0, a, 9, 1, r, 0, vib=.5, vr=5.1, drift=.05, noise_=air); c = vowel_curve(tr, [(i * rate, vows[i % len(vows)]) for i in range(int(np.ceil(tr.bars * 16 / rate)))], .18)
    y = formants(x, c, q=5, gains=(1, .75, .45)) + svfl(x, 3400., 4, 'bp') * .28 + svfl(x, 4600., 4, 'bp') * .12; return lp(y, 9000) + lp(x, 300) * .25
def vox(tr, ns, vows):                 # chopped robot voice: each note gets the next pair of vowels
    b = tr.buf()
    for j, e in enumerate(sorted(ns)):
        L = int(e[1] * tr.st) + secs(.03); f = mtof(e[2]) * (1 - .06 * np.exp(-tt(L) / .03)); ph = cyc(f); x = saw(ph, f / SR) * .7 + pulse(ph * 1.003, f / SR, .2) * .5 + white(L) * .15; v = vows[j % len(vows)]; u = np.linspace(0, 1, L); V = np.array([VOW[c] for c in v], float); fc = np.stack([np.interp(u, np.linspace(0, 1, len(v)), V[:, i]) for i in range(3)])
        y = (svf(np.stack([x] * 3), fc * 1.08, 8, 'bp') * np.array([[1], [.8], [.5]])).sum(0); tr.put(b, (y * adsr(L, .008, 9, 1, .03) * e[3]).astype(F), tr.at(e[0]))
    return chorus(ott(b, .4), 14, 3, .5, .5)
def every(tr, snd, steps, g=1.0):      # single sounds at given steps
    b = tr.buf()
    for s in steps: tr.put(b, snd, tr.at(s), g)
    return b
def before(tr, x, steps, g=1.0):       # sounds that end at the given steps: risers
    b = tr.buf()
    for s in steps: tr.put(b, x, tr.at(s) - len(x), g)
    return b
