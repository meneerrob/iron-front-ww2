"""Portretten voor de radioberichten: verzonnen personages.

De hoofden zijn vervormingen van het vrije basismodel van MakeHuman (CC0), zie head_data.py.
Kleding, haar en hoofddeksels zijn eigen werk en sluiten om de huid.
Het hoofd is 1 eenheid hoog (kin op 0), kijkt langs x en heeft y als zijkant.
"""
import math
import random
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

import studio
from faces import FACES
from studio import srgb

HEAD = Path(__file__).parent / "data" / "head.npz"


# --- Materialen ------------------------------------------------------------------


def skin_material():
    """Kleur per punt, met poriën en een beetje licht dat door de huid schijnt."""
    mat = bpy.data.materials.new("skin")
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    shader = nodes["Principled BSDF"]
    paint = nodes.new("ShaderNodeVertexColor")
    paint.layer_name = "paint"
    links.new(paint.outputs[0], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = 0.58
    shader.inputs["Subsurface Weight"].default_value = 0.12
    shader.inputs["Subsurface Radius"].default_value = (0.05, 0.02, 0.012)
    shader.inputs["Subsurface Scale"].default_value = 0.6
    coords = nodes.new("ShaderNodeTexCoord")
    previous = None
    for scale, strength in ((14, 0.10), (120, 0.22)):
        noise, bump = nodes.new("ShaderNodeTexNoise"), nodes.new("ShaderNodeBump")
        noise.inputs["Scale"].default_value = scale
        noise.inputs["Detail"].default_value = 5
        bump.inputs["Strength"].default_value = strength
        bump.inputs["Distance"].default_value = 0.012
        links.new(coords.outputs["Object"], noise.inputs["Vector"])
        links.new(noise.outputs["Fac"], bump.inputs["Height"])
        if previous:
            links.new(previous.outputs[0], bump.inputs["Normal"])
        previous = bump
    links.new(previous.outputs[0], shader.inputs["Normal"])
    return mat


def plain(name, color, roughness=0.5, metallic=0.0, coat=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = srgb(color)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Coat Weight"].default_value = coat
    return mat


def cloth(name, color, second, scale=5):
    return studio.material(name, color, second, scale=scale, contrast=0.3, roughness=0.95, dirt=0.65, dirt_color=(38, 34, 22), bump=0.5, bump_scale=130)


# --- Gezicht ---------------------------------------------------------------------


def load_head(face):
    """Menselijk hoofd uit MakeHuman (CC0), in onze maten: kin op 0, kruin op 1, x vooruit."""
    data = np.load(HEAD)
    points = data["points"].copy()
    for name, amount in face["shape"].items():
        points[data["i:" + name]] += data["d:" + name] * amount
    skin = points[np.unique(data["faces"])]
    front = skin[(np.abs(skin[:, 0]) < 0.12) & (skin[:, 2] > 1.25)]
    chin, crown = front[:, 1].min(), skin[:, 1].max()
    size = crown - chin
    back = skin[skin[:, 1] > chin + size * 0.6][:, 2]
    middle = (back.min() + back.max()) / 2
    placed = np.column_stack([(points[:, 2] - middle) / size - 0.03, points[:, 0] / size, (points[:, 1] - chin) / size])
    eyes = [placed[data["eye_" + s]] for s in "lr"]
    centers = [(e.min(0) + e.max(0)) / 2 for e in eyes]
    radius = float((eyes[0].max(0) - eyes[0].min(0))[2]) / 2
    return placed, data["faces"], centers, radius


def head(face, mat):
    points, faces, centers, radius = load_head(face)
    used = np.unique(faces)
    place = np.zeros(len(points), int)
    place[used] = np.arange(len(used))
    mesh = bpy.data.meshes.new("skin")
    mesh.from_pydata(points[used].tolist(), [], [list(dict.fromkeys(f)) for f in place[faces].tolist()])
    mesh.validate()
    obj = bpy.data.objects.new("skin", mesh)
    bpy.context.scene.collection.objects.link(obj)
    sub = obj.modifiers.new("smooth", "SUBSURF")
    sub.levels = sub.render_levels = 3
    bpy.context.view_layer.update()
    dense = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    obj.modifiers.clear()
    obj.data = dense
    dense.materials.append(mat)
    dense.shade_smooth()
    return obj, centers, radius


def paint_skin(obj, face, centers, radius):
    """Blos op wangen, neus en oren, lippen, wimperrand en schaduw van de baard."""
    co = np.empty(len(obj.data.vertices) * 3, np.float32)
    obj.data.vertices.foreach_get("co", co)
    x, y, z = co.reshape(-1, 3).T
    side, y = y, np.abs(y)
    front = np.clip((x - 0.10) / 0.12, 0, 1)
    color = np.tile(np.array(srgb(face["skin"])[:3]), (len(x), 1))
    eye = centers[0]

    def tint(weight, rgb):
        nonlocal color
        w = np.clip(weight, 0, 1)[:, None]
        color = color * (1 - w) + np.array(srgb(rgb)[:3]) * w

    def spot(cy, cz, ry, rz):
        return np.exp(-(((y - cy) / ry) ** 2 + ((z - cz) / rz) ** 2)) * front

    warm = tuple(int(a * b) for a, b in zip(face["skin"], (0.96, 0.70, 0.66)))
    dark = tuple(int(a * b) for a, b in zip(face["skin"], (0.70, 0.56, 0.56)))
    tint(spot(0.17, 0.36, 0.09, 0.08) * 0.42 + spot(0, 0.34, 0.055, 0.05) * 0.5, warm)
    tint(np.clip((y - 0.30) / 0.03, 0, 1) * (np.abs(z - 0.42) < 0.16) * 0.45, warm)
    tint(spot(eye[1], eye[2] - 0.055, 0.075, 0.028) * (0.22 + 0.25 * face["age"]), dark)
    # Baardstreek: kaak, kin en bovenlip, met een zachte grens.
    border = 0.19 + 0.75 * np.clip(y - 0.13, 0, 1)
    beard = np.clip((border + 0.05 - z) / 0.09, 0, 1) * np.clip((z + 0.10) / 0.10, 0, 1) * np.clip((x - 0.0) / 0.14, 0, 1)
    tint(beard * face["beard"], (92, 78, 70))
    # Lippen: rond de naad tussen de mondhoeken.
    half = np.clip(1 - (y / 0.115) ** 2, 0, 1) ** 0.7
    tint(np.clip((0.036 * half - np.abs(z - face["mouth"])) / 0.010 + 0.2, 0, 1) * (half > 0) * front * 0.6, (164, 92, 82))
    for center in centers:
        away = np.sqrt((x - center[0]) ** 2 + (side - center[1]) ** 2 + (z - center[2]) ** 2) / radius
        rim = np.clip((1.13 - away) / 0.07, 0, 1) * (x > center[0])
        tint(rim * np.where(z > center[2], 0.85, 0.35), (52, 34, 28))
    attribute = obj.data.color_attributes.new("paint", "FLOAT_COLOR", "POINT")
    attribute.data.foreach_set("color", np.column_stack([color, np.ones(len(x))]).astype(np.float32).ravel())


def eyes(face, centers, radius, look):
    """Oogbollen met een getekende iris, die naar de kijker toe gedraaid zijn."""
    mat = plain("eye", (255, 255, 255), 0.12, coat=1.0)
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    paint = nodes.new("ShaderNodeVertexColor")
    paint.layer_name = "paint"
    links.new(paint.outputs[0], nodes["Principled BSDF"].inputs["Base Color"])
    for center in centers:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=128, ring_count=128, radius=radius * 0.985, location=center)
        obj = bpy.context.object
        obj.rotation_euler = Vector(look).to_track_quat("Z", "Y").to_euler()
        rgb = []
        for v in obj.data.vertices:
            a = math.degrees(math.acos(max(-1, min(1, v.co.z / v.co.length))))
            turn = math.atan2(v.co.y, v.co.x)
            fiber = 0.80 + 0.22 * math.sin(turn * 23) * math.sin(turn * 9 + 1) + 0.25 * (a - 10) / 18
            iris = [c * fiber for c in srgb(face["iris"])[:3]]
            white = [c * (1 - 0.0022 * max(a - 28, 0)) for c in srgb((206, 196, 186))[:3]]
            edge = min(max((a - 26.0) / 3.5, 0), 1)
            c = [i * (1 - edge) + w * edge for i, w in zip(iris, white)]
            ring = math.exp(-((a - 26.0) / 2.6) ** 2) * 0.7
            pupil = min(max((11.5 - a) / 1.5, 0), 1)
            rgb += [q * (1 - ring) * (1 - pupil) + 0.004 for q in c] + [1.0]
        obj.data.color_attributes.new("paint", "FLOAT_COLOR", "POINT").data.foreach_set("color", rgb)
        obj.data.materials.append(mat)
        obj.data.shade_smooth()


class Hair:
    """Losse haren, elk een dun taps toelopend staafje op de huid."""

    def __init__(self, skin, seed):
        graph = bpy.context.evaluated_depsgraph_get()
        self.tree = BVHTree.FromObject(skin, graph)
        self.points, self.faces, self.rng = [], [], random.Random(seed)

    def grow(self, at, aim, direction, length, width, lift=0.35):
        """Haar op de plek waar een straal van `at` in richting `aim` de huid raakt."""
        place, normal, _, _ = self.tree.ray_cast(Vector(at), Vector(aim))
        if place is None:
            return
        way = Vector(direction)
        way = (way - normal * way.dot(normal)).normalized()
        jitter = Vector([self.rng.gauss(0, 0.16) for _ in range(3)])
        way = (way + jitter + normal * lift).normalized()
        side = way.cross(normal).normalized() * width
        up = side.cross(way).normalized() * width
        middle = place + way * length * 0.55
        end = place + (way - normal * lift * 0.9).normalized() * length
        n = len(self.points)
        for center, r in ((place - normal * 0.003, 1.0), (middle, 0.8)):
            self.points += [center + side * r, center + up * r, center - side * r]
        self.points.append(end)
        self.faces += [(n + i, n + (i + 1) % 3, n + 3 + (i + 1) % 3, n + 3 + i) for i in range(3)]
        self.faces += [(n + 3 + i, n + 3 + (i + 1) % 3, n + 6) for i in range(3)]

    def finish(self, color, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([tuple(p) for p in self.points], [], self.faces)
        mesh.materials.append(plain(name, color, 0.55))
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, mesh))


