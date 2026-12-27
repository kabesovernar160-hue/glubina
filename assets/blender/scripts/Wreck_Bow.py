import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from wreck_kit import *
reset()
N=26; zs=[-44.85,-44,-42.6,-41,-39.4,-37.6,-35.6,-33.4,-31,-28.6,-26.2,-23.8,-21.4,-19,-16.8]
def hole(a,z): a=(a+180)%360-180; return ((a-112)/24)**2+((z+25)/5)**2<1+nz(a*.06,z*.3,2)*.4
def warp(p):  # the boat hit the rock with its lower port cheek
    c=Vector((0,5,p.z)); r=p-c; f=max(0,min(1,(-22-p.z)/18))
    if r.length>.1: p=p+r.normalized()*math.sin(p.z*1.55+math.atan2(r.y,r.x)*2)*1.0*f
    n=Vector((-.62,-.42,-.66)).normalized(); d=(p-Vector((0,5,-30))).dot(n)-8.4
    if d>0: p=p-n*d*.72+Vector((nz(p.x*.4,p.y*.4,p.z*.4),nz(p.y*.4,p.z*.4,1),0))*min(d,3)*.5
    return p
def at(i,j):
    a=360*j/N; e=i==14; return P(a,zs[i]+(nz(a*.05,2,5)*3.4 if e else 0),nz(a*.04,zs[i]*.2,1)*.5)
h=on_hull(grid(15,N,at,lambda i,j: not hole(360*(j+.5)/N,(zs[i]+zs[i+1])/2) and not(i==13 and nz(j*.7,1,3)>.1),wrap=True,flip=True))
def ring(z,R,r,cy,n=20,m=6): return loft([[Vector((math.cos(TAU*i/n)*(R+math.cos(TAU*k/m)*r),cy+math.sin(TAU*i/n)*(R+math.cos(TAU*k/m)*r),z+math.sin(TAU*k/m)*r)) for k in range(m)] for i in range(n)],True)
def cage(a,k1):
    b=tube([warp(Vector((math.cos(a)*6.3*math.cos(k),6.2+math.sin(a)*6.3*math.cos(k),-44.8-3.4*math.sin(k)))) for k in[math.radians(q) for q in range(0,k1+1,15)]],.3,5); RIGID.append(b); return b
ribs=[ring(-45,6.75,.62,6.2)]+[cage((i+.5)/6*TAU,k) for i,k in((0,60),(1,30),(2,45),(4,15),(5,75))]
for z in(-36.9,-28.7,-20.5): ribs+=rib(z,[(0,360)] if z!=-28.7 and z!=-20.5 else [(140,445)])
# bulkhead right behind the window: no narrow way through the crushed nose
ribs+=[loft([[P(360*k/N,z,-.5) for k in range(N)] for z in(-42.6,-41.9)])]
ribs+=[deckpart(-39,-30.5,4,31,gone=((2,1),))]
ribs+=[loft([[Vector((x*.9,y,z)) for x,y in((-1,-5),(1,-5),(1,-6.5),(-1,-6.5))] for z in(-31,-18)])]
model('Wreck_Bow',{'Hull':[h,tank(1,-32.5,-19),tank(-1,-31,-23)],'Ribs':ribs,'Rust':[plate(20,52,-36,-27,3,11),plate(-40,-8,-27,-19,2.5,12),plate(165,198,-27,-19,2.5,13),plate(62,88,-40,-34,2.5,14)],
 'Growth':growth([(P(40,-23),2.1),(P(85,-31),1.3),(P(140,-33),2.1),(P(-20,-34),1.5),(P(190,-22),1.3)],5)},5000,probes=[('cave behind the break',(0.8,6,-31),(0,5,-10))],warp=warp,roll=14,pitch=-5,length=30)
