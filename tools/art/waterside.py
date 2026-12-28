"""Bouwwerken aan het water: kadehuizen, scheepswerf, sluis, gemaal en watermolen. Maten in cellen."""
import math
import random

from countryside import chimney, door, tiled, walls
from harbour import across_roof, letters
from homestead import ivy, life
from industry import mound, paints as industry_paints, stack
from normandy import dormer, stone_walls
from scenery import window
from studio import Kit, material
from village import row_of_windows


def paints():
    m = industry_paints()
    m |= {
        "canal": material("canal_water", (62, 82, 78), (50, 70, 68), scale=3, roughness=0.12, dirt=0, bump=0.3, bump_scale=9),
        "gate": material("lock_gate", (72, 82, 62), (54, 62, 48), scale=6, dirt=0.7, streaks=0.6, streak_scale=8),
        "frames": material("ship_frames", (150, 112, 72), (124, 90, 56), scale=9, dirt=0.5),
        "primer": material("red_lead", (164, 76, 52), (138, 62, 46), scale=4, contrast=0.7, dirt=0.5, streaks=0.3),
    }
    return m


def arched(k, m, x, y, z, w, h, face="y", mat="glass", frame="quoin", bars=True):
    """Raam met een ronde boog; x en y zoals bij window()."""
    n = 8
    def ring(grow, depth, out):
        c, r, top = w / 2, w / 2 + grow, z + h - w / 2
        points = [(c - r, z - grow)] + [(c - r * math.cos(math.pi * i / n), top + r * math.sin(math.pi * i / n)) for i in range(n + 1)] + [(c + r, z - grow)]
        return [[(x + a, y + d, b) if face == "y" else (x + d, y + a, b) for a, b in points] for d in (depth, out)]
    k.loft(ring(0.026, -0.01, 0.012), m[frame])
    k.loft(ring(0.0, -0.005, 0.017), m[mat])
    if bars:
        cuts = [(w / 2 - 0.005, w / 2 + 0.005, z, z + h - 0.02)] + [(0, w, z + h * f, z + h * f + 0.009) for f in (0.33, 0.62)]
        for a, b, lo, hi in cuts:
            k.box(*((x + a, x + b, y, y + 0.022) if face == "y" else (x, x + 0.022, y + a, y + b)), lo, hi, m["white"], bevel=0)


