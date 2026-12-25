"""Normandië 1944: natuursteen, vakwerk, strandversperringen en de landingsboot. Maten in cellen."""
import math
import random

from countryside import chimney, door, paints, thatched, tiled
from hay import heap, straws
from homestead import firewood_side, ivy, life, weathered_wall
from scenery import leaf_mats, window
from studio import Kit, material
from mathutils import noise
from village import hipped, row_of_windows


def mats():
    m = paints()
    m |= {
        "lime": material("limestone", (198, 184, 152), (174, 158, 124), scale=11, contrast=0.45, dirt=0.8, bump=0.8, bump_scale=22),
        "quoin": material("quoin", (216, 206, 180), (196, 184, 156), scale=9, dirt=0.5, bump=0.4),
        "beam": material("beam", (78, 58, 42), (58, 42, 32), scale=9, dirt=0.4, bump=0.5, bump_scale=30),
        "cream": material("cream", (216, 202, 168), (194, 178, 142), scale=2.4, contrast=0.6, dirt=0.8, bump=0.4, bump_scale=14),
        "concrete": material("concrete", (156, 152, 142), (126, 122, 112), scale=5, contrast=0.8, dirt=0.9, bump=0.5, bump_scale=18, wear=0.2),
        "iron": material("rusty", (96, 72, 58), (72, 54, 46), scale=8, metallic=0.3, roughness=0.7, dirt=0.5),
        "faded": material("faded_red", (132, 62, 52), (112, 52, 44), scale=6, wear=0.4),
    }
    return m


SHUTTERS = ("blue", "green", "faded", "white")


def stone_walls(k, x0, x1, y0, y1, wall, ridge, m, mat="lime"):
    """Muren van kalksteen met lichtere hoekblokken."""
    k.box(x0 - 0.02, x1 + 0.02, y0 - 0.02, y1 + 0.02, 0, 0.08, m["stone"])
    k.box(x0, x1, y0, y1, 0.06, wall, m[mat], bevel=0.006)
    if ridge:
        mid = (y0 + y1) / 2
        k.loft([[(x, y0, wall - 0.01), (x, y1, wall - 0.01), (x, mid, ridge - 0.02)] for x in (x0, x1)], m[mat])
    weathered_wall(k, x0, x1, y0, y1, wall, "lime" if mat == "lime" else "plaster", int(x0 * 41 + x1 * 17 + wall * 29))
    if mat != "lime":
        return
    for x, y in ((x0, y1), (x1, y1), (x1, y0)):
        z, i = 0.08, 0
        while z < wall - 0.05:
            a, b = ((0.12, 0.07), (0.07, 0.12))[i % 2]
            sx = -1 if x == x1 else 1
            sy = -1 if y == y1 else 1
            k.box(min(x - sx * 0.012, x + sx * a), max(x - sx * 0.012, x + sx * a), min(y - sy * 0.012, y + sy * b), max(y - sy * 0.012, y + sy * b),
                  z, z + 0.075, m["quoin"], bevel=0.005)
            z, i = z + 0.085, i + 1


def dormer(k, m, x, y1, z, roof, paint=None):
    """Stenen dakkapel boven de voorgevel."""
    k.box(x - 0.13, x + 0.13, y1 - 0.3, y1 + 0.005, z - 0.06, z + 0.26, m["quoin"])
    k.loft([[(x - 0.15, y, z + 0.26), (x + 0.15, y, z + 0.26), (x, y, z + 0.42)] for y in (y1 - 0.34, y1 + 0.01)], m["quoin"])
    for side in (-1, 1):
        k.poly([(x, y1 - 0.4, z + 0.45), (x, y1 + 0.04, z + 0.45), (x + side * 0.19, y1 + 0.04, z + 0.24), (x + side * 0.19, y1 - 0.4, z + 0.24)], [(0, 1, 2, 3)], roof)
    window(k, x - 0.075, y1 + 0.005, z, 0.15, 0.2, "y", m["white"], m["glass"], paint)


