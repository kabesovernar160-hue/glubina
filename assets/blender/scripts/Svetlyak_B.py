import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glub import *
reset()
def svet_b():
    # Hook: thick stem bends over, one heavy pear hangs from it.
    B,G = Geo(),Geo()
    p=bez((-.7,0,0),(-1.5,0,2.6),(-.5,0,4.6),(.75,0,3.0),7)
    B.tube(p,[.42,.32,.27,.24,.22,.2,.2,.3],5,cap0=True,cap1=True)
    G.lathe((.78,0,1.05),[(0,0),(.6,.3),(.78,.8),(.42,1.5),(.2,2.05),(0,2.1)],7)
    for a in (2.6,3.9,.6): leaf(B,a,1.7,.9,.7)
    # Leaves sit at the stem base; stem base is the pivot.
    n=len(B.v)-3*13
    for i in range(n): B.v[i]=B.v[i]+V((.7,0,0))
    G.v=[v+V((.7,0,0)) for v in G.v]
    return B.obj('Body'),G.obj('Glow')
finish('Svetlyak_B', list(svet_b()), 500)