def quay_houses(style=0):
    """Vier hoge, smalle koopmanshuizen aan de kade, zoals in Honfleur (4x2)."""
    k, m = Kit("quay_houses"), paints()
    y0, y1 = 0.28, 1.62
    looks = (("slate", "blue", 1.72), ("cream", "faded", 1.5), ("brick2", "green", 1.84), ("lime", "blue", 1.56))
    order = ((0, 1, 2, 3), (3, 2, 1, 0))[style]
    for i, look in enumerate(order):
        mat, paint, wall = looks[look]
        x0, x1 = 0.12 + i * 0.94, 0.12 + (i + 1) * 0.94
        front = y1 + (0.0, 0.03)[i % 2]
        mid, ridge = (x0 + x1) / 2, wall + 0.52
        k.box(x0, x1, y0, front, 0, 0.5, m["lime"], bevel=0.006)
        k.box(x0, x1, y0, front + 0.02, 0.48, wall, m[mat], bevel=0.006)
        k.loft([[(x0, y, wall - 0.01), (x1, y, wall - 0.01), (mid, y, ridge - 0.02)] for y in (y0, front + 0.02)], m[mat])
        across_roof(k, x0 + 0.03, x1 - 0.03, y0, front, wall, ridge, m["slate"], m, 0.05, 7)
        if mat == "slate":
            # Gevel met leien, in rijen over elkaar.
            for r in range(17):
                z = 0.5 + r * 0.072
                for c in range(12):
                    a = x0 + 0.01 + c * 0.077 + (r % 2) * 0.03
                    k.box(a, min(x1 - 0.01, a + 0.072), front + 0.018, front + 0.03, z, z + 0.066, m["slate"], bevel=0)
        elif mat == "cream":
            for z in (0.5, 0.92, 1.3, wall - 0.02):
                k.box(x0, x1, front + 0.015, front + 0.04, z, z + 0.035, m["beam"], bevel=0.003)
            for j in range(9):
                a = x0 + 0.01 + j * 0.113
                k.box(a, a + 0.025, front + 0.015, front + 0.036, 0.5, wall, m["beam"], bevel=0.003)
        for level in range(3 if wall < 1.7 else 4):
            z = 0.6 + level * 0.36
            if z + 0.24 < wall:
                row_of_windows(k, m, (x0 + 0.12, x0 + 0.39, x0 + 0.66), front + 0.03, z, 0.15, 0.23, "y", m[paint] if level % 2 == 0 else None)
        window(k, mid - 0.07, front + 0.02, wall + 0.08, 0.14, 0.18, "y", m["white"], m["glass"], None)
        # Winkelpui met luifel.
        k.box(x0 + 0.05, x1 - 0.05, front, front + 0.03, 0.04, 0.44, m[paint])
        k.box(x0 + 0.1, x0 + 0.54, front + 0.02, front + 0.036, 0.15, 0.38, m["glass"], bevel=0.002)
        door(k, x0 + 0.62, x0 + 0.8, 0.37, "y", front + 0.02, m["timber"], m)
        if i % 2 == style:
            k.poly([(x0 + 0.05, front + 0.03, 0.47), (x1 - 0.05, front + 0.03, 0.47), (x1 - 0.05, front + 0.26, 0.37), (x0 + 0.05, front + 0.26, 0.37)], [(0, 1, 2, 3)], m["sail" if i < 2 else "band"])
        else:
            letters(k, m, x0 + 0.14, x1 - 0.14, front + 0.036, 0.41)
        chimney(k, x0 + 0.06, 0.8, wall + 0.1, ridge + 0.26, m, 0.075)
    row_of_windows(k, m, (0.56, 1.1), 3.88, 0.62, 0.16, 0.23, "x")
    row_of_windows(k, m, (0.56, 1.1), 3.88, 0.98, 0.16, 0.23, "x")
    life(k, y1 + 0.02, [("crates", 0.72), ("barrel", 1.82), ("pots", 2.7), ("bench", 3.3)], style + 3)
    return k