def stone_house(style=0):
    """Dorpshuis van kalksteen met luiken en leien (2x2)."""
    k, m = Kit("stonehouse"), mats()
    roof = m[("slate", "red", "slate")[style]]
    paint = m[SHUTTERS[style]]
    x0, x1, y0, y1, wall, ridge = 0.2, 1.8, 0.28, 1.62, 0.92, 1.62
    stone_walls(k, x0, x1, y0, y1, wall, ridge, m)
    tiled(k, x0, x1, y0, y1, wall, ridge, roof, m, 0.06)
    row_of_windows(k, m, (0.34, 1.42), y1, 0.16, 0.2, 0.28, "y", paint)
    row_of_windows(k, m, (0.34, 0.88, 1.42), y1, 0.56, 0.18, 0.24, "y", paint)
    door(k, 0.88, 1.1, 0.44, "y", y1, paint, m)
    k.box(0.82, 1.16, y1 + 0.01, y1 + 0.13, 0, 0.04, m["stone"])
    if style != 1:
        dormer(k, m, 1.0, y1, wall + 0.02, roof, paint)
    row_of_windows(k, m, (0.5, 1.14), x1, 0.56, 0.18, 0.24, "x", paint)
    row_of_windows(k, m, (0.82,), x1, 0.14, 0.2, 0.28, "x", paint)
    for x in (x0 + 0.1, x1 - 0.1):
        chimney(k, x, 0.95, ridge - 0.18, ridge + 0.26, m, 0.09)
    life(k, y1, ([("bench", 0.38), ("pots", 1.3)], [("bicycle", 0.34), ("wood", 1.26)], [("crates", 0.4), ("pots", 1.34)])[style], style + 5)
    ivy(k, x0 + 0.1 if style else x1 - 0.1, y1, 0.88, 0.32, style + 21)
    return k


def stone_farm(style=0):
    """Langgerekte Normandische hoeve met dakkapellen (4x2)."""
    k, m = Kit("stonefarm"), mats()
    paint = m[SHUTTERS[style]]
    x0, x1, y0, y1, wall, ridge = 0.2, 3.8, 0.26, 1.6, 0.7, 1.44
    stone_walls(k, x0, x1, y0, y1, wall, ridge if style else 0, m)
    if style:
        tiled(k, x0, x1, y0, y1, wall, ridge, m["slate"], m, 0.07)
        for x in (0.7, 2.0, 3.3):
            dormer(k, m, x, y1, wall + 0.02, m["slate"], paint)
    else:
        thatched(k, x0, x1, y0, y1, wall, ridge, m, 0.45, 0.13)
    row_of_windows(k, m, (0.38, 0.86, 1.94, 3.2), y1, 0.18, 0.2, 0.28, "y", paint)
    door(k, 1.42, 1.66, 0.46, "y", y1, paint, m)
    door(k, 2.5, 2.96, 0.5, "y", y1, m["timber"], m)
    row_of_windows(k, m, (0.56, 1.08), x1, 0.18, 0.2, 0.28, "x", paint)
    for x in (1.2, 3.1):
        chimney(k, x, 0.93, ridge - 0.2, ridge + 0.26, m, 0.1)
    k.box(0.3, 3.7, y1 + 0.02, y1 + 0.2, 0, 0.016, m["yard"], bevel=0)
    for x in (2.2, 3.05):
        k.tube((x, y1 + 0.1, 0), (x, y1 + 0.1, 0.17), 0.06, 0.06, m["timber"], 14, bevel=0.004)
    life(k, y1, [("trough", 0.32), ("bench", 1.0), ("churns", 1.76), ("wheel", 3.3)], style + 4)
    firewood_side(k, x1, 0.4, 6, 0.46)
    ivy(k, 2.36, y1, 0.66, 0.24, style + 14)
    return k