def hairs(skin, face, who, eye):
    hair, rng = Hair(skin, 4), random.Random(9)
    ahead, brow = (-1, 0, 0), eye[2] + 0.066
    for s in (-1, 1):
        # Wenkbrauwen, dun uitlopend naar buiten.
        for _ in range(520):
            t = rng.random() ** 0.85
            thick = 0.016 * (1 - 0.6 * t)
            at = (2, s * (0.045 + 0.175 * t), brow + 0.026 * math.sin(t * 2.3) - 0.008 * t + rng.uniform(-1, 1) * thick)
            hair.grow(at, ahead, (-0.25, s * 1.0, 0.5 - 0.8 * t), rng.uniform(0.026, 0.044), 0.0013, 0.2)
        # Opgeschoren slapen en bakkebaarden.
        for _ in range(4200):
            z, x = rng.uniform(0.38, 0.80), rng.uniform(-0.50, 0.20)
            if x > 0.05 + (z - 0.40) * 0.45 + rng.uniform(-0.02, 0.02) or (z < 0.50 and x < 0.02 and x > -0.12) or (x < -0.12 and z < 0.42):
                continue
            hair.grow((x, s * 2, z), (0, -s, 0), (-0.35, 0, -1), rng.uniform(0.028, 0.048), 0.0014, 0.12)
        if who == "captain":
            for _ in range(1700):
                t = rng.random()
                at = (2, s * (0.004 + 0.105 * t), 0.262 - 0.030 * t + rng.uniform(-1, 1) * 0.017 * (1 - 0.5 * t))
                hair.grow(at, ahead, (0.05, s * (0.35 + 1.1 * t), -1.0 + 0.45 * t), rng.uniform(0.024, 0.038), 0.0013, 0.22)
        else:
            for _ in range(11000):
                z, y = rng.uniform(-0.02, 0.36), rng.uniform(0, 0.30)
                if z > 0.10 + 0.72 * max(y - 0.02, 0) + rng.random() * 0.14 or (y < 0.13 and 0.150 < z < 0.232):
                    continue
                hair.grow((2, s * y, z), ahead, (0, 0, -1), rng.uniform(0.004, 0.007), 0.00045, 0.5)
    hair.finish(face["hair"], "hair")


