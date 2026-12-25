"""Zwaarbeschadigde versie van een gebouw: ingestort dak, gat in de gevel en kapotte ramen.

Werkt op elk model uit countryside.py, normandy.py, village.py, railway.py en buildings.py.
De plek van de gaten komt uit het model zelf: een vlak stuk dak dat naar de camera kijkt.
"""
import math
import random

import bmesh
import bpy
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

from battle import tiles_heap
from studio import P, material

GLASS = ("glass_dark", "glass", "pane", "lit")
SMALL = 0.12


def materials():
    return {
        "inside": material("cavity", (26, 21, 18), (44, 34, 27), scale=5, roughness=1.0, dirt=0.4, bump=0.8, bump_scale=12),
        "char": material("char", (44, 38, 34), (26, 24, 22), scale=9, dirt=0.2),
        "wood": material("broken_wood", (128, 96, 62), (84, 62, 42), scale=9, contrast=0.8, dirt=0.6),
        "dust": material("fallen_dust", (142, 128, 106), (100, 88, 70), scale=6, contrast=0.8, bump=0.9, bump_scale=16),
    }


def game(v):
    return Vector((v.x, -v.y, v.z))


def look(kit):
    """Alle vlakken in één boom, om stralen op af te schieten (in maten van het model)."""
    points, faces = [], []
    for obj in kit.objects:
        n = len(points)
        points += [obj.matrix_basis @ v.co for v in obj.data.vertices]
        faces += [tuple(n + i for i in f.vertices) for f in obj.data.polygons]
    return BVHTree.FromPolygons(points, faces), points


