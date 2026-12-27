"""Wrakken: hetzelfde voertuig, maar uitgebrand, opengescheurd en ingezakt.

Elk wrak begint bij het gewone model uit vehicles.py. Daarna verbrandt de lak,
verdwijnt wat brandbaar is en komen er gaten, een losgeslagen koepel en brokstukken.
"""
import math
import random

import bpy
import bmesh
from mathutils import Matrix, Vector, noise

import artillery
import vehicles
from studio import Kit, P, material

GONE = ("canvas", "tarp", "wood", "rope", "camo_leaf", "camo_leaf2", "glass", "white", "tail",
        "us_cloth", "de_cloth", "us_helmet", "de_helmet", "skin")


def burnt():
    """Verbrande lak: zwart met roestplekken en wat overgebleven verf."""
    ash = dict(roughness=0.95, dirt=0.9, dirt_color=(22, 18, 15), bump=0.5, bump_scale=14)
    return {
        "us": material("burnt_us", (84, 58, 42), (38, 34, 31), scale=1.5, contrast=0.8, dust=0.22, chips=0.5, chip_color=(150, 106, 74), **ash),
        "de": material("burnt_de", (82, 63, 52), (42, 41, 42), scale=1.5, contrast=0.8, dust=0.22, chips=0.5, chip_color=(150, 116, 90), **ash),
        "dark": material("burnt_dark", (48, 38, 31), (26, 23, 21), scale=3, contrast=0.8, **ash),
        "metal": material("burnt_metal", (92, 70, 54), (54, 46, 40), scale=4, contrast=0.8, metallic=0.3, chips=0.7, chip_color=(158, 128, 104), **ash),
        "ash": material("ash", (84, 77, 69), (50, 45, 41), scale=5, contrast=0.4, **ash),
        "inside": material("inside", (17, 14, 12), (34, 24, 18), scale=5, roughness=1.0, dirt=0, bump=0.6),
    }


def bounds(obj):
    """Hoeken van een onderdeel in de maten van het model, met y als in het spel."""
    points = [Vector((v.co.x, -v.co.y, v.co.z)) for v in obj.data.vertices]
    return [min(p[i] for p in points) for i in range(3)], [max(p[i] for p in points) for i in range(3)]


def remove(kit, obj):
    kit.objects.remove(obj)
    bpy.data.objects.remove(obj)


def char(kit, side, rng):
    """Verbrandt de lak en haalt weg wat brandbaar is; een deel wordt as."""
    mats = burnt()
    for obj in list(kit.objects):
        name = obj.data.materials[0].name
        if name in GONE:
            low, high = bounds(obj)
            # Grote delen, zoals het zeil en de laadbak, branden helemaal weg.
            is_small = max(high[i] - low[i] for i in range(3)) < 1.2
            if is_small and name in ("canvas", "tarp", "wood") and rng.random() < 0.3:
                obj.data.materials[0] = mats["ash"]
                obj.location.z -= 0.05
            else:
                remove(kit, obj)
            continue
        kind = side if name.endswith(("_body", "_light")) else "metal" if name in ("track", "steel") else "dark"
        obj.data.materials[0] = mats[kind]
    return mats


def crumple(kit, amount, seed):
    """Verbuigt het hele voertuig licht, zodat geen rand meer recht is."""
    for obj in kit.objects:
        for vertex in obj.data.vertices:
            at = vertex.co * 0.9 + Vector((seed, 0, 0))
            vertex.co += noise.noise_vector(at) * amount