# --- Kleding -----------------------------------------------------------------------


# Rand van de jas, van achter in de nek naar de knoop: (hoek in graden, hoogte).
EDGE = [(180, -0.055), (135, -0.075), (100, -0.130), (68, -0.225), (44, -0.365), (24, -0.520), (8, -0.680), (0, -0.800)]
AXIS = -0.07


def edge_height(angle):
    return np.interp(np.abs(angle), [e[0] for e in EDGE[::-1]], [e[1] for e in EDGE[::-1]])


class Body:
    """Vindt punten op de huid, zodat kleding echt om het lichaam sluit."""

    def __init__(self, skin):
        self.tree = BVHTree.FromObject(skin, bpy.context.evaluated_depsgraph_get())

    def at(self, angle, z, off):
        """Punt op hoek `angle` (0 is voor) rond de nek, `off` buiten de huid."""
        a = math.radians(angle)
        way = Vector((math.cos(a), math.sin(a), 0))
        axis = Vector((AXIS, 0, z))
        hit = self.tree.ray_cast(axis + way * 0.9, -way)[0]
        return axis + way * (((hit - axis).length if hit else 0.24) + off)


def sheet(rows, mat, name, thickness=0.010, soft=2):
    """Lap stof uit rijen punten, met dikte en ronde randen."""
    n = len(rows[0])
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(p) for row in rows for p in row], [], [(r * n + i, r * n + i + 1, r * n + n + i + 1, r * n + n + i) for r in range(len(rows) - 1) for i in range(n - 1)])
    mesh.materials.append(mat)
    mesh.shade_smooth()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    relax = obj.modifiers.new("relax", "SMOOTH")
    relax.factor, relax.iterations = 0.5, soft
    solid = obj.modifiers.new("solid", "SOLIDIFY")
    solid.thickness, solid.offset = thickness, 0
    bevel = obj.modifiers.new("bevel", "BEVEL")
    bevel.width, bevel.segments, bevel.limit_method = thickness * 0.4, 2, "ANGLE"
    sub = obj.modifiers.new("sub", "SUBSURF")
    sub.levels = sub.render_levels = 1
    return obj


