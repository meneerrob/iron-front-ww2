"""Hooiberg (2x2): een stapel hooi tussen vier roeden, onder een rieten kap die
de boer met een windas laat zakken. Hooi en riet bestaan uit losse halmen."""
import math
import random

import bpy

from countryside import paints
from studio import Kit, P, material

C = 1.0
POLE = 0.62


def straws():
    """Kleuren van losse halmen, van vers en licht tot oud en donker."""
    return {
        "hay": [material(f"hay_{i}", color, roughness=1, dirt=0.25, bump=0) for i, color in enumerate(
            ((214, 184, 108), (190, 158, 84), (166, 134, 68), (150, 142, 76)))],
        "reed": [material(f"reed_{i}", color, roughness=1, dirt=0.3, bump=0) for i, color in enumerate(
            ((176, 152, 104), (160, 136, 92), (142, 120, 80), (124, 112, 72)))],
    }


def halms(k, spots, mats, rng, length, width=0.0028, stray=0.28):
    """Platte halmen. Spots zijn (punt, richting, normaal), in cellen met z omhoog."""
    parts = [([], []) for _ in mats]
    for point, along, normal in spots:
        size = length * rng.uniform(0.5, 1.3)
        along = [a + rng.gauss(0, stray) for a in along]
        side = (along[1] * normal[2] - along[2] * normal[1], along[2] * normal[0] - along[0] * normal[2], along[0] * normal[1] - along[1] * normal[0])
        scale = width * rng.uniform(0.7, 1.4) / max(math.hypot(*side), 1e-6)
        side = [s * scale for s in side]
        lift = rng.uniform(0.004, 0.03)
        end = [p + a * size + n * lift for p, a, n in zip(point, along, normal)]
        points, faces = parts[min(rng.randrange(len(mats) + 1), len(mats) - 1)]
        n = len(points)
        points += [P(*(p - s for p, s in zip(point, side))), P(*(p + s for p, s in zip(point, side))),
                   P(*(e + s for e, s in zip(end, side))), P(*(e - s for e, s in zip(end, side)))]
        faces.append((n, n + 1, n + 2, n + 3))
    for (points, faces), mat in zip(parts, mats):
        mesh = bpy.data.meshes.new("halms")
        mesh.from_pydata(points, [], faces)
        k.add(mesh, mat)


def bulge(t, z):
    """Straal van de stapel: een afgerond vierkant, onderin uitgezakt, met laagjes."""
    square = (abs(math.cos(t)) ** 3.2 + abs(math.sin(t)) ** 3.2) ** (-1 / 3.2)
    swell = 0.53 + 0.07 * math.sin(math.pi * min(1, z / 0.95 + 0.12))
    layers = 0.012 * math.sin(z * 58 + 1.5 * math.sin(t * 2)) + 0.012 * math.sin(t * 5 + z * 9)
    return square * swell + layers


def stack(k, m, colors, rng):
    """Het hooi, met vooraan een hap die er al is uitgestoken."""
    rings = []
    for i in range(27):
        z = i * 0.04
        rings.append([(C + bulge(t, z) * math.cos(t), C + bulge(t, z) * math.sin(t), z) for t in (2 * math.pi * j / 72 for j in range(72))])
    k.loft(rings, m["hay"], smooth=True)
    spots = []
    for _ in range(17000):
        t, z = rng.uniform(-0.9, 2.5), rng.uniform(0.02, 1.05)
        r, normal = bulge(t, z), (math.cos(t), math.sin(t), 0.15)
        turn = rng.gauss(0, 0.9)
        along = (-math.sin(t) * math.sin(turn), math.cos(t) * math.sin(turn), -abs(math.cos(turn)) * 0.8)
        spots.append(((C + r * normal[0], C + r * normal[1], z), along, normal))
    halms(k, spots, colors["hay"], rng, 0.075)


def cut(k, m, colors, rng):
    """Twee recht afgestoken treden aan de voorkant, waar het hooi wordt weggehaald."""
    for x0, x1, y1, z in ((0.62, 1.3, 1.78, 0.2), (0.7, 1.24, 1.69, 0.42)):
        k.box(x0, x1, 1.4, y1, 0, z, m["hay"], bevel=0.03)
        spots = [((rng.uniform(x0, x1), rng.uniform(1.5, y1), z), (rng.gauss(0, 1), rng.gauss(0, 1), 0), (0, 0, 1)) for _ in range(1300)]
        spots += [((rng.uniform(x0, x1), y1, rng.uniform(0.02, z)), (rng.gauss(0, 0.7), 0, -0.6), (0, 1, 0)) for _ in range(1300)]
        halms(k, spots, colors["hay"], rng, 0.05)


def heap(k, m, colors, rng, x, y, rx, ry, height, count=2200):
    """Losse hoop hooi op de grond."""
    k.ball((x, y, 0), (rx, ry), m["hay"], height / min(rx, ry), 4)
    spots = []
    for _ in range(count):
        t, f = rng.uniform(0, 6.3), math.sqrt(rng.random()) * 1.12
        z = height * math.sqrt(max(0, 1 - f * f)) + 0.004
        spots.append(((x + rx * f * math.cos(t), y + ry * f * math.sin(t), z), (math.cos(t) + rng.gauss(0, 0.7), math.sin(t) + rng.gauss(0, 0.7), -0.25 * f), (0, 0, 1)))
    halms(k, spots, colors["hay"], rng, 0.055)