def shipyard():
    """Scheepswerf: een kotter in de spanten op de helling, met een loods ernaast (6x4)."""
    k, m = Kit("shipyard"), paints()
    rng = random.Random(6)
    # Helling van balken.
    for i in range(15):
        x = 0.3 + i * 0.29
        k.box(x, x + 0.09, 2.0, 3.7, 0, 0.05, m["beam"], bevel=0.004)
    for y in (2.5, 3.1):
        k.box(0.2, 4.5, y, y + 0.1, 0.04, 0.12, m["timber"], bevel=0.004)
    # Kiel, spanten en gedeeltelijk huidplanken.
    c = 2.85
    stations = []
    for i in range(17):
        t = i / 16
        x = 0.5 + 3.7 * t
        w = 0.56 * math.sin(math.pi * min(1, 0.16 + t * 0.92)) ** 0.62 if t < 0.98 else 0.03
        stations.append((x, max(0.03, w), 0.86 + 0.22 * (2 * t - 0.8) ** 2))
    k.box(0.45, 4.25, c - 0.03, c + 0.03, 0.12, 0.22, m["beam"])
    k.tube((4.16, c, 0.16), (4.42, c, 1.32), 0.04, 0.034, m["beam"], 8)
    def rib(x, w, top):
        return [(x, c + w * math.sin(a) ** 0.75, 0.2 + (top - 0.2) * (1 - math.cos(a)) ** 0.8) for a in [math.pi / 2 * j / 7 for j in range(8)]]
    for x, w, top in stations:
        for side in (1, -1):
            pts = [(p, c + side * (q - c), z) for p, q, z in rib(x, w, top)]
            for a, b in zip(pts, pts[1:]):
                k.tube(a, b, 0.024, 0.022, m["frames"], 5)
    for side in (1, -1):
        for j in range(8):
            last = 16 if j < 4 else (13 - j if j < 7 else 16)
            for (xa, wa, ta), (xb, wb, tb) in list(zip(stations, stations[1:]))[:last]:
                pa, pb = rib(xa, wa + 0.02, ta), rib(xb, wb + 0.02, tb)
                f = lambda pts, q: tuple(pts[int(q)][n] + (pts[min(7, int(q) + 1)][n] - pts[int(q)][n]) * (q % 1) for n in range(3))
                lo, hi = j * 0.86, min(7, j * 0.86 + 0.82)
                quad = [f(pa, lo), f(pb, lo), f(pb, hi), f(pa, hi)]
                k.poly([(p, c + side * (q - c), z) for p, q, z in quad], [(0, 1, 2, 3)], m["primer" if j < 4 else "frames"])
    k.box(0.9, 2.4, c - 0.4, c + 0.4, 0.86, 0.9, m["deck"], bevel=0.003)
    # Steigers en schoren.
    for x in (0.9, 1.9, 2.9, 3.8):
        k.tube((x, 3.66, 0), (x, 3.66, 0.86), 0.02, 0.016, m["timber"], 6)
        k.tube((x, 3.86, 0), (x, c + 0.52, 0.62), 0.02, 0.018, m["timber"], 6)
    k.box(0.75, 3.95, 3.54, 3.72, 0.5, 0.53, m["timber"], bevel=0.003)
    # Loods met open kopgevel.
    walls(k, 0.25, 4.1, 0.25, 1.65, 0.95, 1.5, m["tar"], m)
    tiled(k, 0.25, 4.1, 0.25, 1.65, 0.95, 1.5, m["sheet"], m, 0.08, False)
    k.box(0.7, 1.9, 1.64, 1.68, 0, 0.72, m["char"], bevel=0.003)
    k.box(1.9, 2.5, 1.66, 1.7, 0, 0.72, m["timber"], bevel=0.004)
    row_of_windows(k, m, (2.75, 3.15, 3.55), 1.65, 0.4, 0.26, 0.28, "y")
    k.box(4.08, 4.12, 0.6, 1.3, 0, 0.7, m["char"], bevel=0.003)
    letters(k, m, 2.7, 3.86, 1.67, 0.76)
    # Bok met takel, ankers, hout en touw.
    for y in (1.9, 2.9):
        k.tube((5.3, y, 0), (5.0, 2.4, 2.2), 0.045, 0.035, m["timber"], 8)
    k.tube((5.75, 2.4, 0), (5.0, 2.4, 2.2), 0.04, 0.032, m["timber"], 8)
    k.tube((5.0, 2.4, 2.2), (5.0, 2.4, 0.9), 0.008, 0.008, m["cable"], 5)
    k.box(4.96, 5.04, 2.36, 2.44, 0.78, 0.92, m["iron"])
    for layer in range(4):
        for i in range(6 - layer):
            y = 0.5 + i * 0.12 + layer * 0.06
            k.box(4.5, 5.7 + rng.uniform(-0.06, 0.06), y, y + 0.1, layer * 0.07, layer * 0.07 + 0.06, m["frames"], bevel=0.004)
    for x, y in ((4.9, 3.5), (5.35, 3.55)):
        k.tube((x, y - 0.2, 0.05), (x, y + 0.2, 0.05), 0.022, 0.022, m["iron"], 8)
        for a, b in ((-0.8, -0.3), (-0.3, 0.3), (0.3, 0.8)):
            k.tube((x + 0.16 * math.sin(a), y + 0.06 + 0.16 * math.cos(a), 0.05), (x + 0.16 * math.sin(b), y + 0.06 + 0.16 * math.cos(b), 0.05), 0.022, 0.022, m["iron"], 7)
    life(k, 1.66, [("barrel", 0.42), ("tools", 2.6), ("crates", 3.7)], 5)
    return k


