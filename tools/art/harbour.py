"""Haven aan een Normandische riviermond: pakhuis, kraan, vuurtoren, vissershuisjes, kade en boten. Maten in cellen."""
import math
import random

from countryside import chimney, door, tiled
from homestead import life
from normandy import mats, stone_walls
from scenery import window
from studio import Kit, material
from village import hipped, row_of_windows


def paints():
    m = mats()
    m |= {
        "crane": material("crane_steel", (96, 108, 104), (74, 84, 82), scale=4, contrast=0.7, dirt=0.7, chips=0.6, chip_color=(128, 78, 50), streaks=0.6, streak_scale=7),
        "cable": material("cable", (40, 38, 36), dirt=0, bump=0),
        "shaft": material("lime_wash", (222, 216, 200), (198, 190, 170), scale=2.4, contrast=0.6, dirt=0.7, bump=0.4, bump_scale=14, streaks=0.4, streak_scale=8),
        "band": material("light_red", (158, 58, 46), (132, 48, 40), scale=4, dirt=0.6, streaks=0.4, streak_scale=8),
        "lamp": material("light_glass", (232, 220, 170), roughness=0.15, dirt=0, bump=0),
        "copper": material("copper_green", (98, 128, 112), (76, 104, 92), scale=5, dirt=0.6, streaks=0.4),
        "quay": material("quay_stone", (150, 142, 124), (112, 104, 88), scale=5, contrast=0.7, dirt=0.8, bump=0.8, bump_scale=14),
        "wet": material("quay_wet", (84, 88, 66), (60, 64, 50), scale=6, contrast=0.7, dirt=0.5, bump=0.8, bump_scale=14),
        "net": material("fishing_net", (118, 98, 68), (86, 70, 50), scale=22, dirt=0.4, bump=1.0, bump_scale=60),
        "hull_blue": material("hull_blue", (58, 86, 108), (42, 66, 86), scale=5, dirt=0.6, chips=0.5, streaks=0.4),
        "hull_red": material("hull_red", (138, 54, 42), (110, 42, 36), scale=5, dirt=0.6, chips=0.5, streaks=0.4),
        "deck": material("boat_deck", (150, 122, 82), (120, 94, 62), scale=10, dirt=0.6),
        "sail": material("brown_sail", (142, 84, 56), (118, 68, 46), scale=6, dirt=0.5),
    }
    return m


def lattice(k, a, b, width, mat, r=0.014, steps=None):
    """Vakwerkligger tussen twee punten: vier staven met schoren."""
    ax, ay, az = a
    bx, by, bz = b
    length = math.dist(a, b)
    d = ((bx - ax) / length, (by - ay) / length, (bz - az) / length)
    flat = math.hypot(d[0], d[1])
    u = (-d[1] / flat, d[0] / flat, 0.0) if flat > 0.05 else (1.0, 0.0, 0.0)
    v = (d[1] * u[2] - d[2] * u[1], d[2] * u[0] - d[0] * u[2], d[0] * u[1] - d[1] * u[0])
    corner = lambda t, i: tuple(p + (q - p) * t + (u[n] * (1, 1, -1, -1)[i] + v[n] * (1, -1, -1, 1)[i]) * width / 2 for n, (p, q) in enumerate(zip(a, b)))
    for i in range(4):
        k.tube(corner(0, i), corner(1, i), r, r, mat, 5)
    steps = steps or max(2, round(length / width / 1.2))
    for s in range(steps):
        for i in range(4):
            j = (i + 1) % 4
            k.tube(corner(s / steps, i), corner((s + 1) / steps, j), r * 0.6, r * 0.6, mat, 4)
            k.tube(corner(s / steps, i), corner(s / steps, j), r * 0.6, r * 0.6, mat, 4)


