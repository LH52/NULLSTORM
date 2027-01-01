"""python3 look.py out.png file.wav ...   spectrograms (log frequency 30 Hz..18 kHz, 80 dB) with the waveform on top, 4 per row"""
import sys
from synth import *
def spec(x, W=300, H=170):
    m = ste(x).mean(1); N = 2048; n = len(m); m = np.concatenate([np.zeros(N // 2, F), m, np.zeros(N, F)]); hop = n / W; w = np.hanning(N)
    A = np.stack([np.abs(np.fft.rfft(m[int(i * hop):int(i * hop) + N] * w)) for i in range(W)], 1) / (N / 4); f = np.geomspace(18000, 30, H) * N / SR; lo = np.floor(f).astype(int); fr = (f - lo)[:, None]
    l = 20 * np.log10(A[lo] * (1 - fr) + A[lo + 1] * fr + 1e-9) + 10 * np.log10(np.geomspace(18000, 30, H) / 300)[:, None]; v = np.clip((l + 80) / 75, 0, 1); im = np.stack([np.clip(v * 2.2 - .5, 0, 1), np.clip(v * 2 - 1.0, 0, 1), np.clip(np.sin(v * 3.1) * .9 + np.clip(v * 4 - 3, 0, 1), 0, 1)], 2)
    wv = np.zeros((40, W, 3)); p = np.abs(ste(x)).max(1); 
    for i in range(W): h = int(40 * min(1, p[int(i * n / W):int((i + 1) * n / W) + 1].max())); wv[40 - h:, i] = (.2, 1, .8)
    return (np.concatenate([wv, im, np.ones((4, W, 3)) * .5]) * 255).astype(np.uint8)
def sheet(path, xs, cols=4, **k):
    s = [np.pad(spec(x, **k), ((0, 0), (0, 4), (0, 0)), constant_values=128) for x in xs]; 
    while len(s) % cols: s.append(np.zeros_like(s[0]))
    png(path, np.concatenate([np.concatenate(s[i:i + cols], 1) for i in range(0, len(s), cols)]))
if __name__ == '__main__': sheet(sys.argv[1], [load(f) for f in sys.argv[2:]])