def lock(width=4, length=6):
    """Schutsluis in het kanaal, dat langs y stroomt: kademuren, twee paar puntdeuren en bediening (4x6).
    Staat als landschap op het water."""
    k, m = Kit("lock"), paints()
    rng = random.Random(9)
    low = -0.3
    a, b = 0.72, width - 0.72
    k.box(a - 0.1, b + 0.1, 0.0, length, low - 0.04, low, m["canal"], bevel=0)
    # Muren met dekstenen aan weerskanten.
    for x0, x1 in ((0.0, a), (b, width)):
        # De buitenkant van de voorste muur zit in de grond en is dus niet te zien.
        k.box(x0, x1, 0, length, low - 0.1 if x0 == 0 else -0.02, 0.0, m["quay"], bevel=0)
        y = 0.0
        while y < length - 0.01:
            d = min(length - y, rng.uniform(0.32, 0.5))
            for s in range(2):
                p, q = x0 + (x1 - x0) * s / 2, x0 + (x1 - x0) * (s + 1) / 2
                k.box(p + 0.005, q - 0.005, y + 0.005, y + d - 0.005, -0.02, 0.03 + rng.uniform(0, 0.008), m["quay"], bevel=0.008)
            y += d
    for row in range(3):
        y = 0.0
        while y < length:
            d = rng.uniform(0.24, 0.36)
            k.box(a - 0.02, a + 0.012 + rng.uniform(0, 0.01), y + 0.004, min(length, y + d) - 0.004, low + row * 0.1, low + row * 0.1 + 0.094, m["wet" if row == 0 else "quay"], bevel=0.005)
            y += d
    mid = width / 2
    for y, lean in ((1.2, -0.42), (4.7, -0.42)):
        for x0, side in ((a, 1), (b, -1)):
            # Deurblad met regels, plus de lange duwbalk over de muur.
            tip = (mid, y + lean)
            for z in (low + 0.02, -0.12, 0.06, 0.2):
                k.tube((x0, y, z), (*tip, z), 0.028, 0.028, m["beam"], 4)
            k.loft([[(x0, y + d, z) for d in (-0.025, 0.025)] + [(tip[0], tip[1] + d, z) for d in (0.025, -0.025)] for z in (low, 0.2)], m["gate"])
            k.tube((x0, y, 0.24), (*tip, 0.24), 0.034, 0.034, m["white"], 6)
            k.tube((x0 + side * 0.1, y - 0.04, 0.27), (x0 - side * 0.68, y + 0.29, 0.27), 0.05, 0.062, m["white"], 6)
            k.tube((x0, y, -0.1), (x0, y, 0.27), 0.05, 0.05, m["iron"], 10)
            p, q = x0 + side * 0.42, y + lean * 0.33
            k.tube((p, q, 0.2), (p, q, 0.46), 0.016, 0.016, m["iron"], 6)
            k.tube((p - 0.06, q, 0.45), (p + 0.06, q, 0.45), 0.012, 0.012, m["iron"], 6)
        k.box(a - 0.05, b + 0.05, y + 0.22, y + 0.4, 0.1, 0.14, m["timber"], bevel=0.004)
        for x in (a + 0.05, mid, b - 0.05):
            k.tube((x, y + 0.4, 0.12), (x, y + 0.4, 0.36), 0.009, 0.009, m["iron"], 5)
        k.tube((a + 0.05, y + 0.4, 0.36), (b - 0.05, y + 0.4, 0.36), 0.009, 0.009, m["iron"], 5)
    for y in (0.4, 2.2, 3.4, 5.6):
        for x in (0.3, width - 0.3):
            k.tube((x, y, 0), (x, y, 0.13), 0.042, 0.036, m["char"], 10)
            k.tube((x, y, 0.12), (x, y, 0.15), 0.055, 0.055, m["char"], 10)
    for i in range(4):
        k.box(a + 0.012, a + 0.03, 3.0, 3.16, low + 0.03 + i * 0.075, low + 0.045 + i * 0.075, m["iron"], bevel=0)
    return k


def lock_house():
    """Sluiswachtershuisje met een klok en een lantaarn (2x2)."""
    k, m = Kit("lock_house"), paints()
    x0, x1, y0, y1, wall, ridge = 0.24, 1.72, 0.34, 1.46, 0.58, 1.08
    stone_walls(k, x0, x1, y0, y1, wall, ridge, m, "cream")
    tiled(k, x0, x1, y0, y1, wall, ridge, m["red"], m, 0.07)
    door(k, 0.88, 1.08, 0.42, "y", y1, m["green"], m)
    row_of_windows(k, m, (0.44, 1.3), y1, 0.18, 0.2, 0.24, "y", m["green"])
    row_of_windows(k, m, (0.52, 1.02), x1, 0.18, 0.18, 0.24, "x", m["green"])
    dormer(k, m, 0.98, y1, wall + 0.03, m["red"])
    chimney(k, 0.42, 0.9, 0.86, 1.3, m, 0.08)
    k.tube((1.8, 1.74, 0), (1.8, 1.74, 0.62), 0.016, 0.014, m["char"], 7)
    k.box(1.75, 1.85, 1.69, 1.79, 0.62, 0.75, m["lamp"], bevel=0.004)
    k.loft([[(1.73, 1.67, 0.75), (1.87, 1.67, 0.75), (1.87, 1.81, 0.75), (1.73, 1.81, 0.75)], [(1.795, 1.735, 0.83), (1.805, 1.735, 0.83), (1.805, 1.745, 0.83), (1.795, 1.745, 0.83)]], m["char"])
    life(k, y1, [("bench", 0.3), ("pots", 1.26)], 8)
    ivy(k, x0 + 0.08, y1, 0.54, 0.26, 7)
    return k