def cutter(center, radius, seed, mat, parent):
    """Grillige bol waarmee een gat wordt uitgesneden; de binnenkant is zwart."""
    mesh = bpy.data.meshes.new("cutter")
    work = bmesh.new()
    bmesh.ops.create_icosphere(work, subdivisions=3, radius=1)
    rx, ry, rz = radius if isinstance(radius, tuple) else (radius,) * 3
    for v in work.verts:
        v.co *= 1 + 0.42 * noise.noise(v.co * 2.6 + Vector((seed * 3.1, 0, 0)))
        v.co = Vector((v.co.x * rx, v.co.y * ry, v.co.z * rz)) + P(*center)
    work.to_mesh(mesh)
    work.free()
    mesh.materials.append(mat)
    obj = bpy.data.objects.new("cutter", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent = parent
    obj.hide_render = True
    return obj


def cut(kit, center, radius, seed, mat, minimum=0.25):
    """Snijdt een gat uit elk onderdeel dat groot genoeg is; kleine delen vallen weg."""
    tool = cutter(center, radius, seed, mat, kit.root)
    middle = Vector(center)
    reach = Vector(radius if isinstance(radius, tuple) else (radius,) * 3)
    for obj in list(kit.objects):
        low, high = bounds(obj)
        if any(high[i] < middle[i] - reach[i] * 1.2 or low[i] > middle[i] + reach[i] * 1.2 for i in range(3)):
            continue
        size = sorted(high[i] - low[i] for i in range(3))
        if size[1] < minimum:
            at = (Vector(low) + Vector(high)) / 2 - middle
            if sum((at[i] / reach[i]) ** 2 for i in range(3)) < 1:
                remove(kit, obj)
            continue
        mod = obj.modifiers.new("hole", "BOOLEAN")
        mod.object, mod.operation, mod.solver = tool, "DIFFERENCE", "EXACT"
        mod.material_mode = "TRANSFER"


def torn(kit, center, radius, normal, mat, rng, count=9):
    """Omgekrulde plaatranden rond een gat."""
    n = Vector(normal).normalized()
    u = n.orthogonal().normalized()
    v = n.cross(u)
    c = Vector(center)
    for i in range(count):
        t = 2 * math.pi * (i + rng.uniform(-0.3, 0.3)) / count
        out = u * math.cos(t) + v * math.sin(t)
        wide = u * -math.sin(t) + v * math.cos(t)
        r, size = radius * rng.uniform(0.85, 1.05), radius * rng.uniform(0.3, 0.6)
        a, b = c + out * r - wide * size * 0.6, c + out * r + wide * size * 0.6
        tip = c + out * (r + size * rng.uniform(0.0, 0.5)) + n * size * rng.uniform(0.5, 1.0)
        kit.poly([tuple(a), tuple(b), tuple(tip), tuple(a - n * 0.03), tuple(b - n * 0.03)],
                 [(0, 1, 2), (3, 4, 2), (0, 2, 3), (1, 4, 2), (0, 1, 4, 3)], mat)


def throw_track(kit, side, mats, rng):
    """De bovenloop van één rups is weg; de band ligt uitgerold op de grond."""
    links = [o for o in kit.objects if o.data.materials[0] == mats["metal"] and o.data.name.startswith("poly")]
    edge, back = 0.0, 0.0
    for obj in links:
        low, high = bounds(obj)
        if side * (low[1] + high[1]) <= 1.0 or high[0] - low[0] > 1.0 or high[1] - low[1] < 0.3:
            continue
        edge, back = max(edge, abs(low[1]), abs(high[1])), min(back, low[0])
        if low[2] > 0.45 or low[0] > 1.2:
            remove(kit, obj)
    for obj in list(kit.objects):
        low, high = bounds(obj)
        # De doorlopende band zelf.
        if side * (low[1] + high[1]) > 1.0 and high[0] - low[0] > 3.0 and high[1] - low[1] < 0.5 and low[2] < 0.1:
            remove(kit, obj)
    return edge, back


def unroll(kit, side, edge, back, mats, rng):
    """De afgelopen band, in een bocht achter het voertuig."""
    y = side * (edge - 0.2)
    for i in range(21):
        t = i / 20
        x, turn = back + 1.3 - 2.6 * t, side * 0.7 * t * t
        z = 0.05 + 0.03 * math.sin(i * 1.3)
        obj = kit.box(-0.058, 0.058, -0.2, 0.2, -0.045, 0.045, mats["metal"], bevel=0.012)
        obj.location = P(x, y + side * 1.0 * t * t, z)
        obj.rotation_euler = (rng.uniform(-0.12, 0.12), rng.uniform(-0.15, 0.15), -turn)


def scatter(kit, mats, rng, reach, count=16):
    """Plaatjes, bouten en schroot rond het wrak."""
    for i in range(count):
        t, r = rng.uniform(0, 6.3), rng.uniform(0.75, 1.15)
        x, y = reach[0] * r * math.cos(t), reach[1] * r * math.sin(t)
        s = rng.uniform(0.05, 0.2)
        obj = kit.box(-s, s, -s * rng.uniform(0.3, 1), s * 0.7, -0.02, 0.025, mats[rng.choice(("metal", "dark", "ash"))], bevel=0.008)
        obj.location = P(x, y, 0.05)
        obj.rotation_euler = (rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), rng.uniform(0, 3))


