"""Portretten voor de radioberichten: eigen, verzonnen personages.

Hoofden en kleding zijn afstandsvelden: vloeiend samengesmolten bollen, staven en
groeven. Daardoor lopen neus, wangen en kaak in elkaar over zoals bij een echt gezicht.
Het hoofd is 1 eenheid hoog (kin op 0), kijkt langs x en heeft y als zijkant.
"""
import math
import random

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

import studio
from studio import srgb

bpy.utils.expose_bundled_modules()
import openvdb  # noqa: E402  (zit in Blender zelf)

VOXEL = 0.0065


# --- Afstandsvelden ------------------------------------------------------------


class Field:
    """Blok ruimte waarin vormen worden samengevoegd. Negatief is binnen."""

    def __init__(self, low, high, voxel=VOXEL):
        self.low, self.voxel = np.array(low, np.float32), voxel
        axes = [np.arange(a, b, voxel, dtype=np.float32) for a, b in zip(low, high)]
        self.x, self.y, self.z = np.meshgrid(*axes, indexing="ij", sparse=True)
        self.d = np.full([len(a) for a in axes], 9.0, np.float32)

    def ball(self, c, r):
        r = r if isinstance(r, tuple) else (r, r, r)
        px, py, pz = self.x - c[0], self.y - c[1], self.z - c[2]
        k0 = np.sqrt((px / r[0]) ** 2 + (py / r[1]) ** 2 + (pz / r[2]) ** 2)
        k1 = np.sqrt((px / r[0] ** 2) ** 2 + (py / r[1] ** 2) ** 2 + (pz / r[2] ** 2) ** 2)
        return k0 * (k0 - 1) / np.maximum(k1, 1e-6)

    def rod(self, a, b, ra, rb=None):
        rb = ra if rb is None else rb
        d = [q - p for p, q in zip(a, b)]
        px, py, pz = self.x - a[0], self.y - a[1], self.z - a[2]
        t = np.clip((px * d[0] + py * d[1] + pz * d[2]) / sum(q * q for q in d), 0, 1)
        return np.sqrt((px - t * d[0]) ** 2 + (py - t * d[1]) ** 2 + (pz - t * d[2]) ** 2) - (ra + (rb - ra) * t)

    def add(self, shape, blend=0.03):
        h = np.clip(0.5 + 0.5 * (self.d - shape) / blend, 0, 1)
        self.d = self.d * (1 - h) + shape * h - blend * h * (1 - h)

    def cut(self, shape, blend=0.02):
        h = np.clip(0.5 - 0.5 * (self.d + shape) / blend, 0, 1)
        self.d = self.d * (1 - h) - shape * h + blend * h * (1 - h)

    def both(self, make, blend=0.03, cut=False):
        """Dezelfde vorm links en rechts."""
        for s in (-1, 1):
            (self.cut if cut else self.add)(make(s), blend)

    def mesh(self, mat, name):
        grid = openvdb.FloatGrid(1.0)
        grid.copyFromArray(np.clip(self.d / self.voxel, -4, 4))
        points, quads = grid.convertToQuads(0.0)
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata((points * self.voxel + self.low).tolist(), [], quads[:, ::-1].tolist())
        mesh.validate()
        mesh.materials.append(mat)
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        smooth = obj.modifiers.new("smooth", "SMOOTH")
        smooth.factor, smooth.iterations = 0.5, 3
        mesh.shade_smooth()
        return obj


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
    for scale, strength in ((12, 0.22), (95, 0.30)):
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


# Wat de twee van elkaar onderscheidt.
FACES = {
    "captain": {"jaw": 0.180, "chin": 0.066, "cheek": 0.078, "nose": 0.044, "bridge": 0.030, "tip": (0.462, 0.322), "neck": 0.205,
                "skin": (206, 150, 118), "hair": (122, 114, 106), "beard": 0.16, "age": 1.0, "lid": 0.018},
    "sergeant": {"jaw": 0.205, "chin": 0.080, "cheek": 0.086, "nose": 0.049, "bridge": 0.036, "tip": (0.446, 0.318), "neck": 0.240,
                 "skin": (188, 130, 96), "hair": (58, 40, 28), "beard": 0.62, "age": 0.45, "lid": 0.020},
}
EYE = (0.262, 0.128, 0.488)


