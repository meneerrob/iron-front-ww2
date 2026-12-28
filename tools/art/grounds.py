"""Landschap dat uit de grond komt: loopgraven en steengroeve. Maten in cellen."""
import math
import random
import sys
from pathlib import Path

import bpy
import numpy as np

from battle import scatter
from harbour import lattice
from scenery import boulder
from studio import Kit, material
from waterside import paints

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "maps"))
import hills
import trenches


def soil(name, tones, edge=(92, 98, 50)):
    """Aarde waarvan de rand via de kleurlaag "mix" uitdooft (groen is de dekking)."""
    mat = material(name, *tones, scale=5, contrast=0.8, bump=0.9, bump_scale=26, dirt=0.7)
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    if "mix" not in nodes:
        data = nodes.new("ShaderNodeAttribute")
        data.name = data.attribute_name = "mix"
        split = nodes.new("ShaderNodeSeparateColor")
        links.new(data.outputs["Color"], split.inputs["Color"])
        links.new(split.outputs["Green"], nodes["Principled BSDF"].inputs["Alpha"])
    return mat


def surface(k, x, y, z, alpha, mat):
    """Hoogteveld als één vlak; wat helemaal doorzichtig is, valt weg."""
    keep = alpha > 0
    number = np.arange(x.size).reshape(x.shape)
    full = keep[:-1, :-1] | keep[1:, :-1] | keep[:-1, 1:] | keep[1:, 1:]
    quads = np.stack([number[:-1, :-1], number[:-1, 1:], number[1:, 1:], number[1:, :-1]], -1)[full]
    mesh = bpy.data.meshes.new("soil")
    mesh.from_pydata(np.stack([x, -y, z], -1).reshape(-1, 3).tolist(), [], quads[:, ::-1].tolist())
    colors = mesh.color_attributes.new("mix", "FLOAT_COLOR", "POINT")
    colors.data.foreach_set("color", np.stack([alpha * 0, alpha, alpha * 0, alpha * 0 + 1], -1).astype(np.float32).ravel())
    return k.add(mesh, mat, smooth=True)