def wreck(hull, turret=None, side="us", seed=1, track=1, turret_at=(0.25, -0.5, -0.12), turret_turn=(0.2, 0.12, 0.7),
          holes=(), sink=0.0, lean=0.05, has_bows=False):
    """Holes zijn (midden, straal, richting waarin de plaat openstaat)."""
    rng = random.Random(seed)
    kit = hull()
    mats = char(kit, side, rng)
    crumple(kit, 0.1, seed)
    band = throw_track(kit, track, mats, rng) if track else None
    for i, (center, radius, normal) in enumerate(holes):
        cut(kit, center, radius, seed + i, mats["inside"])
        torn(kit, center, (radius if not isinstance(radius, tuple) else min(radius)) * 0.9, normal, mats[side], rng)
    for obj in kit.objects:
        obj.location.z -= sink
    if turret is not None:
        top = turret()
        char(top, side, rng)
        crumple(top, 0.08, seed + 5)
        top.root.parent = kit.root
        top.root.scale = (1, 1, 1)
        top.root.location = P(*turret_at)
        top.root.rotation_euler = turret_turn
    if has_bows:
        # Van de huif staan alleen de kale bogen nog overeind.
        for x, bend in ((-2.6, 0.3), (-1.85, -0.1), (-1.1, 0.25), (-0.35, 0.05)):
            points = [(x + bend * math.sin(math.pi * j / 8), -1.02 * math.cos(math.pi * j / 8), 1.0 + (1.3 - abs(bend)) * math.sin(math.pi * j / 8) ** 0.6 - sink) for j in range(9)]
            for p, q in zip(points, points[1:]):
                kit.tube(p, q, 0.035, 0.035, mats["metal"], 6)
    # Overhellen: alleen het voertuig zelf, het schroot blijft plat liggen.
    body = bpy.data.objects.new("lean", None)
    bpy.context.scene.collection.objects.link(body)
    body.parent = kit.root
    body.rotation_euler = (lean * (track or 1), -lean * 0.4, 0)
    for obj in list(kit.objects) + ([top.root] if turret is not None else []):
        obj.parent = body
    if band:
        unroll(kit, track, *band, mats, rng)
    low = [bounds(o) for o in kit.objects]
    scatter(kit, mats, rng, (max(b[1][0] for b in low) + 0.2, max(b[1][1] for b in low) + 0.3))
    return kit


