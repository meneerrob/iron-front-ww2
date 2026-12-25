"""De tank vooraan in het startmenu: een Sherman met gegoten romp, van dichtbij te bekijken.

Maten in meters, voorkant richting +x. In het spel zelf staan de lichtere modellen uit
vehicles.py; dit model heeft daarvoor veel te veel onderdelen.
"""
import math
import random

import bpy
import numpy as np
from mathutils import Matrix, Vector

import portraits, studio
from faces import FACES
from studio import Kit, srgb
from vehicles import METERS

TRACK_Y = 1.06      # midden van de rupsband
TRACK_WIDTH = 0.42


# --- Materialen ------------------------------------------------------------------


class Paint:
    """Bouwt een verflaag op uit knopen: kleur, slijtage, stof en modder."""

    def __init__(self, name):
        self.mat = bpy.data.materials.new(name)
        self.mat.use_nodes = True
        self.nodes, self.links = self.mat.node_tree.nodes, self.mat.node_tree.links
        self.shader = self.nodes["Principled BSDF"]
        self.coords = self.nodes.new("ShaderNodeTexCoord").outputs["Object"]
        self.geometry = self.nodes.new("ShaderNodeNewGeometry")

    def noise(self, scale, detail=6, stretch=None):
        node = self.nodes.new("ShaderNodeTexNoise")
        node.inputs["Scale"].default_value = scale
        node.inputs["Detail"].default_value = detail
        source = self.coords
        if stretch:
            mapping = self.nodes.new("ShaderNodeMapping")
            mapping.inputs["Scale"].default_value = stretch
            self.links.new(source, mapping.inputs["Vector"])
            source = mapping.outputs[0]
        self.links.new(source, node.inputs["Vector"])
        return node.outputs["Fac"]

    def ramp(self, value, low, high, to_low=0.0, to_high=1.0):
        node = self.nodes.new("ShaderNodeMapRange")
        for key, number in (("From Min", low), ("From Max", high), ("To Min", to_low), ("To Max", to_high)):
            node.inputs[key].default_value = number
        self.links.new(value, node.inputs["Value"])
        return node.outputs["Result"]

    def math(self, operation, a, b):
        node = self.nodes.new("ShaderNodeMath")
        node.operation = operation
        for socket, value in zip(node.inputs, (a, b)):
            if isinstance(value, (int, float)):
                socket.default_value = value
            else:
                self.links.new(value, socket)
        return node.outputs[0]

    def mix(self, factor, a, b):
        node = self.nodes.new("ShaderNodeMix")
        node.data_type = "RGBA"
        self.links.new(factor, node.inputs["Factor"])
        for socket, value in ((node.inputs["A"], a), (node.inputs["B"], b)):
            if isinstance(value, tuple):
                socket.default_value = srgb(value)
            else:
                self.links.new(value, socket)
        return node.outputs["Result"]

    def up(self):
        split = self.nodes.new("ShaderNodeSeparateXYZ")
        self.links.new(self.geometry.outputs["Normal"], split.inputs[0])
        return split.outputs["Z"]

    def height(self):
        split = self.nodes.new("ShaderNodeSeparateXYZ")
        self.links.new(self.coords, split.inputs[0])
        return split.outputs["Z"]

    def edge(self, radius):
        soft, dot = self.nodes.new("ShaderNodeBevel"), self.nodes.new("ShaderNodeVectorMath")
        soft.samples = 6
        soft.inputs["Radius"].default_value = radius
        dot.operation = "DOT_PRODUCT"
        self.links.new(soft.outputs[0], dot.inputs[0])
        self.links.new(self.geometry.outputs["Normal"], dot.inputs[1])
        return self.ramp(dot.outputs["Value"], 0.99, 0.90)

    def hollow(self, distance):
        node = self.nodes.new("ShaderNodeAmbientOcclusion")
        node.samples = 6
        node.inputs["Distance"].default_value = distance
        return self.ramp(node.outputs["AO"], 0.85, 0.35)

    def finish(self, color, roughness, bumps, metallic=0.0):
        self.links.new(color, self.shader.inputs["Base Color"])
        for key, value in (("Roughness", roughness), ("Metallic", metallic)):
            if isinstance(value, float):
                self.shader.inputs[key].default_value = value
            else:
                self.links.new(value, self.shader.inputs[key])
        previous = None
        for height, strength, distance in bumps:
            node = self.nodes.new("ShaderNodeBump")
            node.inputs["Strength"].default_value = strength
            node.inputs["Distance"].default_value = distance * METERS
            self.links.new(height, node.inputs["Height"])
            if previous:
                self.links.new(previous.outputs[0], node.inputs["Normal"])
            previous = node
        if previous:
            self.links.new(previous.outputs[0], self.shader.inputs["Normal"])
        return self.mat


def armour(name, color, cast=True, mud_top=1.25):
    """Olijfgroene verf op staal: verbleekt, gekrast, bestoft en van onderen bemodderd."""
    p = Paint(name)
    r, g, b = color
    faded = (min(255, int(r * 1.22 + 8)), min(255, int(g * 1.2 + 8)), min(255, int(b * 1.3 + 8)))
    deep = (int(r * 0.72), int(g * 0.74), int(b * 0.7))
    tone = p.mix(p.ramp(p.noise(1.3), 0.35, 0.65), color, faded)
    tone = p.mix(p.math("MULTIPLY", p.ramp(p.noise(5), 0.52, 0.72), 0.45), tone, deep)
    # Regenstrepen langs steile vlakken.
    steep = p.ramp(p.up(), 0.6, 0.15)
    streaks = p.ramp(p.noise(9, 4, (1, 1, 0.07)), 0.53, 0.70)
    tone = p.mix(p.math("MULTIPLY", p.math("MULTIPLY", streaks, steep), 0.5), tone, (52, 44, 28))
    tone = p.mix(p.math("MULTIPLY", p.hollow(0.10 * METERS), 0.75), tone, (36, 31, 20))
    # Kale randen: eerst grondverf, in het hart blank staal.
    edge, spots = p.edge(0.012 * METERS), p.noise(13, 8)
    chipped = p.math("MULTIPLY", edge, p.ramp(spots, 0.44, 0.56))
    scratch = p.ramp(p.noise(24, 8), 0.70, 0.74)
    chipped = p.math("MAXIMUM", chipped, p.math("MULTIPLY", scratch, 0.6))
    tone = p.mix(chipped, tone, (78, 58, 42))
    bare = p.math("MULTIPLY", edge, p.ramp(spots, 0.55, 0.62))
    tone = p.mix(bare, tone, (150, 146, 138))
    dust = p.math("MULTIPLY", p.ramp(p.up(), 0.35, 0.95), p.ramp(p.noise(3.2, 8), 0.32, 0.68))
    tone = p.mix(p.math("MULTIPLY", dust, 0.55), tone, (158, 136, 98))
    # Modder: dicht tot halverwege, daarboven losse spatten.
    level = p.ramp(p.height(), 0.35, mud_top, 1.0, 0.0)
    clumps = p.math("ADD", p.math("MULTIPLY", p.noise(4, 9), 0.75), p.math("MULTIPLY", p.noise(30, 4), 0.35))
    mud = p.ramp(p.math("ADD", clumps, p.math("MULTIPLY", level, 0.45)), 0.70, 0.80)
    soil = p.mix(p.ramp(p.noise(7), 0.35, 0.65), (96, 74, 48), (62, 46, 30))
    tone = p.mix(mud, tone, soil)
    rough = p.ramp(p.noise(6), 0.3, 0.7, 0.42, 0.66)
    rough = p.math("MAXIMUM", rough, p.math("MULTIPLY", p.math("MAXIMUM", mud, dust), 0.9))
    bumps = [(p.noise(38, 5), 0.30 if cast else 0.05, 0.006), (p.noise(5, 3), 0.16 if cast else 0.05, 0.03), (mud, 0.55, 0.014)]
    return p.finish(tone, rough, bumps, bare)


