"""Natuur en burgergebouwen. Maten in cellen, oorsprong op de achterste hoek van de
voetafdruk (gebouwen, heggen) of in het midden van de cel (bomen, rotsen)."""
import math
import random
import sys
from pathlib import Path

import bpy
import bmesh
import numpy as np
from mathutils import Vector, noise
from scipy import ndimage

from studio import Kit, P, material, srgb

sys.path.append(str(Path(__file__).resolve().parents[1] / "maps"))
import hills
import trees


def leaf_mats(kind):
    colors = {
        "tree": [((74, 98, 38), 0), ((58, 84, 32), 1), ((92, 112, 46), 2), ((48, 72, 28), 3)],
        "birch": [((112, 124, 50), 0), ((92, 110, 42), 1), ((130, 134, 60), 2), ((78, 96, 38), 3)],
        "hedge": [((58, 82, 34), 0), ((46, 70, 28), 1), ((74, 94, 40), 2), ((38, 58, 24), 3)],
        "pine": [((44, 68, 40), 0), ((34, 56, 34), 1), ((56, 78, 44), 2), ((28, 46, 28), 3)],
    }[kind]
    return [material(f"{kind}{i}", c, roughness=0.75, dirt=0, bump=0) for c, i in colors]


def tree(seed=1, kind="tree"):
    """Loofboom; "tree" kiest met de seed uit eik, beuk en linde."""
    return trees.SPECIES[("oak", "beech", "lime")[seed % 3] if kind == "tree" else kind](seed)


def pine(seed=1):
    return trees.SPECIES["pine" if seed % 3 == 1 else "spruce"](seed)


# Gras op de heuvels: twee grondtinten, dorre plekken en donkere pollen.
GRASS = ((80, 92, 38), (102, 106, 46), (122, 112, 58), (64, 80, 34))


def ground_mix():
    """Gras en gelaagde rots in één materiaal. De kleurlaag "mix" van het model zegt
    waar rots ligt (rood), hoe dekkend het is (groen) en hoe diep de spleten zijn (blauw)."""
    if "hill" in bpy.data.materials:
        return bpy.data.materials["hill"]
    mat = bpy.data.materials.new("hill")
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.95
    coords = nodes.new("ShaderNodeTexCoord").outputs["Object"]

    def noise(size, detail=5, stretch=1.0):
        spot = nodes.new("ShaderNodeMapping")
        spot.inputs["Scale"].default_value = (1, 1, stretch)
        links.new(coords, spot.inputs["Vector"])
        node = nodes.new("ShaderNodeTexNoise")
        node.inputs["Scale"].default_value, node.inputs["Detail"].default_value = size, detail
        links.new(spot.outputs["Vector"], node.inputs["Vector"])
        return node.outputs["Fac"]

    def ramp(value, low, high):
        node = nodes.new("ShaderNodeMapRange")
        node.inputs["From Min"].default_value, node.inputs["From Max"].default_value = low, high
        links.new(value, node.inputs["Value"])
        return node.outputs["Result"]

    def mix(factor, a, b):
        node = nodes.new("ShaderNodeMix")
        node.data_type = "RGBA"
        links.new(factor, node.inputs["Factor"])
        for socket, value in ((node.inputs["A"], a), (node.inputs["B"], b)):
            if isinstance(value, tuple):
                socket.default_value = srgb(value)
            else:
                links.new(value, socket)
        return node.outputs["Result"]

    data = nodes.new("ShaderNodeAttribute")
    data.attribute_name = "mix"
    split = nodes.new("ShaderNodeSeparateColor")
    links.new(data.outputs["Color"], split.inputs["Color"])
    rock, alpha, crack = (split.outputs[c] for c in ("Red", "Green", "Blue"))
    grass = mix(ramp(noise(0.8), 0.35, 0.65), GRASS[0], GRASS[1])
    grass = mix(ramp(noise(2.3), 0.5, 0.72), grass, GRASS[2])
    grass = mix(ramp(noise(26, 3), 0.4, 0.72), grass, GRASS[3])
    stone = mix(ramp(noise(1.5), 0.36, 0.64), (134, 126, 108), (108, 100, 86))
    stone = mix(ramp(noise(2.2, 4, 7.0), 0.5, 0.66), stone, (92, 82, 66))
    stone = mix(ramp(noise(3.4), 0.56, 0.7), stone, (98, 102, 62))  # mos
    ao = nodes.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value, ao.samples = 0.22, 6
    stone = mix(ramp(ao.outputs["AO"], 0.95, 0.35), stone, (52, 48, 36))
    stone = mix(ramp(crack, 0.0, 1.0), stone, (58, 52, 40))
    links.new(mix(rock, grass, stone), shader.inputs["Base Color"])
    links.new(alpha, shader.inputs["Alpha"])
    bump = nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value, bump.inputs["Distance"].default_value = 0.7, 0.02
    links.new(noise(22, 4), bump.inputs["Height"])
    links.new(bump.outputs["Normal"], shader.inputs["Normal"])
    return mat


