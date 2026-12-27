"""Shared helpers. 1 Blender unit = 1 stud. Z up, build noses toward -Y (becomes -Z in Roblox, checked in Studio)."""
import bpy, math, os, random
from mathutils import Vector as V, Matrix
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

class Geo:
    """Collects vertices and outward-facing polygons."""
    def __init__(self):
        self.v, self.f = [], []
    def tube(self, pts, radii, sides, cap0=False, cap1=False, tip=False):
        """Sweep a ring along pts. tip=True: the last point is a sharp end."""
        pts = [V(p) for p in pts]
        n, u, rings = len(pts), None, []
        for i, p in enumerate(pts):
            t = (pts[min(i+1, n-1)] - pts[max(i-1, 0)]).normalized()
            if u is None:
                u = t.cross(V((0, 1, 0)) if abs(t.y) < .9 else V((1, 0, 0)))
            u = (u - t * u.dot(t)).normalized()
            w = t.cross(u)
            b = len(self.v)
            if tip and i == n-1:
                self.v.append(p); rings.append([b]); break
            for k in range(sides):
                a = 2*math.pi*k/sides
                self.v.append(p + (u*math.cos(a) + w*math.sin(a))*radii[i])
            rings.append(list(range(b, b+sides)))
        for a, b in zip(rings, rings[1:]):
            for k in range(sides):
                j = (k+1) % sides
                self.f.append((a[k], a[j], b[0]) if len(b) == 1 else (a[k], a[j], b[j], b[k]))
        if cap0: self.f.append(tuple(reversed(rings[0])))
        if cap1 and not tip: self.f.append(tuple(rings[-1]))
    def lathe(self, center, profile, sides, wave=0.0):
        """Closed solid of revolution, profile [(r, z)] from bottom axis to top axis."""
        c, rings = V(center), []
        for r, z in profile:
            b = len(self.v)
            if r == 0:
                self.v.append(c + V((0, 0, z))); rings.append([b]); continue
            for k in range(sides):
                a = 2*math.pi*k/sides
                rr = r*(1 + (wave if k % 2 else -wave))
                self.v.append(c + V((rr*math.cos(a), rr*math.sin(a), z)))
            rings.append(list(range(b, b+sides)))
        for a, b in zip(rings, rings[1:]):
            for k in range(sides):
                j = (k+1) % sides
                if len(a) == 1: self.f.append((a[0], b[j], b[k]))
                elif len(b) == 1: self.f.append((a[k], a[j], b[0]))
                else: self.f.append((a[k], a[j], b[j], b[k]))
    def drop(self, top, length, r, sides=5):
        """Hanging drop / bud: 4*sides triangles. Negative length grows upward."""
        prof = [(0, -length), (r, -length*.68), (r*.55, -length*.2), (0, 0)]
        if length < 0: prof = [(0, 0), (r, -length*.32), (r*.6, -length*.68), (0, -length)]
        self.lathe(top, prof, sides)
    def obj(self, name):
        me = bpy.data.meshes.new(name)
        me.from_pydata([(p.x, p.y, max(p.z, 0)) for p in self.v], [], self.f)
        me.validate(); me.update()
        o = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(o)
        return o

def bez(a, b, c, d, n):
    a, b, c, d = map(V, (a, b, c, d))
    return [a*(1-t)**3 + b*3*t*(1-t)**2 + c*3*t*t*(1-t) + d*t**3 for t in (i/n for i in range(n+1))]
def taper(r0, r1, n): return [r0 + (r1-r0)*i/n for i in range(n+1)]
def polar(a, r, z): return V((r*math.cos(a), r*math.sin(a), z))

def reset():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
def tris(o):
    o.data.calc_loop_triangles(); return len(o.data.loop_triangles)
def bounds(objs):
    ps = [o.matrix_world @ v.co for o in objs for v in o.data.vertices]
    return V([min(p[i] for p in ps) for i in range(3)]), V([max(p[i] for p in ps) for i in range(3)])