def metal(name, color, rust=0.4, roughness=0.42, shine=0.8, mud=0.0):
    p = Paint(name)
    tone = p.mix(p.ramp(p.noise(16, 8), 0.62 - rust * 0.3, 0.72 - rust * 0.15), color, (92, 56, 34))
    tone = p.mix(p.edge(0.010 * METERS), tone, (176, 172, 164))
    bumps = [(p.noise(50), 0.15, 0.004)]
    if mud:
        cake = p.ramp(p.math("ADD", p.noise(9, 8), p.math("MULTIPLY", p.hollow(0.08 * METERS), 0.3)), 0.66 - mud * 0.22, 0.76 - mud * 0.22)
        tone = p.mix(cake, tone, (84, 64, 42))
        bumps.append((cake, 0.7, 0.018))
        return p.finish(tone, p.math("MAXIMUM", cake, roughness), bumps, p.math("MULTIPLY", p.ramp(cake, 0, 1, 1, 0), shine))
    return p.finish(tone, roughness, bumps, shine)


def rubber(name):
    p = Paint(name)
    dusty = p.ramp(p.noise(8, 8), 0.40, 0.62)
    return p.finish(p.mix(dusty, (34, 32, 30), (96, 78, 54)), 0.88, [(p.noise(30), 0.3, 0.006)])


def cloth(name, color, second):
    p = Paint(name)
    tone = p.mix(p.ramp(p.noise(4), 0.35, 0.65), color, second)
    tone = p.mix(p.math("MULTIPLY", p.hollow(0.08 * METERS), 0.8), tone, (40, 34, 22))
    return p.finish(tone, 0.95, [(p.noise(170, 2), 0.35, 0.004), (p.noise(9, 4), 0.6, 0.03)])


def lens(name):
    p = Paint(name)
    p.shader.inputs["Base Color"].default_value = srgb((226, 220, 196))
    p.shader.inputs["Roughness"].default_value = 0.12
    p.shader.inputs["Coat Weight"].default_value = 1.0
    return p.mat


def mats():
    return {
        "cast": armour("hero_cast", (86, 86, 46)),
        "plate": armour("hero_plate", (88, 88, 48), False),
        "turret": armour("hero_turret", (86, 86, 46), True, 0.6),
        "wheel": armour("hero_wheel", (82, 82, 45), False, 1.9),
        "track": metal("hero_track", (92, 88, 82), 0.55, 0.45, 0.8, 0.75),
        "steel": metal("hero_steel", (58, 58, 60), 0.12),
        "gun": metal("hero_gun", (44, 45, 47), 0.05, 0.36, 0.6),
        "rubber": rubber("hero_rubber"),
        "canvas": cloth("hero_canvas", (146, 130, 88), (112, 98, 62)),
        "tarp": cloth("hero_tarp", (84, 88, 54), (64, 68, 40)),
        "wood": studio.material("hero_wood", (132, 98, 62), (92, 66, 40), scale=14, contrast=0.6, bump=0.15, dirt=0.7),
        "dark": portraits.plain("hero_dark", (16, 15, 13), 0.9),
        "white": studio.material("hero_white", (214, 210, 192), (176, 170, 146), scale=26, contrast=0.6, dirt=0.4, bump=0.02),
        "lens": lens("hero_lens"),
        "glass": portraits.plain("hero_glass", (40, 52, 54), 0.08, coat=1.0),
        "leather": portraits.plain("hero_leather", (70, 46, 30), 0.5, coat=0.2),
        "brass": portraits.plain("hero_brass", (190, 150, 78), 0.35, 1.0),
    }


# --- Hulpjes ---------------------------------------------------------------------


def rounded(y, bottom, top, corner, n=64, flat=2.0):
    """Doorsnede met ronde schouders: halve breedte y, van bottom tot top."""
    ring = []
    middle, half = (bottom + top) / 2, (top - bottom) / 2
    power = 2 / corner
    for i in range(n):
        t = 2 * math.pi * i / n
        c, s = math.cos(t), math.sin(t)
        ring.append((y * math.copysign(abs(c) ** (2 / power), c), middle + half * math.copysign(abs(s) ** (2 / power), s)))
    return ring


def smooth(obj, levels=1):
    for face in obj.data.polygons:
        face.use_smooth = True
    if levels:
        mod = obj.modifiers.new("smooth", "SUBSURF")
        mod.levels = mod.render_levels = levels
    return obj


def bolt(k, mat, at, axis, radius=0.022, sides=6):
    a = Vector(at)
    out = Vector(axis).normalized()
    k.tube(tuple(a - out * 0.01), tuple(a + out * radius * 0.35), radius * 1.45, radius * 1.45, mat, 14)
    k.tube(tuple(a), tuple(a + out * radius * 1.15), radius, radius * 0.94, mat, sides, smooth=False, bevel=0.003)


def pipe(k, mat, points, radius, sides=10):
    """Gebogen buis door een rij punten, met vloeiende bochten."""
    points = [Vector(p) for p in points]
    fine = []
    for i in range(len(points) - 1):
        p0, p1, p2, p3 = points[max(0, i - 1)], points[i], points[i + 1], points[min(len(points) - 1, i + 2)]
        for step in range(8):
            t = step / 8
            fine.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    fine.append(points[-1])
    rings, side = [], None
    for i, p in enumerate(fine):
        way = (fine[min(i + 1, len(fine) - 1)] - fine[max(i - 1, 0)]).normalized()
        side = (side - way * side.dot(way)).normalized() if side else way.orthogonal().normalized()
        other = way.cross(side)
        rings.append([tuple(p + (side * math.cos(a) + other * math.sin(a)) * radius) for a in (2 * math.pi * j / sides for j in range(sides))])
    obj = k.loft(rings, mat)
    for face in obj.data.polygons:
        face.use_smooth = len(face.vertices) == 4
    return obj


def copies(k, source, places):
    """Zet hetzelfde onderdeel op veel plekken; `places` zijn matrices in cellen."""
    for matrix in places:
        obj = bpy.data.objects.new(source.name, source.data)
        bpy.context.scene.collection.objects.link(obj)
        for mod in source.modifiers:
            twin = obj.modifiers.new(mod.name, mod.type)
            if mod.type == "BEVEL":
                twin.width, twin.segments, twin.limit_method = mod.width, mod.segments, mod.limit_method
        obj.parent = k.root
        obj.matrix_local = matrix
        k.objects.append(obj)


# --- Loopwerk --------------------------------------------------------------------


