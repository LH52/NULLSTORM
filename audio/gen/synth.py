"""DSP kit for NULLSTORM. numpy only. Arrays are float32, mono (n,) or stereo (n,2)."""
import numpy as np, wave, zlib, struct
SR = 44100
F = np.float32
rng = np.random.default_rng(7)
def seed(s):
    global rng
    rng = np.random.default_rng(s)
def smooth_n(n):                      # next length made of 2, 3, 5: fast FFT
    b = 1 << int(n).bit_length()
    for p3 in range(0, 12):
        for p5 in range(0, 8):
            v = 3 ** p3 * 5 ** p5
            if v > 2 * n: break
            k = v
            while k < n: k *= 2
            b = min(b, k)
    return b
def db(x): return 10 ** (x / 20)
def mtof(m): return 440.0 * 2 ** ((np.asarray(m, float) - 69) / 12)
_N = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
def note(s):
    i = 1; v = _N[s[0]]
    while s[i] in '#b': v += 1 if s[i] == '#' else -1; i += 1
    return v + 12 * (int(s[i:]) + 1)
def secs(s): return int(round(s * SR))
def tt(n): return np.arange(n, dtype=F) / SR
def ste(x): return x if x.ndim == 2 else np.repeat(x[:, None], 2, 1)
def pan(x, p):                       # p -1..1, equal power
    a = (p + 1) * np.pi / 4; return np.stack([x * np.cos(a), x * np.sin(a)], 1).astype(F)
# ---------------------------------------------------------------- oscillators
def cyc(f, n=None, p0=0.0):           # running phase in cycles; f scalar or array (last axis = time)
    if np.ndim(f) == 0: return f / SR * np.arange(n) + p0
    return np.cumsum(f, -1, dtype=np.float64) / SR + p0
def _blep(t, d):
    c = np.zeros_like(t); m = t < d; x = t[m] / d[m]; c[m] = x + x - x * x - 1
    m = t > 1 - d; x = (t[m] - 1) / d[m]; c[m] = x * x + x + x + 1; return c
def saw(ph, d):
    t = (ph % 1.0).astype(F); d = np.broadcast_to(np.asarray(d, F), t.shape); return 2 * t - 1 - _blep(t, d)
def pulse(ph, d, w=0.5): return 0.5 * (saw(ph, d) - saw(ph + w, d)) 
def sine(ph): return np.sin(2 * np.pi * (ph % 1.0)).astype(F)
def tri(ph): return (4 * np.abs((ph % 1.0) - 0.5) - 1).astype(F)
def white(n): return rng.standard_normal(n).astype(F) * 0.33
def drop(a, b, tau, n, tau2=None, c=None):          # exponential pitch fall from a to b (Hz)
    t = tt(n); f = b + (a - b) * np.exp(-t / tau)
    if c is not None: f = f + c * np.exp(-t / tau2)
    return f
def expd(n, tau, att=0.0005):
    t = tt(n); return (np.exp(-t / tau) * np.minimum(1, t / max(att, 1e-6))).astype(F)
def adsr(n, a, d, s, r, hold=None):                  # n samples in total, release r at the end
    t = tt(n); e = np.minimum(t / max(a, 1e-4), 1) * (s + (1 - s) * np.exp(-np.maximum(t - a, 0) / max(d, 1e-4)))
    k = max(int(r * SR), 8); k = min(k, n); e[-k:] *= (0.5 + 0.5 * np.cos(np.linspace(0, np.pi, k))); return e.astype(F)
def fade(x, a=0.001, b=0.005):
    x = x.copy(); i = max(2, secs(a)); o = min(len(x), max(2, secs(b))); w = np.linspace(0, 1, i, dtype=F); v = np.linspace(1, 0, o, dtype=F)
    if x.ndim == 2: w = w[:, None]; v = v[:, None]
    x[:i] *= w; x[-o:] *= v; return x