def pumping_station():
    """Stoomgemaal voor de lage weiden, met uitlaatbuizen en een schoorsteen (4x3)."""
    k, m = Kit("pumping_station"), paints()
    x0, x1, y0, y1, wall, ridge = 0.9, 3.7, 0.3, 1.7, 1.0, 1.56
    walls(k, x0, x1, y0, y1, wall, ridge, m["brick"], m)
    tiled(k, x0, x1, y0, y1, wall, ridge, m["slate"], m, 0.07)
    for x in (x0, 1.58, 2.28, 2.98, x1 - 0.1):
        k.box(x, x + 0.1, y1, y1 + 0.05, 0, wall - 0.06, m["brick2"], bevel=0.004)
    k.box(x0 - 0.01, x1 + 0.01, y1, y1 + 0.055, wall - 0.12, wall - 0.04, m["quoin"], bevel=0.004)
    for x in (1.12, 1.82, 3.22):
        arched(k, m, x, y1 + 0.01, 0.22, 0.32, 0.58)
    door(k, 2.44, 2.84, 0.66, "y", y1 + 0.01, m["green"], m, True)
    for y in (0.5, 1.18):
        arched(k, m, x1, y, 0.22, 0.32, 0.58, "x")
    k.tube((x1, 1.0, 1.24), (x1 + 0.02, 1.0, 1.24), 0.11, 0.11, m["quoin"], 18)
    k.tube((x1, 1.0, 1.24), (x1 + 0.026, 1.0, 1.24), 0.08, 0.08, m["glass"], 18)
    stack(k, m, 0.48, 0.7, 2.5, 0.15)
    walls(k, 0.2, 0.96, 1.0, 1.66, 0.5, 0, m["brick2"], m)
    k.poly([(0.16, 0.96, 0.66), (0.92, 0.96, 0.66), (0.92, 1.72, 0.5), (0.16, 1.72, 0.5)], [(0, 1, 2, 3)], m["slate"])
    # Bak met drie persbuizen.
    k.box(1.0, 3.7, 2.24, 2.9, 0, 0.03, m["canal"], bevel=0)
    for a, b, c, d in ((0.94, 3.78, 2.16, 2.26), (0.94, 3.78, 2.86, 2.94), (0.94, 1.02, 2.265, 2.855), (3.7, 3.78, 2.265, 2.855)):
        k.box(a, b, c, d, 0, 0.12, m["quay"], bevel=0.008)
    for x in (1.42, 2.1, 3.3):
        for p, q in (((x, y1, 0.12), (x, y1 + 0.3, 0.2)), ((x, y1 + 0.3, 0.2), (x, 2.36, 0.2)), ((x, 2.36, 0.2), (x, 2.5, 0.08))):
            k.tube(p, q, 0.075, 0.075, m["iron"], 12)
        k.ball((x, y1 + 0.3, 0.2), 0.08, m["iron"], 1, 2)
        k.ball((x, 2.36, 0.2), 0.08, m["iron"], 1, 2)
        k.tube((x, 2.14, 0.2), (x, 2.14, 0.4), 0.016, 0.016, m["iron"], 6)
        k.tube((x, 2.14, 0.38), (x, 2.14, 0.4), 0.07, 0.07, m["pump"], 12)
    mound(k, m["char"], 0.5, 2.2, 0.36, 0.32, 0.26)
    life(k, y1 + 0.05, [("barrel", 1.68)], 2)
    return k


