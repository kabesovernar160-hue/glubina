import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from wreck_kit import *
reset()
N=26; zs=[26,28.2,30.4,32.6,34.8,37.2,39.8,42.4,45,47.6,50.2,52.8,55,56.6]
def at(i,j): a=360*j/N; return P(a,zs[i]+(nz(a*.05,7,5)*3.4 if i==0 else 0),nz(a*.04,zs[i]*.2,4)*.5 if i<11 else 0)
def hole(a,z): a=(a+180)%360-180; return ((a-60)/20)**2+((z-39)/3.6)**2<1+nz(a*.06,z*.3,2)*.4
h=on_hull(grid(14,N,at,lambda i,j: not hole(360*(j+.5)/N,(zs[i]+zs[i+1])/2) and not(i==0 and nz(j*.7,4,3)>.1),wrap=True,flip=True))
# bulkhead: closes the narrowing tail so a diver cannot get stuck there
bulk=loft([[P(360*k/N,z,-.5) for k in range(N)] for z in(31.2,32)])
ribs=[bulk]+rib(28.7,[(-200,80)])+[deckpart(29.5,43,5,32,gone=((0,0),(1,0)))]+rib(36.9,[(-275,40)],ri=-.4)+rib(45.1,[(0,360)],ri=-.4,step=15)
def foil(root,tip,z0,c0,z1,c1,th,a,bend=0,s0=0,s1=1):
    a=math.radians(a); d=Vector((math.cos(a),math.sin(a),0)); s=Vector((-d.y,d.x,0)); R=[]
    for i in range(4):
        t=i/3; r=root+(tip-root)*t; z=z0+(z1-z0)*t; c=c0+(c1-c0)*t; w=th*(1-.4*t); o=s*bend*t*t
        R.append([Vector((0,5,0))+d*(r-abs(bend)*.25*t*t)+o+s*w*k+Vector((0,0,z+c*(s0+(s1-s0)*q))) for q,k in((0,0),(.3,1),(1,.35),(1,-.35),(.3,-1))])
    return loft(R)
fins=[]; rud=[]
for a,b,tip,rb in((90,0,13.6,2.6),(270,-1,11.2,-1.5),(0,3.6,11,5.5),(180,0,11,0)):
    fins.append(foil(3.2,tip if a!=180 else 7.4,42.9,13,48.9,7.6,.7,a,b,0,.58))
    if a!=180: rud.append(foil(4.6,tip,42.9,13,48.9,7.6,.55,a,rb,.64,1))
# nozzle ring, dented; shaft; bent propeller
def noz(i,k):
    a=TAU*i/20; r,z=((4.85,-1.9),(5.6,-1.9),(5.6,.2),(5.0,2.1),(4.7,2.1))[k]; r*=1-.2*max(0,math.cos(a-2.4))**3; return Vector((math.cos(a)*r,5+math.sin(a)*r,57.6+z))
nozzle=loft([[noz(i,k) for k in range(5)] for i in range(20)],True)
struts=[tube([(math.cos(a)*1.8,5+math.sin(a)*1.8,55.6),(math.cos(a)*5,5+math.sin(a)*5,56.4)],.3,5) for a in(TAU/8,TAU*3/8,TAU*5/8,TAU*7/8)]
hub=tube([(0,5,55.8),(0,5,57.2),(0,5,58.8),(0,5,60)],[1.5,1.35,1.1,.3],8)
def blade(a,bend):
    a=math.radians(a); d=Vector((math.cos(a),math.sin(a),0)); s=Vector((-d.y,d.x,0)); R=[]
    for t,w in((0,.7),(.35,1.25),(.75,1.45),(1,.7)):
        tw=math.radians(58-28*t); u=s*math.cos(tw)+Vector((0,0,1))*math.sin(tw); n=u.cross(d); c=Vector((0,5,57.7))+d*(.9+3.4*t)+Vector((0,0,bend*t*t))+s*bend*.35*t*t
        R.append([c+u*w,c+n*.16,c-u*w,c-n*.16])
    return loft(R)
prop=[blade(a,b) for a,b in((20,0),(92,2.4),(164,.4),(308,-1.8))]   # the fifth blade is gone
model('Wreck_Stern',{'Hull':[h,tank(1,28.5,35.5),tank(-1,30.5,35.5)]+fins,'Ribs':ribs+[nozzle,hub]+struts+prop,'Rust':rud+[plate(100,132,33,42,3,21),plate(-30,0,31,39,2.5,22),plate(200,232,36,45,2.5,23)],
 'Growth':growth([(P(95,34),2.1),(P(160,30),2.2),(P(20,47),1.2),(P(220,33),1.4),((0,15.5,48),.9)],7)},5000,roll=-16,pitch=6,length=35)