V = vehicles
WRECKS = {
    "m4_sherman": lambda: wreck(V.sherman_hull, V.sherman_turret, "us", 3, 1, (0.5, -0.75, -0.3), (0.42, 0.12, 0.75),
                                [((-1.7, 0.5, 1.75), (0.8, 0.75, 0.5), (0, 0, 1)), ((0.35, 1.25, 1.35), 0.36, (0, 1, 0))]),
    "m5_stuart": lambda: wreck(V.stuart_hull, V.stuart_turret, "us", 5, -1, (-0.3, 0.7, -0.25), (-0.42, 0.1, -0.8),
                               [((0.75, -0.35, 1.5), (0.55, 0.55, 0.4), (0, 0, 1)), ((-0.9, 1.05, 1.15), 0.34, (0, 1, 0)), ((-0.9, -1.05, 1.15), 0.34, (0, -1, 0))]),
    "panzer_iv": lambda: wreck(V.panzer_hull, V.panzer_turret, "de", 7, 1, (-0.6, -0.75, -0.25), (0.4, -0.12, -0.6),
                               [((0.9, 0.5, 1.6), (0.75, 0.6, 0.45), (0, 0, 1)), ((-1.4, 1.2, 1.35), 0.34, (0, 1, 0)), ((0.5, -1.2, 1.35), 0.3, (0, -1, 0))]),
    "m8_greyhound": lambda: wreck(V.greyhound_hull, V.greyhound_turret, "us", 9, 0, (-0.35, 0.4, -0.15), (-0.25, 0.1, 0.9),
                                  [((0.6, 0.7, 1.35), 0.45, (0, 1, 0.4)), ((-1.3, -0.2, 1.4), (0.5, 0.5, 0.35), (0, 0, 1))], 0.2, 0.09),
    "sdkfz_222": lambda: wreck(V.scout_hull, V.scout_turret, "de", 11, 0, (0.3, -0.35, -0.12), (0.25, 0.1, -0.7),
                               [((-0.9, 0.5, 1.3), 0.48, (0, 1, 0.5)), ((0.9, -0.6, 1.2), 0.36, (0, -1, 0.3))], 0.2, 0.09),
    "m3_halftrack": lambda: wreck(V.halftrack_hull, V.halftrack_turret, "us", 13, 1, (0.0, 0.0, -0.2), (0.1, 0.1, 0.4),
                                  [((-1.4, 1.0, 1.4), (0.75, 0.4, 0.5), (0, 1, 0)), ((2.0, 0.0, 1.3), (0.45, 0.45, 0.35), (0, 0, 1))], 0.06),
    "panzer_ii_luchs": lambda: wreck(V.luchs_hull, V.luchs_turret, "de", 19, 1, (-0.3, -0.7, -0.25), (0.42, 0.1, 0.8),
                                     [((0.75, 0.35, 1.5), (0.55, 0.55, 0.4), (0, 0, 1)), ((-0.9, 1.05, 1.2), 0.34, (0, 1, 0)), ((-0.9, -1.05, 1.2), 0.34, (0, -1, 0))]),
    "sdkfz_251": lambda: wreck(V.sdkfz_251_hull, V.sdkfz_251_turret, "de", 23, -1, (0.0, 0.0, -0.2), (0.1, 0.1, -0.4),
                               [((-1.4, 0.95, 1.4), (0.75, 0.4, 0.5), (0, 1, 0)), ((2.0, 0.0, 1.25), (0.45, 0.45, 0.35), (0, 0, 1))], 0.06),
    "m12_gmc": lambda: wreck(artillery.m12, None, "us", 27, 1, holes=[
        ((-0.05, 0.4, 1.55), (0.6, 0.6, 0.4), (0, 0, 1)), ((-2.0, 1.25, 1.35), (0.45, 0.3, 0.35), (0, 1, 0)), ((1.3, -0.6, 1.75), 0.34, (0, 0, 1))], sink=0.06),
    "hummel": lambda: wreck(artillery.hummel, None, "de", 31, -1, holes=[
        ((-0.9, 1.25, 2.0), (0.6, 0.35, 0.5), (0, 1, 0.2)), ((-1.9, -1.25, 1.9), (0.5, 0.35, 0.45), (0, -1, 0.2)), ((0.5, 0.4, 1.6), (0.5, 0.5, 0.35), (0, 0, 1))], sink=0.06),
    "supply_truck": lambda: wreck(V.truck, None, "us", 15, 0, holes=[((1.9, 0.1, 1.45), (0.4, 0.42, 0.3), (0, 0, 1))], sink=0.2, lean=0.08, has_bows=True),
    "german_truck": lambda: wreck(lambda: V.truck("de"), None, "de", 17, 0, holes=[((1.9, 0.1, 1.45), (0.4, 0.42, 0.3), (0, 0, 1))], sink=0.2, lean=0.08, has_bows=True),
}