def warehouse(style=0):
    """Pakhuis van drie lagen met laaddeuren en hijsbalken, twee kappen naast elkaar (4x3)."""
    k, m = Kit("warehouse"), paints()
    y0, y1, wall, ridge = 0.25, 2.55, 1.34, 1.98
    for i, (x0, x1) in enumerate(((0.2, 1.98), (2.0, 3.78))):
        mid = (x0 + x1) / 2
        mat = ("lime", "brick2")[(i + style) % 2]
        # De kopgevels staan aan de waterkant; daarom is alles een kwartslag gedraaid.
        k.box(x0 - 0.02, x1 + 0.02, y0 - 0.02, y1 + 0.02, 0, 0.12, m["stone"])
        k.box(x0, x1, y0, y1, 0.08, wall, m[mat], bevel=0.006)
        k.loft([[(x0, y, wall - 0.01), (x1, y, wall - 0.01), (mid, y, ridge - 0.02)] for y in (y0, y1)], m[mat])
        across_roof(k, x0, x1, y0, y1, wall, ridge, m["slate" if i != style else "red"], m)
        for z in (0.5, 0.92):
            k.box(x0 - 0.012, x1 + 0.012, y0, y1 + 0.014, z, z + 0.03, m["quoin"], bevel=0.003)
        for x in (x0 + 0.02, x1 - 0.1):
            for n in range(12):
                k.box(x - 0.01, x + 0.09 + 0.02 * (n % 2), y1, y1 + 0.016, 0.12 + n * 0.1, 0.205 + n * 0.1, m["quoin"], bevel=0.004)
        # Laaddeuren boven elkaar, met de hijsbalk in de top.
        door(k, mid - 0.24, mid + 0.24, 0.44, "y", y1, m["green" if i else "blue"], m)
        for z in (0.56, 0.98):
            k.box(mid - 0.18, mid + 0.18, y1 - 0.01, y1 + 0.02, z, z + 0.32, m["char"], bevel=0.003)
            for s in (-1, 1):
                a, b = sorted((mid + s * 0.18, mid + s * 0.34))
                k.box(a, b, y1 + 0.005, y1 + 0.03, z, z + 0.32, m["green" if i else "blue"], bevel=0.003)
            k.box(mid - 0.2, mid + 0.2, y1, y1 + 0.1, z - 0.03, z, m["timber"], bevel=0.004)
        k.box(mid - 0.11, mid + 0.11, y1 - 0.01, y1 + 0.02, 1.44, 1.66, m["char"], bevel=0.003)
        k.box(mid - 0.025, mid + 0.025, y1 - 0.2, y1 + 0.3, 1.74, 1.8, m["beam"], bevel=0.004)
        k.tube((mid, y1 + 0.27, 1.75), (mid, y1 + 0.27, 0.9 if i else 0.62), 0.007, 0.007, m["cable"], 5)
        if not i:
            for dx in (-0.06, 0.05):
                k.ball((mid + dx, y1 + 0.27, 0.56), (0.075, 0.06), m["net"], 0.8, 2)
        for x in (x0 + 0.2, x1 - 0.4):
            row_of_windows(k, m, (x,), y1, 0.2, 0.18, 0.2, "y")
            for z in (0.62, 1.04):
                row_of_windows(k, m, (x - 0.02,), y1, z, 0.16, 0.19, "y")
    for y in (0.5, 1.0, 1.5, 2.0):
        for z in (0.2, 0.62, 1.04):
            row_of_windows(k, m, (y,), 3.78, z, 0.17, 0.2, "x")
    letters(k, m, 0.5, 1.7, y1 + 0.02, 1.36)
    cargo(k, m, 1.62, 2.62, 1)
    cargo(k, m, 3.0, 2.64, 5)
    return k


def across_roof(k, x0, x1, y0, y1, wall, ridge, mat, m, over=0.07, rows=9):
    """Zadeldak met de nok langs y, met rijen leien."""
    mid = (x0 + x1) / 2
    for side in (-1, 1):
        edge = mid + side * ((x1 - x0) / 2 + over)
        low = wall - (ridge - wall) * over / ((x1 - x0) / 2)
        k.poly([(mid, y0 - over, ridge), (mid, y1 + over, ridge), (edge, y1 + over, low), (edge, y0 - over, low)], [(0, 1, 2, 3)], m["timber"])
        for r in range(rows):
            xa, xb = mid + (edge - mid) * r / rows, mid + (edge - mid) * (r + 1.12) / rows
            za, zb = ridge + (low - ridge) * r / rows, ridge + (low - ridge) * (r + 1.12) / rows
            n = int((y1 - y0 + 2 * over) / 0.11)
            rng = random.Random(r * 7 + int(x0 * 10) + side)
            points, faces = [], []
            for c in range(n):
                ya, yb = (y0 - over + (y1 - y0 + 2 * over) * (c + f) / n for f in (0.03, 0.97))
                up = 0.012 + rng.uniform(0, 0.012)
                q = len(points)
                points += [(xa, ya, za + up), (xa, yb, za + up), (xb, yb, zb + up + 0.018), (xb, ya, zb + up + 0.018), (xb, yb, zb), (xb, ya, zb)]
                faces += [(q, q + 1, q + 2, q + 3), (q + 3, q + 2, q + 4, q + 5)]
            k.poly(points, faces, mat)
    k.tube((mid, y0 - over, ridge + 0.02), (mid, y1 + over, ridge + 0.02), 0.03, 0.03, mat, 8)
    for side in (-1, 1):
        k.tube((mid, y1 + over, ridge), (mid + side * ((x1 - x0) / 2 + over), y1 + over, low), 0.018, 0.018, m["timber"], 4)