def watermill():
    """Watermolen van natuursteen met een onderslagrad in de molengoot (4x3)."""
    k, m = Kit("watermill"), paints()
    x0, x1, y0, y1, wall, ridge = 0.3, 3.5, 0.28, 1.66, 1.12, 1.82
    stone_walls(k, x0, x1, y0, y1, wall, ridge, m)
    tiled(k, x0, x1, y0, y1, wall, ridge, m["red"], m, 0.08)
    row_of_windows(k, m, (0.5, 0.98, 2.98), y1, 0.68, 0.17, 0.23, "y", m["blue"])
    row_of_windows(k, m, (0.98, 3.02), y1, 0.18, 0.18, 0.25, "y", m["blue"])
    door(k, 0.5, 0.74, 0.46, "y", y1, m["blue"], m)
    row_of_windows(k, m, (0.5, 1.2), x1, 0.66, 0.17, 0.23, "x", m["blue"])
    door(k, 0.78, 1.08, 0.5, "x", x1, m["timber"], m)
    dormer(k, m, 0.86, y1, wall + 0.02, m["red"], m["blue"])
    chimney(k, 0.44, 0.97, ridge - 0.22, ridge + 0.24, m, 0.09)
    # Hijskap boven de zolderdeur.
    k.box(2.96, 3.24, y1 - 0.3, y1 + 0.16, wall + 0.02, wall + 0.42, m["beam"], bevel=0.004)
    k.loft([[(2.9, y, wall + 0.42), (3.3, y, wall + 0.42), (3.1, y, wall + 0.6)] for y in (y1 - 0.36, y1 + 0.26)], m["red"])
    k.tube((3.1, y1 + 0.22, wall + 0.36), (3.1, y1 + 0.22, 0.6), 0.006, 0.006, m["cable"], 4)
    k.ball((3.1, y1 + 0.22, 0.54), (0.08, 0.07), m["net"], 0.9, 2)
    # Goot met water, over de hele breedte.
    k.box(0.0, 4.0, 1.98, 2.62, 0, 0.02, m["canal"], bevel=0)
    rng = random.Random(3)
    for y in (1.88, 2.62):
        x = 0.0
        while x < 3.98:
            w = min(4 - x, rng.uniform(0.18, 0.32))
            k.box(x + 0.004, x + w - 0.004, y, y + 0.1, 0, 0.13 + rng.uniform(0, 0.02), m["quay"], bevel=0.01)
            x += w
    # Rad met schoepen.
    cx, cz, r = 2.05, 0.62, 0.64
    k.tube((cx, y1 - 0.05, cz), (cx, 2.72, cz), 0.055, 0.055, m["beam"], 12)
    k.box(cx - 0.1, cx + 0.1, 2.6, 2.76, 0, cz + 0.02, m["quay"])
    n = 16
    for y in (2.06, 2.5):
        for i in range(n):
            t, u = math.tau * i / n, math.tau * (i + 1) / n
            for q in (r, r - 0.12):
                k.tube((cx + q * math.cos(t), y, cz + q * math.sin(t)), (cx + q * math.cos(u), y, cz + q * math.sin(u)), 0.022, 0.022, m["timber"], 5)
            if i % 2 == 0:
                k.tube((cx, y, cz), (cx + r * math.cos(t), y, cz + r * math.sin(t)), 0.022, 0.018, m["timber"], 5)
    for i in range(n):
        t = math.tau * (i + 0.5) / n
        p, q = (cx + (r - 0.15) * math.cos(t), cz + (r - 0.15) * math.sin(t)), (cx + (r + 0.07) * math.cos(t), cz + (r + 0.07) * math.sin(t))
        k.poly([(p[0], 2.06, p[1]), (p[0], 2.5, p[1]), (q[0], 2.5, q[1]), (q[0], 2.06, q[1])], [(0, 1, 2, 3)], m["frames"])
    foam = material("mill_foam", (206, 214, 206), (160, 178, 172), scale=9, dirt=0)
    for i in range(16):
        k.ball((cx + 0.55 + rng.uniform(-0.2, 0.7), rng.uniform(2.05, 2.55), 0.02), rng.uniform(0.03, 0.07), foam, 0.3, 1)
    life(k, y1, [("sacks", 1.3), ("wheel", 3.42)], 5)
    ivy(k, x1, y0 + 0.2, 1.0, 0.34, 6, "x")
    return k