def belt():
    """Lijn van de rupsband: punten (x, z) met de klok mee, dicht op elkaar."""
    corners = [((2.42, 0.86), 0.33, -90, 62), ((-2.48, 0.72), 0.27, 118, 268)]
    # Van onder naar voren omhoog, over de bovenkant met wat doorhang terug, en om het spanwiel.
    path = [(-1.92, 0.07), (1.92, 0.07)]
    for i in range(15):
        a = math.radians(-52 + i * 10.2)
        path.append((2.42 + 0.37 * math.cos(a), 0.86 + 0.37 * math.sin(a)))
    for i in range(1, 24):
        q = i / 24
        x = 2.42 + (-2.48 - 2.42) * q
        sag = 0.045 * abs(math.sin(q * math.pi * 3)) + 0.02
        path.append((x, 1.225 + (0.99 - 1.225) * max(0, (q - 0.72) / 0.28) ** 1.6 - sag * (0.04 < q < 0.96)))
    for i in range(13):
        a = math.radians(95 + i * 11.5)
        path.append((-2.48 + 0.31 * math.cos(a), 0.70 + 0.31 * math.sin(a)))
    dense, path = [], path + [path[0]]
    for (xa, za), (xb, zb) in zip(path, path[1:]):
        steps = max(1, int(math.hypot(xb - xa, zb - za) / 0.005))
        dense += [(xa + (xb - xa) * i / steps, za + (zb - za) * i / steps) for i in range(steps)]
    return np.array(dense)


def track(k, m, side):
    line = belt()
    lengths = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(np.vstack([line, line[:1]]), axis=0).T))])
    total, pitch = lengths[-1], 0.152
    count = round(total / pitch)
    line = np.vstack([line, line[:1]])
    at = lambda d: Vector((np.interp(d % total, lengths, line[:, 0]), np.interp(d % total, lengths, line[:, 1])))
    w = TRACK_WIDTH / 2
    # Eén schakel rond de oorsprong: blok met V-profiel, pennen en verbinders.
    link = Kit("link")
    parts = [link.box(-0.062, 0.062, -w + 0.035, w - 0.035, -0.022, 0.018, m["track"], bevel=0.006)]
    for s in (-1, 1):
        parts.append(link.loft([[(x + dx, y, z) for x, z in ((-0.018, -0.022), (0.018, -0.022), (0.013, -0.052), (-0.013, -0.052))]
                                for dx, y in ((0.030, 0.0), (-0.034, s * (w - 0.04)))], m["track"], bevel=0.004))
        parts.append(link.box(0.052, 0.100, s * w - 0.028, s * w + 0.028, -0.030, 0.034, m["track"], bevel=0.010))
        parts.append(link.tube((0.076, s * (w - 0.05), 0.002), (0.076, s * (w + 0.036), 0.002), 0.016, 0.016, m["track"], 10))
    parts.append(link.box(0.058, 0.094, -0.03, 0.03, 0.015, 0.085, m["track"], bevel=0.012))
    places = []
    for i in range(count):
        a, b = at(i * total / count - 0.03), at(i * total / count + 0.03)
        middle, way = (a + b) / 2, (b - a).normalized()
        turn = Matrix(((way.x, 0, -way.y, middle.x), (0, 1, 0, 0), (way.y, 0, way.x, middle.y), (0, 0, 0, 1)))
        turn[1][3] = studio.P(0, side * TRACK_Y, 0).y
        places.append(turn)
    for part in parts:
        copies(k, part, places)
        bpy.data.objects.remove(part)
    bpy.data.objects.remove(link.root)


def road_wheel(k, m, x, z, side, r=0.255):
    y0, y1 = side * (TRACK_Y - 0.09), side * (TRACK_Y + 0.12)
    out = side * 1.0
    k.tube((x, y0, z), (x, y1, z), r, r, m["rubber"], 48, bevel=0.018)
    k.tube((x, y1 - out * 0.02, z), (x, y1 + out * 0.004, z), r * 0.80, r * 0.79, m["wheel"], 48, bevel=0.006)
    k.tube((x, y1, z), (x, y1 + out * 0.006, z), r * 0.67, r * 0.67, m["dark"], 40)
    for i in range(6):
        a = math.pi * i / 3 + x
        c, s = math.cos(a), math.sin(a)
        tip, foot, wide = r * 0.74, r * 0.2, 0.030
        k.loft([[(x + c * d - s * u, y1 + out * h, z + s * d + c * u) for d, u in ((foot, -wide), (tip, -wide * 0.8), (tip, wide * 0.8), (foot, wide))]
                for h in (0.0, 0.022)], m["wheel"], bevel=0.006)
    k.tube((x, y1, z), (x, y1 + out * 0.055, z), r * 0.34, r * 0.26, m["wheel"], 28, bevel=0.010)
    k.tube((x, y1 + out * 0.05, z), (x, y1 + out * 0.075, z), r * 0.15, r * 0.13, m["wheel"], 20, bevel=0.005)
    for i in range(6):
        a = math.pi * i / 3 + 0.5
        bolt(k, m["wheel"], (x + r * 0.24 * math.cos(a), y1 + out * 0.048, z + r * 0.24 * math.sin(a)), (0, out, 0), 0.010)


def bogie(k, m, x, side):
    """Draaistel met twee wielen, spiraalveren en een geleiderol."""
    y0, y1 = side * (TRACK_Y - 0.30), side * (TRACK_Y + 0.10)
    lo, hi = sorted((y0, y1))
    z = 0.36
    k.profile([(x - 0.20, 0.52), (x - 0.25, 0.84), (x - 0.13, 0.99), (x + 0.13, 0.99), (x + 0.25, 0.84), (x + 0.20, 0.52)], lo, hi, m["wheel"], bevel=0.03)
    face = y1
    k.box(x - 0.17, x + 0.17, min(face, face + side * 0.014), max(face, face + side * 0.014), 0.60, 0.90, m["dark"])
    for dx in (-0.085, 0.085):
        for i in range(6):
            r = 0.052 + 0.024 * i / 5
            k.tube((x + dx, face - side * 0.004, 0.86 - i * 0.045), (x + dx, face - side * 0.004, 0.825 - i * 0.045), r, r, m["steel"], 20, bevel=0.006)
    k.box(x - 0.022, x + 0.022, min(face, face + side * 0.035), max(face, face + side * 0.035), 0.55, 0.96, m["wheel"], bevel=0.008)
    for s in (-1, 1):
        k.profile([(x + s * 0.02, 0.62), (x + s * 0.02, 0.50), (x + s * 0.34, z - 0.06), (x + s * 0.40, z), (x + s * 0.34, z + 0.09)], *sorted((face - side * 0.03, face + side * 0.055)), m["wheel"], bevel=0.018)
        bolt(k, m["wheel"], (x + s * 0.20, face + side * 0.014, 0.935), (0, side, 0), 0.016)
    k.tube((x - 0.30, side * (TRACK_Y - 0.12), 1.06), (x - 0.30, side * (TRACK_Y + 0.12), 1.06), 0.085, 0.085, m["wheel"], 28, bevel=0.012)
    k.box(x - 0.33, x - 0.05, *sorted((side * (TRACK_Y + 0.02), side * (TRACK_Y + 0.08))), 0.93, 1.02, m["wheel"], bevel=0.012)
    for s in (-1, 1):
        road_wheel(k, m, x + s * 0.345, z, side)