def garment(skin, mat, name, height, off, soft):
    """Kleding als ruime kopie van de romp, onder de rand `height(hoek)`."""
    count = len(skin.data.vertices)
    co, no = np.empty(count * 3, np.float32), np.empty(count * 3, np.float32)
    skin.data.vertices.foreach_get("co", co)
    skin.data.vertices.foreach_get("normal", no)
    co, no = co.reshape(-1, 3), no.reshape(-1, 3)
    angle = np.degrees(np.arctan2(co[:, 1], co[:, 0] - AXIS))
    keep = co[:, 2] < height(angle)
    faces = np.empty(len(skin.data.polygons) * 4, np.int32)
    skin.data.polygons.foreach_get("vertices", faces)
    faces = faces.reshape(-1, 4)
    faces = faces[keep[faces].all(1)]
    used = np.unique(faces)
    place = np.zeros(count, np.int32)
    place[used] = np.arange(len(used))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata((co[used] + no[used] * off).tolist(), [], place[faces].tolist())
    mesh.materials.append(mat)
    mesh.shade_smooth()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    relax = obj.modifiers.new("relax", "SMOOTH")
    relax.factor, relax.iterations = 0.5, soft
    # Zachte vouwen in de stof.
    texture = bpy.data.textures.new(name, "CLOUDS")
    texture.noise_scale, texture.noise_depth = 0.16, 1
    folds = obj.modifiers.new("folds", "DISPLACE")
    folds.texture, folds.strength, folds.mid_level = texture, 0.035, 0.5
    return obj