def harbour_office():
    """Havenkantoor met klokkentoren en seinmast (3x2)."""
    k, m = Kit("harbour_office"), paints()
    x0, x1, y0, y1, wall, ridge = 0.95, 2.78, 0.3, 1.56, 0.96, 1.44
    walls(k, x0, x1, y0, y1, wall, ridge, m["brick"], m)
    tiled(k, x0, x1, y0, y1, wall, ridge, m["slate"], m, 0.06)
    k.box(x0 - 0.01, x1 + 0.012, y1, y1 + 0.02, 0.5, 0.545, m["quoin"], bevel=0.003)
    for z in (0.17, 0.62):
        row_of_windows(k, m, (1.12, 1.56, 2.42) if z < 0.5 else (1.12, 1.56, 1.99, 2.42), y1, z, 0.2, 0.26, "y", m["blue"] if z > 0.5 else None)
        row_of_windows(k, m, (0.5, 1.06), x1, z, 0.2, 0.26, "x")
    door(k, 1.96, 2.2, 0.44, "y", y1, m["blue"], m)
    letters(k, m, 1.2, 2.5, y1 + 0.022, 0.5)
    # Toren met een klok aan twee kanten en een uitkijk.
    a, b, c, d, top = 0.24, 0.98, 0.5, 1.24, 1.9
    k.box(a, b, c, d, 0, top, m["brick2"], bevel=0.006)
    for z in (0.52, 1.24, top - 0.04):
        k.box(a - 0.03, b + 0.03, c - 0.03, d + 0.03, z, z + 0.05, m["quoin"], bevel=0.004)
    for z in (0.18, 0.72):
        row_of_windows(k, m, (0.51,), d, z, 0.2, 0.3, "y")
    k.tube((0.61, d, 1.56), (0.61, d + 0.02, 1.56), 0.2, 0.2, m["quoin"], 24)
    k.tube((0.61, d, 1.56), (0.61, d + 0.028, 1.56), 0.165, 0.165, m["white"], 24)
    k.tube((b, 0.87, 1.56), (b + 0.02, 0.87, 1.56), 0.2, 0.2, m["quoin"], 24)
    k.tube((b, 0.87, 1.56), (b + 0.028, 0.87, 1.56), 0.165, 0.165, m["white"], 24)
    for dx, dz in ((0.0, 0.12), (0.075, 0.03)):
        k.tube((0.61, d + 0.034, 1.56), (0.61 + dx, d + 0.034, 1.56 + dz), 0.011, 0.008, m["char"], 5)
        k.tube((b + 0.034, 0.87, 1.56), (b + 0.034, 0.87 - dx, 1.56 + dz), 0.011, 0.008, m["char"], 5)
    k.box(a + 0.08, b - 0.08, c + 0.08, d - 0.08, top, top + 0.3, m["glass"], bevel=0.004)
    for x in (a + 0.08, b - 0.11):
        for y in (c + 0.08, d - 0.11):
            k.box(x, x + 0.03, y, y + 0.03, top, top + 0.3, m["white"], bevel=0)
    k.loft([[(a - 0.02, c - 0.02, top + 0.3), (b + 0.02, c - 0.02, top + 0.3), (b + 0.02, d + 0.02, top + 0.3), (a - 0.02, d + 0.02, top + 0.3)], [(0.6, 0.86, top + 0.62), (0.62, 0.86, top + 0.62), (0.62, 0.88, top + 0.62), (0.6, 0.88, top + 0.62)]], m["copper"])
    # Seinmast met ra en vlaggetjes.
    k.tube((2.6, 1.8, 0), (2.6, 1.8, 1.9), 0.026, 0.016, m["white"], 8)
    k.tube((2.3, 1.8, 1.45), (2.9, 1.8, 1.45), 0.012, 0.012, m["white"], 6)
    for i, tone in enumerate(("blue", "band", "white", "green")):
        k.box(2.33 + i * 0.05, 2.45 + i * 0.05, 1.8, 1.805, 1.3 - i * 0.15, 1.4 - i * 0.15, m[tone], bevel=0)
    chimney(k, 2.5, 0.9, 1.2, 1.66, m, 0.075)
    life(k, y1, [("barrel", 1.36), ("bench", 2.36)], 3)
    return k