def sprocket(k, m, side):
    x, z = 2.42, 0.86
    for y in (TRACK_Y - 0.19, TRACK_Y + 0.17):
        points, n = [], 13
        for i in range(n * 6):
            a = 2 * math.pi * i / (n * 6)
            r = (0.31, 0.325, 0.385, 0.385, 0.325, 0.31)[i % 6]
            points.append((x + r * math.cos(a), z + r * math.sin(a)))
        k.loft([[(px, side * (y + h), pz) for px, pz in points] for h in (0.0, 0.03)], m["track"], bevel=0.004)
    y = side * (TRACK_Y + 0.17)
    k.tube((x, side * (TRACK_Y - 0.2), z), (x, y, z), 0.23, 0.23, m["wheel"], 40)
    k.tube((x, y, z), (x, y + side * 0.075, z), 0.25, 0.21, m["wheel"], 44, bevel=0.014)
    k.tube((x, y + side * 0.07, z), (x, y + side * 0.115, z), 0.135, 0.11, m["wheel"], 36, bevel=0.014)
    for i in range(13):
        a = 2 * math.pi * i / 13
        bolt(k, m["wheel"], (x + 0.275 * math.cos(a), y + side * 0.03, z + 0.275 * math.sin(a)), (0, side, 0), 0.013)
    for i in range(8):
        a = 2 * math.pi * i / 8
        bolt(k, m["wheel"], (x + 0.165 * math.cos(a), y + side * 0.076, z + 0.165 * math.sin(a)), (0, side, 0), 0.013)


def running_gear(k, m):
    for side in (-1, 1):
        track(k, m, side)
        sprocket(k, m, side)
        for x in (-1.50, 0.02, 1.52):
            bogie(k, m, x, side)
        road_wheel(k, m, -2.48, 0.70, side, 0.26)


# --- Romp ------------------------------------------------------------------------


def nose_height(x):
    """Bovenkant van de romp: vlak dek, dan de schuine, ronde neus."""
    knots = [(-2.95, 1.62), (-2.75, 1.74), (-2.0, 1.80), (-0.9, 1.90), (0.6, 1.93), (1.05, 1.91), (1.35, 1.80), (1.75, 1.52), (2.10, 1.24), (2.32, 1.06)]
    return float(np.interp(x, *zip(*knots)))


def hull(m):
    k = Kit("hero_hull", METERS)
    running_gear(k, m)
    k.box(-2.75, 2.2, -0.80, 0.80, 0.46, 1.2, m["cast"], bevel=0.05)
    xs = [-2.95, -2.9, -2.75, -2.4, -1.8, -1.0, -0.2, 0.5, 0.85, 1.05, 1.2, 1.4, 1.6, 1.8, 2.0, 2.15, 2.27, 2.32]
    rings = []
    for x in xs:
        top = nose_height(x)
        narrow = 0.10 * max(0, (x - 1.0) / 1.32) ** 2 + (0.07 if x < -2.9 else 0.0)
        ring = rounded(1.30 - narrow, 1.02, top, 0.34)
        rings.append([(x, y, max(z, 1.06)) for y, z in ring])
    smooth(k.loft(rings, m["cast"]), 1)
    # Aandrijfhuis: drie gebogen delen met flenzen en een rij bouten.
    def nose(y0, y1, extra, mat, bevel):
        arc = [(2.10, 1.17)] + [(2.36 + (0.37 + extra) * math.cos(a), 0.80 + (0.37 + extra) * math.sin(a)) for a in (math.radians(88 - 13 * i) for i in range(15))] + [(2.05, 0.46)]
        obj = k.profile(arc, y0, y1, mat, bevel=bevel)
        for face in obj.data.polygons:
            face.use_smooth = len(face.vertices) == 4 and face.area < 0.4
        return obj
    nose(-0.84, 0.84, 0.0, m["cast"], 0.012)
    for y in (-0.29, 0.29):
        for s in (-1, 1):
            nose(*sorted((y + s * 0.004, y + s * 0.040)), 0.055, m["cast"], 0.008)
        for i in range(6):
            a = math.radians(64 - 22 * i)
            for s in (-1, 1):
                bolt(k, m["cast"], (2.36 + 0.398 * math.cos(a), y + s * 0.040, 0.80 + 0.398 * math.sin(a)), (0, s, 0), 0.017)
    for s in (-1, 1):
        nose(*sorted((s * 0.80, s * 0.845)), 0.04, m["cast"], 0.012)
    k.box(2.20, 2.40, -0.84, 0.84, 1.135, 1.20, m["cast"], bevel=0.014)
    for i in range(15):
        bolt(k, m["cast"], (2.345, -0.77 + i * 0.11, 1.20), (0, 0, 1), 0.021)
    # Sleepogen met sluiting.
    for y in (-0.56, 0.56):
        for s in (-1, 1):
            k.box(2.62, 2.84, y + s * 0.052 - 0.016, y + s * 0.052 + 0.016, 0.62, 0.74, m["cast"], bevel=0.012)
        k.tube((2.79, y - 0.095, 0.68), (2.79, y + 0.095, 0.68), 0.026, 0.026, m["steel"], 14, bevel=0.005)
        pipe(k, m["steel"], [(2.79, y - 0.045, 0.70), (2.80, y - 0.075, 0.58), (2.80, y - 0.05, 0.46), (2.80, y, 0.42), (2.80, y + 0.05, 0.46), (2.80, y + 0.075, 0.58), (2.79, y + 0.045, 0.70)], 0.021)
    front_details(k, m)
    top_details(k, m)
    fenders(k, m)
    return k


