import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glub import *
reset()
# Tall grass tuft, 8 wide, 7 high: thick blades, glowing tips.
R = random.Random(11); B, G = Geo(), Geo()
N = 15
for i in range(N):
    a = i*2.4; k = (i+.5)/N; r0 = 1.5*math.sqrt(k); h = 7*(1-.45*k)*R.uniform(.92,1)
    s = polar(a, r0, 0); e = polar(a + R.uniform(-.3,.3), 1 + 3.5*k, h)
    p = bez(s, s + V((0,0,h*.5)), polar(a, r0 + .6*k, h*.85), e, 4)
    B.tube(p[:4], [.3,.36,.28,.17], 3, cap0=True, cap1=True)
    G.tube(p[3:], [.17,0], 3, cap0=True, tip=True)
finish('GlowGrass_A', [B.obj('Body'), G.obj('Glow')], 400)
