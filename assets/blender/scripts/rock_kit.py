"""Shared helpers for the Twilight rocks. The accepted shapes are the .blend files: a rerun overwrites them and the facets come out slightly different. 1 unit = 1 stud. X = width, Z = height, Y = length. +Y here is -Z (front) in Studio."""
import bpy, bmesh, random, math, os
from mathutils import Vector, Matrix, noise
from bpy_extras.object_utils import world_to_camera_view
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))  # assets/blender
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
for d in ("blend","fbx","preview"): os.makedirs(f"{ROOT}/{d}",exist_ok=True)
def link(o): bpy.context.scene.collection.objects.link(o); return o
def hull(points):
    b=bmesh.new()
    for p in points: b.verts.new(p)
    g=bmesh.ops.convex_hull(b,input=b.verts[:])
    bmesh.ops.delete(b,geom=[v for v in b.verts if not v.link_faces],context='VERTS')
    return b
def cut(b,co,no):
    """Remove everything on the +no side and cap the hole."""
    bmesh.ops.bisect_plane(b,geom=b.verts[:]+b.edges[:]+b.faces[:],dist=1e-4,plane_co=co,plane_no=no,clear_outer=True)
    bmesh.ops.holes_fill(b,edges=[e for e in b.edges if e.is_boundary],sides=0)
def chunk(center,size,seed,rot=(0,0,0),cuts=11,chip=(.74,.93)):
    """A box with corners and edges chipped off by flat planes."""
    r=random.Random(seed); h=Vector(size)/2
    b=hull([Vector((x*h.x,y*h.y,z*h.z)) for x in(-1,1) for y in(-1,1) for z in(-1,1)])
    for _ in range(cuts):
        s=[r.choice((-1,1))*r.uniform(.45,1) for _ in range(3)]
        if r.random()<.5: s[r.randrange(3)]*=.15
        n=Vector((s[0]/h.x,s[1]/h.y,s[2]/h.z)); sup=sum(abs(n[i])*h[i] for i in range(3))
        d=sup*r.uniform(*chip)
        cut(b,n*(d/n.length_squared),n.normalized())
    M=Matrix.Translation(center)@Matrix.Rotation(rot[2],4,'Z')@Matrix.Rotation(rot[1],4,'Y')@Matrix.Rotation(rot[0],4,'X')
    b.transform(M); return b
def rock(name,chunks,size,budget,voxel,seed=1,wall=False,facet=5.5,rough=.55):
    """Union -> same chips everywhere (all in studs) -> low poly -> flat base (and flat back)."""
    reset(); me=bpy.data.meshes.new(name); acc=bmesh.new()
    for c in chunks:
        t=bpy.data.meshes.new('t'); c.to_mesh(t); acc.from_mesh(t); bpy.data.meshes.remove(t)
    bmesh.ops.recalc_face_normals(acc,faces=acc.faces[:]); acc.to_mesh(me); ob=link(bpy.data.objects.new(name,me))
    bpy.context.view_layer.objects.active=ob; ob.select_set(True)
    def ap(t,**k):
        m=ob.modifiers.new('m',t)
        for a,v in k.items(): setattr(m,a,v)
        bpy.ops.object.modifier_apply(modifier=m.name)
    ap('REMESH',mode='VOXEL',voxel_size=voxel)
    off=Vector((seed*17.3,seed*5.1,0))
    for v in me.vertices:
        v.co+=noise.noise_vector(v.co/7+off)*rough*1.6+noise.noise_vector(v.co/2.8+off)*rough*.5
    b=bmesh.new(); b.from_mesh(me)
    cut(b,(0,0,-1),(0,0,-1))
    if wall: cut(b,(0,-1,0),(0,-1,0))
    b.to_mesh(me); b.free()
    src=me.copy(); want=min(budget*.93,sum(p.area for p in me.polygons)/facet)
    while True:
        ob.data=me=src.copy(); me.name=name; ap('TRIANGULATE')
        ap('DECIMATE',ratio=min(1,want/len(me.polygons)),use_collapse_triangulate=True)
        b=bmesh.new(); b.from_mesh(me); cut(b,(0,0,0),(0,0,-1))
        if wall: cut(b,(0,0,0),(0,-1,0))
        bmesh.ops.remove_doubles(b,verts=b.verts[:],dist=.02)
        bmesh.ops.dissolve_degenerate(b,edges=b.edges[:],dist=.02)
        bmesh.ops.triangulate(b,faces=b.faces[:])
        bmesh.ops.delete(b,geom=[e for e in b.edges if not e.link_faces],context='EDGES')
        bmesh.ops.delete(b,geom=[v for v in b.verts if not v.link_faces],context='VERTS')
        bmesh.ops.recalc_face_normals(b,faces=b.faces[:])
        if len(b.faces)<=budget and all(e.is_manifold for e in b.edges): break  # retry until clean
        want*=.92; b.free()
    lo=[min(v.co[i] for v in b.verts) for i in range(3)]; hi=[max(v.co[i] for v in b.verts) for i in range(3)]
    raw=[hi[i]-lo[i] for i in range(3)]; tgt=(size[0],size[2],size[1])
    for v in b.verts:
        for i in range(3):
            c=lo[i] if i==2 else (lo[i]+hi[i])/2
            v.co[i]=(v.co[i]-c)*tgt[i]/raw[i]
    b.to_mesh(me); b.free()
    for p in me.polygons: p.use_smooth=False
    for m in list(bpy.data.meshes):
        if m.users==0: bpy.data.meshes.remove(m)
    print('RAW',name,[round(x,1) for x in raw]); finish(ob,budget)