def letters(k, m, x0, x1, y, z):
    """Verweerd opschrift: op deze grootte zijn het alleen streepjes."""
    k.box(x0, x1, y - 0.01, y + 0.004, z - 0.02, z + 0.1, m["cream"], bevel=0.002)
    rng, x = random.Random(int(x0 * 50)), x0 + 0.05
    while x < x1 - 0.08:
        w = rng.choice((0.04, 0.05, 0.055))
        k.box(x, x + w, y, y + 0.01, z + 0.005, z + 0.075, m["char"], bevel=0)
        k.box(x + 0.014, x + w - 0.014, y + 0.002, y + 0.012, z + 0.02, z + 0.06, m["cream"], bevel=0)
        x += w + 0.022 if rng.random() > 0.15 else w + 0.07


def cargo(k, m, x, y, seed):
    rng = random.Random(seed)
    for i in range(3):
        a = x + i * 0.17
        k.tube((a, y + 0.1, 0), (a, y + 0.1, 0.17), 0.065, 0.065, m["timber"], 14, bevel=0.005)
        for z in (0.03, 0.13):
            k.tube((a, y + 0.1, z), (a, y + 0.1, z + 0.012), 0.069, 0.069, m["iron"], 14)
    if rng.random() < 0.8:
        k.tube((x + 0.08, y + 0.12, 0.17), (x + 0.08, y + 0.12, 0.33), 0.065, 0.065, m["timber"], 14, bevel=0.005)
    k.box(x + 0.5, x + 0.72, y + 0.02, y + 0.2, 0, 0.17, m["timber"], bevel=0.006)


def crane():
    """Havenkraan op een portaal, met een vakwerkarm over het water (3x2)."""
    k, m = Kit("harbour_crane"), paints()
    s = m["crane"]
    for x in (0.45, 1.75):
        for y in (0.35, 1.65):
            k.box(x - 0.1, x + 0.1, y - 0.1, y + 0.1, 0, 0.07, m["iron"])
            lattice(k, (x, y, 0.05), (1.1 + (x - 1.1) * 0.72, 1.0 + (y - 1.0) * 0.72, 1.02), 0.09, s, 0.016)
    for y in (0.53, 1.47):
        k.box(0.5, 1.7, y - 0.045, y + 0.045, 0.98, 1.1, s)
    for x in (0.63, 1.57):
        k.box(x - 0.045, x + 0.045, 0.5, 1.5, 0.98, 1.1, s)
    k.box(0.48, 1.72, 0.42, 1.58, 1.1, 1.13, m["deck"], bevel=0.004)
    k.tube((1.1, 1.0, 1.13), (1.1, 1.0, 1.24), 0.4, 0.4, m["iron"], 26)
    # Machinehuis met golfplaten dak.
    k.box(0.62, 1.42, 0.7, 1.3, 1.24, 1.74, m["green"], bevel=0.01)
    for i in range(14):
        k.box(0.62 + i * 0.058, 0.635 + i * 0.058, 1.3, 1.31, 1.25, 1.73, m["green"], bevel=0)
    k.loft([[(x, 0.66, 1.74), (x, 1.34, 1.74), (x, 1.0, 1.92)] for x in (0.56, 1.46)], m["iron"])
    row_of_windows(k, m, (0.9, 1.12), 1.3, 1.46, 0.14, 0.17, "y")
    row_of_windows(k, m, (0.78, 1.04), 1.42, 1.44, 0.18, 0.19, "x")
    k.tube((0.74, 0.85, 1.85), (0.74, 0.85, 2.12), 0.045, 0.04, m["char"], 10)
    k.box(0.36, 0.62, 0.78, 1.22, 1.26, 1.6, m["iron"])
    # Arm met tuien en een haak.
    tip = (2.86, 1.0, 2.98)
    lattice(k, (1.36, 1.0, 1.36), tip, 0.13, s, 0.015)
    lattice(k, (1.0, 1.0, 1.86), (1.0, 1.0, 2.36), 0.1, s, 0.013)
    for y in (0.95, 1.05):
        k.tube((1.0, y, 2.36), (tip[0], y, tip[2]), 0.007, 0.007, m["cable"], 5)
        k.tube((1.0, y, 2.36), (0.45, y, 1.6), 0.007, 0.007, m["cable"], 5)
    k.tube(tip, (2.86, 1.0, 0.86), 0.008, 0.008, m["cable"], 5)
    k.box(2.8, 2.92, 0.96, 1.04, 0.74, 0.88, m["iron"])
    k.box(2.68, 2.98, 0.86, 1.14, 0.4, 0.62, m["timber"], bevel=0.008)
    for dx, dy in ((-0.12, -0.12), (0.1, -0.12), (0.1, 0.12), (-0.12, 0.12)):
        k.tube((2.85, 1.0, 0.76), (2.84 + dx, 1.0 + dy, 0.62), 0.005, 0.005, m["cable"], 4)
    for i in range(9):
        k.box(1.83, 2.0, 1.5 - 0.0 + 0.0, 1.52, 0.1 + i * 0.105, 0.115 + i * 0.105, m["iron"], bevel=0)
    for x in (1.83, 2.0):
        k.tube((x, 1.51, 0), (x, 1.51, 1.12), 0.01, 0.01, m["iron"], 5)
    return k