def head(face):
    f = Field((-0.56, -0.46, -0.46), (0.56, 0.46, 1.08))
    f.add(f.ball((-0.04, 0, 0.64), (0.42, 0.325, 0.40)))
    f.add(f.ball((0.085, 0, 0.40), (0.275, 0.255, 0.33)), 0.08)
    f.both(lambda s: f.rod((-0.03, s * face["jaw"], 0.21), (0.235, s * 0.05, 0.055), 0.066, 0.058), 0.11)
    f.both(lambda s: f.ball((0.150, s * 0.150, 0.270), (0.115, 0.095, 0.120)), 0.10)
    f.add(f.ball((0.285, 0, 0.058), (face["chin"], face["chin"] * 1.25, face["chin"] * 0.95)), 0.07)
    f.both(lambda s: f.ball((0.205, s * 0.19, 0.405), (face["cheek"], face["cheek"], face["cheek"] * 0.8)), 0.08)
    # Voorhoofd, wenkbrauwboog en oogkassen.
    f.both(lambda s: f.ball((0.25, s * 0.09, 0.70), (0.11, 0.13, 0.12)), 0.12)
    f.both(lambda s: f.ball((0.375, s * 0.14, 0.478), (0.085, 0.088, 0.060)), 0.07, cut=True)
    f.both(lambda s: f.rod((0.345, s * 0.045, 0.557), (0.272, s * 0.205, 0.565), 0.033, 0.024), 0.05)
    # Neus.
    f.add(f.rod((0.345, 0, 0.535), (0.425, 0, 0.36), face["bridge"], face["nose"] * 0.85), 0.045)
    f.add(f.ball((face["tip"][0] - 0.02, 0, face["tip"][1]), (face["nose"], face["nose"], face["nose"] * 0.9)), 0.035)
    f.both(lambda s: f.ball((0.385, s * 0.052, 0.305), (0.042, 0.028, 0.030)), 0.022)
    # Mondpartij en lippen.
    f.add(f.ball((0.275, 0, 0.205), (0.10, 0.135, 0.105)), 0.07)
    f.both(lambda s: f.rod((0.372, s * 0.018, 0.222), (0.322, s * 0.098, 0.203), 0.0165, 0.006), 0.016)
    f.both(lambda s: f.rod((0.366, s * 0.012, 0.180), (0.320, s * 0.085, 0.196), 0.021, 0.007), 0.016)
    f.both(lambda s: f.rod((0.396, 0, 0.202), (0.330, s * 0.108, 0.197), 0.0045, 0.006), 0.012, cut=True)
    f.cut(f.rod((0.372, -0.05, 0.138), (0.372, 0.05, 0.138), 0.018), 0.04)
    f.cut(f.rod((0.412, 0, 0.272), (0.400, 0, 0.240), 0.008), 0.018)
    f.both(lambda s: f.rod((0.415, s * 0.026, 0.283), (0.39, s * 0.036, 0.300), 0.011), 0.010, cut=True)
    # Plooien: van neus naar mond, wallen, kraaienpoten en frons.
    age = face["age"]
    f.both(lambda s: f.rod((0.378, s * 0.086, 0.315), (0.318, s * 0.142, 0.175), 0.008 * age + 0.004, 0.005), 0.030, cut=True)
    f.both(lambda s: f.rod((0.342, s * 0.075, 0.432), (0.290, s * 0.175, 0.440), 0.004 * age), 0.022, cut=True)
    f.both(lambda s: f.rod((0.385, s * 0.022, 0.545), (0.365, s * 0.026, 0.600), 0.004), 0.018, cut=True)
    for z in (0.505, 0.480, 0.455):
        f.both(lambda s: f.rod((0.215, s * 0.236, z), (0.165, s * 0.265, z + (z - 0.48) * 0.9), 0.003 * age), 0.014, cut=True)
    for i in range(3):
        f.both(lambda s: f.rod((0.365 - i * 0.004, 0, 0.625 + i * 0.035), (0.30, s * 0.17, 0.632 + i * 0.035), 0.004 * age), 0.016, cut=True)
    # Oogleden om de oogbol, met een smalle opening.
    f.both(lambda s: f.ball((EYE[0], s * EYE[1], EYE[2]), 0.0735), 0.014)
    f.both(lambda s: f.ball((EYE[0] + 0.075, s * (EYE[1] + 0.004), EYE[2] - 0.004), (0.075, 0.060, face["lid"])), 0.006, cut=True)
    f.both(lambda s: f.rod((0.338, s * 0.075, 0.527), (0.300, s * 0.178, 0.522), 0.003), 0.012, cut=True)
    # Oren.
    f.both(lambda s: f.ball((-0.045, s * 0.318, 0.43), (0.062, 0.026, 0.105)), 0.018)
    f.both(lambda s: f.ball((-0.030, s * 0.348, 0.44), (0.036, 0.020, 0.070)), 0.014, cut=True)
    f.both(lambda s: f.ball((-0.022, s * 0.316, 0.335), (0.030, 0.018, 0.032)), 0.02)
    # Nek met spieren en adamsappel.
    f.add(f.rod((-0.13, 0, -0.5), (-0.09, 0, 0.26), face["neck"] * 1.08, face["neck"]), 0.07)
    f.both(lambda s: f.rod((-0.10, s * 0.20, 0.22), (0.085, s * 0.055, -0.36), 0.036, 0.030), 0.05)
    f.add(f.ball((0.105, 0, -0.10), (0.026, 0.028, 0.045)), 0.06)
    # Onder de pet of helm is geen schedel nodig.
    f.cut(f.ball((-0.04, 0, 1.45), (0.9, 0.9, 0.62)))
    return f