def shirt_collar(body, mat, is_open):
    """Boord met omgeslagen punten."""
    start, rows = (15 if is_open else 5), []
    for k in range(9):
        q, row = k / 8, []
        for i in range(73):
            angle = start + (360 - 2 * start) * i / 72
            ahead = max(0.0, math.cos(math.radians(angle)))
            base = -0.085 - 0.085 * (0.5 + 0.5 * math.cos(math.radians(angle)))
            tip = max(0.0, 1 - abs(min(angle, 360 - angle) - start - 9) / 26)
            if q < 0.4:
                off, z = 0.010 + 0.010 * q, base + 0.075 * q / 0.4
            else:
                p = (q - 0.4) / 0.6
                off, z = 0.018 + 0.030 * min(1, p * 3) + 0.014 * p, base + 0.075 + 0.012 * math.sin(min(1, p * 3) * math.pi) - (0.075 + 0.085 * tip) * p
            row.append(body.at(angle, z, off + 0.02 * ahead * q * is_open))
        rows.append(row)
    sheet(rows, mat, "collar", 0.008, 1)


def lapels(body, mat):
    """Kraag en revers van de jas: een strook die langs de rand naar buiten is geslagen."""
    path = np.array(EDGE, float)
    along = np.linspace(0, len(path) - 1, 90)
    angles, heights = (np.interp(along, range(len(path)), path[:, c]) for c in (0, 1))
    for part, low, high in (("collar", 0.0, 4.15), ("lapel", 3.95, 6.9)):
        for s in (-1, 1):
            rows = []
            pick = [i for i, t in enumerate(along) if low <= t <= high]
            for k in range(8):
                q, row = k / 7, []
                for i in pick:
                    t = along[i]
                    if part == "collar":
                        width, down, lift = 0.115 + 0.02 * min(t / 4, 1), 1.0 - 0.62 * max(0, (t - 2.4) / 1.75), 0.018
                    else:
                        width, down, lift = 0.215 * ((6.9 - t) / 2.95) ** 0.8, 0.10 - 0.42 * max(0, 1 - (t - 3.95) / 0.7), 0.0
                    out = math.sqrt(max(0, 1 - min(1, down * down)))
                    angle = angles[i] + math.degrees(width * q * out / 0.33)
                    z = heights[i] + 0.012 * math.sin(math.pi * min(1, q * 3)) - width * q * down
                    row.append(body.at(s * min(angle, 180), z, 0.054 + 0.034 * min(1, q * 4) - 0.010 * q + lift))
                rows.append(row)
            sheet(rows, mat, part, 0.012, 2)


