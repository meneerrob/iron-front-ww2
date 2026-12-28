"""Openbare gebouwen in de stad: ziekenhuis, bioscoop en hotel. Maten in cellen."""
import math

from countryside import chimney, door, tiled, walls
from harbour import letters
from homestead import ivy, life
from industry import paints as industry_paints
from normandy import dormer, stone_walls
from studio import Kit, material
from village import hipped, row_of_windows


def paints():
    m = industry_paints()
    m |= {
        "cross": material("cross_red", (172, 34, 32), (146, 28, 28), scale=5, dirt=0.4, streaks=0.3, bump=0),
        "sheet_white": material("linen_white", (226, 222, 208), (204, 198, 182), scale=3, dirt=0.4),
        "poster": material("poster", (170, 120, 70), (70, 96, 110), scale=9, contrast=0.9, dirt=0.2, bump=0),
        "bulb": material("bulbs", (244, 224, 160), dirt=0, bump=0, emission=0.4),
        "awning": material("awning_red", (156, 62, 50), (134, 52, 44), scale=5, dirt=0.4),
    }
    return m


def red_cross(k, m, x, y, z, size, face="y", at=0.0):
    """Wit doek met rood kruis, plat tegen een gevel of op een dak."""
    s, t = size, size * 0.3
    if face == "y":
        k.box(x - s, x + s, y, y + 0.012, z - s, z + s, m["sheet_white"], bevel=0.002)
        for i, (a, b) in enumerate(((t, s * 0.78), (s * 0.78, t))):
            k.box(x - a, x + a, y + 0.01, y + 0.018 + i * 0.003, z - b, z + b, m["cross"], bevel=0)


def hospital():
    """Hospitaal met middenrisaliet, zijvleugels en een rood kruis op het dak (6x3)."""
    k, m = Kit("hospital"), paints()
    x0, x1, y0, y1, wall = 0.2, 5.8, 0.3, 1.9, 1.12
    stone_walls(k, x0 + 0.03, x1 - 0.03, y0, y1, wall, 0, m, "lime")
    k.box(x0 - 0.05, x1 + 0.05, y0 - 0.05, y1 + 0.05, wall - 0.04, wall + 0.02, m["quoin"])
    k.box(x0 - 0.015, x1 + 0.015, y0, y1 + 0.015, 0.54, 0.575, m["quoin"], bevel=0.003)
    hipped(k, x0, x1, y0, y1, wall, 1.78, 0.72, m["slate"], 0.08, 11)
    # Vleugels naar voren.
    for a, b in ((0.2, 1.3), (4.7, 5.8)):
        stone_walls(k, a, b, 1.7, 2.62, wall, 0, m, "lime")
        k.box(a - 0.05, b + 0.05, 1.7, 2.67, wall - 0.04, wall + 0.02, m["quoin"])
        hipped(k, a, b, 1.4, 2.62, wall, 1.66, 0.5, m["slate"], 0.08, 9)
        row_of_windows(k, m, (a + 0.16, a + 0.72), 2.62, 0.18, 0.2, 0.28, "y")
        row_of_windows(k, m, (a + 0.16, a + 0.72), 2.62, 0.68, 0.2, 0.28, "y")
    for y in (0.5, 0.95, 1.4, 1.85, 2.26):
        for z in (0.18, 0.68):
            row_of_windows(k, m, (y,), x1 if y > 1.7 else x1 - 0.03, z, 0.19, 0.28, "x")
    # Middendeel met fronton en bordes.
    k.box(2.4, 3.6, y1 - 0.1, y1 + 0.16, 0, wall + 0.12, m["lime"])
    k.loft([[(2.34, y, wall + 0.12), (3.66, y, wall + 0.12), (3.0, y, wall + 0.5)] for y in (y1 - 0.6, y1 + 0.18)], m["quoin"])
    for side in (2.28, 3.72):
        k.poly([(3.0, y1 - 0.8, wall + 0.55), (3.0, y1 + 0.22, wall + 0.55), (side, y1 + 0.22, wall + 0.11), (side, y1 - 0.8, wall + 0.11)], [(0, 1, 2, 3)], m["slate"])
    front = y1 + 0.16
    door(k, 2.84, 3.16, 0.52, "y", front, m["green"], m)
    row_of_windows(k, m, (2.54, 3.28), front, 0.18, 0.18, 0.3, "y")
    row_of_windows(k, m, (2.54, 3.28), front, 0.7, 0.18, 0.28, "y")
    red_cross(k, m, 3.0, front + 0.005, 0.86, 0.16)
    k.tube((3.0, y1 + 0.18, wall + 0.26), (3.0, y1 + 0.2, wall + 0.26), 0.09, 0.09, m["white"], 20)
    for i in range(3):
        k.box(2.66 - i * 0.04, 3.34 + i * 0.04, front, front + 0.12 + i * 0.09, 0, 0.09 - i * 0.03, m["stone"], bevel=0.004)
    for x in (1.46, 1.92, 3.86, 4.32):
        row_of_windows(k, m, (x,), y1, 0.18, 0.2, 0.28, "y")
        row_of_windows(k, m, (x,), y1, 0.68, 0.2, 0.28, "y")
    # Kruis op het dak, zichtbaar uit de lucht: een groot doek op het voorste dakvlak.
    roof_cross(k, m, 1.92, y0, y1, wall, 1.78)
    roof_cross(k, m, 4.14, y0, y1, wall, 1.78)
    for x in (0.75, 2.2, 3.85, 5.25):
        chimney(k, x, 0.95, 1.4, 1.98, m, 0.085)
    for x in (1.6, 4.0):
        for i in range(4):
            stretcher = x + i * 0.13
            k.box(stretcher, stretcher + 0.012, y1 + 0.03, y1 + 0.06, 0, 0.42, m["timber"], bevel=0)
    life(k, y1, [("bench", 1.92), ("bench", 4.3)], 4)
    ivy(k, x1, 2.4, 0.86, 0.3, 4, "x")
    return k


