import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from wreck_kit import *
reset()
prof=((14.4,-11.9,18.8,3.6),(16.9,-11.2,17.2,2.95),(18.6,-10.8,16.2,2.8),(20.6,-10.4,15.2,2.68),(22,-10.1,14.5,2.58),(22.75,-9.5,13.3,2.1))
def foil(s): return math.sqrt(max(0,1-((.3-s)/.3)**2)) if s<.3 else 1 if s<.52 else 1-((s-.52)/.48)**1.8*.93
SS=(.02,.1,.2,.32,.52,.68,.84,1)
def ring(y,z,L,w,jag=0): 
    S=[(s,1) for s in SS]+[(s,-1) for s in reversed(SS)]
    return [Vector((k*foil(s)*w,y+(nz(s*5,k,3)*2.4*jag),z+s*L)) for s,k in S]
body=loft([ring(*p,jag=1 if i==0 else 0) for i,p in enumerate(prof)])
def half(y):
    for a,b in zip(prof,prof[1:]):
        if y<=b[0]: t=max(0,(y-a[0])/(b[0]-a[0])); return [a[i]+(b[i]-a[i])*t for i in range(1,4)]
    return prof[-1][1:]
def side(y,z): z0,L,w=half(y); return foil(min(1,max(0,(z-z0)/L)))*w
def warp(p):  # dented roof edge
    d=max(0,(p.z*.55+(p.y-19)*.8)-4.2); return p+Vector((nz(p.x,p.y,p.z)*.3*min(d,1),-d*.45,-d*.2))
def three(k):  # blocky 3, 4.8 high, follows the side of the sail; k=1 starboard, -1 port
    H=[(1.5,.45),(1.5,2),(.9,2.6),(-.9,2.6),(-1.5,2),(-1.5,1.3),(-.5,1.3),(-.5,1.6),(.5,1.6),(.5,.5),(-.6,.5)]
    O=[(1.1,0)]+H+[(u,-v) for u,v in reversed(H)]; R=[]
    for o in(-.35,.25):
        R.append([Vector((k*(side(19.35+v*.93,-3.6-u*k*1.05)+o),19.35+v*.93,-3.6-u*k*1.05)) for u,v in O])
    return [loft(R)]
def plane(k,L,droop): 
    R=[]
    for t in(0,.5,1):
        x=(2.3+L*t)*k; y=19.6-droop*t*t; z=-10+1.4*t; c=3.8-1.6*t; w=.42*(1-.5*t); R.append([Vector((x,y,z)),Vector((x,y+w,z+c*.3)),Vector((x,y,z+c)),Vector((x,y-w,z+c*.3))])
    return loft(R)
mast=[tube([(0,22,-4),(0,25,-4),(.3,27,-3.6),(1.6,28.2,-2.6),(3.2,28.4,-1.8)],.42,6),tube([(0,22,-1),(0,24.4,-1),(-.3,25.2,-.8)],.6,6),tube([(0,22.4,-7.2),(0,23.3,-7.2)],1.3,10)]
pl=lambda y0,y1,z0,z1,k,s:grid(4,4,lambda i,j:Vector((k*(side(y0+(y1-y0)*j/3,z0+(z1-z0)*i/3)+.45+1.6*max(0,(i+j)/6-.55)),y0+(y1-y0)*j/3+nz(i,j,s)*.3,z0+(z1-z0)*i/3+nz(j,i,s)*.6)),thick=.4,flip=k<0)
model('Wreck_Sail',{'Hull':[body,plane(1,4.6,.6),plane(-1,2.2,2.2)],'Ribs':mast,'Rust':[pl(16.6,20,.6,4.4,1,1),pl(17,21,.4,3.6,-1,2)],'Growth':growth([((2.6,16.4,-8),.9),((-2.8,16.6,-7.5),1),((0,22.6,1),.9),((1.8,17,4),.9)],9),'Three':three(1)+three(-1)},3000,warp=None,roll=15,pitch=3,sink=1.8,length=16)