def smooth(value, low, high):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def hill(name):
    """Glooiende heuvel waar op steile plekken de rots door het gras breekt."""
    (w, h), _, bare = hills.HILLS[name]
    seed, step, margin = hills.seed_of(name), 0.04, 0.0 if hills.is_full(name) else 0.6
    xs, ys = np.arange(-margin, w + margin, step), np.arange(-margin, h + margin, step)
    x, y = np.meshgrid(xs, ys)
    d, top = hills.distance(name, x, y)
    # Rotsblokken: elke cel van een voronoi krijgt een eigen hoogte, met spleten ertussen.
    lump, crack = np.zeros(x.shape), np.zeros(x.shape)
    for j, i in zip(*np.nonzero(d < 0.5)):
        near, spots = noise.voronoi(Vector((x[j, i] * 1.7 + seed, y[j, i] * 1.7, 0)))
        lump[j, i] = noise.cell(spots[0] * 9.0)
        crack[j, i] = 1 - min(1.0, (near[1] - near[0]) / 0.16)
    craggy = smooth(hills.ripple(x, y, seed + 4, 5.5) + (bare - 0.5) * 2.4, -0.35, 0.35)
    inside = -d + 0.16 * (lump - 0.5) * craggy
    gentle = smooth(inside, -0.25, 1.75)
    ledge = np.zeros(x.shape)
    for start, part in ((0.0, 0.42), (0.42, 0.33), (0.9, 0.25)):
        begin = start + 0.16 * hills.ripple(x, y, seed + 6 + int(start * 10), 2.2)
        ledge += part * smooth(inside, begin, begin + 0.15)
    rise = gentle * (1 - craggy) + ledge * craggy
    z = top * rise * (1 + 0.12 * hills.ripple(x, y, seed + 9, 2.6)) + 0.09 * smooth(-d, -0.6, 0.2)
    slope = np.hypot(*np.gradient(z, step))
    rock = smooth(slope, 0.75, 1.25) * smooth(craggy, 0.1, 0.5)
    rock = np.maximum(rock, smooth(ndimage.gaussian_filter(rock, 2.2), 0.3, 0.55))
    z += rock * (0.09 * (lump - 0.5) - 0.05 * crack) + 0.012 * hills.ripple(x, y, seed + 11, 0.35)
    alpha = smooth(-d + 0.12 * hills.ripple(x, y, seed + 12, 0.6), -0.52, -0.12)
    kit = Kit("hill")
    keep = alpha > 0
    row = len(xs)
    number = np.arange(x.size).reshape(x.shape)
    full = keep[:-1, :-1] | keep[1:, :-1] | keep[:-1, 1:] | keep[1:, 1:]
    quads = np.stack([number[:-1, :-1], number[:-1, 1:], number[1:, 1:], number[1:, :-1]], -1)[full]
    mesh = bpy.data.meshes.new("hill")
    mesh.from_pydata(np.stack([x, -y, z], -1).reshape(-1, 3).tolist(), [], quads[:, ::-1].tolist())
    colors = mesh.color_attributes.new("mix", "FLOAT_COLOR", "POINT")
    colors.data.foreach_set("color", np.stack([rock, alpha, crack * rock, np.ones(x.shape)], -1).astype(np.float32).ravel())
    kit.add(mesh, ground_mix(), smooth=True)

    def height(a, b):
        return z[min(int((b + margin) / step), len(ys) - 1), min(int((a + margin) / step), row - 1)]

    rng = random.Random(seed)
    stone = material("scree", (128, 120, 102), (96, 88, 74), scale=4, contrast=0.8, bump=0.8, bump_scale=14, dirt=0.6, dirt_color=(58, 56, 34))
    spots = [(rng.uniform(0.3, w - 0.3), rng.uniform(0.3, h - 0.3)) for _ in range(w * h * 9)]
    reach, _ = hills.distance(name, *np.array(spots).T)
    bushes, trees = [], []
    for (a, b), away in zip(spots, reach):
        i, j = min(int((a + margin) / step), row - 1), min(int((b + margin) / step), len(ys) - 1)
        if -0.1 < away < 0.3 and craggy[j, i] > 0.5 and rng.random() < 0.5:
            size = rng.choice((0.05, 0.07, 0.1, 0.17))
            boulder(kit, (a, b, height(a, b) + size * 0.2), size, stone, rng)
        elif away < 0.05 and rock[j, i] < 0.15 and slope[j, i] < 0.8:
            chance = rng.random()
            if chance < 0.17:
                bushes += [(a + rng.uniform(-0.15, 0.15), b + rng.uniform(-0.15, 0.15), height(a, b) + rng.uniform(0.02, 0.12), rng.uniform(0.08, 0.17)) for _ in range(3)]
            elif chance < 0.3 and away < -0.5 and all(math.hypot(a - c, b - e) > 1.1 for c, e in trees):
                trees.append((a, b))
    kit.leaves(bushes, 260 * len(bushes), 0.027, leaf_mats("hedge"), seed)
    if not hills.is_full(name):
        for n, (a, b) in enumerate(trees[: max(2, w * h // 16)]):
            plant = pine(seed + n) if n % 3 == 2 else tree(seed + n, ("tree", "birch")[n % 2])
            plant.root.location = P(a, b, height(a, b) - 0.05)
            plant.root.scale *= rng.uniform(0.62, 0.85)
            kit.objects += plant.objects
    return kit


def boulder(kit, center, size, mat, rng):
    """Hoekige kei: een bol waar vlakken van afgeslagen zijn."""
    work = bmesh.new()
    bmesh.ops.create_icosphere(work, subdivisions=3, radius=size)
    for _ in range(9):
        normal = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        level = size * rng.uniform(0.6, 0.85)
        for vertex in work.verts:
            vertex.co -= normal * max(0.0, vertex.co.dot(normal) - level)
    mesh = bpy.data.meshes.new("boulder")
    work.to_mesh(mesh)
    work.free()
    kit.add(mesh, mat).location = P(*center)


def tiled_roof(k, x0, x1, ridge_y, edge_y, ridge_z, edge_z, mat, step=0.055):
    """Overlappende rijen dakpannen tussen nok en dakrand."""
    length = math.hypot(edge_y - ridge_y, edge_z - ridge_z)
    rows = max(3, int(length / 0.085))
    dy, dz = (edge_y - ridge_y) / rows, (edge_z - ridge_z) / rows
    side = 1 if edge_y > ridge_y else -1
    ny, nz = side * abs(dz) / math.hypot(dy, dz), abs(dy) / math.hypot(dy, dz)
    for r in range(rows):
        ya, za = ridge_y + dy * r, ridge_z + dz * r
        yb, zb = ya + dy * 1.15, za + dz * 1.15
        columns = int((x1 - x0) / step)
        points, faces = [], []
        for c in range(columns + 1):
            x = x0 + (x1 - x0) * c / columns
            lift = 0.016 if c % 2 else 0.004
            points += [(x, ya + ny * lift, za + nz * lift), (x, yb + ny * (lift + 0.02), zb + nz * (lift + 0.02)),
                       (x, yb, zb)]
        for c in range(columns):
            a, b = c * 3, c * 3 + 3
            faces += [(a, a + 1, b + 1, b), (a + 1, a + 2, b + 2, b + 1)]
        k.poly(points, faces, mat)
    # Vervangen en verkleurde pannen, en mos dat vooral onderaan groeit.
    rng = random.Random(int(x1 * 97 + ridge_z * 53 + edge_y * 31))
    fresh = material(f"{mat.name}_new", (168, 90, 62) if mat.name.startswith("tiles") else (102, 108, 116), scale=8, dirt=0.4)
    old = material(f"{mat.name}_old", (116, 60, 46) if mat.name.startswith("tiles") else (68, 73, 80), scale=8, dirt=0.4)
    moss = material("roof_moss", (112, 106, 62), (88, 90, 50), scale=18, dirt=0.2, bump=1.0, bump_scale=60)
    area = (x1 - x0) * length

    def spot(x, row, width, rows_high, paint, up):
        ya, za = ridge_y + dy * row, ridge_z + dz * row
        yb, zb = ya + dy * rows_high, za + dz * rows_high
        k.poly([(x, ya + ny * up, za + nz * up), (x + width, ya + ny * up, za + nz * up),
                (x + width, yb + ny * (up + 0.02), zb + nz * (up + 0.02)), (x, yb + ny * (up + 0.02), zb + nz * (up + 0.02))], [(0, 1, 2, 3)], paint)
    for _ in range(int(area * 16)):
        column = rng.randrange(max(1, int((x1 - x0) / step) - 1))
        spot(x0 + column * step, rng.randrange(rows), step * rng.choice((1, 1, 2)), 1.0, rng.choice((fresh, old, old)), 0.019)
    for _ in range(int(area * 9)):
        row = rows * max(rng.random(), rng.random())
        x = rng.uniform(x0 + 0.05, x1 - 0.05)
        k.ball((x, ridge_y + dy * row + ny * 0.014, ridge_z + dz * row + nz * 0.014), rng.uniform(0.018, 0.045), moss, 0.42, 2)


def window(k, x, y, z, w, h, face, frame, glass, shutter=None):
    """Face 'y' kijkt naar linksvoor, 'x' naar rechtsvoor."""
    def box(a0, a1, out0, out1, z0, z1, mat):
        if face == "y":
            k.box(a0, a1, y + out0, y + out1, z0, z1, mat, bevel=0.003)
        else:
            k.box(x + out0, x + out1, a0, a1, z0, z1, mat, bevel=0.003)
    a = x if face == "y" else y
    box(a - 0.018, a + w + 0.018, -0.01, 0.018, z - 0.018, z + h + 0.018, frame)
    box(a, a + w, 0.0, 0.021, z, z + h, glass)
    box(a + w / 2 - 0.006, a + w / 2 + 0.006, 0, 0.027, z, z + h, frame)
    box(a, a + w, 0, 0.027, z + h * 0.55, z + h * 0.55 + 0.012, frame)
    box(a - 0.03, a + w + 0.03, 0, 0.04, z - 0.035, z - 0.015, frame)
    if shutter:
        box(a - 0.018 - w * 0.5, a - 0.022, 0, 0.02, z - 0.01, z + h + 0.01, shutter)
        box(a + w + 0.022, a + w * 1.5 + 0.018, 0, 0.02, z - 0.01, z + h + 0.01, shutter)
        # Lamellen en scharnieren.
        iron = material("hinge", (52, 50, 48), metallic=0.4, roughness=0.5)
        for b0, b1 in ((a - 0.018 - w * 0.5, a - 0.022), (a + w + 0.022, a + w * 1.5 + 0.018)):
            for i in range(max(3, int(h / 0.03))):
                s = z + 0.01 + i * (h - 0.02) / max(3, int(h / 0.03))
                box(b0 + 0.01, b1 - 0.01, 0.015, 0.027, s, s + 0.012, shutter)
            for s in (z + h * 0.12, z + h * 0.84):
                box(b0, b1, 0.018, 0.029, s, s + 0.008, iron)
    # Gordijnen, en onder sommige ramen een bloembak. Steeds dezelfde keuze per plek.
    pick = random.Random(round(x * 131 + y * 57 + z * 211 + (7 if face == "y" else 0)))
    if w >= 0.15 and h >= 0.18:
        linen = material("curtain", (206, 200, 182), (184, 176, 156), scale=9, dirt=0.2)
        for b0, b1 in ((a + 0.004, a + w * 0.2), (a + w * 0.8, a + w - 0.004)):
            box(b0, b1, 0.0, 0.0225, z + h * 0.1, z + h, linen)
        if shutter and pick.random() < 0.45:
            box(a - 0.01, a + w + 0.01, 0.02, 0.075, z - 0.075, z - 0.03, shutter)
            petal = material(f"petal{pick.randrange(3)}", pick.choice(((196, 52, 44), (226, 184, 70), (226, 220, 206))), dirt=0, bump=0)
            place = lambda f, out, up: (a + w * f, y + out, z + up) if face == "y" else (x + out, a + w * f, z + up)
            k.leaves([(*place(f / 5 + 0.1, 0.048, -0.015), 0.03) for f in range(5)], 120, 0.012, leaf_mats("hedge")[:3], pick.randrange(99))
            for _ in range(11):
                k.ball(place(pick.random(), pick.uniform(0.03, 0.08), pick.uniform(-0.01, 0.025)), 0.0125, petal, 0.8, 1)


def house():
    k = Kit("house")
    plaster = material("plaster", (198, 184, 154), (170, 154, 124), scale=2.2, contrast=0.6, dirt=0.85, bump=0.4, bump_scale=14)
    stone = material("stone", (140, 130, 112), (112, 104, 92), scale=9, bump=0.8, bump_scale=14)
    tiles = material("tiles", (150, 78, 52), (112, 56, 42), scale=5, contrast=0.8, dirt=0.5, bump=0.2)
    timber = material("timber", (98, 72, 48), (72, 52, 36), scale=9)
    paint = material("shutter", (72, 98, 84), (56, 80, 70), scale=7, wear=0.4)
    white = material("frame", (208, 202, 184), scale=7)
    glass = material("glass_dark", (44, 54, 62), roughness=0.1, dirt=0.1, bump=0)
    x0, x1, y0, y1, wall, ridge = 0.16, 2.84, 0.16, 1.84, 0.68, 1.28
    mid = (y0 + y1) / 2
    k.box(x0 - 0.03, x1 + 0.03, y0 - 0.03, y1 + 0.03, 0, 0.1, stone)
    k.box(x0, x1, y0, y1, 0.08, wall, plaster, bevel=0.008)
    k.loft([[(x, y0, wall - 0.01), (x, y1, wall - 0.01), (x, mid, ridge - 0.02)] for x in (x0, x1)], plaster)
    for side in (y0 - 0.1, y1 + 0.1):
        tiled_roof(k, x0 - 0.08, x1 + 0.08, mid, side, ridge + 0.02, wall - 0.05, tiles)
        k.poly([(x0 - 0.07, mid, ridge), (x1 + 0.07, mid, ridge), (x1 + 0.07, side, wall - 0.075), (x0 - 0.07, side, wall - 0.075)],
               [(0, 1, 2, 3)], timber)
    k.tube((x0 - 0.09, mid, ridge + 0.03), (x1 + 0.09, mid, ridge + 0.03), 0.035, 0.035, tiles, 10)
    for x in (0.46, 0.98, 2.0, 2.44):
        window(k, x, y1, 0.3, 0.16, 0.24, "y", white, glass, paint)
    for y in (0.46, 1.32):
        window(k, x1, y, 0.3, 0.16, 0.24, "x", white, glass, paint)
    window(k, x1, mid - 0.07, 0.8, 0.14, 0.17, "x", white, glass)
    k.box(1.46, 1.72, y1 - 0.01, y1 + 0.025, 0.06, 0.54, timber)
    k.box(1.42, 1.76, y1 - 0.01, y1 + 0.02, 0.05, 0.58, stone)
    k.box(1.4, 1.78, y1, y1 + 0.14, 0, 0.05, stone)
    k.box(0.7, 0.94, 0.62, 0.86, 0.9, 1.5, stone, bevel=0.015)
    k.box(0.67, 0.97, 0.59, 0.89, 1.48, 1.54, stone)
    for x in (0.76, 0.88):
        k.tube((x, 0.74, 1.54), (x, 0.74, 1.64), 0.035, 0.03, tiles, 10)
    k.leaves([(0.28, y1 + 0.02, 0.2 + 0.09 * i, 0.09) for i in range(6)], 700, 0.022, leaf_mats("hedge"), 4)
    k.tube((2.72, y1 + 0.1, 0), (2.72, y1 + 0.1, 0.22), 0.075, 0.075, timber, 16, bevel=0.005)
    from homestead import firewood_side, gutter, life, weathered_wall  # die gebruikt zelf leaf_mats van hier
    weathered_wall(k, x0, x1, y0, y1, wall, "plaster", 5)
    gutter(k, x0 - 0.08, x1 + 0.08, y1 + 0.112, wall - 0.06, y1)
    life(k, y1, [("bench", 0.6), ("pots", 1.2), ("bicycle", 2.0)], 4)
    firewood_side(k, x1, 0.76, 3, 0.44)
    return k


def bridge(length=6, width=2):
    """Houten brug op stenen pijlers, langs de x-as. Het dek is vlak; alleen achteraan
    staat een leuning, want troepen worden altijd over de brug heen getekend."""
    k, rng = Kit("bridge"), random.Random(8)
    decks = [material(f"deck{i}", a, b, scale=5, contrast=0.8, bump=0.6, bump_scale=22, dirt=0.7, dust=0.25) for i, (a, b) in enumerate(
        (((146, 120, 86), (108, 86, 60)), ((130, 108, 80), (96, 78, 56)), ((160, 134, 98), (120, 98, 68))))]
    beam = material("beam", (104, 82, 58), (76, 58, 42), scale=6, bump=0.5, dirt=0.7, streaks=0.4)
    iron = material("bridge_iron", (62, 56, 52), (92, 66, 48), scale=9, metallic=0.4, roughness=0.6)
    stone = [material(f"pier{i}", a, b, scale=6, contrast=0.8, bump=0.8, bump_scale=14, dirt=0.8, dirt_color=(60, 62, 40)) for i, (a, b) in enumerate(
        (((158, 150, 128), (126, 118, 98)), ((140, 132, 112), (112, 104, 86)), ((172, 164, 140), (140, 132, 110))))]
    dark = material("bridge_gap", (30, 26, 22), dirt=0, bump=0)
    # De eerste en laatste cel liggen op de oever; daar steekt niets onder de grond uit.
    # Landhoofden en pijlers van gestapelde steen, met een punt tegen de stroom in.
    for x0, x1 in ((0.75, 1.05), (length - 1.05, length - 0.75)):
        for row in range(3):
            for i in range(int(width / 0.22) + 1):
                y = min(width - 0.05, i * 0.22 + (0.11 if row % 2 else 0) - 0.05)
                k.box(x0 + rng.uniform(0, 0.02), x1, y, y + 0.21, -0.36 + row * 0.11, -0.255 + row * 0.11, rng.choice(stone), bevel=0.02)
        for y0, y1, top in ((-0.12, 0.12, 0.2), (width - 0.12, width + 0.1, 0.09)):
            k.box(x0, x1, y0, y1, -0.4, top - 0.05, rng.choice(stone), bevel=0.02)
            k.box(x0 - 0.02, x1 + 0.02, y0 - 0.02, y1 + 0.02, top - 0.05, top, stone[2], bevel=0.015)
    for x in (length / 3, 2 * length / 3):
        for row in range(3):
            z = -0.45 + row * 0.13
            for i in range(8):
                y = 0.05 + i * (width - 0.1) / 8
                k.box(x - 0.14, x + 0.14, y, y + (width - 0.1) / 8 - 0.008, z, z + 0.122, rng.choice(stone), bevel=0.02)
            k.loft([[(x - 0.14, width - 0.06, h), (x + 0.14, width - 0.06, h), (x, width + 0.18, h)] for h in (z, z + 0.122)], rng.choice(stone), bevel=0.015)
    for y in (0.14, 0.55, width / 2, width - 0.55, width - 0.1):
        k.box(0.9, length - 0.9, y - 0.05, y + 0.05, -0.18, -0.05, beam)
    k.box(0.9, length - 0.9, 0.1, width - 0.1, -0.2, -0.19, dark, bevel=0)
    n = int(length / 0.115)
    for i in range(n):
        x = i * length / n
        a, b = 0.03 + rng.uniform(-0.05, 0.03), width - 0.02 + rng.uniform(-0.05, 0.05)
        if i in (17, 33):  # gerepareerd met een lichtere plank
            mat = decks[2]
        else:
            mat = rng.choice(decks[:2] + decks)
        plank = k.box(x + 0.005, x + length / n - 0.005, a, b, -0.045, rng.uniform(-0.006, 0.006), mat, bevel=0.005)
        plank.rotation_euler.z = rng.uniform(-0.003, 0.003)
        for y in (0.14, 0.55, width - 0.55, width - 0.1):
            k.ball((x + length / n / 2, y, 0.004), 0.007, iron, 0.5, 1)
    # Twee rijstroken van lange planken, waar de wielen lopen.
    for lane in (0.52, width - 0.52):
        for j in range(4):
            y, x = lane - 0.2 + j * 0.1, rng.uniform(-0.6, 0)
            while x < length:
                end = min(length - 0.02, x + rng.uniform(1.1, 1.7))
                if end > 0.05:
                    k.box(max(0.02, x), end - 0.008, y + 0.004, y + 0.096, 0.004, rng.uniform(0.016, 0.024), rng.choice(decks), bevel=0.004)
                x = end + 0.001 if end < length - 0.03 else length
    # Schampbalk vooraan en een leuning met schoren achteraan.
    k.box(0.3, length - 0.3, width - 0.09, width, 0.0, 0.075, beam, bevel=0.012)
    k.box(0.3, length - 0.3, 0.0, 0.08, 0.0, 0.07, beam, bevel=0.012)
    posts = [1.1 + i * (length - 2.2) / 5 for i in range(6)]
    for x in posts:
        k.box(x - 0.03, x + 0.03, 0.0, 0.06, -0.1, 0.33, beam, bevel=0.008)
        k.tube((x, -0.1, -0.06), (x, 0.02, 0.22), 0.018, 0.016, beam, 6)
        k.box(x - 0.035, x + 0.035, width - 0.01, width + 0.015, -0.1, 0.07, iron, bevel=0.004)
    for z in (0.17, 0.3):
        for a, b in zip(posts, posts[1:]):
            if (z, a) == (0.17, posts[2]):
                k.tube((a, 0.03, z), (a + 0.4, 0.06, 0.03), 0.017, 0.015, beam, 6)  # afgebroken ligger
                continue
            k.box(a - 0.03, b + 0.03, 0.012, 0.048, z + rng.uniform(-0.008, 0.008), z + 0.045, beam, bevel=0.006)
    return k


def tuft(seed=1, dry=False, flowers=None):
    k, rng = Kit("tuft"), random.Random(seed)
    colors = [(132, 122, 62), (112, 108, 54)] if dry else [(96, 112, 46), (78, 96, 38)]
    mats = [material(f"grass{int(dry)}{i}", c, dirt=0, bump=0) for i, c in enumerate(colors)]
    for _ in range(46):
        t, r = rng.uniform(0, 6.3), abs(rng.gauss(0, 0.07))
        x, y, h = r * math.cos(t), r * math.sin(t), rng.uniform(0.06, 0.15)
        a, lean = rng.uniform(0, 6.3), rng.uniform(0.01, 0.06)
        dx, dy = 0.007 * math.cos(a), 0.007 * math.sin(a)
        k.poly([(x - dx, y - dy, 0), (x + dx, y + dy, 0), (x + lean * math.cos(t), y + lean * math.sin(t), h)], [(0, 1, 2)], mats[rng.randrange(2)])
    if flowers:
        mat = material(f"flower{flowers}", flowers, dirt=0, bump=0)
        for _ in range(9):
            t, r = rng.uniform(0, 6.3), rng.uniform(0, 0.13)
            k.ball((r * math.cos(t), r * math.sin(t), rng.uniform(0.07, 0.14)), 0.013, mat, 0.6, 1)
    return k


def pebbles(seed=1):
    k, rng = Kit("pebbles"), random.Random(seed)
    stone = material("rock", (138, 124, 100), (92, 82, 68), scale=2.6, contrast=0.8, bump=1.0, bump_scale=12,
                     dirt=0.75, dirt_color=(58, 52, 36), wear=0.3, roughness=0.95)
    for i in range(6):
        k.ball((rng.gauss(0, 0.1), rng.gauss(0, 0.1), 0.01), rng.uniform(0.015, 0.05), stone, rng.uniform(0.5, 0.9), 1)
    return k


def shrub(seed=1):
    k, rng, mats = Kit("shrub"), random.Random(seed), leaf_mats("tree")
    blobs = [(rng.gauss(0, 0.06), rng.gauss(0, 0.06), rng.uniform(0.05, 0.12), rng.uniform(0.06, 0.1)) for _ in range(4)]
    k.leaves(blobs, 420, 0.024, mats, seed)
    return k