def half_timbered(style=0):
    """Vakwerkhuis met verdieping (3x2)."""
    k, m = Kit("timbered"), mats()
    paint = m[("green", "faded")[style]]
    x0, x1, y0, y1, wall, ridge = 0.2, 2.76, 0.28, 1.58, 0.96, 1.64
    stone_walls(k, x0, x1, y0, y1, wall, ridge, m, "cream")
    k.box(x0 - 0.015, x1 + 0.015, y0 - 0.015, y1 + 0.015, 0.06, 0.18, m["lime"])
    t = 0.02

    def beam_y(xa, za, xb, zb):
        k.tube((xa, y1 + 0.004, za), (xb, y1 + 0.004, zb), t, t, m["beam"], 4)

    def beam_x(ya, za, yb, zb):
        k.tube((x1 + 0.004, ya, za), (x1 + 0.004, yb, zb), t, t, m["beam"], 4)
    for z in (0.18, 0.53, 0.58, wall - 0.02):
        beam_y(x0, z, x1, z)
        beam_x(y0, z, y1, z)
    for i in range(14):
        x = x0 + (x1 - x0) * i / 13
        beam_y(x, 0.18, x, wall)
    for i in range(8):
        y = y0 + (y1 - y0) * i / 7
        beam_x(y, 0.18, y, wall)
    for a, b in ((0, 2), (13, 11), (6, 4), (7, 9)):
        xa, xb = (x0 + (x1 - x0) * n / 13 for n in (a, b))
        beam_y(xa, 0.58, xb, wall)
    mid = (y0 + y1) / 2
    beam_x(mid, wall, mid, ridge - 0.05)
    beam_x(y0 + 0.3, wall + 0.3, y1 - 0.3, wall + 0.3)
    for s in (-1, 1):
        beam_x(mid + s * 0.42, wall, mid, ridge - 0.12)
    tiled(k, x0, x1, y0, y1, wall, ridge, m["red" if style else "slate"], m, 0.1)
    row_of_windows(k, m, (0.44, 1.06, 1.92, 2.34), y1 + 0.02, 0.62, 0.17, 0.24, "y", paint)
    row_of_windows(k, m, (0.44, 1.92, 2.34), y1 + 0.02, 0.22, 0.17, 0.25, "y", paint)
    door(k, 1.36, 1.58, 0.46, "y", y1 + 0.02, paint, m)
    row_of_windows(k, m, (0.5, 1.14), x1 + 0.02, 0.62, 0.17, 0.24, "x", paint)
    row_of_windows(k, m, (0.82,), x1 + 0.02, 0.22, 0.18, 0.25, "x", paint)
    for x in (0.6, 2.3):
        chimney(k, x, mid - 0.1, ridge - 0.3, ridge + 0.22, m, 0.09)
    life(k, y1, [("bench", 0.92), ("bicycle", 1.72), ("pots", 2.42)], style + 6)
    firewood_side(k, x1, 0.36, 5, 0.42)
    return k


def stone_barn():
    """Grote natuurstenen schuur met rieten dak (3x2)."""
    k, m = Kit("stonebarn"), mats()
    x0, x1, y0, y1, wall, ridge = 0.2, 2.8, 0.24, 1.66, 0.64, 1.42
    stone_walls(k, x0, x1, y0, y1, wall, 0, m)
    thatched(k, x0, x1, y0, y1, wall, ridge, m, 0.4, 0.12)
    k.box(1.12, 1.8, y1 - 0.2, y1 + 0.03, 0, 0.72, m["quoin"])
    k.box(1.18, 1.74, y1, y1 + 0.04, 0.02, 0.64, m["timber"], bevel=0.004)
    k.box(1.45, 1.47, y1 + 0.03, y1 + 0.05, 0.02, 0.64, m["char"], bevel=0.001)
    row_of_windows(k, m, (0.5, 2.24), y1, 0.3, 0.14, 0.14, "y")
    door(k, 0.76, 1.08, 0.46, "x", x1, m["timber"], m)
    heap(k, m["hay"], straws(), random.Random(5), 0.75, y1 + 0.17, 0.32, 0.17, 0.15, 2400)
    life(k, y1, [("sacks", 1.9), ("tools", 2.44)], 7)
    ivy(k, x1, y0 + 0.2, 0.62, 0.32, 17, "x")
    return k


