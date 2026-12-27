import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glub import *
reset()
def zhg():
    # Open thorny claw: arms crawl out low, rise, and hook back in over the prey.
    B,G = Geo(),Geo()
    B.lathe((0,0,0),[(0,0),(1.3,0),(1.5,.5),(.8,1.15),(0,1.35)],7,wave=.1)
    # angle, reach, height, how far the hook closes in
    arms=[(-.15,3.7,5.0,1.3),(.95,3.3,3.3,1.2),(2.0,3.4,4.2,1.1),(3.05,3.8,6.0,2.0),(4.15,3.4,2.9,1.2),(5.2,3.3,3.9,1.1)]
    for a,r,h,inn in arms:
        r*=.86
        p=bez(polar(a,.6,.55),polar(a+.35,r*1.15,-.1),polar(a-.1,r*1.35,h*.8),polar(a,r-inn*.55,h*.93),7)
        rad=[.52,.46,.4,.35,.3,.26,.22,.18]
        B.tube(p,rad,4,cap0=True,cap1=True)
        t=(p[7]-p[6]).normalized(); inward=polar(a,-1,0)
        e=p[7]; G.tube([e-t*.05,e+t*.35+inward*.1,e+inward*inn*.95-V((0,0,.25))],[.2,.33,0],4,cap0=True,tip=True)
        for i in range(1,7):
            d=(p[i+1]-p[i-1]).normalized(); side=polar(a+math.pi/2,1,0)
            n=d.cross(side).normalized()
            if n.dot(polar(a,1,-.3))<0: n=-n   # thorns on the outer side
            q=(n+side*(.55 if i%2 else -.55)).normalized(); c=p[i]; L=.8-.06*i
            tip=c+q*(rad[i]+L)+d*.3
            if tip.z<.15: continue   # no thorns poking into the ground
            B.tube([c+q*rad[i]*.3,tip],[.2,0],3,cap0=True,tip=True)
    return B.obj('Body'),G.obj('Glow')
finish('Zhguchka', list(zhg()), 800)