def uniform(skin, who):
    """Jas, overhemd en bij de kapitein een das."""
    is_officer = who == "captain"
    body = Body(skin)
    coat = cloth("coat", (98, 92, 62) if is_officer else (112, 104, 72), (80, 76, 50) if is_officer else (92, 86, 58))
    under = cloth("shirt", (186, 170, 126), (166, 150, 110), 7)
    garment(skin, coat, "coat", lambda a: edge_height(a) + 0.01, 0.045, 12)
    opening = 0 if is_officer else 1
    garment(skin, under, "shirt", lambda a: -0.08 - 0.085 * (0.5 + 0.5 * np.cos(np.radians(a))) - opening * 0.16 * np.clip(1 - np.abs(a) / 14, 0, 1), 0.012, 3)
    shirt_collar(body, under, not is_officer)
    lapels(body, coat)
    if not is_officer:
        return
    silk = cloth("tie", (74, 60, 38), (60, 48, 30), 9)
    rows = []
    for k in range(24):
        q = k / 23
        z = -0.150 - 0.66 * q
        half = 4.5 + 7.5 * min(1, abs(q - 0.12) * 3) if q > 0.12 else 11 - 6.0 * (q / 0.12)
        rows.append([body.at(half * u, z, 0.030 + (0.040 if q < 0.12 else 0.010) - 0.008 * abs(u)) for u in np.linspace(-1, 1, 7)])
    sheet(rows, silk, "tie", 0.012, 1)
    brass = plain("brass", (206, 176, 104), 0.3, 1.0)
    for s in (-1, 1):
        at = body.at(s * 52, -0.415, 0.082)
        cube(at, (0.007, 0.030, 0.011), brass, (0, 0.35, s * math.radians(52)))


def cube(at, size, mat, turn=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=2, location=at, rotation=turn)
    obj = bpy.context.object
    obj.scale = size
    obj.data.materials.append(mat)
    mod = obj.modifiers.new("bevel", "BEVEL")
    mod.width, mod.segments = 0.004, 2


def lathe(rings, mat, name, n=72, thickness=0.012, levels=1):
    """Ringen (z, midden x, straal x, straal y, helling) tot een open schaal."""
    points, faces = [], []
    for z, cx, rx, ry, tilt in rings:
        for i in range(n):
            a = 2 * math.pi * i / n
            x = cx + rx * math.cos(a)
            points.append((x, ry * math.sin(a), z + tilt * x))
    for r in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n
            faces.append((r * n + i, r * n + j, r * n + n + j, r * n + n + i))
    faces.append(tuple(range((len(rings) - 1) * n, len(rings) * n)))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], faces)
    mesh.materials.append(mat)
    mesh.shade_smooth()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    solid = obj.modifiers.new("solid", "SOLIDIFY")
    solid.thickness, solid.offset = thickness, 0
    sub = obj.modifiers.new("smooth", "SUBSURF")
    sub.levels = sub.render_levels = levels
    return obj


def line(points, radius, mat, name):
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions, curve.bevel_depth, curve.bevel_resolution = "3D", radius, 2
    spline = curve.splines.new("POLY")
    spline.points.add(len(points) - 1)
    for p, q in zip(spline.points, points):
        p.co = (*q, 1)
    curve.materials.append(mat)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, curve))