def dovecote():
    """Ronde duiventoren van een oude hoeve (2x2)."""
    k, m = Kit("dovecote"), mats()
    c = 1.0

    def ring(r, z, n=20):
        return [(c + r * math.cos(2 * math.pi * i / n), c + r * math.sin(2 * math.pi * i / n), z) for i in range(n)]
    k.loft([ring(0.62, 0), ring(0.6, 0.1)], m["stone"])
    k.loft([ring(0.58, 0.1), ring(0.56, 1.1)], m["lime"])
    for z in (0.62, 1.06):
        k.loft([ring(0.6, z), ring(0.6, z + 0.05)], m["quoin"])
    for r in range(9):
        f, g = 1 - r / 9, 1 - (r + 1) / 9
        k.loft([ring(0.68 * f + 0.02, 1.11 + 0.075 * r), ring(0.68 * f, 1.135 + 0.075 * r), ring(0.68 * g + 0.02, 1.185 + 0.075 * r)], m["slate"])
    k.box(c - 0.09, c + 0.09, c - 0.09, c + 0.09, 1.76, 1.92, m["white"])
    k.loft([ring(0.15, 1.92, 8), ring(0.01, 2.08, 8)], m["slate"])
    for t in (0.2, 0.8, 1.4):
        x, y = c + 0.55 * math.cos(t), c + 0.55 * math.sin(t)
        for dz in (0, 0.13):
            k.tube((x, y, 0.8 + dz), (c + 0.6 * math.cos(t), c + 0.6 * math.sin(t), 0.8 + dz), 0.035, 0.035, m["char"], 8)
    door(k, c - 0.11, c + 0.11, 0.42, "y", c + 0.57, m["green"], m)
    ivy(k, c - 0.36, c + 0.44, 0.9, 0.3, 12)
    life(k, c + 0.56, [("wood", 1.16)], 2)
    return k


def norman_church():
    """Dorpskerk met vierkante toren en zadeldak (4x2)."""
    k, m = Kit("normanchurch"), mats()
    x0, x1, y0, y1, wall, ridge = 0.2, 2.86, 0.34, 1.6, 0.9, 1.66
    stone_walls(k, x0, x1, y0, y1, wall, ridge, m)
    tiled(k, x0, x1, y0, y1, wall, ridge, m["slate"], m, 0.06)
    for x in (0.36, 0.98, 1.6, 2.22):
        k.box(x, x + 0.1, y1, y1 + 0.13, 0, 0.72, m["quoin"])
        k.loft([[(x, y1, 0.72), (x + 0.1, y1, 0.72), (x + 0.1, y1, 0.84), (x, y1, 0.84)],
                [(x, y1 + 0.13, 0.7), (x + 0.1, y1 + 0.13, 0.7), (x + 0.1, y1 + 0.13, 0.72), (x, y1 + 0.13, 0.72)]], m["stone"])
    for x in (0.64, 1.26, 1.88, 2.5):
        k.box(x, x + 0.16, y1 - 0.01, y1 + 0.014, 0.28, 0.62, m["glass"], bevel=0.002)
        k.tube((x + 0.08, y1 - 0.01, 0.62), (x + 0.08, y1 + 0.014, 0.62), 0.08, 0.08, m["glass"], 16)
        k.box(x - 0.03, x + 0.19, y1, y1 + 0.03, 0.24, 0.28, m["quoin"])
    # Toren aan de voorkant.
    a, b, c, d, top = 2.8, 3.72, 0.5, 1.42, 2.3
    stone_walls(k, a, b, c, d, top, 0, m)
    for z in (0.9, 1.6, top - 0.04):
        k.box(a - 0.03, b + 0.03, c - 0.03, d + 0.03, z, z + 0.05, m["quoin"])
    for face, base in (("y", a), ("x", c)):
        for off in (0.2, 0.52):
            if face == "y":
                k.box(base + off, base + off + 0.2, d - 0.01, d + 0.015, 1.74, 2.12, m["char"], bevel=0.002)
                for i in range(5):
                    k.box(base + off - 0.01, base + off + 0.21, d, d + 0.03, 1.76 + i * 0.075, 1.78 + i * 0.075, m["beam"], bevel=0.001)
            else:
                k.box(b - 0.01, b + 0.015, base + off, base + off + 0.2, 1.74, 2.12, m["char"], bevel=0.002)
                for i in range(5):
                    k.box(b, b + 0.03, base + off - 0.01, base + off + 0.21, 1.76 + i * 0.075, 1.78 + i * 0.075, m["beam"], bevel=0.001)
    mid = (c + d) / 2
    k.loft([[(x, c, top), (x, d, top), (x, mid, top + 0.62)] for x in (a, b)], m["lime"])
    tiled(k, a, b, c, d, top, top + 0.62, m["slate"], m, 0.05)
    k.tube((b, mid, top + 0.62), (b, mid, top + 0.92), 0.012, 0.012, m["char"], 6)
    k.tube((b, mid - 0.07, top + 0.82), (b, mid + 0.07, top + 0.82), 0.012, 0.012, m["char"], 6)
    door(k, mid - 0.14, mid + 0.14, 0.56, "x", b, m["beam"], m)
    k.tube((b, mid, 1.24), (b + 0.02, mid, 1.24), 0.13, 0.13, m["white"], 20)
    life(k, y1, [("bench", 1.16), ("pots", 0.5)], 5)
    ivy(k, x0 + 0.08, y1, 0.8, 0.26, 19)
    ivy(k, b, c + 0.1, 1.3, 0.32, 23, "x")
    return k