def check(ob):
    b=bmesh.new(); b.from_mesh(ob.data); bad=sum(not e.is_manifold for e in b.edges); loose=sum(not v.link_faces for v in b.verts)
    seen=set(); parts=0
    for f in b.faces:
        if f in seen: continue
        parts+=1; st=[f]; seen.add(f)
        while st:
            for e in st.pop().edges:
                for g in e.link_faces:
                    if g not in seen: seen.add(g); st.append(g)
    d=ob.dimensions; fill=b.calc_volume()/(d.x*d.y*d.z); area=sum(f.calc_area() for f in b.faces)/len(b.faces); b.free()
    return dict(bad=bad,loose=loose,parts=parts,fill=round(fill,2),facet=round(area,1))
def finish(ob,budget):
    bpy.context.view_layer.update(); d=ob.dimensions
    print('MODEL',ob.name,f'{d.x:.1f}x{d.z:.1f}x{d.y:.1f}','tris',len(ob.data.polygons),'/',budget,check(ob))
    bpy.ops.wm.save_as_mainfile(filepath=f'{ROOT}/blend/{ob.name}.blend'); export([ob],ob.name)
    if os.environ.get('NOPREVIEW'): return
    ob.data.materials.append(mat('Grey',(.36,.37,.39))); stage()
    human(d.x/2+3,d.y/2+1); L=max(d)
    for tag,a in(('front',35),('side',115),('back',215)):
        a=math.radians(a); t=Vector((0,0,d.z*.45))
        render(f'{ROOT}/preview/{ob.name}_{tag}.png',t+Vector((math.sin(a)*L*2.1,math.cos(a)*L*2.1,L*.75)),t,40,800,600,16)
def export(obs,name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=f'{ROOT}/fbx/{name}.fbx',use_selection=True,object_types={'MESH'},apply_scale_options='FBX_SCALE_UNITS',
        axis_forward='-Z',axis_up='Y',bake_space_transform=True,mesh_smooth_type='FACE',bake_anim=False,add_leaf_bones=False)
def mat(n,c):
    m=bpy.data.materials.new(n); m.use_nodes=True; p=m.node_tree.nodes['Principled BSDF']; p.inputs['Base Color'].default_value=(*c,1); p.inputs['Roughness'].default_value=.9; return m
def box(name,c,s,m):
    b=hull([Vector((c[0]+x*s[0]/2,c[1]+y*s[1]/2,c[2]+z*s[2]/2)) for x in(-1,1) for y in(-1,1) for z in(-1,1)])
    me=bpy.data.meshes.new(name); b.to_mesh(me); o=link(bpy.data.objects.new(name,me)); me.materials.append(m); return o
def human(x,y,z=0):
    m=bpy.data.materials.get('Human') or mat('Human',(.62,.62,.62))
    for c,s in(((0,0,1),(1.8,.9,2)),((0,0,3),(2.6,1,2)),((0,0,4.5),(1.1,1.1,1))): box('Human',(x+c[0],y+c[1],z+c[2]),s,m)
def stage(floor=True):
    sc=bpy.context.scene
    if floor: box('Floor',(0,0,-.5),(4000,4000,.98),mat('Floor',(.5,.5,.5)))
    s=link(bpy.data.objects.new('Sun',bpy.data.lights.new('Sun','SUN'))); s.data.energy=3; s.data.angle=.05
    s.rotation_euler=(-Vector((-.55,.7,.95))).to_track_quat('-Z','Y').to_euler()
    w=bpy.data.worlds.new('W'); sc.world=w; w.use_nodes=True; n=w.node_tree.nodes['Background']; n.inputs[0].default_value=(.6,.65,.7,1); n.inputs[1].default_value=.5
def render(path,loc,target,lens,w,h,samples):
    sc=bpy.context.scene
    if not sc.camera: sc.camera=link(bpy.data.objects.new('Cam',bpy.data.cameras.new('Cam')))
    c=sc.camera; c.location=loc; c.rotation_euler=(Vector(target)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); c.data.lens=lens; c.data.clip_end=5000
    sc.render.engine='CYCLES'; sc.cycles.samples=samples; sc.cycles.use_denoising=True; sc.view_settings.view_transform='Standard'
    sc.render.resolution_x=w; sc.render.resolution_y=h; sc.render.filepath=path; bpy.context.view_layer.update(); bpy.ops.render.render(write_still=True)