def front_details(k, m):
    """Luiken, koplampen met beugels, boegmitrailleur en reserveschakels."""
    for y in (-0.60, 0.60):
        smooth(k.ball((1.02, y, 1.80), (0.44, 0.36), m["cast"], 0.62, 4), 0)
        k.tube((0.96, y, 1.985), (0.96, y, 2.020), 0.27, 0.262, m["plate"], 44, bevel=0.010)
        k.tube((0.96, y, 2.018), (0.96, y, 2.040), 0.20, 0.19, m["plate"], 40, bevel=0.010)
        k.tube((0.99, y, 2.03), (0.99, y, 2.075), 0.075, 0.072, m["plate"], 24, bevel=0.006)
        k.box(0.95, 1.05, y - 0.055, y + 0.055, 2.07, 2.13, m["plate"], bevel=0.010)
        k.box(1.045, 1.056, y - 0.040, y + 0.040, 2.080, 2.120, m["glass"], bevel=0.002)
        pipe(k, m["steel"], [(0.80, y - 0.07, 2.03), (0.80, y - 0.07, 2.075), (0.80, y + 0.07, 2.075), (0.80, y + 0.07, 2.03)], 0.010)
        for d in (-0.09, 0.09):
            k.box(0.66, 0.76, y + d - 0.03, y + d + 0.03, 1.96, 2.035, m["plate"], bevel=0.012)
    # Koplampen: één per kant, achter een beugel van plat staal.
    for s in (-1, 1):
        y, x = s * 0.93, 1.86
        z = nose_height(x) + 0.12
        k.tube((x - 0.02, y, z - 0.17), (x - 0.02, y, z - 0.05), 0.022, 0.022, m["plate"], 12)
        k.tube((x - 0.13, y, z), (x + 0.02, y, z), 0.045, 0.088, m["plate"], 32, bevel=0.010)
        k.tube((x + 0.018, y, z), (x + 0.036, y, z), 0.094, 0.090, m["plate"], 32, bevel=0.004)
        k.tube((x + 0.034, y, z), (x + 0.042, y, z), 0.078, 0.066, m["lens"], 32, bevel=0.003)
        k.tube((x - 0.02, y, z + 0.085), (x + 0.03, y, z + 0.085), 0.018, 0.022, m["plate"], 14, bevel=0.003)
        for d in (-0.13, 0.13):
            pipe(k, m["plate"], [(x + 0.20, y + d, z - 0.20), (x + 0.16, y + d, z - 0.02), (x + 0.06, y + d, z + 0.14), (x - 0.12, y + d, z + 0.15), (x - 0.24, y + d, z + 0.06)], 0.0125)
        pipe(k, m["plate"], [(x + 0.145, y - 0.13, z + 0.03), (x + 0.155, y, z + 0.035), (x + 0.145, y + 0.13, z + 0.03)], 0.0125)
        pipe(k, m["plate"], [(x - 0.03, y - 0.13, z + 0.155), (x - 0.03, y, z + 0.165), (x - 0.03, y + 0.13, z + 0.155)], 0.0125)
    # Boegmitrailleur in een kogel.
    smooth(k.ball((1.62, 0.60, 1.555), 0.205, m["cast"], 1, 4), 0)
    smooth(k.ball((1.735, 0.60, 1.60), 0.125, m["cast"], 1, 4), 0)
    k.tube((1.82, 0.60, 1.625), (2.02, 0.60, 1.655), 0.034, 0.032, m["gun"], 20)
    k.tube((2.00, 0.60, 1.652), (2.17, 0.60, 1.677), 0.015, 0.013, m["gun"], 14)
    # Reserveschakels, vastgezet met een stang over de neus.
    lay = lambda x, up: (x, nose_height(x) + up)
    for i in range(5):
        y = -0.62 + i * 0.165
        for x in (1.62, 1.79):
            (xa, za), (xb, zb) = lay(x - 0.075, 0.03), lay(x + 0.075, 0.03)
            n = Vector((zb - za, 0, xa - xb)).normalized() * -1
            ring = lambda a, b, h: [(a[0] + n.x * h, y - b, a[1] + n.z * h), (a[0] + n.x * h, y + b, a[1] + n.z * h)]
            lo, hi = ring((xa, za), 0.072, 0.0) + ring((xb, zb), 0.072, 0.0)[::-1], ring((xa, za), 0.072, 0.042) + ring((xb, zb), 0.072, 0.042)[::-1]
            k.loft([lo, hi], m["track"], bevel=0.008)
            mid = ((xa + xb) / 2, (za + zb) / 2)
            lo, hi = ring((mid[0] - 0.012, mid[1] + 0.012), 0.06, 0.04), ring((mid[0] + 0.012, mid[1] - 0.012), 0.06, 0.04)[::-1]
            up = [(x_ + n.x * 0.032, y_, z_ + n.z * 0.032) for x_, y_, z_ in lo + hi]
            k.loft([lo + hi, up], m["track"], bevel=0.006)
    for x in (1.705,):
        a, z = lay(x, 0.10)
        pipe(k, m["steel"], [(a, -0.76, z - 0.12), (a, -0.74, z), (a, -0.3, z + 0.004), (a, 0.10, z), (a, 0.13, z - 0.12)], 0.013)


def top_details(k, m):
    """Dek, gereedschap, sleepkabel en alles wat de bemanning meesleept."""
    rng = random.Random(4)
    k.box(-2.55, -1.15, -0.62, 0.62, 1.80, 1.86, m["plate"], bevel=0.012)
    for i in range(22):
        k.box(-2.48 + i * 0.06, -2.455 + i * 0.06, -0.55, 0.55, 1.86, 1.89, m["plate"], bevel=0.004)
    for s in (-1, 1):
        # Zijpantser op de munitierekken, met de las eromheen.
        for x0, x1 in ((-0.95, -0.15), (0.35, 0.98)):
            lo, hi = sorted((s * 1.27, s * 1.335))
            k.box(x0, x1, lo, hi, 1.22, 1.66, m["plate"], bevel=0.010)
            pipe(k, m["plate"], [(x0, s * 1.305, 1.215), (x1, s * 1.305, 1.215)], 0.014, 6)
        for i in range(4):
            x = -2.5 + i * 0.42
            k.box(x, x + 0.05, s * 1.27 - 0.03, s * 1.27 + 0.03, 1.48, 1.56, m["plate"], bevel=0.008)
        # Hijsogen op de hoeken.
        for x, y in ((1.42, 1.10), (-2.62, 1.05)):
            z = nose_height(x) - 0.06
            pipe(k, m["cast"], [(x - 0.09, s * y, z), (x - 0.05, s * y, z + 0.11), (x + 0.05, s * y, z + 0.11), (x + 0.09, s * y, z - 0.02)], 0.022)
    # Sleepkabel met lussen langs de zijkant en over de neus.
    for s in (-1, 1):
        wire = [(-1.9, s * 1.12, 1.74), (-1.0, s * 1.19, 1.76), (-0.2, s * 1.16, 1.82), (0.5, s * 1.18, 1.80), (1.05, s * 1.13, 1.76), (1.45, s * 1.12, 1.56)]
        pipe(k, m["steel"], wire, 0.017, 8)
        for i in range(3):
            x = -1.45 + i * 0.95
            k.box(x, x + 0.06, s * 1.17 - 0.035, s * 1.17 + 0.035, 1.72, 1.86, m["plate"], bevel=0.008)
    # Schop en bijl.
    k.tube((-0.9, 1.02, 1.90), (0.25, 1.02, 1.93), 0.020, 0.020, m["wood"], 12)
    k.box(0.22, 0.52, 0.90, 1.12, 1.90, 1.925, m["steel"], bevel=0.010)
    # Bagage: opgerolde zeilen met riemen, kisten en jerrycans.
    for x, y0, y1, z, r, mat in ((-2.25, -1.02, 0.95, 2.02, 0.16, "canvas"), (-1.95, -0.8, 0.7, 2.00, 0.13, "tarp"), (-2.10, -0.7, 0.8, 2.22, 0.12, "tarp")):
        roll(k, m, (x, y0, z), (x, y1, z), r, mat, rng)
    for y in (-1.02, 0.86):
        can(k, m, -1.55, y, 1.86)
        can(k, m, -1.36, y, 1.86)
    # Kenteken en naam op de zijkant.
    for s in (-1, 1):
        lettering(k, m, "IRON DUCHESS", (0.665, s * 1.34, 1.48), s, 0.075)
        lettering(k, m, "3067194", (-1.75, s * 1.312, 1.38), s, 0.10)
        star(k, m, (-0.55, s * 1.338, 1.44), s, 0.19)