def roof_spots(tree, w, h, rng, low=-0.1):
    """Punten op het dak met hun helling, waarbij het vlak naar de camera of omhoog wijst."""
    def height(x, y):
        hit = tree.ray_cast(P(x, y, 20), Vector((0, 0, -1)))[0]
        return None if hit is None else hit.z
    spots = []
    for i in range(int(w * 10)):
        for j in range(int(h * 10)):
            x, y, d = 0.05 + i * 0.1, 0.05 + j * 0.1, 0.17
            z, *near = height(x, y), height(x - d, y), height(x + d, y), height(x, y - d), height(x, y + d)
            if z is None or z < 0.3 or None in near:
                continue
            # Alleen vlakke stukken: het midden ligt tussen de buren in.
            if abs(near[0] + near[1] - 2 * z) + abs(near[2] + near[3] - 2 * z) > 0.09:
                continue
            n = Vector((near[0] - near[1], near[2] - near[3], 2 * d)).normalized()
            if n.x > low and n.y > low and n.z > 0.35:
                spots.append((Vector((x, y, z)), n))
    if not spots:
        # Zaagtanddaken lopen van de camera af.
        return roof_spots(tree, w, h, rng, -0.7) if low > -0.5 else []
    level = sorted(s[0].z for s in spots)[len(spots) // 2]
    inside = [s for s in spots if 0.4 < s[0].x < w - 0.4 and 0.4 < s[0].y < h - 0.35 and 0.75 * level < s[0].z < 1.4 * level]
    rng.shuffle(inside)
    return inside


def is_open(work):
    return any(len(e.link_faces) != 2 for e in work.edges)


def blob(point, center, radius, seed):
    """Kleiner dan 1 is binnen het grillige gat."""
    d = Vector(((point.x - center.x) / radius.x, (point.y - center.y) / radius.y, (point.z - center.z) / radius.z))
    return d.length * (1 + 0.45 * noise.noise(point * 3.4 + Vector((seed, 0, 0)))) + 0.16 * noise.noise(point * 14)


def is_whole(obj, size):
    """Snijden lukt niet bij elk model; dan verdwijnt het onderdeel (bijna) helemaal."""
    result = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    corners = [Vector(c) for c in result.bound_box]
    return len(result.data.polygons) > 0 and max((a - b).length for a in corners for b in corners) > size * 0.8


def carve(kit, holes, inside):
    """Holes zijn (midden, straal, seed). Dakpannen en andere losse vlakken vallen weg;
    uit dichte delen komt een holte. Alle holtes samen vormen één snijvorm, want na
    een eerste snede is een model niet altijd nog netjes gesloten voor een tweede."""
    work = bmesh.new()
    for center, radius, seed in holes:
        ball = bmesh.ops.create_icosphere(work, subdivisions=4, radius=1)
        for v in ball["verts"]:
            d = v.co.normalized()
            at = center + Vector((d.x * radius.x, d.y * radius.y, d.z * radius.z))
            v.co = P(*(center + (at - center) / max(0.6, blob(at, center, radius, seed))))
    bmesh.ops.recalc_face_normals(work, faces=work.faces)
    mesh = bpy.data.meshes.new("cutter")
    work.to_mesh(mesh)
    work.free()
    mesh.materials.append(inside)
    tool = bpy.data.objects.new("cutter", mesh)
    bpy.context.scene.collection.objects.link(tool)
    tool.parent, tool.hide_render = kit.root, True
    for obj in list(kit.objects):
        points = [game(obj.matrix_basis @ v.co) for v in obj.data.vertices]
        if not points:
            continue
        low = Vector(min(p[i] for p in points) for i in range(3))
        high = Vector(max(p[i] for p in points) for i in range(3))
        near = [hole for hole in holes if all(high[i] > hole[0][i] - hole[1][i] * 1.5 and low[i] < hole[0][i] + hole[1][i] * 1.5 for i in range(3))]
        if not near:
            continue
        gone = lambda at, edge=1.0: any(blob(at, *hole) < edge for hole in near)
        # Kleine dingen en platte tekens op het dak vallen er in hun geheel in.
        if max(high - low) < 0.35 or (max(high - low) < 0.8 and high.z - low.z < 0.05):
            if gone((low + high) / 2, 1.3):
                kit.objects.remove(obj)
                bpy.data.objects.remove(obj)
            continue
        work = bmesh.new()
        work.from_mesh(obj.data)
        bmesh.ops.remove_doubles(work, verts=work.verts, dist=0.0005)
        bmesh.ops.dissolve_degenerate(work, edges=work.edges, dist=0.0005)
        bmesh.ops.recalc_face_normals(work, faces=work.faces)
        if is_open(work) or sorted(high - low)[1] < SMALL:
            longest = max((e.calc_length() for e in work.edges), default=0)
            if len(work.faces) < 5 and longest > 0.2:  # één groot vlak, zoals dakbeschot
                bmesh.ops.subdivide_edges(work, edges=work.edges, cuts=min(60, int(longest / 0.06)), use_grid_fill=True)
            faces = [f for f in work.faces if gone(game(obj.matrix_basis @ f.calc_center_median()))]
            bmesh.ops.delete(work, geom=faces, context="FACES")
            work.to_mesh(obj.data)
        else:
            work.to_mesh(obj.data)
            mod = obj.modifiers.new("hole", "BOOLEAN")
            mod.object, mod.operation, mod.solver, mod.material_mode = tool, "DIFFERENCE", "EXACT", "TRANSFER"
            for way in ("EXACT", "plain", "MANIFOLD", "FLOAT", None):
                if way is None:
                    print("NIET GESNEDEN", obj.name, obj.data.materials[0].name)
                    obj.modifiers.remove(mod)
                elif way == "plain":
                    for other in [o for o in obj.modifiers if o.type == "BEVEL"]:
                        obj.modifiers.remove(other)
                else:
                    mod.solver = way
                if is_whole(obj, max(high - low)):
                    break
        work.free()


def rafters(kit, center, normal, radius, m, rng):
    """Verkoolde spanten en latten in het gat, sommige afgebroken."""
    n = normal.normalized()
    down = Vector((n.x, n.y, 0))
    down = Vector((0, 1, 0)) if down.length < 0.1 else down.normalized()
    down = (down - n * down.dot(n)).normalized()
    side = n.cross(down).normalized()
    r = max(radius.x, radius.y)
    count = max(3, round(2 * r / 0.15))
    for i in range(count):
        across = (i - (count - 1) / 2) * 0.15
        reach = math.sqrt(max(0.05, 1 - (across / r) ** 2)) * r * 1.15
        a = center + side * across - down * reach - n * 0.045
        b = center + side * across + down * reach - n * 0.045
        if rng.random() < 0.55:  # doorgezakt
            b = a + (b - a) * rng.uniform(0.35, 0.75) - Vector((0, 0, rng.uniform(0.04, 0.2)))
        kit.tube(tuple(a), tuple(b), 0.019, 0.014, m["char"], 6)
    for i in range(count + 1):
        along = (i - count / 2) * 0.12
        start = rng.uniform(-1.1, -0.2) * r
        a = center + down * along + side * start - n * 0.02
        kit.tube(tuple(a), tuple(a + side * r * rng.uniform(0.4, 1.0) - n * rng.uniform(0, 0.03)), 0.009, 0.008, m["wood"] if rng.random() < 0.5 else m["char"], 5)
    for _ in range(4):
        a = center + side * rng.uniform(-0.6, 0.6) * r - n * 0.12
        t = rng.uniform(0, 6.3)
        kit.tube(tuple(a), tuple(a + Vector((0.2 * math.cos(t), 0.2 * math.sin(t), rng.uniform(0.02, 0.18)))), 0.016, 0.012, m["char"], 6)


def debris(kit, x, y, spread, paints, m, rng, count):
    """Brokken aan de voet van het gebouw."""
    kit.ball((x, y, -0.015), (spread * 1.1, spread * 0.6), m["dust"], 0.16, 3)
    for _ in range(count):
        s = 0.012 + 0.04 * rng.random() ** 2
        block = kit.box(-s, s, -s * 0.6, s * 0.6, 0, s, rng.choice(paints), bevel=0.004)
        a, b = x + rng.gauss(0, spread * 0.55), y + rng.gauss(0, spread * 0.3)
        block.location = P(a, b, max(0.0, 0.07 - abs(a - x) * 0.12) + rng.uniform(0, 0.02))
        block.rotation_euler = (rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), rng.uniform(0, 3.1))
    for _ in range(4):
        t, n = rng.uniform(0, 6.3), rng.uniform(0.06, 0.16)
        a, b = x + rng.gauss(0, spread * 0.4), y + rng.gauss(0, spread * 0.2)
        kit.tube((a - n * math.cos(t), b - n * math.sin(t), 0.04), (a + n * math.cos(t), b + n * math.sin(t), rng.uniform(0.04, 0.12)), 0.012, 0.01, m["char"], 5)