def officer_cap():
    before = set(bpy.context.scene.objects)
    felt = cloth("cap", (96, 88, 58), (80, 74, 48), 4)
    band = cloth("band", (74, 68, 46), (64, 58, 40), 6)
    lathe([(0.645, -0.03, 0.455, 0.372, -0.10), (0.70, -0.03, 0.462, 0.378, -0.10), (0.775, -0.03, 0.462, 0.378, -0.10), (0.785, -0.03, 0.30, 0.24, -0.10)], band, "band")
    lathe([(0.770, -0.03, 0.470, 0.386, -0.10), (0.815, -0.02, 0.520, 0.445, -0.13), (0.865, -0.01, 0.565, 0.505, -0.17), (0.895, -0.01, 0.573, 0.515, -0.19),
           (0.930, -0.02, 0.550, 0.495, -0.20), (0.965, -0.03, 0.47, 0.43, -0.18), (0.985, -0.03, 0.30, 0.27, -0.16), (0.990, -0.03, 0.12, 0.11, -0.16)], felt, "crown")
    leather = plain("visor", (52, 32, 22), 0.28, coat=0.5)
    n, rows, points = 40, 8, []
    for r in range(rows):
        q = r / (rows - 1)
        for i in range(n):
            a = math.radians(-68 + 136 * i / (n - 1))
            reach = 0.200 * q * math.cos(a * 1.18) ** 0.6 if abs(a * 1.18) < math.pi / 2 else 0
            x, y = -0.03 + (0.462 + reach) * math.cos(a), (0.378 + reach * 0.75) * math.sin(a)
            points.append((x, y, 0.655 - 0.08 * x - reach * 0.30 - 0.02 * (y / 0.38) ** 2 * q))
    mesh = bpy.data.meshes.new("visor")
    mesh.from_pydata(points, [], [(r * n + i, r * n + i + 1, r * n + n + i + 1, r * n + n + i) for r in range(rows - 1) for i in range(n - 1)])
    mesh.materials.append(leather)
    mesh.shade_smooth()
    obj = bpy.data.objects.new("visor", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.modifiers.new("solid", "SOLIDIFY").thickness = 0.012
    line([(-0.03 + 0.475 * math.cos(a), 0.390 * math.sin(a), 0.655 - 0.10 * (0.475 * math.cos(a)) - 0.012 * math.cos(a * 1.3)) for a in (math.radians(-75 + 150 * i / 40) for i in range(41))], 0.013, leather, "chinstrap")
    # Verzonnen embleem: een ster op een ovaal schild.
    brass = plain("badge", (214, 180, 100), 0.28, 1.0)
    dark = plain("badge_back", (128, 100, 52), 0.4, 1.0)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1, location=(0.550, 0, 0.765), rotation=(0, -0.35, 0))
    bpy.context.object.scale = (0.020, 0.064, 0.074)
    bpy.context.object.data.materials.append(dark)
    bpy.context.object.data.shade_smooth()
    star = [(0.0, r * math.sin(a), r * math.cos(a)) for a, r in ((math.pi * i / 5, 0.058 if i % 2 == 0 else 0.024) for i in range(10))]
    mesh = bpy.data.meshes.new("star")
    mesh.from_pydata(star + [(0.020, 0, 0)], [], [(i, (i + 1) % 10, 10) for i in range(10)])
    mesh.materials.append(brass)
    obj = bpy.data.objects.new("star", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location, obj.rotation_euler = (0.570, 0, 0.771), (0, -0.35, 0)
    shift(before, 0.085)


HELMET = [(0.600, 0.005, 0.520, 0.430, -0.05), (0.612, 0.000, 0.498, 0.418, -0.05), (0.660, -0.015, 0.478, 0.405, -0.03), (0.760, -0.02, 0.462, 0.392, 0.0),
          (0.870, -0.03, 0.415, 0.352, 0.0), (0.960, -0.03, 0.325, 0.275, 0.0), (1.020, -0.03, 0.200, 0.170, 0.0), (1.045, -0.03, 0.070, 0.060, 0.0)]


def helmet(skin):
    before = set(bpy.context.scene.objects)
    steel = studio.material("helmet", (84, 86, 54), (68, 72, 44), scale=9, contrast=0.3, roughness=0.75, dirt=0.5, bump=0.35, bump_scale=160, streaks=0.3, dust=0.25)
    lathe(HELMET, steel, "helmet")
    # Camouflagenet: twee families schuine draden over de helm.
    net = cloth("net", (104, 98, 62), (84, 80, 50), 12)
    zs = np.array([r[0] for r in HELMET])
    for turn in (-1, 1):
        for i in range(26):
            points = []
            for j in range(34):
                q = j / 33
                z = 0.612 + (1.030 - 0.612) * math.sin(q * math.pi / 2)
                cx, rx, ry, tilt = (float(np.interp(z, zs, [r[c] for r in HELMET])) for c in (1, 2, 3, 4))
                a = 2 * math.pi * i / 26 + turn * q * 0.95
                x = cx + (rx + 0.011) * math.cos(a)
                points.append((x, (ry + 0.011) * math.sin(a), z + 0.006 + tilt * x))
            line(points, 0.0050, net, "net")
    web = cloth("web", (120, 108, 72), (100, 90, 58), 14)
    shift(before, 0.035)
    # Kinband: strak over de wangen en onder de kin door.
    tree, points = Body(skin).tree, []
    for i in range(61):
        a = math.radians(-24 + 228 * i / 60)
        way = Vector((0, math.cos(a), -math.sin(a)))
        middle = Vector((0.08 + 0.13 * max(0, math.sin(a)) ** 2, 0, 0.36))
        hit = tree.ray_cast(middle + way * 0.9, -way)[0]
        points.append((hit or middle + way * 0.36) + way * 0.008)
    rows = [[p + Vector((w, 0, 0)) for p in points] for w in (-0.020, -0.007, 0.007, 0.020)]
    sheet(rows, web, "strap", 0.008, 6)



def shift(before, up):
    for obj in set(bpy.context.scene.objects) - before:
        obj.location.z += up


# --- Foto --------------------------------------------------------------------------


def light(kind, at, target, energy, color, size):
    data = bpy.data.lights.new(kind, "AREA")
    data.energy, data.color, data.size = energy, color, size
    obj = bpy.data.objects.new(kind, data)
    obj.location = at
    obj.rotation_euler = (Vector(at) - Vector(target)).to_track_quat("Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(obj)


def draw(who, path, size=384, samples=160):
    studio.reset(samples)
    face = FACES[who]
    side = 1 if who == "captain" else -1
    skin, centers, radius = head(face, skin_material())
    paint_skin(skin, face, centers, radius)
    bpy.context.view_layer.update()
    eyes(face, centers, radius, (1, 0.20 * side, 0.02))
    hairs(skin, face, who, centers[0])
    uniform(skin, who)
    officer_cap() if who == "captain" else helmet(skin)
    scene = bpy.context.scene
    bpy.data.objects.remove(bpy.data.objects["sun"])
    sky = scene.world.node_tree.nodes["Background"]
    sky.inputs[0].default_value = (0.50, 0.60, 0.72, 1)
    sky.inputs[1].default_value = 0.22
    middle = (0.1, 0, 0.35)
    light("key", (2.6, side * 1.9, 1.9), middle, 125, (1.0, 0.86, 0.68), 0.8)
    light("fill", (2.4, side * -2.4, 0.4), middle, 13, (0.70, 0.82, 1.0), 2.5)
    light("rim", (-2.2, side * -1.8, 1.8), middle, 130, (0.80, 0.88, 1.0), 0.9)
    camera = scene.camera
    camera.data.type, camera.data.lens = "PERSP", 90
    turn = math.radians(26 * side)
    at = Vector((0.0, 0, 0.32))
    direction = Vector((math.cos(turn), math.sin(turn), 0.03)).normalized()
    right = Vector((0, 0, 1)).cross(direction).normalized()
    camera.matrix_world = Matrix.Translation(at + direction * 4.1) @ Matrix((right, direction.cross(right), direction)).transposed().to_4x4()
    scene.render.resolution_x = scene.render.resolution_y = size
    backdrop()
    scene.render.film_transparent = False
    scene.render.image_settings.color_mode = "RGB"
    studio.render(path)


def backdrop():
    """Donker tentdoek, iets lichter achter het hoofd."""
    canvas = studio.material("canvas", (74, 76, 52), (56, 60, 42), scale=1.6, contrast=0.1, dirt=0, bump=0.4, bump_scale=60)
    camera = bpy.context.scene.camera
    bpy.ops.mesh.primitive_plane_add(size=8, location=camera.matrix_world.translation - camera.matrix_world.col[2].to_3d() * 5.6)
    bpy.context.object.rotation_euler = camera.matrix_world.to_euler()
    bpy.context.object.data.materials.append(canvas)