def ring(cx, cy, r, z, n=24):
    return [(cx + r * math.cos(2 * math.pi * i / n), cy + r * math.sin(2 * math.pi * i / n), z) for i in range(n)]


def lighthouse():
    """Witte vuurtoren met rode band en een wachtershuisje (3x2)."""
    k, m = Kit("lighthouse"), paints()
    c = 1.0
    k.loft([ring(c, c, 0.72, 0), ring(c, c, 0.68, 0.16)], m["stone"])
    radius = lambda z: 0.46 - 0.18 * (z / 3.1) ** 0.8
    levels = [0.14 + i * 0.37 for i in range(9)]
    for i, (a, b) in enumerate(zip(levels, levels[1:])):
        obj = k.loft([ring(c, c, radius(a), a, 32), ring(c, c, radius(b), b, 32)], m["band" if i in (2, 5) else "shaft"])
        for face in obj.data.polygons:
            face.use_smooth = len(face.vertices) == 4
    for i, z in enumerate((0.72, 1.36, 2.0, 2.62)):
        r = radius(z)
        window(k, c + r * 0.985 - 0.012, c - 0.05, z, 0.1, 0.17, "x", m["white"], m["glass"])
        window(k, c - 0.05, c + r * 0.985 - 0.012, z - 0.2, 0.1, 0.17, "y", m["white"], m["glass"])
    top = levels[-1]
    k.loft([ring(c, c, 0.3, top - 0.1), ring(c, c, 0.46, top + 0.02), ring(c, c, 0.46, top + 0.07)], m["stone"])
    for i in range(16):
        x, y, _ = ring(c, c, 0.43, 0, 16)[i]
        p, q, _ = ring(c, c, 0.43, 0, 16)[(i + 1) % 16]
        k.tube((x, y, top + 0.07), (x, y, top + 0.25), 0.007, 0.007, m["char"], 5)
        for z in (0.16, 0.25):
            k.tube((x, y, top + z), (p, q, top + z), 0.007, 0.007, m["char"], 5)
    k.tube((c, c, top + 0.05), (c, c, top + 0.42), 0.22, 0.22, m["lamp"], 12)
    for x, y, _ in ring(c, c, 0.225, 0, 12):
        k.tube((x, y, top + 0.05), (x, y, top + 0.42), 0.01, 0.01, m["char"], 4)
    k.loft([ring(c, c, 0.29, top + 0.42), ring(c, c, 0.26, top + 0.48), ring(c, c, 0.12, top + 0.62), ring(c, c, 0.03, top + 0.67)], m["copper"])
    k.ball((c, c, top + 0.7), 0.04, m["copper"])
    k.tube((c, c, top + 0.7), (c, c, top + 0.92), 0.008, 0.005, m["char"], 5)
    # Wachtershuisje tegen de voet.
    stone_walls(k, 1.4, 2.78, 0.5, 1.5, 0.56, 0.98, m, "cream")
    tiled(k, 1.46, 2.78, 0.5, 1.5, 0.56, 0.98, m["slate"], m, 0.06)
    door(k, 1.9, 2.08, 0.4, "y", 1.5, m["blue"], m)
    row_of_windows(k, m, (1.6, 2.36), 1.5, 0.18, 0.17, 0.2, "y", m["blue"])
    row_of_windows(k, m, (0.9,), 2.78, 0.18, 0.17, 0.2, "x", m["blue"])
    chimney(k, 2.5, 1.0, 0.84, 1.24, m, 0.07)
    life(k, 1.5, [("bench", 2.2), ("barrel", 1.46)], 6)
    return k