def cap(k, m, colors, rng, low=1.0, top=1.62, half=0.86):
    """Vierkante rieten kap in lagen; de onderrand van elke laag is rafelig."""
    tiers = 6
    slope = (top - low) / half
    ring = lambda r, z: [(C + sx * r, C + sy * r, z) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    # Houten raam onder de kap.
    for at in (-POLE, POLE):
        k.box(C - 0.8, C + 0.8, C + at - 0.03, C + at + 0.03, low - 0.05, low + 0.02, m["timber"])
        k.box(C + at - 0.03, C + at + 0.03, C - 0.8, C + 0.8, low - 0.07, low, m["timber"])
    spots = []
    for i in range(tiers):
        outer, inner = half * (1 - i / tiers), half * (1 - (i + 1.35) / tiers)
        inner = max(inner, 0.03)
        z0, z1 = low + (half - outer) * slope, low + (half - inner) * slope
        thick = 0.085 if i == 0 else 0.065
        k.loft([ring(outer - 0.02, z0 - 0.01), ring(outer + 0.012, z0 + thick * 0.55), ring(outer - 0.02, z0 + thick), ring(inner, z1 + thick * 0.8)], m["thatch"], bevel=0.018)
        for sx, sy in ((1, 0), (0, 1)):  # alleen de twee zichtbare kanten
            for _ in range(int(5200 * outer / half / 1.6) + 120):
                f = rng.random() ** 1.5
                r = outer + (inner - outer) * f
                a = rng.uniform(-r, r)
                z = z0 + thick + (z1 - z0) * f + 0.002
                spots.append(((C + (r if sx else a), C + (r if sy else a), z), (sx * 0.8, sy * 0.8, -0.8 * slope), (sx * slope, sy * slope, 1)))
            for _ in range(int(1500 * outer / half)):  # franje
                a = rng.uniform(-outer, outer)
                z = z0 + rng.uniform(0.1, 1) * thick
                spots.append(((C + (outer if sx else a), C + (outer if sy else a), z), (sx * 0.35, sy * 0.35, -0.9), (sx, sy, 0)))
    halms(k, spots, colors["reed"], rng, 0.08, 0.0026, 0.07)
    # Dichte hoekkepers van stro, vastgezet met houten spelden, en een gebonden top.
    for sx, sy in ((1, 1), (1, -1), (-1, 1)):
        at = lambda f, up: (C + sx * half * (1 - f), C + sy * half * (1 - f), low + (top - low) * f + up)
        k.tube(at(0.02, 0.07), at(0.95, 0.06), 0.04, 0.03, m["ridge"], 10)
        for f in (0.12, 0.27, 0.42, 0.57, 0.72):
            k.tube(at(f, 0.065), at(f + 0.022, 0.065), 0.048, 0.048, m["timber"], 10)
    k.tube((C, C, top - 0.05), (C, C, top + 0.1), 0.1, 0.055, m["ridge"], 14)
    k.tube((C, C, top + 0.045), (C, C, top + 0.065), 0.082, 0.078, m["timber"], 14)
    k.tube((C, C, top + 0.1), (C, C, top + 0.17), 0.014, 0.008, m["timber"], 8)


def poles(k, m):
    """Vier roeden met gaten; een ijzeren pen houdt de kap op hoogte."""
    iron = material("pin", (62, 58, 54), metallic=0.6, roughness=0.5)
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = C + sx * POLE, C + sy * POLE
            k.box(x - 0.036, x + 0.036, y - 0.036, y + 0.036, 0, 1.72, m["timber"], bevel=0.008)
            k.box(x - 0.075, x + 0.075, y - 0.075, y + 0.075, 0, 0.06, m["stone"], bevel=0.014)
            for i in range(10):
                z = 0.24 + i * 0.15
                k.tube((x, y, z), (x + 0.038, y, z), 0.009, 0.009, m["char"], 8)
                k.tube((x, y, z), (x, y + 0.038, z), 0.009, 0.009, m["char"], 8)
            k.tube((x - 0.07, y, 0.93), (x + 0.07, y, 0.93), 0.011, 0.011, iron, 8)
    # Windas met touw aan de voorste roede.
    x, y = C + POLE, C + POLE
    k.tube((x - 0.1, y + 0.07, 0.36), (x + 0.1, y + 0.07, 0.36), 0.036, 0.036, m["timber"], 12)
    k.tube((x - 0.055, y + 0.07, 0.36), (x + 0.055, y + 0.07, 0.36), 0.044, 0.044, m["ridge"], 12)
    k.tube((x + 0.1, y + 0.07, 0.36), (x + 0.1, y + 0.07, 0.26), 0.009, 0.009, iron, 6)
    k.tube((x, y + 0.1, 0.36), (x, y + 0.05, 0.96), 0.007, 0.007, m["ridge"], 6)


def ladder(k, m, foot, head, width=0.17, rungs=9):
    for side in (-0.5, 0.5):
        k.tube((foot[0], foot[1] + side * width, foot[2]), (head[0], head[1] + side * width, head[2]), 0.013, 0.012, m["timber"], 8)
    for i in range(1, rungs + 1):
        f = i / (rungs + 1)
        x, y, z = (a + (b - a) * f for a, b in zip(foot, head))
        k.tube((x, y - width / 2, z), (x, y + width / 2, z), 0.008, 0.008, m["timber"], 6)


def fork(k, m, foot, head):
    """Hooivork, met de tanden omhoog."""
    k.tube(foot, head, 0.009, 0.009, m["timber"], 6)
    iron = material("pin", (62, 58, 54), metallic=0.6, roughness=0.5)
    x, y, z = head
    k.tube((x - 0.035, y, z), (x + 0.035, y, z), 0.006, 0.006, iron, 6)
    for d in (-0.035, 0, 0.035):
        k.tube((x + d, y, z), (x + d, y - 0.015, z + 0.11), 0.005, 0.003, iron, 6)


def barrow(k, m, colors, rng, x, y):
    """Kruiwagen met hooi, langs x."""
    k.box(x, x + 0.3, y - 0.1, y + 0.1, 0.1, 0.125, m["timber"], bevel=0.004)
    for side in (-0.1, 0.1):
        k.box(x, x + 0.3, y + side - 0.008, y + side + 0.008, 0.12, 0.2, m["blue"], bevel=0.003)
        k.tube((x + 0.36, y + side * 0.5, 0.07), (x - 0.2, y + side, 0.15), 0.01, 0.01, m["timber"], 6)
        k.tube((x + 0.04, y + side * 0.8, 0.11), (x + 0.02, y + side * 0.9, 0), 0.01, 0.01, m["timber"], 6)
    k.tube((x + 0.38, y - 0.014, 0.075), (x + 0.38, y + 0.014, 0.075), 0.075, 0.075, m["timber"], 18)
    k.ball((x + 0.15, y, 0.16), (0.14, 0.09), m["hay"], 1.0, 3)
    spots = [((x + 0.15 + rng.gauss(0, 0.07), y + rng.gauss(0, 0.045), 0.22), (rng.gauss(0, 1), rng.gauss(0, 1), -0.2), (0, 0, 1)) for _ in range(500)]
    halms(k, spots, colors["hay"], rng, 0.05)


def hen(k, x, y, turn, color):
    body = material(f"hen_{color[0]}", color, roughness=1, bump=0.3)
    comb, beak = material("comb", (168, 46, 36), bump=0), material("beak", (204, 158, 70), bump=0)
    dx, dy = math.cos(turn), math.sin(turn)
    k.ball((x, y, 0.062), (0.044, 0.044), body, 0.85, 3)
    k.ball((x - dx * 0.04, y - dy * 0.04, 0.085), 0.024, body, 1.2, 2)
    k.tube((x + dx * 0.028, y + dy * 0.028, 0.07), (x + dx * 0.046, y + dy * 0.046, 0.118), 0.02, 0.014, body, 8)
    k.ball((x + dx * 0.048, y + dy * 0.048, 0.122), 0.017, body, 1.0, 2)
    k.ball((x + dx * 0.046, y + dy * 0.046, 0.14), 0.009, comb, 1.0, 2)
    k.tube((x + dx * 0.06, y + dy * 0.06, 0.12), (x + dx * 0.078, y + dy * 0.078, 0.116), 0.006, 0.002, beak, 6)
    for side in (-0.014, 0.014):
        k.tube((x - dy * side, y + dx * side, 0.03), (x - dy * side, y + dx * side, 0), 0.004, 0.004, beak, 5)


def hayrick():
    k, m, colors, rng = Kit("hayrick"), paints(), straws(), random.Random(12)
    stack(k, m, colors, rng)
    cut(k, m, colors, rng)
    cap(k, m, colors, rng)
    poles(k, m)
    ladder(k, m, (1.88, 1.18, 0), (1.62, 1.18, 0.98))
    fork(k, m, (0.52, 1.86, 0), (0.5, 1.68, 0.6))
    heap(k, m, colors, rng, 1.36, 1.8, 0.2, 0.13, 0.12)
    barrow(k, m, colors, rng, 1.5, 1.93)
    for x, y, turn, color in ((0.86, 1.92, 0.4, (150, 84, 44)), (1.03, 1.97, 2.6, (206, 196, 176)), (1.93, 0.72, 1.9, (150, 84, 44))):
        hen(k, x, y, turn, color)
    # Verwaaide halmen op het erf.
    spots = [((rng.uniform(0.3, 2.0), rng.uniform(0.3, 2.0), 0.004), (rng.gauss(0, 1), rng.gauss(0, 1), 0), (0, 0, 1)) for _ in range(1100)]
    halms(k, spots, colors["hay"], rng, 0.045)
    return k
