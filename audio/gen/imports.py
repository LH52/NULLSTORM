"""Writes missing .import files: QOA compression, loops for music and wind. Godot fills in the rest"""
import os, sys
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
ONCE = ('win_end',)
for d in ('sfx', 'music'):
    for f in sorted(os.listdir(os.path.join(A, d))):
        p = os.path.join(A, d, f + '.import')
        if f.endswith('.wav') and (not os.path.exists(p) or 'compress/mode=2' not in open(p).read()):
            loop = d == 'music' or f.startswith('wind')
            open(p, 'w').write('[remap]\n\nimporter="wav"\ntype="AudioStreamWAV"\n\n[params]\n\nforce/8_bit=false\nforce/mono=false\nforce/max_rate=false\nforce/max_rate_hz=44100\nedit/trim=false\nedit/normalize=false\nedit/loop_mode=%d\nedit/loop_begin=0\nedit/loop_end=-1\ncompress/mode=2\n' % (2 if loop else 1))
