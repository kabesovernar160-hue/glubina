import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glub import *
reset()
def svet_a():
    # Upright: big round fruit held in an open claw of four sepals.
    B,G = Geo(),Geo()
    B.tube(bez((0,0,0),(.35,0,.6),(-.25,0,1.1),(0,0,1.75),4),[.42,.26,.22,.26,.42],5,cap0=True,cap1=True)
    for i in range(4):
        a=math.pi/4+i*math.pi/2
        B.tube([polar(a,.1,1.6),polar(a,.85,1.85),polar(a,1.12,2.6),polar(a,.95,3.3)],[.2,.24,.17,0],4,cap0=True,tip=True)
    for i in range(3): leaf(B,.5+i*2.1,1.5,.75,.45)
    G.lathe((0,0,1.7),[(0,0),(.62,.22),(.85,.85),(.6,1.45),(0,1.7)],7)
    return B.obj('Body'),G.obj('Glow')
finish('Svetlyak_A', list(svet_a()), 500)
