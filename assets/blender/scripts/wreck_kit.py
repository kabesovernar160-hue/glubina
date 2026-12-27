"""Wreck of boat No.3. Works in the coordinates of our boat (x right, y up, nose at -z), axis at y=5, radius 10.75."""
from rock_kit import *
from mathutils.bvhtree import BVHTree
E=16.4; TAU=2*math.pi
COL={'Hull':(.135,.062,.034),'Ribs':(.035,.043,.052),'Rust':(.25,.065,.018),'Growth':(.055,.125,.095),'Three':(.55,.51,.40)}
def rad0(z):
    if z<-21: t=(-21-z)/9.434; return 10.75*math.sqrt(max(0,1-t*t))
    if z<=18: return 10.75
    t=min((z-18)/22.5,1); return 2.3+8.45*(.55*(1-t*t)+.45*.5*(1+math.cos(math.pi*t)))
def old(z): return z+E if z<-21-E else z-E if z>18+E else 0
def Rz(z): return rad0(old(z))
def CY(z): s=max(0,(-21-old(z))/8); return 5+1.3*s*s
def P(a,z,o=0): r=Rz(z)+o; a=math.radians(a); return Vector((math.cos(a)*r,CY(z)+math.sin(a)*r,z))
def nz(*p): return noise.noise(Vector(p))
def grid(rows,cols,at,keep=lambda i,j:True,wrap=False,thick=.6,flip=False):
    """Open sheet of cells -> closed plate with thickness (goes inwards)."""
    nj=cols if wrap else cols-1; K=[[bool(keep(i,j)) for j in range(nj)] for i in range(rows-1)]
    ch=True
    while ch:   # cells touching only by a corner would pinch the mesh
        ch=False
        for i in range(rows-2):
            for j in range(nj if wrap else nj-1):
                k=(j+1)%nj; a,b,c,d=K[i][j],K[i][k],K[i+1][j],K[i+1][k]
                if a and d and not b and not c: K[i][j]=False; ch=True
                elif b and c and not a and not d: K[i][k]=False; ch=True
    b=bmesh.new(); V=[[b.verts.new(at(i,j)) for j in range(cols)] for i in range(rows)]
    for i in range(rows-1):
        for j in range(nj):
            if K[i][j]:
                k=(j+1)%cols; q=[V[i][j],V[i][k],V[i+1][k],V[i+1][j]]; b.faces.new(q[::-1] if flip else q)
    bmesh.ops.delete(b,geom=[v for v in b.verts if not v.link_faces],context='VERTS'); b.normal_update()
    # thickness by hand: inner copy along vertex normals plus rim
    top=b.faces[:]; vs=b.verts[:]; inner={v:b.verts.new(v.co-v.normal*thick) for v in vs}
    rim=[(l.edge.verts[:],l) for f in top for l in f.loops if len(l.edge.link_faces)==1]; rim=[(l.vert,l.link_loop_next.vert) for _,l in rim]
    for f in top: b.faces.new([inner[v] for v in reversed(f.verts)])
    for u,v in rim: b.faces.new([v,u,inner[u],inner[v]])
    return b
def loft(rings,closed=False):
    b=bmesh.new(); R=[[b.verts.new(p) for p in r] for r in rings]; n=len(R[0])
    for i in range(len(R) if closed else len(R)-1):
        A,B=R[i],R[(i+1)%len(R)]
        for j in range(n): b.faces.new([A[j],A[(j+1)%n],B[(j+1)%n],B[j]])
    if not closed: b.faces.new(R[0][::-1]); b.faces.new(R[-1])
    return b
def rib(z,spans,ri=-1.3,ro=.28,w=.45,step=13):
    """Hull frame as arcs [(a0,a1),...]; a full turn is one closed ring."""
    out=[]
    for a0,a1 in spans:
        full=a1-a0>=360; n=max(2,round((a1-a0)/step))
        out.append(loft([[P(a0+(a1-a0)*i/n,z+dz,o) for o,dz in((ri,-w),(ro,-w),(ro,w),(ri,w))] for i in range(n if full else n+1)],full))
    return out
def tube(pts,r,n=6):
    pts=[Vector(p) for p in pts]; R=[]
    for i,p in enumerate(pts):
        d=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized(); u=d.orthogonal().normalized() if i==0 else (u-d*u.dot(d)).normalized(); v=d.cross(u)
        rr=r[i] if isinstance(r,(list,tuple)) else r
        R.append([p+u*math.cos(TAU*k/n)*rr+v*math.sin(TAU*k/n)*rr for k in range(n)])
    return loft(R)
def tank(s,z0,z1):  # side ballast tank, its inner half is pressed onto the hull
    n=8; R=[]
    for i,(z,r) in enumerate([(z0,1.5),(z0+.8,2.35),((z0+z1)/2,2.3),(z1-.8,2.35),(z1,1.4)]):
        ring=[]
        for k in range(n):
            q=Vector((8.7*s+math.cos(TAU*k/n)*r,-2+math.sin(TAU*k/n)*r,z)); d=Vector((q.x,q.y-5)); f=max(1,(Rz(z)-.3)/d.length); ring.append(Vector((d.x*f,5+d.y*f,z)))
        R.append(ring)
    return loft(R)