def fisher_house(style=0):
    """Laag vissershuisje met netten en een geteerd schuurtje (2x2)."""
    k, m = Kit("fisher"), paints()
    paint = m[("blue", "faded", "green")[style]]
    x0, x1, y0, y1, wall, ridge = 0.16, 1.42, 0.4, 1.42, 0.5, 1.0
    stone_walls(k, x0, x1, y0, y1, wall, ridge, m, ("cream", "lime", "cream")[style])
    k.box(x0 - 0.012, x1 + 0.012, y0, y1 + 0.012, 0.06, 0.16, m["tar"], bevel=0.003)
    tiled(k, x0, x1, y0, y1, wall, ridge, m[("slate", "red", "red")[style]], m, 0.05)
    door(k, 0.68, 0.86, 0.4, "y", y1, paint, m)
    row_of_windows(k, m, (0.32, 1.08), y1, 0.2, 0.17, 0.18, "y", paint)
    chimney(k, x0 + 0.1, 0.91, 0.82, 1.24, m, 0.08)
    k.box(x1, 1.86, 0.5, 1.3, 0, 0.4, m["tar"])
    k.poly([(x1, 0.44, 0.6), (x1, 1.36, 0.6), (1.92, 1.36, 0.4), (1.92, 0.44, 0.4)], [(0, 1, 2, 3)], m["char"])
    door(k, 0.74, 1.0, 0.33, "x", 1.86, m["timber"], m)
    # Netten te drogen op een rek.
    for x in (0.3, 0.86, 1.42):
        k.tube((x, 1.8, 0), (x, 1.8, 0.4), 0.014, 0.012, m["timber"], 6)
    k.tube((0.26, 1.8, 0.38), (1.46, 1.8, 0.38), 0.012, 0.012, m["timber"], 6)
    rng = random.Random(style + 3)
    for i in range(34):
        x = 0.3 + i * 0.033
        low = 0.12 + 0.06 * math.sin(i * 0.7 + style) + rng.uniform(0, 0.04)
        k.tube((x, 1.81, 0.38), (x + 0.03, 1.83, low), 0.005, 0.005, m["net"], 4)
        k.tube((x, 1.81, 0.38), (x - 0.03, 1.83, low), 0.005, 0.005, m["net"], 4)
    for i in range(5):
        k.ball((0.36 + i * 0.24, 1.84, 0.12 + 0.05 * math.sin(i)), 0.022, m["faded"], 1, 1)
    for i in range(2):
        k.box(1.56 + i * 0.02, 1.78 + i * 0.02, 1.44, 1.62, i * 0.1, 0.09 + i * 0.1, m["timber"], bevel=0.005)
    return k


def quay():
    """Stuk kademuur langs x, met de voorkant in het water (4x1). De bovenkant ligt gelijk met de grond."""
    k, m = Kit("quay"), paints()
    rng = random.Random(4)
    # De muur zakt onder de grond weg; het water ligt lager dan de kade.
    for row in range(5):
        x = -0.12 if row % 2 else 0.0
        z = -0.07 - row * 0.085
        while x < 4:
            w = rng.uniform(0.22, 0.34)
            a, b = max(0, x), min(4, x + w)
            k.box(a + 0.004, b - 0.004, 0.0, 0.1 + rng.uniform(0, 0.012), z - 0.08, z, m["wet" if row > 2 else "quay"], bevel=0.008)
            x += w
    for i in range(8):
        k.box(i * 0.5 + 0.004, i * 0.5 + 0.496, -0.18, 0.13, -0.07, 0.012 + rng.uniform(0, 0.006), m["quay"], bevel=0.01)
    for x in (0.9, 2.9):
        k.tube((x, -0.04, 0), (x, -0.04, 0.11), 0.04, 0.034, m["char"], 12)
        k.tube((x, -0.04, 0.1), (x, -0.04, 0.14), 0.055, 0.055, m["char"], 12)
    for x in (1.9, 3.8):
        k.tube((x, 0.17, -0.46), (x, 0.17, 0.06), 0.035, 0.035, m["beam"], 8)
    for i in range(6):
        k.box(0.3, 0.42, 0.12, 0.135, -0.42 + i * 0.075, -0.405 + i * 0.075, m["iron"], bevel=0)
    return k


