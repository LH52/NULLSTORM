"""python3 check.py [track ...]: loudness of the layers, seam, DC, silence, stereo, timing. Problems get a '!!'"""
import sys, os, glob
from synth import *
from inst import OUT
def one(name):
    fs = sorted(glob.glob(os.path.join(OUT, name + '_?.wav'))) or [os.path.join(OUT, name + '.wav')]; st = [load(f) for f in fs]; n = len(st[0]); assert all(len(x) == n for x in st); m = sum(st); bad = []
    for i, x in enumerate(st + [m]):
        w = 'layer %d' % i if i < len(st) else 'mix'
        if abs(x.mean()) > .002: bad.append('%s DC %.4f' % (w, x.mean()))
        y = np.roll(hp(x, 5000).mean(1), n // 2); e = np.sqrt(np.convolve(y ** 2, np.ones(64) / 64, 'same')); s = e[n // 2 - 40:n // 2 + 40].max(); beat = n / 128; near_ = max(e[int(n // 2 + k * beat) - 40:int(n // 2 + k * beat) + 40].max() for k in (4, 8, 16, 32, -16, -32))
        if s > max(3.0 * near_, .02) : bad.append('%s seam %.3f, other bar lines %.3f' % (w, s, near_))
        k = secs(1.0); q = np.sqrt((x[:n // k * k].reshape(-1, k, 2) ** 2).mean((1, 2))); z = int((q < .002).sum())
        if z: bad.append('%s silent for %d s' % (w, z))
        c = np.corrcoef(x.T)[0, 1]; cl = np.corrcoef(lp(x, 120).T)[0, 1]
        if c < .2 or cl < .9: bad.append('%s stereo %.2f low %.2f' % (w, c, cl))
    e = hp(st[0], 1500).mean(1) ** 2; h = 128; fl = np.log(e[:n // h * h].reshape(-1, h).mean(1) + 1e-7); d = np.maximum(np.diff(fl, prepend=fl[-1]), 0); ph = (np.arange(len(d)) * h / (n / 512)) % 1; r = np.abs((d ** 2 * np.exp(2j * np.pi * ph)).sum()) / (d ** 2).sum(); a = np.angle((d ** 2 * np.exp(2j * np.pi * ph)).sum()) / 2 / np.pi * n / 512 / SR * 1000
    secl = [lufs(m[i * n // 4:(i + 1) * n // 4]) for i in range(4)]
    X = np.abs(np.fft.rfft(m.mean(1))) ** 2; f = np.fft.rfftfreq(n, 1 / SR); b = [30, 60, 120, 250, 500, 1000, 2000, 4000, 8000, 16000]; sp = np.array([10 * np.log10(X[(f >= b[i]) & (f < b[i + 1])].sum() / X.sum()) for i in range(9)]); tgt = np.array([-7, -5, -8, -11, -12.5, -14, -16, -18, -21])      # what loud club music looks like per octave
    print('%-8s %5.1fs mix %5.1f LUFS, layers %s, quarters %s, peak %.2f crest %.1f, grid %.2f (%+.0f ms)' % (name, n / SR, lufs(m), ' '.join('%.0f' % lufs(x) for x in st), ' '.join('%.1f' % v for v in secl), np.abs(m).max(), 20 * np.log10(np.abs(m).max() / np.sqrt((m ** 2).mean())), r, a)); print('         octaves from 30 Hz against target: ' + ' '.join('%+.0f' % v for v in sp - tgt) + ''.join('\n      !! ' + b for b in bad), flush=True)
for t in sys.argv[1:] or sorted({os.path.basename(f)[:-4].rsplit('_', 1)[0] for f in glob.glob(OUT + '/*.wav')}): one(t)
