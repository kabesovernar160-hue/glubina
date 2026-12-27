import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glub import *
reset()
# Adult tree, 40 high: leaning trunk, uneven wide crown, forked limbs reach outward with round pods.
B, G = Geo(), Geo()
trunk = bez((0,0,0), (5,0,6), (-4,0,12), (1,0,19), 4)
B.tube(trunk, [2.6,1.7,1.5,1.4,1.3], 6, cap0=True, cap1=True)
for i in range(4):
    a = i*1.57 + .4
    B.tube([(0,0,2.6), polar(a,3.6,1.1), polar(a,7,0)], [1.1,.8,0], 4, tip=True)
def pod(c, r, sides=5):
    G.lathe(c, [(0,-r),(r*.95,-r*.35),(r*.8,r*.5),(0,r)], sides)
# (trunk ring, angle, limb reach, limb end height, twigs [(angle offset, extra reach, height, pod radius)])
limbs = [
    (4, .3, 10, 31, [(-.5,8,33,1.3),(.35,9.5,29,1.6),(.1,2,38,1.2)]),
    (3, 2.1, 12, 24, [(-.4,6,29,1.5),(.3,7,22,1.3),(0,3.5,31,1.1)]),
    (4, 3.6, 8, 33, [(-.6,8,36,1.4),(.45,9,31,1.6),(.2,-3,38.8,1.2)]),
    (3, 5.1, 11, 27, [(-.45,6,31,1.3),(.4,7.5,25,1.5),(.1,4,34,1.2)]),
]
for idx, a, reach, top, twigs in limbs:
    s = trunk[idx].lerp(trunk[idx-1], .15); e = polar(a, reach, top)
    B.tube(bez(s, s + V((0,0,5)), polar(a, reach*.75, top - 6), e, 4), [.95,.95,.8,.66,.54], 5, cap1=True)
    for da, ext, z, r in twigs:
        t = polar(a + da, reach + ext, z)
        d = (e - polar(a, reach*.75, top-6)).normalized()
        B.tube(bez(e - d*.9, e + d*3, t + V((0,0,2.5)) - polar(a+da,2.5,0), t, 3), [.4,.38,.28,.16], 4)
        pod(t, r, 4 if (idx, da) == (3, 0) else 5)  # one cheaper pod keeps the total at 800
finish('GlowTree_B', [B.obj('Body'), G.obj('Glow')], 800)