def stone_wall():
    """Lage stapelmuur (4x1)."""
    k, m, rng = Kit("wall"), mats(), random.Random(3)
    for layer in range(3):
        x = 0.02 + 0.05 * (layer % 2)
        while x < 3.92:
            w = rng.uniform(0.12, 0.24)
            k.box(x, min(3.98, x + w), 0.42 + rng.uniform(0, 0.02), 0.6 - rng.uniform(0, 0.02), layer * 0.08, (layer + 1) * 0.08, m["lime" if rng.random() < 0.6 else "stone"], bevel=0.014)
            x += w + 0.006
    x = 0.02
    while x < 3.92:
        w = rng.uniform(0.08, 0.13)
        k.box(x, min(3.98, x + w), 0.4, 0.62, 0.24, 0.3 + rng.uniform(0, 0.02), m["stone"], bevel=0.018)
        x += w + 0.008
    return k


# --- Strand ------------------------------------------------------------------


def hedgehog(seed=0):
    """Tsjechische egel van stalen balken (1x1)."""
    k, m, rng = Kit("hedgehog"), mats(), random.Random(seed)
    turn = rng.uniform(0, 1.5)
    c, r = 0.5, 0.34
    ends = [(1, 1, 1), (1, -1, -1), (-1, 1, -1)]
    for n, (x, y, z) in enumerate(ends):
        x, y = x * math.cos(turn) - y * math.sin(turn), x * math.sin(turn) + y * math.cos(turn)
        s = r / math.sqrt(3)
        a = (c + x * s, c + y * s, 0.2 + z * s)
        b = (c - x * s, c - y * s, 0.2 - z * s)
        k.tube(a, b, 0.036, 0.036, m["iron"], 4, bevel=0.004)
        k.tube(a, b, 0.05, 0.05, m["iron"], 3)
    k.ball((c, c, 0.2), 0.06, m["iron"], 1, 1)
    return k


def barbed_wire():
    """Rollen prikkeldraad tussen palen (4x1)."""
    k, m = Kit("wire"), mats()
    wire = material("wire", (112, 104, 98), metallic=0.5, roughness=0.5, dirt=0.4)
    for x in (0.15, 1.4, 2.65, 3.85):
        k.tube((x, 0.5, 0), (x + 0.02, 0.5, 0.36), 0.022, 0.018, m["beam"], 6)
    for lane, r in ((0.42, 0.13), (0.6, 0.12)):
        last = None
        for i in range(330):
            t = i / 330
            a = i * 2 * math.pi / 14
            p = (0.12 + 3.76 * t, lane + r * math.cos(a), 0.14 + r * math.sin(a))
            if last:
                k.tube(last, p, 0.0055, 0.0055, wire, 3)
            last = p
    return k


