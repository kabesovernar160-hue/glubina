"""Builds the eight Twilight rocks: twilight_rocks.blend and one .fbx per rock.

Run: blender -b -P twilight_rocks.py -- <fbx folder>
  or: python twilight_rocks.py <fbx folder>   (with the bpy module)

1 unit = 1 stud. X is width, Z is height, Y is length. The origin of every rock is at the
bottom centre. Walls have a flat back at +Y (Roblox -Z) and look to -Y (Roblox +Z).
"""

import math
import random
import sys
from pathlib import Path

import bpy  # first: it makes bmesh and mathutils importable
import bmesh
from mathutils import Euler, Vector

HERE = Path(__file__).resolve().parent
COLOR = (0.052, 0.072, 0.098, 1)  # linear, about RGB (64, 76, 88)

# name: (width, height, length), triangle limit
SPECS = {
    "Rock_Small": ((8, 4, 7), 200),
    "Rock_Boulder": ((14, 10, 12), 300),
    "Rock_Slab": ((24, 6, 16), 300),
    "Rock_Block": ((30, 22, 24), 500),
    "Rock_Spire": ((16, 50, 16), 500),
    "Wall_Low": ((60, 40, 20), 1000),
    "Wall_High": ((60, 90, 25), 1500),
    "Wall_Ledge": ((60, 40, 35), 1500),
}


def hull(points):
    """Closed convex mesh around the points; points that nearly match are merged."""
    kept = []
    for p in points:
        if all((p - q).length > 0.12 for q in kept):
            kept.append(p)
    bm = bmesh.new()
    for p in kept:
        bm.verts.new(p)
    result = bmesh.ops.convex_hull(bm, input=bm.verts[:])
    inside = {v for v in result["geom_interior"] if isinstance(v, bmesh.types.BMVert)}
    bmesh.ops.delete(bm, geom=list(inside), context="VERTS")
    return bm


def cut(bm, point, normal):
    """Removes everything on the normal side of the plane. The shape must be convex."""
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=point, plane_no=normal, clear_outer=True)
    points = [v.co.copy() for v in bm.verts]
    bm.free()
    return hull(points)