def roof_cross(k, m, x, y0, y1, wall, top):
    mid, edge = (y0 + y1) / 2, y1 + 0.08
    at = lambda px, f, up: (px, edge + (mid - edge) * f, wall + (top - wall) * f + up)
    for half, lo, hi, mat, up in ((0.34, 0.1, 0.86, "sheet_white", 0.045), (0.08, 0.18, 0.78, "cross", 0.052), (0.26, 0.37, 0.59, "cross", 0.053)):
        k.poly([at(x - half, lo, up), at(x + half, lo, up), at(x + half, hi, up), at(x - half, hi, up)], [(0, 1, 2, 3)], m[mat])


def cinema():
    """Bioscoop in art-decostijl, met luifel, lampjes en affiches (3x3)."""
    k, m = Kit("cinema"), paints()
    x0, x1, y0, y1 = 0.2, 2.8, 0.25, 2.5
    walls(k, x0, x1, y0, y1 - 0.4, 1.12, 0, m["brick2"], m)
    # Zaal met boogdak.
    n = 14
    arc = [((x0 + x1) / 2 - (x1 - x0) / 2 * math.cos(math.pi * i / n), 1.1 + 0.42 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    k.loft([[(a, y, b) for a, b in arc] for y in (y0 - 0.02, y1 - 0.4)], m["sheet"])
    for y in (0.6, 1.0, 1.4, 1.8):
        for (a, b), (c, d) in zip(arc, arc[1:]):
            k.tube((a, y, b), (c, y, d), 0.012, 0.012, m["sheet"], 5)
    for y in (0.5, 1.0, 1.5):
        k.box(x1 - 0.01, x1 + 0.03, y - 0.05, y + 0.05, 0.1, 1.1, m["brick"], bevel=0.004)
    # Voorgevel in treden, met verticale lijsten.
    k.box(x0 - 0.05, x1 + 0.05, y1 - 0.42, y1, 0, 1.36, m["ivory"])
    k.box(0.62, 2.38, y1 - 0.4, y1 + 0.03, 0, 1.66, m["ivory"])
    k.box(1.02, 1.98, y1 - 0.38, y1 + 0.06, 0.62, 1.92, m["ivory"])
    for x in (1.1, 1.3, 1.5, 1.7, 1.9):
        k.box(x - 0.022, x + 0.022, y1 + 0.05, y1 + 0.1, 0.72, 1.98, m["band"], bevel=0.006)
    for x in (1.13, 1.33, 1.53, 1.73):
        k.box(x + 0.01, x + 0.14, y1 + 0.05, y1 + 0.07, 0.86, 1.5, m["glass"], bevel=0.003)
    for a, b, z in ((x0 - 0.06, x1 + 0.06, 1.32), (0.6, 2.4, 1.62), (1.0, 2.0, 1.88)):
        k.box(a, b, y1 - 0.42, y1 + 0.06, z, z + 0.05, m["quoin"])
    # Luifel met lampjes en de titel van de film.
    k.box(0.4, 2.6, y1, y1 + 0.38, 0.56, 0.7, m["band"], bevel=0.02)
    letters(k, m, 0.62, 2.38, y1 + 0.39, 0.585)
    for i in range(23):
        k.ball((0.44 + i * 0.096, y1 + 0.375, 0.555), 0.014, m["bulb"], 1, 1)
        k.ball((0.44 + i * 0.096, y1 + 0.375, 0.705), 0.014, m["bulb"], 1, 1)
    for a in (0.98, 1.27, 1.56, 1.85):
        door(k, a, a + 0.2, 0.46, "y", y1 + 0.03, m["green"], m)
    for x in (0.28, 0.68, 2.2, 2.56):
        k.box(x, x + 0.18, y1 + (0.03 if 0.6 < x < 2.3 else 0), y1 + (0.05 if 0.6 < x < 2.3 else 0.02), 0.18, 0.44, m["timber"], bevel=0.003)
        k.box(x + 0.015, x + 0.165, y1 + (0.045 if 0.6 < x < 2.3 else 0.015), y1 + (0.056 if 0.6 < x < 2.3 else 0.026), 0.2, 0.42, m["poster"], bevel=0)
    # Uithangbord op de hoek.
    k.box(x1 + 0.05, x1 + 0.17, y1 - 0.22, y1 - 0.14, 0.66, 1.5, m["band"], bevel=0.01)
    for i in range(5):
        k.box(x1 + 0.08, x1 + 0.14, y1 - 0.142, y1 - 0.13, 0.72 + i * 0.15, 0.82 + i * 0.15, m["cream"], bevel=0)
    return k


def hotel():
    """Hotel van drie lagen met mansardedak, balkons en luifels (4x3)."""
    k, m = Kit("hotel"), paints()
    x0, x1, y0, y1, wall = 0.22, 3.72, 0.3, 2.3, 1.5
    stone_walls(k, x0, x1, y0, y1, wall, 0, m, "cream")
    for z in (0.5, 1.0):
        k.box(x0 - 0.02, x1 + 0.02, y0, y1 + 0.02, z, z + 0.035, m["quoin"], bevel=0.003)
    k.box(x0 - 0.07, x1 + 0.07, y0 - 0.07, y1 + 0.07, wall - 0.03, wall + 0.05, m["quoin"])
    # Mansarde: steil onderste dak, vlak bovenin.
    low = [(x0 - 0.04, y0 - 0.04), (x1 + 0.04, y0 - 0.04), (x1 + 0.04, y1 + 0.04), (x0 - 0.04, y1 + 0.04)]
    inset = lambda d, z: [(min(max(x, x0 - 0.04 + d), x1 + 0.04 - d), min(max(y, y0 - 0.04 + d), y1 + 0.04 - d), z) for x, y in low]
    for r in range(7):
        k.loft([inset(0.032 * r - 0.012, wall + 0.05 + r * 0.066), inset(0.032 * (r + 1), wall + 0.05 + (r + 1) * 0.066)], m["slate"])
    k.loft([inset(0.2, wall + 0.51), inset(0.24, wall + 0.55)], m["quoin"])
    k.loft([inset(0.24, wall + 0.55), inset(0.9, wall + 0.78)], m["slate"])
    for x in (0.62, 1.3, 1.97, 2.64, 3.32):
        dormer(k, m, x, y1 + 0.02, wall + 0.12, m["slate"])
        for z in (0.58, 1.08):
            row_of_windows(k, m, (x - 0.1,), y1, z, 0.2, 0.31, "y", m["blue"])
        if x in (1.3, 1.97, 2.64):
            k.box(x - 0.2, x + 0.2, y1, y1 + 0.14, 0.51, 0.535, m["stone"], bevel=0.003)
            for i in range(9):
                k.tube((x - 0.19 + i * 0.0475, y1 + 0.13, 0.53), (x - 0.19 + i * 0.0475, y1 + 0.13, 0.66), 0.004, 0.004, m["char"], 4)
            k.tube((x - 0.2, y1 + 0.13, 0.66), (x + 0.2, y1 + 0.13, 0.66), 0.007, 0.007, m["char"], 4)
    for y in (0.5, 1.02, 1.54, 2.0):
        for z in (0.16, 0.58, 1.08):
            row_of_windows(k, m, (y - 0.04,), x1, z, 0.19, 0.28, "x")
    door(k, 1.82, 2.12, 0.44, "y", y1, m["timber"], m)
    for a in (0.36, 1.04, 2.3, 2.98):
        k.box(a, a + 0.56, y1, y1 + 0.02, 0.1, 0.42, m["white"])
        for i in range(2):
            k.box(a + 0.025 + i * 0.26, a + 0.275 + i * 0.26, y1 + 0.005, y1 + 0.026, 0.13, 0.4, m["glass"], bevel=0.002)
        for i in range(7):
            b = a - 0.02 + i * 0.086
            k.poly([(b, y1 + 0.02, 0.48), (b + 0.086, y1 + 0.02, 0.48), (b + 0.086, y1 + 0.3, 0.36), (b, y1 + 0.3, 0.36)], [(0, 1, 2, 3)], m["awning" if i % 2 else "sheet_white"])
    letters(k, m, 1.3, 2.64, y1 + 0.036, 0.925)
    for x in (0.55, 1.2, 2.55, 3.3):
        k.tube((x, y1 + 0.42, 0), (x, y1 + 0.42, 0.14), 0.014, 0.014, m["char"], 8)
        k.tube((x, y1 + 0.42, 0.14), (x, y1 + 0.42, 0.155), 0.085, 0.085, m["white"], 18)
        for dx in (-0.14, 0.14):
            k.box(x + dx - 0.035, x + dx + 0.035, y1 + 0.385, y1 + 0.455, 0, 0.085, m["timber"], bevel=0.004)
    for x, y in ((0.7, 0.8), (3.2, 0.8), (2.0, 0.6)):
        chimney(k, x, y, wall + 0.4, wall + 1.0, m, 0.1)
    life(k, y1, [("pots", 1.62), ("pots", 2.16)], 3)
    return k