def beached_boat():
    """Vissersboot op het droge (3x1)."""
    k, m = Kit("fishing"), mats()
    hull = material("hull_blue", (72, 104, 124), (58, 84, 102), scale=5, wear=0.5, dirt=0.7)

    def ring(x, w, z0, z1):
        return [(x, 0.5 - w, z1), (x, 0.5 - w * 0.5, z0), (x, 0.5 + w * 0.5, z0), (x, 0.5 + w, z1)]
    k.loft([ring(0.2, 0.2, 0.08, 0.36), ring(0.8, 0.36, 0.03, 0.32), ring(1.8, 0.36, 0.03, 0.34), ring(2.8, 0.03, 0.2, 0.48)], hull, bevel=0.01)
    k.loft([[(0.22, 0.33, 0.35), (0.22, 0.67, 0.35)], [(0.8, 0.17, 0.325), (0.8, 0.83, 0.325)], [(1.8, 0.17, 0.345), (1.8, 0.83, 0.345)], [(2.7, 0.48, 0.47), (2.7, 0.52, 0.47)]], m["timber"])
    k.box(0.5, 1.02, 0.3, 0.7, 0.3, 0.62, m["white"])
    k.box(0.46, 1.06, 0.26, 0.74, 0.62, 0.65, m["faded"])
    k.box(1.01, 1.03, 0.36, 0.64, 0.45, 0.57, m["glass"], bevel=0.002)
    k.tube((1.5, 0.5, 0.3), (1.5, 0.5, 1.15), 0.024, 0.016, m["timber"], 8)
    k.tube((1.5, 0.5, 0.5), (0.95, 0.5, 0.82), 0.016, 0.014, m["timber"], 6)
    for x in (0.9, 1.9):
        k.box(x, x + 0.08, 0.1, 0.9, 0, 0.06, m["beam"])
    net = material("fishing_net", (96, 112, 92), (74, 88, 72), scale=30, bump=1.0, bump_scale=60, dirt=0.3)
    k.ball((2.05, 0.5, 0.36), (0.3, 0.2), net, 0.4, 3)
    for i in range(7):
        k.ball((1.8 + i * 0.09, 0.6 + 0.05 * math.sin(i * 2), 0.42), 0.026, m["faded"] if i % 2 else m["white"], 1, 2)
    tyre = material("fender", (40, 38, 36), dirt=0.6)
    for x in (1.1, 1.6):
        k.tube((x, 0.86, 0.22), (x, 0.9, 0.22), 0.07, 0.07, tyre, 14, bevel=0.01)
    life(k, 0.78, [("crates", 0.2)], 3)
    return k


def _mound(k, sand, earth, turf):
    """Aangeschoven grond met een grillige rand, die van zand naar gras verloopt."""
    n, points, faces = 72, [], ([], [], [])
    def level(x, y):
        out = max(abs(x - 1), abs(y - 1), math.hypot(x - 1, y - 1) * 0.80)
        rough = 0.55 * noise.noise((x * 2.3, y * 2.3, 4.0)) + 0.3 * noise.noise((x * 6, y * 6, 9.0))
        return 0.30 - max(0.0, out - 0.70) * 1.12 + rough * 0.085, out + rough * 0.10
    for j in range(n + 1):
        for i in range(n + 1):
            x, y = -0.03 + 2.06 * i / n, -0.03 + 2.06 * j / n
            points.append((x, y, max(level(x, y)[0], -0.03)))
    for j in range(n):
        for i in range(n):
            a = j * (n + 1) + i
            face = (a, a + 1, a + n + 2, a + n + 1)
            if max(points[v][2] for v in face) <= 0.0:
                continue
            edge = level(points[a][0], points[a][1])[1]
            faces[0 if edge < 0.80 else 1 if edge < 0.87 else 2].append(face)
    for part, mat in zip(faces, (sand, earth, turf)):
        k.poly(points, part, mat, smooth=True)
    # Graspollen over de rand breken de omtrek.
    rng, blades = random.Random(3), []
    for _ in range(900):
        x, y = rng.uniform(0.0, 2.0), rng.uniform(0.0, 2.0)
        z, edge = level(x, y)
        if edge < 0.80 or z < 0.0:
            continue
        for _ in range(3):
            dx, dy, h = rng.uniform(-0.03, 0.03), rng.uniform(-0.03, 0.03), rng.uniform(0.04, 0.09)
            blades += [(x - 0.006, y, z), (x + 0.006, y, z), (x + dx, y + dy, z + h)]
    k.poly(blades, [(i, i + 1, i + 2) for i in range(0, len(blades), 3)], turf)