def roll(k, m, a, b, radius, mat, rng):
    """Opgerold zeil: plooien langs de rol en ingesnoerd bij de riemen."""
    a, b = Vector(a), Vector(b)
    n, sides, straps = 60, 40, 4
    length = (b - a).length
    phase = [rng.uniform(0, 6.3) for _ in range(5)]
    rings = []
    for i in range(n + 1):
        q = i / n
        pinch = min(abs(q - (j + 0.5) / straps) for j in range(straps)) * straps
        r = radius * (0.86 + 0.14 * min(1, pinch * 3.4) ** 0.6)
        r *= 0.62 + 0.38 * min(1, min(q, 1 - q) * 28) ** 0.5
        ring = []
        for j in range(sides):
            t = 2 * math.pi * j / sides
            wave = 0.035 * math.sin(5 * t + phase[0] + 3 * q) + 0.03 * math.sin(9 * t + phase[1] - 9 * q) + 0.02 * math.sin(q * 60 + phase[2] + 2 * t)
            # Door het gewicht zakt de rol iets in.
            ring.append((a.x + (b.x - a.x) * q + r * (1 + wave) * math.cos(t) * 1.06, a.y + (b.y - a.y) * q, a.z + r * (1 + wave) * math.sin(t) * 0.94))
        rings.append(ring)
    smooth(k.loft(rings, m[mat]), 1)
    for j in range(straps):
        y = a.y + (b.y - a.y) * (j + 0.5) / straps
        k.tube((a.x, y - 0.018, a.z), (a.x, y + 0.018, a.z), radius * 0.90, radius * 0.90, m["leather"], 32, bevel=0.004)


def can(k, m, x, y, z):
    """Jerrycan met kruis in de zijkant, drie handgrepen en een dop."""
    k.box(x - 0.075, x + 0.075, y - 0.17, y + 0.17, z, z + 0.42, m["plate"], bevel=0.030)
    for s in (-1, 1):
        for a, b in (((-0.12, 0.06), (0.12, 0.34)), ((0.12, 0.06), (-0.12, 0.34))):
            k.tube((x + s * 0.074, y + a[0], z + a[1]), (x + s * 0.074, y + b[0], z + b[1]), 0.010, 0.010, m["plate"], 8)
    for d in (-0.045, 0.0, 0.045):
        pipe(k, m["plate"], [(x + d, y - 0.10, z + 0.41), (x + d, y - 0.08, z + 0.47), (x + d, y + 0.05, z + 0.47), (x + d, y + 0.07, z + 0.41)], 0.010)
    k.tube((x, y + 0.13, z + 0.41), (x, y + 0.15, z + 0.46), 0.032, 0.030, m["plate"], 18, bevel=0.005)


def fenders(k, m):
    """Dunne spatschermen, gedeukt aan de voorkant."""
    for s in (-1, 1):
        rows = []
        for i in range(12):
            q = i / 11
            a = math.radians(96 - 78 * q)
            x, z = 2.30 + 0.56 * math.cos(a), 0.80 + 0.56 * math.sin(a)
            row = []
            for j in range(9):
                u = j / 8
                dent = 0.030 * math.sin(3.1 * u * math.pi + 1.3 * s) * q ** 2 - 0.05 * q ** 3 * u ** 3
                row.append((x + dent * 0.5, s * (0.86 + 0.44 * u), z + dent))
            rows.append(row)
        n = len(rows[0])
        points = [p for row in rows for p in row]
        obj = k.poly(points, [(r * n + i, r * n + i + 1, r * n + n + i + 1, r * n + n + i) for r in range(len(rows) - 1) for i in range(n - 1)], m["plate"], smooth=True)
        solid = obj.modifiers.new("solid", "SOLIDIFY")
        solid.thickness, solid.offset = 0.012, 0
        k.box(1.0, 2.28, *sorted((s * 1.24, s * 1.31)), 1.03, 1.10, m["plate"], bevel=0.008)
        for i in range(8):
            bolt(k, m["plate"], (1.08 + i * 0.16, s * 1.31, 1.065), (0, s, 0), 0.011)


def flat(k, mat, points, faces):
    obj = k.poly(points, faces, mat)
    solid = obj.modifiers.new("solid", "SOLIDIFY")
    solid.thickness = 0.003
    return obj


def star(k, m, at, side, size):
    x, y, z = at
    ring = [(x + r * math.sin(a), y, z + r * math.cos(a)) for a, r in ((math.pi * i / 5, size if i % 2 == 0 else size * 0.382) for i in range(10))]
    flat(k, m["white"], ring + [(x, y, z)], [(i, (i + 1) % 10, 10) for i in range(10)])


def lettering(k, m, text, at, side, size):
    """Met een sjabloon gespoten letters."""
    curve = bpy.data.curves.new(text, "FONT")
    curve.body, curve.size, curve.extrude = text, size * 1.35, 0.002
    curve.align_x, curve.align_y = "CENTER", "CENTER"
    obj = bpy.data.objects.new(text, curve)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent = k.root
    obj.location = studio.P(*at)
    outward = studio.P(0, side, 0)
    up = Vector((0, 0, 1))
    obj.rotation_euler = Matrix((up.cross(outward), up, outward)).transposed().to_euler()
    curve.materials.append(m["white"])
    k.objects.append(obj)


# --- Koepel ----------------------------------------------------------------------


def turret(m, crew=True):
    k = Kit("hero_turret", METERS)
    k.tube((0, 0, 1.90), (0, 0, 1.96), 0.98, 0.98, m["dark"], 64)
    rings = []
    for z, r, back, wide in ((1.95, 0.93, 0.98, 0.92), (1.99, 1.00, 1.10, 0.98), (2.10, 1.03, 1.26, 1.01), (2.25, 1.00, 1.31, 1.00), (2.40, 0.93, 1.26, 0.94),
                             (2.51, 0.82, 1.12, 0.83), (2.58, 0.66, 0.92, 0.67), (2.615, 0.42, 0.62, 0.44), (2.625, 0.15, 0.22, 0.16)):
        ring = []
        for i in range(56):
            t = 2 * math.pi * i / 56
            c, s = math.cos(t), math.sin(t)
            c2, s2 = math.copysign(abs(c) ** 0.86, c), math.copysign(abs(s) ** 0.86, s)
            ring.append(((back if c < 0 else r) * c2, wide * s2, z))
        rings.append(ring)
    smooth(k.loft(rings, m["turret"]), 1)
    gun(k, m)
    # Gietnaad en gietnummer rondom, hijsogen, pistoolluik.
    for s in (-1, 1):
        for x, y, z in ((0.60, 0.66, 2.42), (-0.86, 0.66, 2.44)):
            pipe(k, m["turret"], [(x - 0.08, s * y, z - 0.03), (x - 0.05, s * (y + 0.05), z + 0.075), (x + 0.05, s * (y + 0.05), z + 0.075), (x + 0.08, s * y, z - 0.03)], 0.021)
    k.tube((0.32, 0.30, 2.60), (0.32, 0.30, 2.66), 0.085, 0.080, m["turret"], 28, bevel=0.008)
    k.box(0.27, 0.38, 0.24, 0.36, 2.655, 2.725, m["plate"], bevel=0.012)
    k.box(0.375, 0.386, 0.258, 0.342, 2.668, 2.712, m["glass"], bevel=0.002)
    k.tube((-0.15, 0.42, 2.57), (-0.15, 0.42, 2.645), 0.27, 0.255, m["plate"], 40, bevel=0.012)
    k.tube((-0.15, 0.42, 2.645), (-0.15, 0.42, 2.665), 0.22, 0.21, m["plate"], 40, bevel=0.008)
    pipe(k, m["steel"], [(-0.05, 0.36, 2.66), (-0.05, 0.36, 2.71), (-0.05, 0.48, 2.71), (-0.05, 0.48, 2.66)], 0.010)
    # Ventilatorkap en antenne.
    smooth(k.ball((-0.72, 0.0, 2.57), 0.15, m["turret"], 0.55, 3), 0)
    k.tube((-1.02, 0.45, 2.42), (-1.03, 0.45, 2.60), 0.055, 0.035, m["dark"], 16)
    pipe(k, m["steel"], [(-1.03, 0.45, 2.60), (-1.06, 0.45, 3.2), (-1.14, 0.46, 3.9), (-1.28, 0.47, 4.5)], 0.007, 6)
    cupola(k, m)
    machine_gun(k, m)
    # Bagage achter op de koepel.
    rng = random.Random(9)
    roll(k, m, (-1.36, -0.55, 2.24), (-1.36, 0.60, 2.24), 0.13, "canvas", rng)
    pack(k, m, (-1.13, -0.78, 2.22), 0.17, rng)
    pack(k, m, (-1.10, 0.86, 2.18), 0.16, rng)
    helmet_on(k, m, (-1.00, 0.90, 2.40))
    if crew:
        commander(k, m, (-0.15, -0.40, 2.80))
    return k