def deckpart(z0,z1,n,seed,gone=()):
    def at(i,j): z=z0+(z1-z0)*i/(n-1); return Vector(((j-1)*2.6*min(1,Rz(z)/9.5),CY(z)+Rz(z)+1.0+nz(i,j,seed)*.4,z))
    return grid(n,3,at,lambda i,j:(i,j) not in gone,thick=1.3,flip=True)
def growth(spots,seed):
    """Lumps that grew over the metal: low-poly hulls, half sunk in."""
    r=random.Random(seed); out=[]
    for p,s in spots:
        for _ in range(3):
            c=Vector(p)+Vector([r.uniform(-1,1)*s*.65 for _ in range(3)]); q=s*r.uniform(.55,1)
            out.append(hull([c+Vector((r.gauss(0,1),r.gauss(0,1),r.gauss(0,1))).normalized()*q for _ in range(15)]))
    return out
RIGID=[]   # pieces that are already bent and must not be crushed again
SURF=[None]
def on_hull(b): SURF[0]=BVHTree.FromBMesh(b); return b   # rusty sheets are laid on this surface
def plate(a0,a1,z0,z1,lift,seed,n=4,o=.18):
    """Rusty sheet lying on the hull, one corner peeled off."""
    def at(i,j):
        u,v=i/(n-1),j/(n-1); k=max(0,u+v-1.1)
        a=a0+(a1-a0)*v+nz(seed,i,j)*4; z=z0+(z1-z0)*u+nz(i,seed,j)*1.2; q=P(a,z,6); d=(P(a,z,-6)-q).normalized()
        h=SURF[0].ray_cast(q,d,8)[0]; return (h or P(a,z))-d*(o+.4+lift*k*k)
    return grid(n,n,at,thick=.45)
def model(name,groups,budget,warp=None,roll=0,pitch=0,yaw=0,length=None,probes=(),sink=0):
    """groups: {suffix:[bmesh,...]} in boat coordinates -> objects standing on 0,0,0, saved and exported together."""
    M=Matrix.Rotation(math.radians(yaw),3,'Z')@Matrix.Rotation(math.radians(pitch),3,'X')@Matrix.Rotation(math.radians(roll),3,'Y'); obs=[]; near=[]
    for suf,L in groups.items():
        acc=bmesh.new()
        for b in L:
            if warp and not any(b is q for q in RIGID):
                for v in b.verts: v.co=warp(v.co.copy())
            bmesh.ops.recalc_face_normals(b,faces=b.faces[:]); t=bpy.data.meshes.new('t'); b.to_mesh(t); acc.from_mesh(t); bpy.data.meshes.remove(t); b.free()
        bmesh.ops.triangulate(acc,faces=acc.faces[:]); near.append(BVHTree.FromBMesh(acc))
        for v in acc.verts: p=v.co; v.co=M@Vector((p.x,-p.z,p.y-5))
        me=bpy.data.meshes.new(f'{name}_{suf}'); acc.to_mesh(me); acc.free(); obs.append(link(bpy.data.objects.new(f'{name}_{suf}',me)))
    for what,a,b in probes:   # widest ball that can swim from a to b in a straight line
        a,b=Vector(a),Vector(b); print('   WAY',what,round(2*min(t.find_nearest(a+(b-a)*i/60)[3] for i in range(61) for t in near),1))
    if sink:
        z=min(v.co.z for o in obs for v in o.data.vertices)+sink
        for o in obs:
            t=bmesh.new(); t.from_mesh(o.data); cut(t,(0,0,z),(0,0,-1)); bmesh.ops.remove_doubles(t,verts=t.verts[:],dist=.005); bmesh.ops.dissolve_degenerate(t,edges=t.edges[:],dist=.005); bmesh.ops.triangulate(t,faces=t.faces[:]); t.to_mesh(o.data); t.free()
    A=[v.co for o in obs for v in o.data.vertices]; lo=[min(p[i] for p in A) for i in range(3)]; hi=[max(p[i] for p in A) for i in range(3)]
    s=length/(hi[1]-lo[1]) if length else 1
    for o in obs:
        for v in o.data.vertices: v.co=Vector((v.co.x-(lo[0]+hi[0])/2,(v.co.y-(lo[1]+hi[1])/2)*s,v.co.z-lo[2]))
    bpy.context.view_layer.update(); n=sum(len(o.data.polygons) for o in obs)
    print('MODEL',name,f'{hi[0]-lo[0]:.1f}x{hi[2]-lo[2]:.1f}x{(hi[1]-lo[1])*s:.1f}','stretch',round(s,2),'tris',n,'/',budget)
    for o in obs: c=check(o); print('   ',o.name,len(o.data.polygons),'bad',c['bad'],'loose',c['loose'])
    assert n<=budget
    bpy.ops.wm.save_as_mainfile(filepath=f'{ROOT}/blend/{name}.blend'); export(obs,name)
def load_all(name):
    with bpy.data.libraries.load(f'{ROOT}/blend/{name}.blend') as (a,b): b.objects=[n for n in a.objects if n.startswith(name)]
    for o in b.objects:
        s=o.name.split('_')[2].split('.')[0]; o.data.materials.append(bpy.data.materials.get(s) or mat(s,COL[s])); link(o)
    return b.objects