def ramp(value, low, high):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def trench(name="trench_1"):
    """Loopgraaf met hoeken: beschoeiing, loopplanken, zandzakken en uitgegraven aarde."""
    k, m, rng = Kit("trench"), paints(), random.Random(4)
    (w, h), line = trenches.TRENCHES[name]
    xs, ys = np.arange(-0.5, w + 0.5, 0.035), np.arange(-0.5, h + 0.5, 0.035)
    x, y = np.meshgrid(xs, ys)
    points = [(a + 0.5, b + 0.5) for a, b in line]
    d = np.full(x.shape, 99.0)
    for (a, b), (c, e) in zip(points, points[1:]):
        t = np.clip(((x - a) * (c - a) + (y - b) * (e - b)) / ((c - a) ** 2 + (e - b) ** 2), 0, 1)
        d = np.minimum(d, np.hypot(x - a - t * (c - a), y - b - t * (e - b)))
    noise = hills.ripple(x, y, 5, 1.6) * 0.09 + hills.ripple(x, y, 6, 0.5) * 0.04
    deep = 0.34
    out = d + noise
    z = -deep * (1 - ramp(d + noise * 0.25, 0.27, 0.36)) + 0.15 * ramp(out, 0.33, 0.46) * (1 - ramp(out, 0.5, 0.92)) + 0.02 * noise
    alpha = 1 - ramp(d + noise * 2.2, 0.74, 1.02)
    surface(k, x, y, z, alpha, soil("trench_soil", ((112, 88, 60), (84, 66, 46))))
    sack = material("sandbag", (170, 150, 108), (140, 122, 86), scale=8, bump=0.6, bump_scale=30, dirt=0.8)
    for n, ((a, b), (c, e)) in enumerate(zip(points, points[1:])):
        length = math.dist((a, b), (c, e))
        ux, uy = (c - a) / length, (e - b) / length
        # Loopplanken op de bodem.
        for i in range(int(length / 0.13)):
            t = i * 0.13 + 0.03
            px, py = a + ux * t, b + uy * t
            k.box(*sorted((px - uy * 0.17, px + uy * 0.17 + ux * 0.09)), *sorted((py - ux * 0.17, py + ux * 0.17 + uy * 0.09)), -deep + 0.01, -deep + 0.035, m["timber"], bevel=0.003)
        # Beschoeiing langs de twee zichtbare wanden, die van de kijker af liggen.
        side = (-uy, ux) if (-uy + ux) < 0 else (uy, -ux)
        t = 0.32
        while t < length - 0.3:
            px, py = a + ux * t + side[0] * 0.3, b + uy * t + side[1] * 0.3
            top = 0.05 + rng.uniform(-0.03, 0.03)
            wide = 0.1
            k.box(*sorted((px - abs(side[0]) * 0.012, px + ux * wide + abs(side[0]) * 0.012)), *sorted((py - abs(side[1]) * 0.012, py + uy * wide + abs(side[1]) * 0.012)), -deep, top, m["timber" if rng.random() < 0.7 else "beam"], bevel=0.004)
            if int(t * 10) % 7 == 0:
                k.tube((px - side[0] * 0.03, py - side[1] * 0.03, -deep), (px - side[0] * 0.03, py - side[1] * 0.03, 0.14), 0.02, 0.018, m["beam"], 6)
            t += wide + 0.008
        # Zandzakken aan de voorkant, met gaten.
        for s in (1, -1):
            t = 0.4
            while t < length - 0.35:
                if rng.random() < (0.84 if s > 0 else 0.3):
                    for layer in range(1 + (rng.random() < 0.6)):
                        px, py = (a + ux * t + side[0] * s * 0.45, b + uy * t + side[1] * s * 0.45)
                        k.ball((px, py, 0.17 + layer * 0.07), (0.085, 0.055) if abs(ux) > 0.5 else (0.055, 0.085), sack, 0.75, 2)
                t += 0.145
    # Ladder, kisten en los puin.
    (a, b), (c, e) = points[0], points[1]
    k.box(a + 0.7, a + 0.92, b - 0.2, b - 0.04, -deep + 0.03, -deep + 0.17, m["timber"], bevel=0.005)
    for _ in range(60):
        (a, b), (c, e) = rng.choice(list(zip(points, points[1:])))
        t, off = rng.random(), rng.choice((-1, 1)) * rng.uniform(0.5, 0.9)
        k.ball((a + (c - a) * t + (off if a == c else 0), b + (e - b) * t + (off if b == e else 0), 0.04), rng.uniform(0.015, 0.04), m["clay"], 0.7, 1)
    return k


def quarry(name="quarry"):
    """Afgegraven rotswand in treden, met verse breukvlakken en gras bovenop (langs x)."""
    k, m, rng = Kit("quarry"), paints(), random.Random(3)
    w, h = 10, 3
    pale = soil("quarry_rock", ((206, 194, 166), (172, 158, 130)))
    grass = soil("quarry_turf", ((98, 106, 48), (118, 112, 58)))
    step = 0.04
    xs, ys = np.arange(-0.3, w + 0.3, step), np.arange(-0.3, h + 0.3, step)
    x, y = np.meshgrid(xs, ys)
    # Elke tree springt met rechte blokken heen en weer: zo breekt kalksteen af.
    def edge(at, seed):
        jag = np.random.default_rng(seed).uniform(-0.2, 0.2, 40)
        return at + jag[np.clip(((x + 1) / 0.42).astype(int), 0, 39)] + 0.05 * hills.ripple(x, y, seed, 0.6)
    ends = ramp(np.minimum(x, w - x) + 0.1 * hills.ripple(x, y, 8, 0.8), 0.0, 1.1)
    z = np.zeros(x.shape)
    for at, high, seed in ((2.55, 0.5, 1), (1.75, 0.62, 2), (0.95, 0.58, 3)):
        z += high * ramp(edge(at, seed) - y, 0.0, 0.09) * ramp(ends, 0.12 * seed, 0.12 * seed + 0.2)
    blocks = np.random.default_rng(9).uniform(-1, 1, (90, 90))
    z += 0.035 * blocks[(y / 0.3).astype(int) % 90, ((x + (y / 0.3).astype(int) * 0.13) / 0.34).astype(int) % 90] * (z > 0.05)
    z *= ramp(y, -0.25, 0.35)
    slope = np.hypot(*np.gradient(z, step))
    alpha = np.clip(1 - ramp(y - edge(2.55, 1), 0.15, 0.55), 0, 1) * ramp(np.minimum(x, w - x), -0.25, 0.25) * ramp(y, -0.28, 0.1)
    green = (y < edge(0.95, 3) - 0.16) & (slope < 1.2)
    surface(k, x, y, z, alpha, pale)
    surface(k, x, y, z + 0.012, alpha * ramp((edge(0.95, 3) - 0.1 - y) + 0.12 * hills.ripple(x, y, 12, 0.7), 0.0, 0.1), grass)
    # Boorgaten in de wand en losse blokken aan de voet.
    height = lambda a, b: z[min(int((b + 0.3) / step), len(ys) - 1), min(int((a + 0.3) / step), len(xs) - 1)]
    stone = material("quarry_block", (204, 192, 164), (176, 162, 134), scale=7, bump=0.6, bump_scale=18, dirt=0.6)
    for _ in range(80):
        a, b = rng.uniform(0.4, w - 0.4), rng.uniform(1.0, 2.95)
        boulder(k, (a, b, height(a, b) + 0.03), rng.choice((0.05, 0.07, 0.1, 0.15)), stone, rng)
    for _ in range(7):
        a, b = rng.uniform(0.8, w - 1.0), rng.uniform(2.45, 2.75)
        k.box(a, a + rng.uniform(0.2, 0.36), b, b + 0.2, 0, rng.uniform(0.14, 0.24), stone, bevel=0.012)
    return k