def chunk(rng, center, size, tilt=(0, 0, 0), chips=9, depth=0.16, taper=0.0):
    """A box with its corners and edges chipped off by flat cuts."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        k = 1 - taper * (v.co.z + 0.5)
        v.co = Vector((v.co.x * k * size[0], v.co.y * k * size[1], v.co.z * size[2]))
        v.co += Vector([rng.uniform(-0.06, 0.06) * s for s in size])
    points = [v.co.copy() for v in bm.verts]
    bm.free()
    bm = hull(points)

    # Spread the cuts: every corner first, then random edges.
    corners = [(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (1, -1)]
    rng.shuffle(corners)
    for i in range(chips):
        d = Vector(corners[i % 8])
        if i >= 4 and rng.random() < 0.6:
            d[rng.randrange(3)] = 0
        d = Vector([d[k] * rng.uniform(0.45, 1.0) / size[k] for k in range(3)]).normalized()
        reach = max(v.co.dot(d) for v in bm.verts)
        low = min(v.co.dot(d) for v in bm.verts)
        bm = cut(bm, d * (reach - (reach - low) * rng.uniform(0.4, 1.0) * depth), d)

    matrix = Euler([math.radians(a) for a in tilt]).to_matrix().to_4x4()
    matrix.translation = Vector(center)
    bm.transform(matrix)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    mesh = bpy.data.meshes.new("chunk")
    bm.to_mesh(mesh)
    bm.free()
    return mesh


# Every shape gives a list of chunks. Anything below z = 0 is cut away.
def small(r):
    return [chunk(r, (0, 0, 1.8), (8.5, 9, 5), (4, 6, 0), 20, 0.24)]


def boulder(r):
    return [
        chunk(r, (0, 0, 4.4), (13, 12, 11), (6, -8, 0), 22, 0.24),
        chunk(r, (4.5, -3.5, 1.8), (6, 6, 5), (0, 14, 25), 9, 0.25),
    ]


def slab(r):
    return [
        chunk(r, (-1, 0.5, 1.3), (22, 15, 3.6), (0, 3, 4), 9, 0.17),
        chunk(r, (1.5, 1, 3.6), (18, 11.5, 2.8), (2, 5, -7), 9, 0.18),
        chunk(r, (-3, 2, 5.0), (9, 7, 2.0), (1, 5, 12), 7, 0.2),
    ]


def block(r):
    return [
        chunk(r, (-3, 1, 10), (21, 20, 23), (3, 5, 6), 12, 0.2),
        chunk(r, (8, -1, 6.5), (15, 18, 15), (-3, 7, -10), 10, 0.2),
        chunk(r, (-8, -8, 4), (13, 9, 9.5), (6, 4, 20), 9, 0.2),
        chunk(r, (5, 7, 11), (12, 10, 13), (-4, 6, 12), 8, 0.2),
    ]


def spire(r):
    return [
        chunk(r, (0, 0, 7), (14, 13, 17), (0, 4, 10), 10, 0.18),
        chunk(r, (0.8, 0.4, 20), (10, 10, 22), (2, 5, 38), 9, 0.18, 0.15),
        chunk(r, (1.6, 0.2, 35), (8.5, 9, 31), (1, 4, 15), 9, 0.18, 0.35),
        chunk(r, (-4.2, -2.5, 14), (5.5, 6, 25), (-3, 7, 25), 8, 0.2, 0.45),
        chunk(r, (4.5, 3.5, 9), (6, 6, 17), (3, -5, -20), 8, 0.2, 0.35),
        chunk(r, (2.5, -5, 5), (7, 5, 11), (-7, 3, 15), 7, 0.2, 0.2),
    ]


def wall(r, width, height, length, columns, tiers):
    """Leaning columns in tiers: every tier is higher, thinner and further back."""
    back = length / 2
    parts = [chunk(r, (0, back - length * 0.16, height * 0.38), (width, length * 0.45, height * 0.8), chips=6, depth=0.08)]
    for tier in range(tiers):
        count = columns - tier
        step = width / count
        for i in range(count):
            share = (tier + 1) / tiers
            top = height * share * r.uniform(0.84 if share == 1 else 0.74, 1.0)
            thick = length * (1.0 - 0.24 * tier) * r.uniform(0.72, 1.0)
            x = -width / 2 + step * (i + 0.5) + r.uniform(-0.12, 0.12) * step
            parts.append(
                chunk(
                    r,
                    (x, back - thick / 2 + 1, top / 2 - 1),
                    (step * r.uniform(1.1, 1.45), thick, top + 2),
                    (r.uniform(-4, 0), r.uniform(2, 7), r.uniform(-14, 14)),
                    8,
                    0.15,
                    0.12,
                )
            )
    return parts


def wall_low(r):
    parts = wall(r, 60, 40, 20, 5, 2)
    parts.append(chunk(r, (-17, -5, 3), (13, 9, 9), (4, 6, 20), 8, 0.2))
    parts.append(chunk(r, (12, -6, 2), (10, 7, 7), (-4, 5, -15), 8, 0.2))
    return parts


def wall_high(r):
    parts = wall(r, 60, 90, 25, 5, 3)
    parts.append(chunk(r, (19, -6, 5), (15, 11, 14), (4, 6, 20), 8, 0.2))
    parts.append(chunk(r, (-10, -8, 3), (12, 8, 9), (-4, 5, -15), 8, 0.2))
    return parts


def wall_ledge(r):
    # The cliff behind, 16 deep; the shelf in front of it; an undercut below the shelf.
    parts = [chunk(r, (0, 13, 17), (60, 11, 34), chips=6, depth=0.08)]
    for i, (x, w, top) in enumerate([(-23, 17, 37), (-9, 15, 31), (6, 19, 41), (22, 19, 34)]):
        thick = r.uniform(12, 16)
        tilt = (r.uniform(-3, 0), r.uniform(2, 6), r.uniform(-10, 10))
        parts.append(chunk(r, (x, 18 - thick / 2, top / 2), (w, thick, top), tilt, 8, 0.15, 0.1))
    for x, y, w, d, z in [(-20, -1, 24, 28, 15.0), (1, -3, 25, 31, 16.2), (20, 1, 23, 25, 14.4)]:
        parts.append(chunk(r, (x, y, z), (w, d, 6.5), (0, 1.5, r.uniform(-7, 7)), 9, 0.13))
    for x, y, w, d in [(-18, 4, 17, 18), (4, 2, 19, 20), (21, 5, 15, 17)]:
        parts.append(chunk(r, (x, y, 6), (w, d, 15), (-5, 3, r.uniform(-12, 12)), 8, 0.17))
    parts.append(chunk(r, (-6, -11, 2), (10, 8, 7), (5, 8, 25), 8, 0.2))
    return parts


SHAPES = {
    "Rock_Small": small,
    "Rock_Boulder": boulder,
    "Rock_Slab": slab,
    "Rock_Block": block,
    "Rock_Spire": spire,
    "Wall_Low": wall_low,
    "Wall_High": wall_high,
    "Wall_Ledge": wall_ledge,
}


def triangles(mesh):
    return sum(len(p.vertices) - 2 for p in mesh.polygons)


def build(name, material):
    (width, height, length), limit = SPECS[name]
    scene = bpy.context.scene
    parts = [bpy.data.objects.new("chunk", m) for m in SHAPES[name](random.Random(name))]
    for part in parts:
        scene.collection.objects.link(part)

    # The space where rock may be: above the seabed, for walls also in front of the flat back.
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    back = length / 2 - 0.5 if name.startswith("Wall") else 500
    for v in bm.verts:
        v.co = Vector((v.co.x * 1000, back if v.co.y > 0 else -500, 500 if v.co.z > 0 else 0))
    room = bpy.data.meshes.new("room")
    bm.to_mesh(room)
    bm.free()
    parts.append(bpy.data.objects.new("room", room))
    scene.collection.objects.link(parts[-1])

    # One closed skin: nothing is left inside where chunks overlap.
    rock = parts[0]
    for other in parts[1:]:
        mod = rock.modifiers.new("join", "BOOLEAN")
        mod.operation = "INTERSECT" if other is parts[-1] else "UNION"
        mod.solver, mod.object = "MANIFOLD", other
    graph = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(rock.evaluated_get(graph))
    for part in parts:
        bpy.data.objects.remove(part)

    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(1), verts=bm.verts[:], edges=bm.edges[:])
    bmesh.ops.triangulate(bm, faces=bm.faces[:])

    # Exact size, origin at the bottom centre.
    low = [min(v.co[k] for v in bm.verts) for k in range(3)]
    high = [max(v.co[k] for v in bm.verts) for k in range(3)]
    size = (width, length, height)
    for v in bm.verts:
        for k in range(3):
            share = (v.co[k] - low[k]) / (high[k] - low[k])
            v.co[k] = (share - (0 if k == 2 else 0.5)) * size[k]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    open_edges = sum(1 for e in bm.edges if not e.is_manifold)
    bm.to_mesh(mesh)
    bm.free()

    mesh.name = name
    mesh.materials.clear()
    mesh.materials.append(material)
    mesh.shade_flat()
    rock = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(rock)
    stretch = [round(size[k] / (high[k] - low[k]), 2) for k in range(3)]
    count = triangles(mesh)
    print(f"{name}: {count}/{limit} triangles, open edges {open_edges}, stretch {stretch}")
    assert count <= limit, f"{name} is over the limit"
    assert open_edges == 0, f"{name} is not closed"
    return rock


def main():
    out = Path(sys.argv[-1]).resolve()
    out.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    material = bpy.data.materials.new("Slate")
    material.use_nodes = True
    material.diffuse_color = COLOR
    shader = next(n for n in material.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = COLOR
    shader.inputs["Roughness"].default_value = 0.9

    rocks = [build(name, material) for name in SPECS]
    for rock in rocks:
        bpy.ops.object.select_all(action="DESELECT")
        rock.select_set(True)
        bpy.ops.export_scene.fbx(
            filepath=str(out / f"{rock.name}.fbx"),
            use_selection=True,
            object_types={"MESH"},
            apply_scale_options="FBX_SCALE_UNITS",
            bake_space_transform=True,
            bake_anim=False,
        )

    # In the .blend the rocks stand in a row; in the .fbx each one is at the scene origin.
    x = 0
    for rock in rocks:
        rock.location.x = x + rock.dimensions.x / 2
        x += rock.dimensions.x + 8
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE / "twilight_rocks.blend"), compress=True)


main()