def bunker():
    """Betonnen kazemat, half in het duin (2x2)."""
    k, m = Kit("bunker"), mats()
    m["concrete"] = material("bunker_concrete", (158, 153, 140), (128, 123, 110), scale=3.5, contrast=0.7, dirt=0.9, bump=0.5, bump_scale=22, chips=0.5, chip_size=0.012, streaks=0.75, streak_scale=7.0)
    sand = material("bank", (138, 116, 80), (108, 92, 62), scale=5, bump=0.8, bump_scale=30, dirt=0.3)
    net = material("net", (92, 98, 58), (112, 104, 66), scale=18, contrast=0.2, bump=1.0, bump_scale=36, dirt=0.4)
    turf = material("bunker_turf", (92, 100, 52), (74, 86, 42), scale=9, contrast=0.3, bump=0.9, bump_scale=60, dirt=0.3)
    earth = material("bunker_earth", (118, 100, 66), (96, 82, 54), scale=7, bump=0.8, bump_scale=40, dirt=0.4)
    _mound(k, sand, earth, turf)
    k.box(0.26, 1.74, 0.26, 1.74, 0, 0.62, m["concrete"], bevel=0.03)
    # Schietgat langs twee zijden.
    k.box(0.5, 1.5, 1.72, 1.75, 0.36, 0.52, m["char"], bevel=0.002)
    k.box(1.72, 1.75, 0.5, 1.5, 0.36, 0.52, m["char"], bevel=0.002)
    k.box(0.14, 1.88, 0.14, 1.88, 0.6, 0.86, m["concrete"], bevel=0.05)
    k.box(0.5, 1.4, 0.5, 1.4, 0.85, 0.98, m["concrete"], bevel=0.04)
    k.ball((0.9, 0.85, 0.9), (0.62, 0.5), net, 0.3, 4)
    for x, y in ((1.5, 1.62), (1.66, 1.3), (0.4, 1.7)):
        k.ball((x, y, 0.88), (0.12, 0.08), net, 0.6, 2)
    k.tube((1.74, 1.0, 0.44), (2.02, 1.0, 0.44), 0.028, 0.022, m["iron"], 10)
    k.tube((1.0, 1.74, 0.44), (1.0, 2.02, 0.44), 0.028, 0.022, m["iron"], 10)
    k.tube((0.6, 0.6, 0.95), (0.6, 0.6, 1.2), 0.04, 0.04, m["iron"], 10)
    # Bekistingsnaden, inslagen, zandzakken en begroeiing over de rand.
    rng = random.Random(8)
    seam = material("concrete_seam", (112, 110, 102), (92, 92, 86), scale=8)
    for z in (0.69, 0.77):
        k.box(0.2, 1.84, 1.878, 1.882, z, z + 0.005, seam, bevel=0)
        k.box(1.878, 1.882, 0.2, 1.84, z, z + 0.005, seam, bevel=0)
    for _ in range(9):
        a, z, r = rng.uniform(0.3, 1.7), rng.uniform(0.66, 0.8), rng.uniform(0.015, 0.035)
        k.ball((a, 1.88, z) if rng.random() < 0.5 else (1.88, a, z), r, m["char"], 0.6, 2)
    sack = material("sandbag", (170, 150, 108), (140, 122, 86), scale=8, bump=0.6, bump_scale=30, dirt=0.8)
    for i in range(10):
        for s in range(2):
            k.ball((0.42 + i * 0.13 + s * 0.06, 1.92, 0.3 + s * 0.06), (0.078, 0.05), sack, 0.75, 2)
            k.ball((1.92, 0.42 + i * 0.13 + s * 0.06, 0.3 + s * 0.06), (0.05, 0.078), sack, 0.75, 2)
    k.leaves([(rng.uniform(0.2, 1.8), rng.choice((0.3, 1.82)), 0.86, 0.09) for _ in range(12)], 500, 0.024, leaf_mats("hedge")[:3], 3)
    return k