def soot(kit, tree, low, high):
    """Roet dat boven een uitgebrand raam omhoog trekt."""
    mat = material("soot", (24, 21, 19), dirt=0, bump=0)
    if not mat.get("faded"):
        nodes, links = mat.node_tree.nodes, mat.node_tree.links
        nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.62
        mat["faded"] = True
    front = high.y - low.y < high.x - low.x
    a0, a1 = (low.x, high.x) if front else (low.y, high.y)
    out = (high.y if front else high.x) - 0.006
    wide, z = a1 - a0, high.z
    middle = (a0 + a1) / 2
    start, way = (P(middle, out + 1, z + 0.17), P(0, -1, 0)) if front else (P(out + 1, middle, z + 0.17), P(-1, 0, 0))
    away = tree.ray_cast(start, way)[3]
    if away is None or abs(away - 1) > 0.05:
        return  # Hier zit geen muur meer boven het raam.
    shape = [(a0 - 0.01, z), (a1 + 0.01, z), (a1 + wide * 0.12, z + 0.07), (a1 - wide * 0.1, z + 0.17), (a0 + wide * 0.62, z + 0.12),
             (a0 + wide * 0.4, z + 0.2), (a0 + wide * 0.1, z + 0.1), (a0 - wide * 0.1, z + 0.06)]
    kit.poly([(a, out, b) if front else (out, a, b) for a, b in shape], [tuple(range(len(shape)))], mat)


def break_windows(kit, tree, m, rng):
    for obj in list(kit.objects):
        name = obj.data.materials[0].name if obj.data.materials else ""
        points = [game(obj.matrix_basis @ v.co) for v in obj.data.vertices]
        if not points:
            continue
        low, high = (Vector(f(p[i] for p in points) for i in range(3)) for f in (min, max))
        size = sorted(high - low)
        if name in GLASS and size[0] < 0.05 and size[2] < 0.8:
            obj.data.materials[0] = m["inside"]
            if rng.random() < 0.5 and 0.1 < high.z - low.z:
                soot(kit, tree, low, high)
        elif name in ("frame", "curtain", "farm_green", "farm_blue", "farm_faded") and size[2] < 0.36 and low.z > 0.1 and rng.random() < 0.3:
            kit.objects.remove(obj)
            bpy.data.objects.remove(obj)


def damaged(kit, footprint, seed=1):
    """Holes en brokstukken komen steeds op dezelfde plek voor hetzelfde gebouw."""
    scale = kit.root.scale.x
    w, h = footprint[0] / scale, footprint[1] / scale
    rng, m = random.Random(seed), materials()
    tree, points = look(kit)
    spots = roof_spots(tree, w, h, rng)
    chosen = []
    for spot in spots:
        if all((spot[0] - other[0]).length > 1.1 for other in chosen):
            chosen.append(spot)
        if len(chosen) >= max(1, round(w * h / 3.2)):
            break
    holes, later = [], []
    for i, (center, normal) in enumerate(chosen):
        paint = None
        for obj in kit.objects:
            if len(obj.data.vertices) > 40 and "tile" in obj.data.materials[0].name:
                paint = obj.data.materials[0]
                break
        r = rng.uniform(0.44, 0.54) * (1.0 if i == 0 else 0.74) * min(1.0, min(w, h) / 2)
        holes.append((center, Vector((r * rng.uniform(1.0, 1.25), r, 0.36)), seed + i * 7))
        later.append(lambda center=center, normal=normal, r=r: rafters(kit, center, normal, Vector((r, r, 0.36)), m, rng))
        if paint:
            later.append(lambda center=center, paint=paint: tiles_heap(kit, rng, center.x, center.y + 0.05, center.z - 0.3, paint, 14, 0.12))
            later.append(lambda center=center, paint=paint: tiles_heap(kit, rng, min(w - 0.35, center.x + 0.1), h - 0.14, 0.0, paint, 26, 0.14))
    # Een granaatgat in de voorgevel, met de brokken eronder.
    x = rng.uniform(0.35, 0.65) * w
    hit, normal, face, _ = tree.ray_cast(P(x, h + 3, 0.34), P(0, -1, 0))
    if hit is not None and game(hit).y > h * 0.55:
        spot = game(hit)
        holes.append((spot, Vector((0.17, 0.2, 0.17)), seed + 40))
        stone = next((o.data.materials[0] for o in kit.objects if o.data.materials and o.data.materials[0].name.startswith(("brick", "lime", "plaster"))), m["dust"])
        later.append(lambda: debris(kit, spot.x, min(h - 0.1, spot.y + 0.1), 0.24, [stone, stone, m["dust"], m["char"]], m, rng, 46))
    if holes:
        carve(kit, holes, m["inside"])
    for add in later:
        add()
    break_windows(kit, tree, m, rng)
    return kit