def coping():
    """Bovenrand van een kade waarvan de muur niet te zien is, langs x met het water erachter (4x1)."""
    k, m = Kit("coping"), paints()
    rng = random.Random(9)
    for i in range(8):
        k.box(i * 0.5 + 0.004, i * 0.5 + 0.496, -0.06, 0.24, -0.07, 0.012 + rng.uniform(0, 0.006), m["quay"], bevel=0.01)
    for x in (0.9, 2.9):
        k.tube((x, 0.12, 0), (x, 0.12, 0.11), 0.04, 0.034, m["char"], 12)
        k.tube((x, 0.12, 0.1), (x, 0.12, 0.14), 0.055, 0.055, m["char"], 12)
    return k


def boat(style=0):
    """Vissersboot aan de kade, met een lage stuurhut (3x1)."""
    k, m = Kit("boat"), paints()
    hull = m[("hull_blue", "hull_red")[style]]
    stations = ((0.12, 0.2, 0.2), (0.4, 0.33, 0.17), (1.1, 0.4, 0.15), (1.9, 0.38, 0.16), (2.5, 0.22, 0.22), (2.86, 0.02, 0.3))
    shift = -0.14
    rings, stripes = [], []
    for x, w, top in stations:
        rings.append([(x, 0.5 - w, top + shift), (x, 0.5 - w * 0.8, -0.3), (x, 0.5 + w * 0.8, -0.3), (x, 0.5 + w, top + shift)])
        stripes.append([(x, 0.5 - w - 0.012, top + shift), (x, 0.5 - w - 0.012, top + shift + 0.05), (x, 0.5 + w + 0.012, top + shift + 0.05), (x, 0.5 + w + 0.012, top + shift)])
    k.loft(rings, hull)
    k.loft(stripes, m["white"])
    k.loft([[(x, 0.5 - w * 0.86, top + shift + 0.054), (x, 0.5 + w * 0.86, top + shift + 0.054), (x, 0.5 + w * 0.86, top + shift + 0.058), (x, 0.5 - w * 0.86, top + shift + 0.058)] for x, w, top in stations], m["deck"])
    k.box(0.5, 0.98, 0.3, 0.7, 0.05, 0.36, m["white"])
    k.box(0.46, 1.02, 0.26, 0.74, 0.36, 0.39, hull)
    for y in (0.36, 0.54):
        k.box(0.975, 0.99, y, y + 0.12, 0.2, 0.31, m["glass"], bevel=0)
    for x in (0.55, 0.77):
        k.box(x, x + 0.16, 0.695, 0.71, 0.2, 0.31, m["glass"], bevel=0)
    k.box(1.3, 1.62, 0.36, 0.64, 0.05, 0.12, m["timber"])
    k.tube((1.8, 0.5, 0.05), (1.8, 0.5, 1.25), 0.024, 0.015, m["timber"], 8)
    k.tube((1.8, 0.5, 0.3), (1.12, 0.5, 0.62), 0.014, 0.012, m["timber"], 6)
    for a in ((2.8, 0.5, 0.2), (0.3, 0.3, 0.1), (0.3, 0.7, 0.1)):
        k.tube((1.8, 0.5, 1.2), a, 0.004, 0.004, m["cable"], 4)
    for i in range(6):
        k.tube((1.76 - i * 0.1, 0.5, 0.33 + i * 0.047), (1.7 - i * 0.1, 0.5, 0.41 + i * 0.047), 0.032, 0.032, m["sail"], 7)
    for i in range(3):
        k.ball((2.05 + i * 0.13, 0.42 + 0.06 * (i % 2), 0.1), (0.09, 0.07), m["net"], 0.5, 2)
    return k