def landing_craft(is_open=False):
    """Landingsboot met laadklep, boeg langs x. Midden op de oorsprong, 3,2 cellen lang."""
    k, m = Kit("lcm"), mats()
    gray = material("navy", (112, 122, 128), (94, 104, 110), scale=4, contrast=0.6, dirt=0.7, wear=0.35, bump=0.2)
    deck = material("deck", (92, 92, 84), (74, 74, 68), scale=8, dirt=0.8, bump=0.4)
    foam = material("foam", (226, 232, 230), (196, 210, 210), scale=9, dirt=0, bump=0.6)
    white = material("mark", (224, 224, 214), dirt=0.3)
    a, b, w, h = -1.6, 1.3, 0.5, 0.44
    k.box(a, b, -w, w, 0.02, 0.1, deck)
    for s in (-1, 1):
        y0, y1 = sorted((s * w, s * (w - 0.1)))
        k.profile([(a, 0), (a, h + 0.08), (0.4, h), (b, h + 0.1), (b, 0)], y0, y1, gray, bevel=0.012)
        k.box(a, b, min(s * (w + 0.02), s * w), max(s * (w + 0.02), s * w), h - 0.1, h - 0.04, m["char"], bevel=0.004)
        for i in range(7):
            x = a + 0.7 + i * 0.32
            k.box(x, x + 0.03, *sorted((s * (w - 0.13), s * (w - 0.1))), 0.1, h - 0.03, gray, bevel=0.003)
        k.box(-0.4, -0.28, *sorted((s * (w + 0.024), s * (w + 0.03))), 0.16, 0.32, white, bevel=0)
        k.box(-0.2, -0.16, *sorted((s * (w + 0.024), s * (w + 0.03))), 0.16, 0.32, white, bevel=0)
        # Schuim langs de romp.
        for i in range(16):
            x = a + (b - a) * i / 15
            k.ball((x, s * (w + 0.05 + 0.02 * math.sin(i * 2.3)), 0.0), (0.13, 0.05), foam, 0.35, 2)
    # Achterschip met stuurstand.
    k.box(a, a + 0.62, -w + 0.02, w - 0.02, 0.1, h + 0.06, gray, bevel=0.02)
    k.box(a + 0.14, a + 0.46, -0.2, 0.2, h + 0.04, h + 0.32, gray, bevel=0.02)
    k.box(a + 0.455, a + 0.47, -0.15, 0.15, h + 0.18, h + 0.28, m["glass"], bevel=0.002)
    k.tube((a + 0.2, 0.12, h + 0.3), (a + 0.2, 0.12, h + 0.86), 0.01, 0.007, m["char"], 6)
    k.box(a - 0.02 + 0.2, a + 0.2 + 0.2, 0.115, 0.125, h + 0.7, h + 0.84, m["faded"], bevel=0)
    if is_open:
        k.loft([[(b, -w + 0.04, 0.12), (b, w - 0.04, 0.12), (b, w - 0.04, 0.17), (b, -w + 0.04, 0.17)],
                [(b + 0.62, -w + 0.04, 0.0), (b + 0.62, w - 0.04, 0.0), (b + 0.62, w - 0.04, 0.03), (b + 0.62, -w + 0.04, 0.03)]], deck)
        for i in range(6):
            x = b + 0.08 + i * 0.09
            k.box(x, x + 0.02, -w + 0.06, w - 0.06, 0.16 - i * 0.022, 0.18 - i * 0.022, gray, bevel=0.002)
    else:
        k.loft([[(b, -w, 0), (b, w, 0), (b, w, h + 0.1), (b, -w, h + 0.1)],
                [(b + 0.05, -w, 0), (b + 0.05, w, 0), (b + 0.18, w, h + 0.18), (b + 0.18, -w, h + 0.18)]], gray, bevel=0.01)
        for y in (-0.28, 0.0, 0.28):
            k.tube((b + 0.06, y, 0.04), (b + 0.19, y, h + 0.14), 0.02, 0.02, m["char"], 6)
        for i in range(9):
            y = -w + 2 * w * i / 8
            k.ball((b + 0.14 + 0.1 * (1 - abs(y) / w), y * 1.15, 0.0), (0.16, 0.1), foam, 0.5, 2)
    return k