def paint_skin(obj, face):
    """Blos op wangen, neus en oren, lippen en schaduw van de baard."""
    co = np.empty(len(obj.data.vertices) * 3, np.float32)
    obj.data.vertices.foreach_get("co", co)
    x, y, z = co.reshape(-1, 3).T
    y = np.abs(y)
    base = np.array(srgb(face["skin"])[:3])
    color = np.tile(base, (len(x), 1))

    def tint(weight, rgb):
        nonlocal color
        w = np.clip(weight, 0, 1)[:, None]
        color = color * (1 - w) + np.array(srgb(rgb)[:3]) * w

    def spot(cx, cy, cz, r):
        return np.exp(-(((x - cx) ** 2 + (y - cy) ** 2 + (z - cz) ** 2) / r ** 2))

    warm = tuple(int(a * b) for a, b in zip(face["skin"], (0.98, 0.72, 0.70)))
    tint(spot(0.27, 0.20, 0.37, 0.10) * 0.5 + spot(0.46, 0, 0.32, 0.07) * 0.5 + (y > 0.29) * (np.abs(z - 0.42) < 0.14) * 0.5, warm)
    tint(spot(0.33, 0.13, 0.45, 0.075) * 0.5 * (0.5 + face["age"] / 2), tuple(int(c * 0.66) for c in face["skin"]))
    # Baardstreek: onderkaak en bovenlip, met een zachte grens.
    border = 0.20 + 0.42 * np.clip(y - 0.14, 0, 1) + 0.05 * np.clip(0.3 - x, 0, 0.4)
    beard = np.clip((border + 0.05 - z) / 0.07, 0, 1) * np.clip((z + 0.09) / 0.12, 0, 1) * np.clip((x + 0.10) / 0.12, 0, 1)
    tint(beard * face["beard"], (92, 74, 64))
    lips = np.clip(1.25 - np.hypot((y / 0.104), (z - 0.201) / (0.038 * np.clip(1.15 - y / 0.12, 0.15, 1))) ** 2, 0, 1) * (x > 0.31)
    tint(lips * 0.75, (158, 92, 80))
    attribute = obj.data.color_attributes.new("paint", "FLOAT_COLOR", "POINT")
    attribute.data.foreach_set("color", np.column_stack([color, np.ones(len(x))]).astype(np.float32).ravel())


def eyes():
    white, iris = plain("eye", (176, 164, 150), 0.3, coat=0.5), plain("iris", (66, 62, 46), 0.2, coat=1.0)
    pupil = plain("pupil", (12, 10, 10), 0.1, coat=1.0)
    for s in (-1, 1):
        for r, forward, mat in ((0.0655, 0, white), (0.0330, 0.0370, iris), (0.0175, 0.0535, pupil)):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=24, radius=r, location=(EYE[0] + forward, s * EYE[1] - 0.003 * (forward > 0), EYE[2] - 0.001))
            obj = bpy.context.object
            obj.data.materials.append(mat)
            obj.data.shade_smooth()


class Hair:
    """Losse haren, elk een dun taps toelopend staafje op de huid."""

    def __init__(self, skin, seed):
        graph = bpy.context.evaluated_depsgraph_get()
        self.tree = BVHTree.FromObject(skin, graph)
        self.points, self.faces, self.rng = [], [], random.Random(seed)

    def grow(self, at, direction, length, width, lift=0.35):
        place, normal, _, _ = self.tree.find_nearest(Vector(at))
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


