import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glub import *
reset()
# Low carpet, 10 wide, 3 high: uneven mossy pad with short curved shoots and glowing beads.
R = random.Random(21); B, G = Geo(), Geo()
B.lathe((0,0,0), [(0,0),(4.6,0),(3.4,.65),(0,1.05)], 10, wave=.09)
N = 28
for i in range(N):
    a = i*2.4; k = (i+.5)/N; r0 = 4.1*math.sqrt(k); h = R.uniform(1.9,2.9)*(1.05-.35*k)
    base = .75*(1-k) ; lean = .35 + .9*k
    s = polar(a, r0, max(base - .1, .05)); m = polar(a, r0 + lean*.35, h*.62)
    e = polar(a + R.uniform(-.25,.25), r0 + lean, h)
    B.tube([s, m, e], [.46,.36,0], 3, tip=True)
    if i % 3 == 0: G.lathe(e - V((0,0,.3)), [(0,0),(.36,.36),(0,.8)], 4)
finish('GlowGrass_B', [B.obj('Body'), G.obj('Glow')], 400)