def mat(name, color, emit=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    if emit:
        s = nt.nodes.new('ShaderNodeEmission'); s.inputs['Strength'].default_value = emit
    else:
        s = nt.nodes.new('ShaderNodeBsdfDiffuse')
    s.inputs['Color'].default_value = (*color, 1)
    nt.links.new(s.outputs[0], out.inputs['Surface'])
    return m
def paint(o, m):
    o.data.materials.clear(); o.data.materials.append(m)

def human(at=(0, 0, 0)):
    """5-stud scale figure, never exported."""
    g = Geo()
    def box(x0, x1, z0, z1, d):
        b = len(g.v)
        g.v += [V((x, y, z)) + V(at) for z in (z0, z1) for x, y in ((x0,-d),(x1,-d),(x1,d),(x0,d))]
        g.f += [tuple(b+i for i in q) for q in ((3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7))]
    box(-.95, -.05, 0, 2, .5); box(.05, .95, 0, 2, .5); box(-1, 1, 2, 3.9, .5)
    box(-1.9, -1.05, 2, 3.9, .45); box(1.05, 1.9, 2, 3.9, .45); box(-.6, .6, 3.95, 5, .55)
    return g.obj('HumanScale')

def setup(res=(800, 600), samples=24, bg=(.55, .57, .6), strength=.7, threads=2, sun=3.0):
    s = bpy.context.scene
    s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'
    s.cycles.samples = samples; s.cycles.max_bounces = 3
    s.cycles.use_denoising = True
    s.render.threads_mode = 'FIXED'; s.render.threads = threads
    s.render.resolution_x, s.render.resolution_y = res; s.render.resolution_percentage = 100
    s.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new('W'); s.world = w; w.use_nodes = True
    n = next(x for x in w.node_tree.nodes if x.type == 'BACKGROUND')
    n.inputs['Color'].default_value = (*bg, 1); n.inputs['Strength'].default_value = strength
    if sun:
        l = bpy.data.lights.new('Sun', 'SUN'); l.energy = sun; l.angle = .1
        o = bpy.data.objects.new('Sun', l); o.rotation_euler = (.75, .25, -.6)
        s.collection.objects.link(o)

def shoot(path, target, direction, ortho=None, dist=200, lens=35):
    s = bpy.context.scene
    c = bpy.data.cameras.new('Cam'); o = bpy.data.objects.new('Cam', c)
    s.collection.objects.link(o)
    d = V(direction).normalized()
    o.location = V(target) - d*dist
    o.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    c.clip_end = 2000; c.lens = lens
    if ortho: c.type = 'ORTHO'; c.ortho_scale = ortho
    s.camera = o; s.render.filepath = path
    bpy.ops.render.render(write_still=True)

def report(name, objs, limit):
    import bmesh
    lo, hi = bounds(objs); total = 0
    for o in objs:
        t = tris(o); total += t
        bm = bmesh.new(); bm.from_mesh(o.data)
        loose = sum(1 for v in bm.verts if not v.link_faces)
        dup = len(bm.verts) - len({tuple(round(c, 4) for c in v.co) for v in bm.verts})
        flat = sum(1 for f in bm.faces if f.calc_area() < 1e-5)
        area = sum(f.calc_area() for f in bm.faces); bm.free()
        print(f'REPORT {name}.{o.name}: tris={t} loose={loose} dup={dup} zero_area={flat} area={area:.0f}')
    print(f'REPORT {name}: size W{hi.x-lo.x:.1f} D{hi.y-lo.y:.1f} H{hi.z-lo.z:.1f} minZ={lo.z:.2f} '
          f'tris={total}/{limit} {"OK" if total <= limit else "OVER"}')

def export(path, objs, bake=True):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={'MESH'},
        apply_scale_options='FBX_SCALE_UNITS', axis_forward='Z', axis_up='Y',
        bake_space_transform=bake, bake_anim=False, add_leaf_bones=False, use_mesh_modifiers=True)

def finish(name, objs, limit):
    """Save .blend (model only), print the report, render two grey previews with a human."""
    report(name, objs, limit)
    bpy.ops.wm.save_as_mainfile(filepath=f'{ROOT}/blend/{name}.blend')
    body, glow = mat('PreviewBody', (.16, .17, .18)), mat('PreviewGlow', (.85, .87, .88))
    for o in objs: paint(o, glow if 'Glow' in o.name else body)
    lo, hi = bounds(objs)
    h = human((hi.x + 3, 0, 0)); paint(h, mat('Human', (.45, .45, .45)))
    setup()
    size = max((hi.x-lo.x + 8)*1.1, (hi.z-lo.z)*1.45, 9)
    mid = V(((lo.x+hi.x+5)/2, 0, (lo.z+hi.z)/2))
    shoot(f'{ROOT}/preview/{name}_front.png', mid, (0, 1, -.08), ortho=size)
    shoot(f'{ROOT}/preview/{name}_angle.png', mid, (-.8, .7, -.45), ortho=size)

def leaf(g, a, length, width, h, r0=.15):
    """Thick leaf: flattened diamond section, rises then droops."""
    d, s = polar(a,1,0), polar(a+math.pi/2,1,0)
    rows = [(r0,0,.35),(length*.45,h,1),(length*.8,h*.75,.7)]
    b = len(g.v)
    for r,z,w in rows:
        c = d*r + V((0,0,z+.12))
        g.v += [c - s*width*w/2, c - V((0,0,.1)), c + s*width*w/2, c + V((0,0,.1))]
    g.v.append(d*length + V((0,0,h*.35)))
    for i in range(2):
        for k in range(4):
            j=(k+1)%4; p=b+i*4; g.f.append((p+k,p+j,p+4+j,p+4+k))
    for k in range(4): g.f.append((b+8+k,b+8+(k+1)%4,b+12))
    g.f.append((b+3,b+2,b+1,b))