def stone_blocks():
    """Gezaagde blokken kalksteen, klaar voor vervoer (2x1)."""
    k, m, rng = Kit("stone_blocks"), paints(), random.Random(5)
    stone = material("quarry_block", (204, 192, 164), (176, 162, 134), scale=7, bump=0.6, bump_scale=18, dirt=0.6)
    for x, y, z in ((0.15, 0.2, 0), (0.62, 0.22, 0), (1.12, 0.18, 0), (0.34, 0.24, 0.3), (0.86, 0.22, 0.3), (1.5, 0.4, 0)):
        k.box(x, x + 0.42, y, y + 0.44, z, z + 0.28, stone, bevel=0.012)
        for i in range(4):
            k.box(x + 0.04 + i * 0.1, x + 0.055 + i * 0.1, y + 0.438, y + 0.443, z + 0.2, z + 0.28, m["stone"], bevel=0)
    return k


def derrick():
    """Houten hijsmast van de steengroeve met een blok in de strop (2x2)."""
    k, m = Kit("derrick"), paints()
    stone = material("quarry_block", (204, 192, 164), (176, 162, 134), scale=7, bump=0.6, bump_scale=18, dirt=0.6)
    k.tube((0.6, 0.6, 0), (0.6, 0.6, 2.1), 0.06, 0.045, m["timber"], 10)
    k.tube((0.66, 0.66, 0.35), (1.55, 1.55, 1.75), 0.045, 0.035, m["timber"], 8)
    for a in ((0.1, 0.6, 0), (0.6, 0.1, 0)):
        k.tube((0.6, 0.6, 1.9), a, 0.035, 0.035, m["timber"], 7)
    for y in (0.0, 0.03):
        k.tube((0.6 + y, 0.6, 2.08), (1.55 + y, 1.55, 1.74), 0.006, 0.006, m["cable"], 4)
    k.tube((1.55, 1.55, 1.74), (1.55, 1.55, 0.8), 0.007, 0.007, m["cable"], 4)
    k.box(1.36, 1.74, 1.4, 1.7, 0.4, 0.66, stone, bevel=0.012)
    for dx, dy in ((-0.18, -0.13), (0.18, -0.13), (0.18, 0.13), (-0.18, 0.13)):
        k.tube((1.55, 1.55, 0.82), (1.55 + dx, 1.55 + dy, 0.66), 0.006, 0.006, m["cable"], 4)
    k.box(0.3, 0.9, 0.86, 1.2, 0.05, 0.12, m["beam"], bevel=0.005)
    k.tube((0.32, 1.03, 0.26), (0.88, 1.03, 0.26), 0.085, 0.085, m["iron"], 14)
    for x in (0.34, 0.86):
        k.box(x - 0.025, x + 0.025, 0.92, 1.14, 0.1, 0.32, m["iron"], bevel=0.004)
        k.tube((x, 1.03, 0.26), (x, 1.2, 0.4), 0.012, 0.012, m["iron"], 6)
    return k