def load(name):
    with bpy.data.libraries.load(f'{ROOT}/blend/{name}.blend') as (a,b): b.objects=[name]
    return b.objects[0]

# ---- accepted style (sketch 1): rounded chiselled hulls, horizontal strata ----
def keep_main(b):
    """Drop sealed cavities and crumbs: keep only the biggest shell."""
    left=set(b.faces); best=[]
    while left:
        f=left.pop(); st=[f]; part=[f]
        while st:
            for e in st.pop().edges:
                for g in e.link_faces:
                    if g in left: left.remove(g); st.append(g); part.append(g)
        if sum(f.calc_area() for f in part)>sum(f.calc_area() for f in best): best=part
    k=set(best); bmesh.ops.delete(b,geom=[f for f in b.faces if f not in k],context='FACES')
def lump(c,size,seed,rot=(0,0,0),sharp=3.0,taper=0,n=26):
    r=random.Random(seed); P=[]
    R=Matrix.Rotation(rot[2],3,'Z')@Matrix.Rotation(rot[1],3,'Y')@Matrix.Rotation(rot[0],3,'X')
    for _ in range(n):
        d=Vector((r.gauss(0,1),r.gauss(0,1),r.gauss(0,1))).normalized()
        p=d*sum(abs(a)**sharp for a in d)**(-1/sharp)*r.uniform(.9,1.05); k=1-taper*p.z
        P.append(R@Vector((p.x*k*size[0]/2,p.y*k*size[1]/2,p.z*size[2]/2))+Vector(c))
    return hull(P)
def stone(name,parts,size,budget,voxel,tris,amp,seed,base,L,taper=0,sharp=3.0,n=26,back=None,sides=None,strata=.35):
    """parts: (centre, size[, rot]), front is -Y here and is turned to +Y at the end. base/back/sides: cutting planes."""
    reset(); acc=bmesh.new(); me=bpy.data.meshes.new(name)
    for i,p in enumerate(parts):
        t=bpy.data.meshes.new('t'); lump(p[0],p[1],seed*100+i,*(p[2:]),sharp=sharp,taper=taper,n=n).to_mesh(t); acc.from_mesh(t)
    bmesh.ops.recalc_face_normals(acc,faces=acc.faces[:]); acc.to_mesh(me); ob=link(bpy.data.objects.new(name,me))
    bpy.context.view_layer.objects.active=ob; ob.select_set(True)
    def ap(t,**k):
        m=ob.modifiers.new('m',t)
        for a,v in k.items(): setattr(m,a,v)
        bpy.ops.object.modifier_apply(modifier=m.name)
    ap('REMESH',mode='VOXEL',voxel_size=voxel)
    off=Vector((seed*7.3,seed*3.1,0)); s=L/11
    for v in me.vertices:
        v.co+=noise.noise_vector(v.co*(3.2/L)+off)*amp*L*.6+noise.noise_vector(v.co*(9/L)+off)*amp*L*.22
        v.co.z+=(round(v.co.z/s)*s-v.co.z)*strata
    def planes(b,m):
        cut(b,(0,0,base-m),(0,0,-1))
        if back is not None: cut(b,(0,back+m,0),(0,1,0))
        if sides: cut(b,(sides+m,0,0),(1,0,0)); cut(b,(-sides-m,0,0),(-1,0,0))
    b=bmesh.new(); b.from_mesh(me); planes(b,1); keep_main(b); b.to_mesh(me); b.free(); src=me.copy(); want=tris
    while True:
        ob.data=me=src.copy(); me.name=name; ap('TRIANGULATE'); ap('DECIMATE',ratio=min(1,want/len(me.polygons)),use_collapse_triangulate=True)
        b=bmesh.new(); b.from_mesh(me); planes(b,0); keep_main(b)
        bmesh.ops.remove_doubles(b,verts=b.verts[:],dist=.02); bmesh.ops.dissolve_degenerate(b,edges=b.edges[:],dist=.02)
        bmesh.ops.triangulate(b,faces=b.faces[:]); bmesh.ops.recalc_face_normals(b,faces=b.faces[:])
        if len(b.faces)<=budget and all(e.is_manifold for e in b.edges) and all(v.link_faces for v in b.verts): break
        want*=.95; b.free()
        assert want>60,'no clean mesh'
    lo=[min(v.co[i] for v in b.verts) for i in range(3)]; hi=[max(v.co[i] for v in b.verts) for i in range(3)]
    raw=[hi[i]-lo[i] for i in range(3)]; tg=(size[0],size[2],size[1])
    print('RAW',name,[round(raw[i],1) for i in(0,2,1)])
    for v in b.verts:
        v.co=Vector([(v.co[i]-(lo[i] if i==2 else (lo[i]+hi[i])/2))*tg[i]/raw[i] for i in range(3)]); v.co.x*=-1; v.co.y*=-1
    b.to_mesh(me); b.free()
    for p in me.polygons: p.use_smooth=False
    for m in list(bpy.data.meshes):
        if m.users==0: bpy.data.meshes.remove(m)
    finish(ob,budget)