def hairs(skin, face, who):
    hair, rng = Hair(skin, 4), random.Random(9)
    for s in (-1, 1):
        # Wenkbrauwen, dun uitlopend naar buiten.
        for _ in range(520):
            t = rng.random() ** 0.85
            thick = 0.024 * (1 - 0.65 * t)
            at = (0.385 - 0.085 * t, s * (0.040 + 0.165 * t), 0.552 + 0.022 * math.sin(t * 2.4) - 0.012 * t + rng.uniform(-1, 1) * thick)
            hair.grow(at, (-0.25, s * 1.0, 0.45 - 0.75 * t), rng.uniform(0.028, 0.046), 0.0016)
        # Opgeschoren slapen en bakkebaarden.
        for _ in range(3000):
            z, x = rng.uniform(0.40, 0.72), rng.uniform(-0.36, 0.13)
            if x > 0.02 + (z - 0.40) * 0.35 or (z < 0.57 and -0.15 < x < 0.03) or (x < -0.12 and z < 0.40):
                continue
            hair.grow((x, s * 0.40, z), (-0.35, 0, -1), rng.uniform(0.03, 0.05), 0.0015, 0.15)
        if who == "captain":
            for _ in range(2400):
                t = rng.random()
                at = (0.42 - 0.07 * t, s * (-0.006 + 0.122 * t), 0.252 - 0.034 * t + rng.uniform(-1, 1) * 0.020 * (1 - 0.5 * t))
                hair.grow(at, (0.05, s * (0.35 + 1.1 * t), -1.0 + 0.55 * t), rng.uniform(0.030, 0.046), 0.0017, 0.3)
        else:
            for _ in range(2200):
                z, y = rng.uniform(-0.02, 0.27), rng.uniform(0, 0.27)
                if z > 0.10 + 0.5 * y + rng.random() * 0.10 or (y < 0.10 and 0.165 < z < 0.235):
                    continue
                hair.grow((0.5 - y * 0.9, s * y, z), (0, 0, -1), rng.uniform(0.005, 0.009), 0.0009, 0.5)
    hair.finish(face["hair"], "hair")


# --- Kleding -----------------------------------------------------------------------


def uniform(who):
    """Schouders, kraag met revers en het overhemd."""
    is_officer = who == "captain"
    before = set(bpy.context.scene.objects)
    coat = cloth("coat", (98, 92, 62) if is_officer else (112, 104, 72), (80, 76, 50) if is_officer else (92, 86, 58))
    under = cloth("shirt", (150, 136, 98), (132, 118, 84), 7)
    body = Field((-0.62, -1.15, -1.25), (0.55, 1.15, -0.02), 0.010)
    body.add(body.ball((-0.12, 0, -1.02), (0.42, 0.78, 0.66)))
    body.both(lambda s: body.rod((-0.14, s * 0.22, -0.40), (-0.14, s * 0.72, -0.62), 0.16, 0.20), 0.16)
    for i, (y, z, r) in enumerate(((0.52, -0.80, 0.014), (0.60, -0.95, 0.018), (0.34, -0.98, 0.012))):
        body.both(lambda s: body.rod((0.32, s * (y - 0.16), z - 0.06), (0.10, s * (y + 0.18), z + 0.13), r), 0.05, cut=True)
    body.cut(body.ball((0.24, 0, -0.52), (0.20, 0.15, 0.30)), 0.03)
    body.mesh(coat, "body")
    shirt = Field((-0.45, -0.40, -1.0), (0.45, 0.40, 0.05), 0.008)
    shirt.add(shirt.ball((-0.05, 0, -0.72), (0.34, 0.34, 0.50)))
    # Staande boord die om de nek sluit.
    boord = np.maximum(np.abs(np.hypot((shirt.x + 0.09) / 1.08, shirt.y) - 0.235) - 0.014, np.abs(shirt.z + 0.29 + 0.22 * (shirt.x + 0.09)) - 0.085)
    shirt.add(boord, 0.02)
    shirt.cut(shirt.rod((0.36, 0, -0.25), (0.20, 0, -0.18), 0.03), 0.04)
    for s in (-1, 1):
        shirt.add(slab(shirt, (0.13, s * 0.10, -0.285), (0.05, s * 0.255, -0.33), (0.27, s * 0.17, -0.50), 0.011, 0.05), 0.012)
    shirt.mesh(under, "shirt")
    flaps = Field((-0.50, -0.55, -1.0), (0.50, 0.55, -0.02), 0.008)
    for s in (-1, 1):
        # Omgeslagen kraag en revers: platte stukken tussen twee staven.
        for a, b, c, thick in (((-0.30, 0.20, -0.20), (0.06, 0.40, -0.40), (0.25, 0.13, -0.42), 0.016), ((0.20, 0.16, -0.38), (0.24, 0.40, -0.56), (0.40, 0.04, -0.98), 0.016)):
            flaps.add(slab(flaps, *[(p[0], p[1] * s, p[2]) for p in (a, b, c)], thick, 0.055), 0.025)
    flaps.mesh(coat, "flaps")
    if is_officer:
        tie = Field((0.0, -0.2, -1.0), (0.5, 0.2, -0.2), 0.007)
        tie.add(tie.ball((0.215, 0, -0.375), (0.045, 0.062, 0.055)))
        tie.add(slab(tie, (0.235, 0, -0.38), (0.36, 0.13, -1.2), (0.36, -0.13, -1.2), 0.016, 0.075), 0.03)
        tie.mesh(cloth("tie", (88, 74, 48), (74, 62, 40), 9), "tie")
        brass = plain("brass", (206, 176, 104), 0.3, 1.0)
        for s in (-1, 1):
            cube((0.262, s * 0.225, -0.425), (0.010, 0.030, 0.012), brass, (0, 0, s * 0.5))
    shift(before, 0.17)