# ---------------------------------------------------------------- filters
def svf(x, fc, q=0.8, mode='lp', drive=0.0):
    """State variable filter for a batch (M,L): runs all voices in parallel, one python step per sample. fc broadcast to (M,L)"""
    one = x.ndim == 1
    if one: x = x[None]; 
    fc = np.asarray(fc, F); fc = fc[None] if one and fc.ndim == 1 else fc
    fc = np.broadcast_to(fc, x.shape) if fc.ndim else np.full(x.shape, fc, F)
    M, L = x.shape
    g = np.tan(np.pi * np.clip(fc, 15, SR * 0.45) / SR).astype(F).T.copy(); k = F(1.0 / q)
    a1 = 1 / (1 + g * (g + k)); a2 = g * a1; a3 = g * a2
    X = x.T.astype(F).copy(); Y = np.empty_like(X)
    i1 = np.zeros(M, F); i2 = np.zeros(M, F); v1 = np.zeros(M, F); v2 = np.zeros(M, F); v3 = np.zeros(M, F); t = np.zeros(M, F)
    mu, ad, su = np.multiply, np.add, np.subtract
    for n in range(L):
        su(X[n], i2, v3); mu(a1[n], i1, v1); mu(a2[n], v3, t); ad(v1, t, v1)
        mu(a2[n], i1, v2); ad(v2, i2, v2); mu(a3[n], v3, t); ad(v2, t, v2)
        ad(v1, v1, t); su(t, i1, i1); ad(v2, v2, t); su(t, i2, i2)
        if drive: mu(i1, drive, i1); np.tanh(i1, i1); mu(i1, 1 / drive, i1)
        if mode == 'lp': Y[n] = v2
        elif mode == 'bp': Y[n] = v1
        elif mode == 'hp': Y[n] = X[n] - k * v1 - v2
        elif mode == 'notch': Y[n] = X[n] - k * v1
        else: Y[n] = v2 + k * v1 * 0.6            # soft mix of low and band
    Y = Y.T
    return Y[0] if one else Y
