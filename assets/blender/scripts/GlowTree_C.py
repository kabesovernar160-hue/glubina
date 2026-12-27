import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glub import *
reset()
# Old giant, 60 high: massive trunk, bell-shaped caps in tiers with glowing tendrils.
R = random.Random(5); B, G = Geo(), Geo()
trunk = bez((0,0,0), (7,0,16), (-7,2,32), (0,0,54), 7)
B.tube(trunk, [5,3.3,2.8,2.6,2.4,2.1,1.8,1.4], 7, cap0=True)
for i in range(5):
    a = i*1.257 + .3
    B.tube([(0,0,6), polar(a,6.5,2.4), polar(a,12,0)], [2,1.5,0], 4, tip=True)
def bell(c, r, h, n, length, off):
    B.lathe(c, [(0,-h*.05),(r*.6,-h*.42),(r,-h),(r*.78,-h*.3),(0,0)], 9, wave=.05)
    for k in range(n):
        a = off + 2*math.pi*k/n; l = length*R.uniform(.7,1.25); q = V(c) + polar(a, r*.7, -h*.66)
        w = polar(a+1.5, .9, 0)
        G.tube([q, q + w - V((0,0,l*.5)), q - V((0,0,l))], [.55,.75,0], 3, tip=True)
bell((0,0,60), 16, 9, 9, 13, 0)
for idx, a, reach, z, r in ((3,.3,14,41,8.5),(4,2.6,14,47,8),(2,4.1,13,34,7.5)):
    c = polar(a, reach, z); p = trunk[idx]
    B.tube(bez(p, p + polar(a, reach*.7, 1), c - V((0,0,9)), c - V((0,0,.8)), 4), [1.3,1.1,.9,.7,.5], 4)
    bell(c, r, 5, 5, 9, a)
finish('GlowTree_C', [B.obj('Body'), G.obj('Glow')], 800)