def slab(f, a, b, c, thick, radius):
    """Driehoekig plat stuk stof met ronde rand."""
    a, b, c = (np.array(p, np.float32) for p in (a, b, c))
    n = np.cross(b - a, c - a)
    n /= np.linalg.norm(n)
    p = (f.x, f.y, f.z)
    plane = abs(sum((p[i] - a[i]) * n[i] for i in range(3))) - thick
    edges = []
    for q, r in ((a, b), (b, c), (c, a)):
        out = np.cross(r - q, n)
        out /= np.linalg.norm(out)
        edges.append(sum((p[i] - q[i]) * out[i] for i in range(3)))
    side = np.maximum(np.maximum(*edges[:2]), edges[2]) - radius * 0.3
    return np.maximum(plane, side)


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
    lathe([(0.625, -0.03, 0.455, 0.372, -0.10), (0.70, -0.03, 0.462, 0.378, -0.10), (0.775, -0.03, 0.462, 0.378, -0.10), (0.785, -0.03, 0.30, 0.24, -0.10)], band, "band")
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
            points.append((x, y, 0.640 - 0.10 * x - reach * 0.38 - 0.02 * (y / 0.38) ** 2 * q))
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
    shift(before, 0.055)


HELMET = [(0.600, 0.005, 0.520, 0.430, -0.05), (0.612, 0.000, 0.498, 0.418, -0.05), (0.660, -0.015, 0.478, 0.405, -0.03), (0.760, -0.02, 0.462, 0.392, 0.0),
          (0.870, -0.03, 0.415, 0.352, 0.0), (0.960, -0.03, 0.325, 0.275, 0.0), (1.020, -0.03, 0.200, 0.170, 0.0), (1.045, -0.03, 0.070, 0.060, 0.0)]


def helmet():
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
    for s in (-1, 1):
        strap = Field((-0.2, -0.45, -0.1), (0.45, 0.45, 0.70), 0.007)
        chain = [(0.06, s * 0.355, 0.62), (0.085, s * 0.300, 0.40), (0.120, s * 0.262, 0.20), (0.185, s * 0.175, 0.055), (0.235, s * 0.07, -0.022), (0.245, 0, -0.032)]
        for a, b in zip(chain, chain[1:]):
            strap.add(strap.rod(a, b, 0.017), 0.004)
        strap.mesh(web, "strap")
    shift(before, -0.02)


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
    skin = head(face).mesh(skin_material(), "skin")
    paint_skin(skin, face)
    bpy.context.view_layer.update()
    eyes()
    hairs(skin, face, who)
    uniform(who)
    (officer_cap if who == "captain" else helmet)()
    scene = bpy.context.scene
    bpy.data.objects.remove(bpy.data.objects["sun"])
    sky = scene.world.node_tree.nodes["Background"]
    sky.inputs[0].default_value = (0.50, 0.60, 0.72, 1)
    sky.inputs[1].default_value = 0.22
    side = 1 if who == "captain" else -1
    middle = (0.1, 0, 0.35)
    light("key", (2.6, side * 1.9, 1.9), middle, 125, (1.0, 0.86, 0.68), 0.8)
    light("fill", (2.4, side * -2.4, 0.4), middle, 13, (0.70, 0.82, 1.0), 2.5)
    light("rim", (-2.2, side * -1.8, 1.8), middle, 130, (0.80, 0.88, 1.0), 0.9)
    camera = scene.camera
    camera.data.type, camera.data.lens = "PERSP", 98
    turn = math.radians(26 * side)
    at = Vector((0.0, 0, 0.36))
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