def gun(k, m):
    """Kanonschild met bouten, richtopening, en de loop."""
    rings = []
    for x, wide, half, corner in ((0.80, 0.60, 0.33, 0.34), (0.93, 0.60, 0.33, 0.34), (1.02, 0.57, 0.31, 0.4), (1.12, 0.46, 0.25, 0.55), (1.19, 0.32, 0.19, 0.75), (1.23, 0.21, 0.165, 1.0)):
        rings.append([(x, y, z) for y, z in rounded(wide, 2.24 - half, 2.24 + half, corner, 56)])
    smooth(k.loft(rings, m["turret"]), 1)
    for y in (-0.52, -0.26, 0.26, 0.52):
        for z in (2.01, 2.47):
            bolt(k, m["turret"], (0.965, y, z), (1, 0, 0), 0.021)
    for y, r in ((-0.36, 0.032), (0.36, 0.026)):
        k.tube((1.02, y, 2.26), (1.10, y, 2.26), r * 1.9, r * 1.7, m["turret"], 24, bevel=0.008)
        k.tube((1.095, y, 2.26), (1.105, y, 2.26), r, r, m["dark"], 18)
    k.tube((1.06, 0.36, 2.26), (1.24, 0.36, 2.262), 0.018, 0.017, m["gun"], 14)
    k.tube((1.18, 0, 2.24), (1.42, 0, 2.242), 0.155, 0.128, m["turret"], 40, bevel=0.014)
    k.tube((1.40, 0, 2.242), (2.35, 0, 2.252), 0.088, 0.075, m["plate"], 40)
    k.tube((2.35, 0, 2.252), (3.14, 0, 2.260), 0.075, 0.061, m["plate"], 40)
    k.tube((3.10, 0, 2.2596), (3.17, 0, 2.2604), 0.070, 0.068, m["gun"], 40, bevel=0.006)
    k.tube((3.165, 0, 2.2603), (3.1725, 0, 2.2604), 0.038, 0.038, m["dark"], 28)


def cupola(k, m):
    """Commandantsluik met kijkblokken en twee openstaande deksels."""
    x, y = -0.15, -0.40
    k.tube((x, y, 2.54), (x, y, 2.70), 0.37, 0.345, m["turret"], 56, bevel=0.014)
    k.tube((x, y, 2.70), (x, y, 2.745), 0.335, 0.325, m["plate"], 56, bevel=0.010)
    k.tube((x, y, 2.742), (x, y, 2.750), 0.262, 0.262, m["dark"], 48)
    for i in range(12):
        a = 2 * math.pi * i / 12 + 0.2
        bolt(k, m["plate"], (x + 0.30 * math.cos(a), y + 0.30 * math.sin(a), 2.745), (0, 0, 1), 0.012)
    for i in range(6):
        a = 2 * math.pi * i / 6 + math.pi / 6
        c, s = math.cos(a), math.sin(a)
        ring = lambda d0, d1, w: [(x + c * d - s * u, y + s * d + c * u) for d, u in ((d0, -w), (d1, -w), (d1, w), (d0, w))]
        k.loft([[(px, py, z) for px, py in ring(0.27, 0.365, 0.075)] for z in (2.64, 2.725)], m["plate"], bevel=0.012)
        k.loft([[(px, py, z) for px, py in ring(0.36, 0.369, 0.055)] for z in (2.665, 2.705)], m["glass"], bevel=0.002)
    # Deksels: twee halve schijven die schuin openstaan.
    for s in (-1, 1):
        n = 24
        tilt = math.radians(64)
        disc = [(0.27 * math.cos(math.pi * i / n), 0.27 * math.sin(math.pi * i / n)) for i in range(n + 1)]
        rings = []
        for h in (0.0, 0.035):
            rings.append([(x + u, y + s * (0.29 + v * math.cos(tilt) + h * math.sin(tilt)), 2.76 + v * math.sin(tilt) - h * math.cos(tilt)) for u, v in disc])
        k.loft(rings, m["plate"], bevel=0.008)
        rings = []
        for h in (-0.018, 0.0):
            rings.append([(x + u * 0.72, y + s * (0.31 + v * 0.72 * math.cos(tilt) + h * math.sin(tilt)), 2.80 + v * 0.72 * math.sin(tilt) - h * math.cos(tilt)) for u, v in disc])
        k.loft(rings, m["leather"], bevel=0.008)


def machine_gun(k, m):
    """Zwaar machinegeweer op een steun naast het luik."""
    x, y, z = -0.05, 0.10, 2.98
    k.tube((x, y, 2.60), (x, y, 2.84), 0.035, 0.028, m["plate"], 18, bevel=0.004)
    k.box(x - 0.07, x + 0.07, y - 0.055, y + 0.055, 2.82, 2.93, m["plate"], bevel=0.012)
    up = 0.10
    at = lambda d, h=0.0: (x + d, y, z + up * d + h)
    k.loft([[(x + d, y + u, z + up * d + v) for u, v in ((-0.05, -0.065), (0.05, -0.065), (0.05, 0.055), (-0.05, 0.055))] for d in (-0.36, 0.26)], m["gun"], bevel=0.008)
    k.loft([[(x + d, y + u, z + up * d + v) for u, v in ((-0.054, 0.04), (0.054, 0.04), (0.046, 0.075), (-0.046, 0.075))] for d in (-0.20, 0.20)], m["gun"], bevel=0.008)
    k.tube(at(0.24), at(0.58), 0.047, 0.047, m["gun"], 24, bevel=0.004)
    for i in range(6):
        for a in range(6):
            t = 2 * math.pi * a / 6 + i * 0.5
            c = Vector(at(0.29 + i * 0.05))
            out = Vector((0, math.cos(t), math.sin(t)))
            k.tube(tuple(c + out * 0.044), tuple(c + out * 0.0485), 0.013, 0.013, m["dark"], 12)
    k.tube(at(0.56), at(1.22), 0.025, 0.021, m["gun"], 20)
    k.tube(at(1.20), at(1.27), 0.029, 0.027, m["gun"], 20, bevel=0.003)
    for s in (-1, 1):
        k.tube((x - 0.37, y + s * 0.04, z - 0.06), (x - 0.47, y + s * 0.055, z - 0.05), 0.011, 0.011, m["gun"], 10)
        k.tube((x - 0.46, y + s * 0.055, z - 0.11), (x - 0.47, y + s * 0.055, z + 0.03), 0.018, 0.018, m["wood"], 14, bevel=0.004)
    # Munitiekist met band.
    k.box(x - 0.12, x + 0.16, y + 0.09, y + 0.24, z - 0.16, z + 0.02, m["tarp"], bevel=0.008)
    for i in range(9):
        q = i / 8
        c = (x + 0.02, y + 0.05 + 0.10 * q, z + 0.01 + 0.045 * math.sin(q * math.pi))
        k.tube((c[0] - 0.06, c[1], c[2]), (c[0] + 0.05, c[1], c[2]), 0.010, 0.010, m["brass"], 10)
        k.tube((c[0] + 0.05, c[1], c[2]), (c[0] + 0.09, c[1], c[2]), 0.007, 0.002, m["steel"], 10)


