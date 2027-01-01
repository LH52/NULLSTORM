"""Musical hits, all in C without a third, so that they fit any chord; the game shifts them to the key of the track"""
import os, sys
import synth as S
from synth import *
from inst import *
DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sfx')
def T_(s): return Track('st', 120, 0, bars=4, stems=1, seed_=s)
def done(t, name, lv=-12, sec=4.5):
    x = t.stem[0] + conv(hp(t.rev[0], 160), t.irs) * .6 + (echo(t.dly[0], t.st * 2, .4) if t.dly[0].any() else 0); x = hp(x, 28)[:secs(sec)]; x = x - 0
    for _ in range(3): x = limit(x * db(lv - lufs(x[:secs(1.2)])), .93, .06, False)
    k = np.nonzero(np.abs(x).max(1) > .003)[0][-1]; save(os.path.join(DIR, 'st_%s.wav' % name), fade(x[:k + 1], .0003, .25)); print(name, round(k / SR, 2), 's', round(lufs(x), 1))
def brass(t, ns, d=3.0, fc=300, env=3500, dec=.5): return ott(sat(poly(t, ns, 'saw', 7, .22, .9, .015, .9, .5, .25, fc, env, dec, 1.0, sub=.4, drift=.03), d, 4), .3)
def n(*a): return [(s, l, m, v, '') for s, l, m, v in a]
def boss():
    t = T_(1); t.add(0, brass(t, n((0, 12, 24, 1.2), (0, 12, 31, 1), (0, 12, 36, 1.1), (0, 12, 43, .7), (0, 12, 49, .4)), 5, 180, 4200, .8), -11, rev=.5); t.add(0, choir(t, n((0, 12, 48, 1), (0, 12, 55, 1), (0, 12, 60, 1), (0, 12, 61, .6)), 'ao', 8), -18, rev=.9); t.add(0, every(t, impact(3.5, 32), [0]), -12, rev=.3); t.add(0, every(t, crash(), [0]), -22, rev=.4); done(t, 'boss', -10, 5)
def room_clear():
    t = T_(2); a = [(i * .75, 10 - i * .75, m, 1, '') for i, m in enumerate((48, 55, 60, 67, 72, 74, 79))]; t.add(0, poly(t, a, 'saw', 7, .15, 1, .004, .8, .4, .6, 1500, 5000, .4, .8), -14, rev=.6, dly=.25); t.add(0, fm(t, n((5, 8, 84, 1), (5, 8, 91, .8), (5.5, 7, 96, .7)), 3.5, 2, .3, d=.9, r=.5), -22, rev=.8, dly=.4); t.add(0, every(t, impact(2.5, 41), [0]), -17, rev=.2); done(t, 'room_clear', -13, 4.5)
def upgrade():
    t = T_(3); t.add(0, fm(t, n(*[(i * .5, 5, m, 1) for i, m in enumerate((60, 67, 74, 79, 84, 91))]), 2, 2.5, .2, d=.7, r=.3), -15, rev=.6, dly=.4); t.add(0, poly(t, n((3, 9, 48, 1), (3, 9, 55, 1), (3, 9, 62, 1), (3, 9, 67, 1), (3, 9, 72, 1)), 'saw', 7, .16, 1, .05, 1, .5, .6, 700, 3500, .5), -18, rev=.7); done(t, 'upgrade', -15, 4)
def wave_():
    t = T_(4); t.add(0, brass(t, n((0, 1.2, 36, 1), (0, 1.2, 43, 1), (0, 1.2, 24, 1), (2, 6, 36, 1.2), (2, 6, 43, 1.2), (2, 6, 24, 1.2), (2, 6, 48, 1), (2, 6, 50, .6)), 4, 250, 4500, .3), -12, rev=.5); t.add(0, every(t, tom(60, .6), [0, 2]), -17, rev=.5); t.add(0, every(t, impact(2, 36), [2]), -16); done(t, 'wave', -13, 3)
def overdrive():
    t = T_(5); t.add(0, poly(t, n(*[(0, 14, m, 1) for m in (36, 48, 55, 60, 67, 72, 79)]), 'saw', 7, .2, 1, .003, 1.5, .5, .8, 600, 9000, .7, 1.2, drive=.5), -12, rev=.5); g = [(i * .5, .5, 72 + m, 1, '') for i, m in enumerate((0, 7, 12, 14, 19, 24, 19, 24, 26, 31, 36))]; t.add(0, poly(t, g, 'sq', 3, .1, .8, .002, .2, .5, .05, 5000), -19, rev=.5, dly=.5); t.add(0, every(t, impact(3, 36), [0]), -14); done(t, 'overdrive', -12, 4.5)
def rank_up():
    t = T_(6); t.add(0, poly(t, n((0, .9, 60, 1), (0, .9, 67, 1), (1, .9, 67, 1), (1, .9, 74, 1), (2, 5, 72, 1.1), (2, 5, 79, 1.1), (2, 5, 60, 1), (2, 5, 84, .8)), 'saw', 7, .15, 1, .003, .4, .5, .3, 1500, 6000, .2), -14, rev=.45, dly=.3); t.add(0, every(t, kick(50), [2]), -19); done(t, 'rank_up', -15, 3)
def death():
    t = T_(7); x = choir(t, n(*[(0, 18, m, 1) for m in (36, 43, 48, 49, 55, 60)]), 'oau', 6, r=1.0) + .5 * brass(t, n((0, 16, 24, 1), (0, 16, 31, 1), (0, 16, 37, .8)), 3, 200, 2500, .6); N = len(x); u = np.arange(N) / SR; r = np.maximum(.12, 1 - u / 3.2); p = np.cumsum(r).astype(int) % N; t.add(0, x[p], -13, rev=.8); t.add(0, every(t, impact(3.5, 30), [0]), -13, rev=.3); done(t, 'death', -12, 5.5)
def win():
    t = T_(8); m = [(0, 2), (7, 2), (12, 2), (14, 2), (19, 8)]; s = 0; ns = []
    for a, l in m: ns += [(s, l * .95, 60 + a, 1, ''), (s, l * .95, 48 + a, .8, ''), (s, l * .95, 67 + a, .6, '')]; s += l
    t.add(0, poly(t, ns, 'saw', 7, .15, 1, .005, .5, .7, .4, 1800, 5000, .3), -13, rev=.5, dly=.2); t.add(0, every(t, impact(3, 36), [0, 8]), -16); t.add(0, every(t, crash(), [8]), -23, rev=.3); done(t, 'win', -12, 6)
for f in (boss, room_clear, upgrade, wave_, overdrive, rank_up, death, win):
    if f is wave_: f.__name__ = 'wave'
    if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]: f()
