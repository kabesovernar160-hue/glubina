import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from wreck_kit import *
reset()
Z0,Z1=-17,28; N=28; zs=[Z0+(Z1-Z0)*i/21 for i in range(22)]
def hole(a,z):  # big tear in the starboard side, and a smaller one high on the port side
    a=(a+180)%360-180; k=nz(a*.06,z*.35,2)*.35
    return ((a-22)/49)**2+((z-4)/10.2)**2<1+k or ((a-138)/20)**2+((z-17)/5)**2<1+k
def at(i,j):
    a=360*j/N; z=zs[i]; e=i==0 or i==21
    q=P(a,z+(nz(a*.05,i,5)*3.2 if e else nz(a*.1,z*.4,8)*.5),nz(a*.04,z*.15,1)*.7)
    # torn edges bend outwards
    d=min(((a-22+180)%360-180)**2/49**2+(z-4)**2/104,9); 
    if d<1.75: q+=(q-Vector((0,5,q.z))).normalized()*(1.75-d)*1.6
    return q
hullm=on_hull(grid(22,N,at,lambda i,j: not hole(360*(j+.5)/N,(zs[i]+zs[i+1])/2) and not(i in(0,20) and nz(j*.7,i,3)>.12),wrap=True,flip=True))
ribs=[]
for z in(-12.3,-4.1,4.1,12.3,20.5):
    ok=[not hole(a,z) and not hole(a+6,z) for a in range(0,360,6)]
    if all(ok): ribs+=rib(z,[(0,360)]); continue
    s=next(i for i in range(60) if ok[i] and not ok[i-1]); run=[]
    for k in range(61):
        i=(s+k)%60
        if k<60 and ok[i]: run.append(s*6+k*6)
        elif run:
            if len(run)>3: ribs+=rib(z,[(run[0]-3,run[-1]+6)])
            run=[]
keel=loft([[Vector((x*w,y,z)) for x,y in((-1,-5),(1,-5),(1,-6.6),(-1,-6.6))] for z,w in((-15.5,.9),(26,.9))])
deck=grid(6,3,lambda i,j:Vector(((j-1)*2.7,16.9+nz(i,j,4)*.5,-15+i*5.4)),lambda i,j:(i,j) not in((2,1),(3,1)),thick=.9,flip=True)
model('Wreck_Middle',{'Hull':[hullm,tank(-1,-15,24),tank(1,-15,-2)],'Ribs':ribs+[keel,deck],
 'Rust':[plate(95,135,-13,-4,3,1),plate(200,240,2,12,2.5,2),plate(-48,-22,14,24,3.5,3),plate(62,88,14,23,2.5,4),plate(160,190,-12,-3,3,5)],
 'Growth':growth([(P(70,-9),2),(P(118,6),2.3),(P(175,20),2.1),(P(215,-6),1.6),(P(-30,-13),2.2),(P(48,22),1.2),((-8.5,-1,8),1.3)],3)},5000,probes=[('through the tear',(0,6,4),(17,12,4)),('inside end to end',(0,5,-24),(0,5,35))],roll=-9,length=45)