def pack(k, m, at, size, rng):
    """Musettetas: bol, met klep en riempjes."""
    x, y, z = at
    rings = []
    for i in range(9):
        q = i / 8
        r = size * (0.72 + 0.28 * math.sin(math.pi * min(1, q * 1.15 + 0.08)) ** 0.6)
        rings.append([(x + u * 0.62, y + v, z - size + 2 * size * q) for u, v in rounded(r, -r, r, 0.45, 32)])
    smooth(k.loft(rings, m["tarp"]), 1)
    for d in (-0.45, 0.45):
        k.box(x - size * 0.66, x + size * 0.66, y + d * size - 0.012, y + d * size + 0.012, z + size * 0.96, z + size * 1.02, m["canvas"], bevel=0.003)


def helmet_on(k, m, at):
    """Reservehelm die aan de bagage hangt."""
    before = set(bpy.context.scene.objects)
    portraits.lathe(portraits.HELMET, m["plate"], "spare_helmet")
    attach(k, before, at, 0.235, Matrix.Rotation(math.radians(50), 4, "Z") @ Matrix.Rotation(math.radians(24), 4, "Y"), 0.6)


# --- Commandant ------------------------------------------------------------------


def attach(k, before, at, scale, turn=Matrix.Identity(4), foot=0.0):
    """Hangt losse objecten in hoofdmaten aan de tank, met `foot` als nulpunt."""
    root = bpy.data.objects.new("holder", None)
    bpy.context.scene.collection.objects.link(root)
    root.parent = k.root
    root.matrix_local = Matrix.Translation(studio.P(*at)) @ turn @ Matrix.Scale(scale, 4) @ Matrix.Translation((0, 0, -foot))
    for obj in set(bpy.context.scene.objects) - before - {root}:
        if obj.parent is None:
            obj.parent = root


def commander(k, m, at):
    """Riley's hoofd, met een lederen tankhelm, stofbril en keelmicrofoon."""
    before = set(bpy.context.scene.objects)
    face = FACES["sergeant"]
    skin_mat = portraits.skin_material()
    skin_mat.node_tree.nodes["Principled BSDF"].inputs["Subsurface Scale"].default_value = 0.6 * 0.235 * METERS
    skin, centers, radius = portraits.head(face, skin_mat)
    portraits.paint_skin(skin, face, centers, radius)
    bpy.context.view_layer.update()
    portraits.eyes(face, centers, radius, (1, 0.1, 0.02))
    portraits.hairs(skin, face, "sergeant", centers[0])
    portraits.uniform(skin, "sergeant")
    leather = studio.material("tanker_helmet", (92, 78, 46), (72, 60, 36), scale=7, contrast=0.4, roughness=0.6, dirt=0.6, bump=0.2, bump_scale=60)
    dome = [(z + 0.02, cx, rx * 0.985, ry * 0.985, tilt) for z, cx, rx, ry, tilt in portraits.HELMET[2:]]
    portraits.lathe([(0.60, -0.025, 0.470, 0.398, 0.0)] + dome, leather, "tanker_dome")
    dark = portraits.plain("tanker_dark", (44, 32, 22), 0.6)
    # Ribben over de kruin.
    zs = [r[0] for r in dome]
    for lane in (-0.22, -0.11, 0.0, 0.11, 0.22):
        points = []
        for i in range(41):
            a = math.pi * i / 40
            z = 0.70 + 0.36 * math.sin(a) ** 0.8
            cx, rx, ry = (float(np.interp(z, zs, [r[c] for r in dome])) for c in (1, 2, 3))
            y = min(abs(lane), ry * 0.95) * (1 if lane > 0 else -1)
            points.append((cx + math.copysign(1, math.cos(a)) * (rx + 0.008) * math.sqrt(max(0, 1 - (y / ry) ** 2)), y, z))
        portraits.line(points, 0.014, leather, "rib")
    for s in (-1, 1):
        # Oorschelp met luidspreker en riem naar de kin.
        flap = portraits.lathe([(-0.035, 0, 0.150, 0.175, 0), (0.0, 0, 0.158, 0.185, 0), (0.030, 0, 0.130, 0.155, 0), (0.040, 0, 0.05, 0.06, 0)], leather, "ear")
        flap.matrix_world = Matrix.Translation((-0.03, s * 0.385, 0.45)) @ Matrix.Rotation(-s * math.pi / 2, 4, "X")
        cup = portraits.lathe([(0.0, 0, 0.085, 0.085, 0), (0.045, 0, 0.082, 0.082, 0), (0.056, 0, 0.05, 0.05, 0)], dark, "speaker")
        cup.matrix_world = Matrix.Translation((-0.03, s * 0.42, 0.45)) @ Matrix.Rotation(-s * math.pi / 2, 4, "X")
    band = [(-0.025 + 0.492 * math.cos(a), 0.418 * math.sin(a), 0.745) for a in (2 * math.pi * i / 64 for i in range(65))]
    portraits.line(band, 0.022, dark, "goggle_strap")
    goggles = portraits.plain("goggles", (30, 34, 34), 0.06, coat=1.0)
    for s in (-1, 1):
        rim = portraits.lathe([(0.0, 0, 0.085, 0.112, 0), (0.05, 0, 0.082, 0.108, 0), (0.056, 0, 0.066, 0.090, 0)], dark, "goggle_rim")
        glass = portraits.lathe([(0.052, 0, 0.066, 0.090, 0), (0.062, 0, 0.040, 0.055, 0)], goggles, "goggle_glass", thickness=0.004)
        turn = Matrix.Translation((0.435, s * 0.125, 0.79)) @ Matrix.Rotation(s * 0.28, 4, "Z") @ Matrix.Rotation(math.pi / 2 - 0.24, 4, "Y")
        rim.matrix_world, glass.matrix_world = turn, turn
    # Romp onder de kraag, zodat er geen lucht onder de jas zichtbaar is.
    coat = bpy.data.materials["coat"]
    portraits.lathe([(-1.5, -0.12, 0.42, 0.78, 0), (-1.1, -0.12, 0.44, 0.80, 0), (-0.75, -0.12, 0.42, 0.78, 0), (-0.55, -0.12, 0.34, 0.66, 0), (-0.45, -0.12, 0.1, 0.2, 0)], coat, "torso")
    attach(k, before, at, 0.235, Matrix.Rotation(math.radians(-10), 4, "Z"), -0.62)
