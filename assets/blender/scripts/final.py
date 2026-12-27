"""Check a saved .blend for see-through holes, export FBX, re-import and compare.
Usage: blender --background --factory-startup --python final.py -- <Name>"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glub import *
import numpy as np
name = sys.argv[sys.argv.index('--') + 1]
bpy.ops.wm.open_mainfile(filepath=f'{ROOT}/blend/{name}.blend')
objs = [bpy.data.objects[n] for n in ('Body', 'Glow') if n in bpy.data.objects]   # not every coral glows
for o in objs:
    assert tuple(o.location) == (0,0,0) and tuple(o.scale) == (1,1,1) and not o.modifiers, o.name
lo, hi = bounds(objs)
# Export and compare sizes
p = f'{ROOT}/fbx/{name}.fbx'; export(p, objs)
before = set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=p); bpy.context.view_layer.update()
new = [o for o in bpy.data.objects if o not in before]; l2, h2 = bounds(new)
err = max((lo-l2).length, (hi-h2).length)
print(f'REPORT {name}: fbx meshes={len(new)} tris={sum(map(tris,new))} size_error={err:.4f}')
for o in new: bpy.data.objects.remove(o)
# Back faces render red, front faces black: any red pixel is a hole in Roblox
m = mat('Check', (0,0,0), 1); nt = m.node_tree
em = next(n for n in nt.nodes if n.type == 'EMISSION'); g = nt.nodes.new('ShaderNodeNewGeometry')
nt.links.new(g.outputs['Backfacing'], em.inputs['Strength']); em.inputs['Color'].default_value = (1,0,0,1)
for o in objs: paint(o, m)
setup((500, 500), 4, bg=(0,0,0), strength=0, sun=0)
bpy.context.scene.cycles.use_denoising = False
size = (hi-lo).length*1.02; mid = (lo+hi)/2; res = []; spots = {}
tmp = f'{ROOT}/logs/check_{name}.png'
for e in (-1.2, -.35, .5):          # look down, level, look up
    for k in range(4):
        a = k*math.pi/2 + .4 + e*.5
        shoot(tmp, mid, (math.cos(a), math.sin(a), e), ortho=size)
        im = bpy.data.images.load(tmp); px = np.array(im.pixels[:]).reshape(-1, 4)
        ids = np.nonzero(px[:, 0] > .1)[0]; bpy.data.images.remove(im); res.append(len(ids))
        # Re-trace every red pixel on a fine grid to get the exact spot of the hole
        cam = bpy.context.scene.camera.matrix_world; dg = bpy.context.evaluated_depsgraph_get()
        d = (cam.to_3x3() @ V((0,0,-1))).normalized(); px_size = size/500
        for i in ids[:200]:
            for sx in range(8):
                for sy in range(8):
                    q = V((((i % 500) + (sx+.5)/8)*px_size - size/2, ((i//500) + (sy+.5)/8)*px_size - size/2, 0))
                    ok, loc, nor, _, ob, _ = bpy.context.scene.ray_cast(dg, cam @ q, d)
                    if ok and nor.dot(d) > 1e-3:
                        key = (ob.name, *(round(c*2)/2 for c in loc)); spots[key] = spots.get(key, 0) + px_size**2/64
print(f'REPORT {name}: backface pixels per view {res}')
for k, a in sorted(spots.items(), key=lambda x: -x[1])[:8]: print(f'REPORT   hole {k} visible_area={a:.4f}')
print(f'REPORT {name}: total visible hole area {sum(spots.values()):.4f} sq studs')