def svfl(x, fc, q=0.8, mode='lp', drive=0.0, parts=48, pre=3000):
    """svf over a long loop: cut in parts that start early, so that the filter has settled; wraps around"""
    if x.ndim == 2: return np.stack([svfl(x[:, i], fc if np.ndim(fc) < 2 else fc[:, i], q, mode, drive, parts, pre) for i in range(x.shape[1])], 1)
    n = len(x); h = -(-n // parts); idx = (np.arange(parts)[:, None] * h + np.arange(-pre, h)[None]) % n
    f = np.asarray(fc, F); f = f[idx] if f.ndim else f
    return svf(x[idx], f, q, mode, drive)[:, pre:].reshape(-1)[:n]
def feq(x, *pts):
    """equaliser by FFT (circular): points (Hz, dB), straight lines on a log scale"""
    n = len(x); f = np.fft.rfftfreq(n, 1 / SR); p = sorted(pts); g = np.interp(np.log2(np.maximum(f, 1)), [np.log2(a) for a, _ in p], [b for _, b in p])
    H = (10 ** (g / 20)).astype(F)
    X = np.fft.rfft(x, axis=0); X *= H if x.ndim == 1 else H[:, None]; return np.fft.irfft(X, n, axis=0).astype(F)
def _bw(n, hz, o, hi):
    f = np.fft.rfftfreq(n, 1 / SR); r = (np.maximum(f, 1e-3) / hz) ** (2 * o); return np.sqrt(r / (1 + r) if hi else 1 / (1 + r)).astype(F)
def _ap(x, H):
    X = np.fft.rfft(x, axis=0); X *= H if x.ndim == 1 else H[:, None]; return np.fft.irfft(X, len(x), axis=0).astype(F)
def pad2(x, f):                       # one-shots: room, so that the circular filters do not wrap
    k = smooth_n(len(x) + 4096) - len(x); z = np.zeros((k,) + x.shape[1:], F); return f(np.concatenate([x, z]))[:len(x)]
def lp(x, hz, o=2): return _ap(x, _bw(len(x), hz, o, False))
def hp(x, hz, o=2): return _ap(x, _bw(len(x), hz, o, True))
def bp(x, a, b, o=2): return _ap(x, _bw(len(x), a, o, True) * _bw(len(x), b, o, False))
def lp1(x, hz, o=2): return pad2(x, lambda y: lp(y, hz, o))
def hp1(x, hz, o=2): return pad2(x, lambda y: hp(y, hz, o))
def bp1(x, a, b, o=2): return pad2(x, lambda y: bp(y, a, b, o))
# ---------------------------------------------------------------- distortion (oversampled)
def shape(x, fn, os=4):
    if x.ndim == 2: return np.stack([shape(x[:, i], fn, os) for i in range(x.shape[1])], 1)
    n = len(x); X = np.fft.rfft(x.astype(F)); m = n * os; Z = np.zeros(m // 2 + 1, np.complex64); Z[:len(X)] = X; del X; y = np.fft.irfft(Z, m); del Z; y *= os; y = fn(y).astype(F)
    Y = np.fft.rfft(y)[:n // 2 + 1]; del y; return (np.fft.irfft(Y, n) / os).astype(F)
def sat(x, g=1.0, os=2): k = np.tanh(g); return shape(x, lambda y: np.tanh(y * g) / k, os)
def fold(x, g=2.0, os=4): return shape(x, lambda y: np.sin(y * g), os)
def asym(x, g=3.0, b=0.25, os=4): return shape(x, lambda y: np.tanh(y * g + b) - np.tanh(b), os)
def crush(x, bits=6, hold=4):
    y = np.repeat(x[::hold], hold, axis=0)[:len(x)]; q = 2 ** (bits - 1); return (np.round(y * q) / q).astype(F)
# ---------------------------------------------------------------- dynamics
B = 32
def _blocks(e):                       # max per block of 32
    n = len(e); k = -(-n // B); z = np.zeros(k * B, F); z[:n] = e; return z.reshape(k, B).max(1)
def _curve(g, n): return np.interp(np.arange(n), np.arange(len(g)) * B + B / 2, g).astype(F)
def follow(e, att, rel, loop=True):
    a = np.exp(-B / SR / max(att, 1e-5)); r = np.exp(-B / SR / rel); s = 0.0; out = np.empty(len(e))
    for p in range(2 if loop else 1):
        for i, v in enumerate(e.tolist()):
            s = v + (s - v) * (a if v > s else r); out[i] = s
    return out
def comp(x, thr=-18, ratio=4, att=0.005, rel=0.09, gain=0.0, key=None, loop=True, knee=6):
    k = x if key is None else key; e = np.abs(k) if k.ndim == 1 else np.abs(k).max(1)
    l = 20 * np.log10(follow(_blocks(e), att, rel, loop) + 1e-6); o = l - thr
    o = np.where(o < -knee / 2, 0, np.where(o > knee / 2, o, (o + knee / 2) ** 2 / (2 * knee)))
    g = _curve(10 ** ((gain - o * (1 - 1 / ratio)) / 20), len(x)); return x * (g if x.ndim == 1 else g[:, None])
def ott(x, amt=0.6, out=0.0, split=(120, 2200), tgt=(-16, -18, -22), loop=True):
    """three band upward and downward compression: the sound of modern bass music"""
    lo = lp(x, split[0]); hi = hp(x, split[1]); mid = x - lo - hi; y = 0
    for b, t in zip((lo, mid, hi), tgt):
        e = np.abs(b) if b.ndim == 1 else np.abs(b).max(1)
        l = 20 * np.log10(follow(_blocks(e), 0.004, 0.06, loop) + 1e-5); g = np.clip((t - l) * amt, -24, 15); g = np.where(l < -55, np.maximum(g - (-55 - l) * 1.5, -40), g)
        c = _curve(10 ** (g / 20), len(x)); y = y + b * (c if b.ndim == 1 else c[:, None])
    return (y * db(out)).astype(F)
def limit_gain(peak, ceil=0.89, rel=0.08, loop=True):
    b = _blocks(peak); w = np.minimum(1.0, ceil / np.maximum(b, 1e-9))
    w = np.minimum(np.minimum(np.roll(w, 1), np.roll(w, -1)), np.minimum(w, np.roll(w, -2))); r = np.exp(-B / SR / rel); s = 1.0; o = np.empty(len(w))
    for p in range(2 if loop else 1):
        for i, v in enumerate(w.tolist()): s = v if v < s else min(v, 1 + (s - 1) * r); o[i] = s
    return _curve(np.minimum(o, np.minimum(np.roll(o, -1), np.roll(o, 1))), len(peak))
def limit(x, ceil=0.89, rel=0.08, loop=True):
    p = np.abs(x) if x.ndim == 1 else np.abs(x).max(1); g = limit_gain(p, ceil, rel, loop); return np.clip(x * (g if x.ndim == 1 else g[:, None]), -ceil, ceil)
# ---------------------------------------------------------------- space
def ir(dur=2.0, lo=1.0, hi=0.35, pre=0.012, width=1.0, bright=9000, er=0.5):
    """synthetic room: noise whose high end dies faster, plus early reflections"""
    n = secs(dur * 1.25); t = tt(n); out = []
    for c in range(2):
        y = np.zeros(n, F); w = white(n)
        for a, b, m in ((60, 400, lo), (400, 2500, (lo + hi) / 2), (2500, bright, hi)): y += bp(w, a, b) * np.exp(-6.9 * t / (dur * m))
        y *= np.minimum(1, t / 0.008)
        for k in range(10):
            i = secs(rng.uniform(0.002, 0.06)); y[i] += er * rng.choice([-1, 1]) * np.exp(-i / SR / 0.03)
        out.append(np.concatenate([np.zeros(secs(pre), F), y]))
    r = np.stack(out, 1); m = r.mean(1, keepdims=True); r = m + (r - m) * width; return r / np.sqrt((r ** 2).sum(0).mean())
def conv(x, h, n=None, loop=True):    # circular for loops, else the tail is added to the length
    x = ste(x); L = len(x) if loop else len(x) + len(h); n = L if loop else smooth_n(L)
    if loop and len(h) > n: h = h[:n]
    return np.stack([np.fft.irfft(np.fft.rfft(x[:, i].astype(F), n) * np.fft.rfft(h[:, i].astype(F), n), n)[:L] for i in range(2)], 1).astype(F)
def echo(x, d, fb=0.45, lpf=4500, hpf=250, pong=True):
    """feedback delay of d samples as a closed formula in the frequency domain: steady state, so it loops perfectly"""
    x = ste(x); n = len(x); f = np.fft.rfftfreq(n, 1.0); w = np.exp(-2j * np.pi * f * d) * _bw(n, lpf, 1, False) * _bw(n, hpf, 1, True); w = w.astype(np.complex64); g = fb * w; X = np.fft.rfft(x, axis=0)
    if pong: m = X.mean(1); dn = 1 / (1 - g * g); Y = np.stack([m * w * dn, m * w * g * dn], 1)
    else: Y = X * (w / (1 - g))[:, None]
    return np.fft.irfft(Y, n, axis=0).astype(F)
def delayed(x, d): return np.roll(x, d, 0)
def chorus(x, ms=12, depth=3.5, rate=0.6, mix=0.5):   # whole cycles per loop keep it seamless
    n = len(x); x = ste(x); k = max(1, round(rate * n / SR)); i = np.arange(n); out = np.empty_like(x)
    for c in range(2):
        d = (ms + depth * np.sin(2 * np.pi * (k * i / n + c * 0.25))) * SR / 1000; p = i - d; a = np.floor(p).astype(int); f = (p - a).astype(F); s = x[:, c]; out[:, c] = s[a % n] * (1 - f) + s[(a + 1) % n] * f
    return x * (1 - mix * 0.5) + out * mix
def widen(x, k=1.5):
    m = x.mean(1, keepdims=True); return m + (x - m) * k
def mono_low(x, hz=130):
    l = lp(x, hz); return x - l + l.mean(1, keepdims=True)
# ---------------------------------------------------------------- measure
def kweight(x):
    n = len(x); f = np.fft.rfftfreq(n, 1 / SR); hs = 1 + (db(4) - 1) * (f / 2100) ** 2 / (1 + (f / 2100) ** 2); return _ap(x, (hs * _bw(n, 38, 1, True)).astype(F))
def lufs(x):
    k = kweight(ste(x)); w = secs(0.4); p = (k ** 2).sum(1); m = max(1, len(p) // (w // 4)); c = np.concatenate([[0], np.cumsum(p, dtype=np.float64)])
    i = np.arange(0, max(1, len(p) - w), w // 4); z = (c[np.minimum(i + w, len(p))] - c[i]) / w; l = -0.691 + 10 * np.log10(z + 1e-12); g = l > -70
    if not g.any(): return -99.0
    r = -0.691 + 10 * np.log10(z[g].mean()) - 10; g &= l > r; return float(-0.691 + 10 * np.log10(z[g].mean()))
# ---------------------------------------------------------------- files
def save(path, x, dither=True):
    x = np.clip(x, -0.999, 0.999); y = x * 32767
    if dither: y = y + np.random.default_rng(1).random(y.shape) - 0.5
    with wave.open(path, 'wb') as w:
        w.setnchannels(1 if x.ndim == 1 else x.shape[1]); w.setsampwidth(2); w.setframerate(SR); w.writeframes(np.round(y).clip(-32767, 32767).astype('<i2').tobytes())
def load(path):
    with wave.open(path) as w:
        d = np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(F) / 32767; return d.reshape(-1, w.getnchannels()) if w.getnchannels() > 1 else d
def png(path, img):                   # (h,w,3) uint8
    h, w, _ = img.shape; raw = b''.join(b'\0' + img[i].tobytes() for i in range(h))
    def c(t, d): return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + c(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + c(b'IDAT', zlib.compress(raw, 6)) + c(b'IEND', b''))
