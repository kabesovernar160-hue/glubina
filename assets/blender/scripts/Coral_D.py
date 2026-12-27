import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glub import *
reset()
# Tubes, 9 high: a bunch of pipes, a glowing bud sits in each mouth.
B, G = Geo(), Geo()
B.lathe((0,0,0), [(0,0),(2.9,0),(2.2,.8),(0,1.2)], 8, wave=.1)
for a, d, h, r, lean in ((0,0,8.6,1.0,.04),(.4,1.7,6.6,.9,.16),(1.6,1.6,5.2,.8,.2),(2.7,1.8,7.3,.95,.13),(3.8,1.7,4.2,.75,.24),(4.7,1.7,6.0,.85,.18),(5.6,1.9,3.4,.7,.28)):
    base = polar(a, d, .3)
    for g, prof in ((B, [(0,0),(r*.8,0),(r*.72,h*.5),(r*1.15,h),(r*.82,h+.05),(r*.7,h-.5),(0,h-.5)]),
                    (G, [(0,h-.55),(r*.66,h-.45),(r*.7,h+.15),(0,h+.75)])):
        b = len(g.v); g.lathe((0,0,0), prof, 7)
        for i in range(b, len(g.v)):
            p = g.v[i]; k = lean*p.z*(.4 + .6*p.z/h); g.v[i] = p + base + polar(a, k, 0)
finish('Coral_D', [B.obj('Body'), G.obj('Glow')], 800)
