import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glub import *
reset()
# Young tree, 25 high: thin S-stem, arms curl over and carry clusters of round fruit.
R = random.Random(3); B, G = Geo(), Geo()
stem = bez((0,0,0), (3.2,0,7), (-3,1,13), (.6,0,20), 7)
B.tube(stem, [1.15,.8,.7,.62,.55,.47,.4,.3], 5, cap0=True, cap1=True)
for i in range(3):
    a = i*2.09 + .5
    B.tube([(0,0,1.6), polar(a,1.7,.7), polar(a,3.6,0)], [.6,.45,0], 4, tip=True)
def fruit(top, s):
    G.lathe(top, [(0,-2*s),(.75*s,-1.45*s),(.7*s,-.7*s),(0,0)], 5)
arms = [(4,.2,6.5,3.6),(4,3.4,4.2,3),(5,2.3,7.2,4.4),(5,4.7,5.4,3),(6,1.2,4.6,4.8),(6,3.7,6,4),(7,5.5,3.4,4.6)]
for idx, a, reach, up in arms:
    p = stem[idx]
    end = p + polar(a, reach*.86, -up*.12)
    pts = bez(p, p + polar(a, reach*.1, up*1.4), p + polar(a, reach*1.2, up*1.5), end, 6)
    B.tube(pts, [.36,.32,.29,.25,.21,.16,.1], 4, cap0=True, cap1=True)
    fruit(end + V((0,0,.2)), R.uniform(.95,1.3))
    if idx != 7: fruit(pts[4] - V((0,0,.05)), .6)
finish('GlowTree_A', [B.obj('Body'), G.obj('Glow')], 800)
