import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glub import *
reset()
# Horns, 12 high: antlers that fork twice, glowing tips.
B, G = Geo(), Geo()
B.lathe((0,0,0), [(0,0),(2.1,0),(1.5,.8),(0,1.3)], 7, wave=.1)
def horn(p, a, out, up, r, depth):
    p = V(p); q = p + polar(a, out*.65, up*.4); e = p + polar(a, out, up)
    B.tube([p, q, e], [r, r*.85, r*.68], 5, cap0=True, cap1=True)
    if depth == 0:
        d = (e - q).normalized()
        G.tube([e - d*.1, e + d*.45, e + d*1.3 + V((0,0,.25))], [r*.72, r*.8, 0], 5, cap0=True, tip=True); return
    horn(e - (e-q).normalized()*.15, a + .75, out*.62, up*.72, r*.7, depth-1)
    horn(e - (e-q).normalized()*.15, a - .65, out*.8, up*.55, r*.68, depth-1)
for a, out, up, r, d in ((.2,2.3,4.5,.95,2), (2.2,2.7,3.6,.85,1), (4.0,2.5,4.2,.85,1), (5.2,3.0,2.6,.7,1)):
    horn(polar(a,.5,.5), a, out, up, r, d)
finish('Coral_B', [B.obj('Body'), G.obj('Glow')], 800)
