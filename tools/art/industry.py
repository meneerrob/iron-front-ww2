"""Nijverheid: steenfabriek, gashouder en garage. Maten in cellen."""
import math
import random

from mathutils import noise

from countryside import chimney, door, tiled, walls
from harbour import across_roof, lattice, letters, paints as harbour_paints, ring
from homestead import life
from studio import Kit, material
from village import row_of_windows


def paints():
    m = harbour_paints()
    m |= {
        "sheet": material("roof_iron", (128, 122, 112), (112, 88, 70), scale=3, contrast=0.8, metallic=0.2, roughness=0.6, dirt=0.6),
        "tank": material("gas_steel", (108, 104, 96), (92, 72, 58), scale=2.4, contrast=0.8, metallic=0.2, roughness=0.6, dirt=0.7, streaks=0.8, streak_scale=5),
        "tank2": material("gas_steel_low", (92, 88, 82), (80, 62, 52), scale=2.4, contrast=0.8, metallic=0.2, roughness=0.6, dirt=0.8, streaks=0.8, streak_scale=5),
        "water": material("tank_water", (54, 66, 62), roughness=0.08, dirt=0, bump=0),
        "raw": material("raw_brick", (176, 126, 94), (158, 108, 80), scale=14, dirt=0.5),
        "fired": material("fired_brick", (170, 84, 60), (146, 70, 52), scale=14, dirt=0.5),
        "clay": material("clay", (138, 98, 66), (112, 78, 52), scale=5, bump=0.9, bump_scale=12),
        "pump": material("pump_red", (166, 52, 42), (138, 42, 36), scale=5, dirt=0.4, chips=0.4),
        "ivory": material("ivory", (222, 214, 190), (202, 192, 166), scale=3, dirt=0.6, streaks=0.4, streak_scale=8),
    }
    return m


def stack(k, m, x, y, top, r=0.2, seed=1):
    """Ronde fabrieksschoorsteen op een vierkante voet."""
    k.box(x - r * 1.5, x + r * 1.5, y - r * 1.5, y + r * 1.5, 0, 0.5, m["brick"])
    k.box(x - r * 1.6, x + r * 1.6, y - r * 1.6, y + r * 1.6, 0.48, 0.55, m["stone"])
    k.tube((x, y, 0.55), (x, y, top), r, r * 0.62, m["brick2"], 24)
    n = int((top - 0.6) / 0.42)
    for i in range(1, n):
        z = 0.55 + (top - 0.55) * i / n
        q = r + (r * 0.62 - r) * i / n + 0.006
        k.tube((x, y, z), (x, y, z + 0.018), q, q, m["char"], 24)
    for z, q, mat in ((top - 0.2, 0.72, "stone"), (top - 0.05, 0.78, "stone"), (top, 0.7, "char")):
        k.tube((x, y, z), (x, y, z + 0.05), r * q, r * q, m[mat], 24)


def pile(k, m, x, y, nx, ny, nz, mat, seed=1):
    """Stapel stenen op een pallet."""
    rng = random.Random(seed)
    w, d, h = 0.1, 0.05, 0.035
    for c in range(nz):
        for a in range(nx):
            for b in range(ny):
                if c == nz - 1 and rng.random() < 0.35:
                    continue
                k.box(x + a * w + 0.002, x + a * w + w - 0.004, y + b * d + 0.002, y + b * d + d - 0.003, c * h, c * h + h - 0.003, m[mat], bevel=0)


def mound(k, mat, x, y, rx, ry, h, seed=1):
    """Hoop kolen, klei of zaagsel met een grillige rand; niets steekt onder de grond uit."""
    n, points, faces = 22, [], []
    for j in range(n + 1):
        for i in range(n + 1):
            a, b = 2.3 * i / n - 1.15, 2.3 * j / n - 1.15
            rough = noise.noise((a * 3, b * 3, seed * 7.3)) * 0.22 + noise.noise((a * 9, b * 9, seed * 3.1)) * 0.1
            points.append((x + a * rx, y + b * ry, max(-0.02, h * (1 - math.hypot(a, b) + rough))))
    for j in range(n):
        for i in range(n):
            a = j * (n + 1) + i
            face = (a, a + 1, a + n + 2, a + n + 1)
            if max(points[v][2] for v in face) > 0:
                faces.append(face)
    k.poly(points, faces, mat)


def brickworks():
    """Steenfabriek: ringoven met schoorsteen, droogloodsen en stapels stenen (6x4)."""
    k, m = Kit("brickworks"), paints()
    # Ringoven: lage, brede romp met schuine wand en boogdeuren, met een open kap erop.
    k.loft([[(0.2, 0.3, 0), (3.6, 0.3, 0), (3.6, 2.3, 0), (0.2, 2.3, 0)], [(0.28, 0.38, 0.72), (3.52, 0.38, 0.72), (3.52, 2.22, 0.72), (0.28, 2.22, 0.72)]], m["brick"])
    k.box(0.2, 3.6, 0.3, 2.3, 0.7, 0.76, m["stone"])
    for i in range(5):
        x = 0.5 + i * 0.62
        arch(k, m, x, 2.3, 0.36, 0.46)
    for y in (0.62, 1.42):
        arch_x(k, m, y, 3.6, 0.36, 0.46)
    for x in (0.34, 1.13, 1.92, 2.71, 3.46):
        for y in (0.42, 2.16):
            k.box(x - 0.03, x + 0.03, y - 0.03, y + 0.03, 0.76, 1.12, m["timber"])
    tiled(k, 0.3, 3.5, 0.36, 2.24, 1.1, 1.72, m["red"], m, 0.14, False)
    k.box(0.4, 3.4, 0.45, 2.15, 0.76, 0.9, m["char"])
    stack(k, m, 4.15, 1.0, 4.1, 0.23)
    # Droogloodsen met open zijkanten.
    for row, y in enumerate((2.62,)):
        for x in (0.3, 1.1, 1.9, 2.7, 3.5):
            for q in (y, y + 0.7):
                k.box(x - 0.025, x + 0.025, q - 0.025, q + 0.025, 0, 0.44, m["timber"])
        for x in (0.42, 1.22, 2.02, 2.82):
            pile(k, m, x, y + 0.14, 5, 8, 9, "raw", row * 9 + int(x * 10))
        tiled(k, 0.24, 3.56, y, y + 0.7, 0.42, 0.72, m["red"], m, 0.1, False)
    # Machinegebouw.
    walls(k, 4.5, 5.75, 1.7, 2.9, 0.76, 1.22, m["brick2"], m)
    tiled(k, 4.5, 5.75, 1.7, 2.9, 0.76, 1.22, m["slate"], m)
    door(k, 4.95, 5.3, 0.5, "y", 2.9, m["green"], m)
    row_of_windows(k, m, (4.62, 5.44), 2.9, 0.26, 0.2, 0.3, "y")
    row_of_windows(k, m, (1.86, 2.24, 2.54), 5.75, 0.26, 0.2, 0.3, "x")
    for i, (x, y) in enumerate(((3.95, 2.0), (3.95, 2.6), (4.2, 3.3), (4.9, 3.3), (5.4, 0.7), (4.8, 0.6))):
        pile(k, m, x, y, 4, 7, (9, 6, 8, 10, 7, 9)[i], "fired", i + 30)
    mound(k, m["clay"], 5.4, 1.2, 0.42, 0.3, 0.3)
    return k


def arch(k, m, x, y, w, h):
    """Boogopening in een gevel langs x."""
    n = 10
    top = [(x + w / 2 - w / 2 * math.cos(math.pi * i / n), h * 0.62 + w * 0.42 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    outline = [(x, 0.02), *top, (x + w, 0.02)]
    k.loft([[(a, q, b) for a, b in outline] for q in (y - 0.12, y + 0.004)], m["char"])
    for (a, b), (c, d) in zip(top, top[1:]):
        k.tube((a, y + 0.004, b), (c, y + 0.004, d), 0.022, 0.022, m["quoin"], 5)


def arch_x(k, m, y, x, w, h):
    n = 10
    top = [(y + w / 2 - w / 2 * math.cos(math.pi * i / n), h * 0.62 + w * 0.42 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    outline = [(y, 0.02), *top, (y + w, 0.02)]
    k.loft([[(q, a, b) for a, b in outline] for q in (x - 0.12, x + 0.004)], m["char"])
    for (a, b), (c, d) in zip(top, top[1:]):
        k.tube((x + 0.004, a, b), (x + 0.004, c, d), 0.022, 0.022, m["quoin"], 5)


def gasholder():
    """Gashouder: stalen klok die in een geleideframe op en neer gaat (4x4)."""
    k, m = Kit("gasholder"), paints()
    c, r = 2.0, 1.56
    k.loft([ring(c, c, r + 0.14, 0, 48), ring(c, c, r + 0.12, 0.34, 48)], m["brick2"])
    k.loft([ring(c, c, r + 0.17, 0.34, 48), ring(c, c, r + 0.17, 0.4, 48)], m["stone"])
    k.loft([ring(c, c, r + 0.02, 0.38, 48), ring(c, c, r + 0.02, 0.405, 48)], m["water"])
    for lo, hi, q, mat in ((0.38, 0.98, r - 0.06, "tank2"), (0.98, 1.56, r - 0.16, "tank")):
        obj = k.loft([ring(c, c, q, lo, 64), ring(c, c, q, hi, 64)], m[mat])
        for face in obj.data.polygons:
            face.use_smooth = len(face.vertices) == 4
        for z in (lo + 0.02, (lo + hi) / 2, hi - 0.03):
            k.loft([ring(c, c, q + 0.012, z, 64), ring(c, c, q + 0.012, z + 0.022, 64)], m["tank2"])
        for x, y, _ in ring(c, c, q + 0.006, 0, 40):
            k.tube((x, y, lo), (x, y, hi), 0.007, 0.007, m["tank2"], 4)
    q = r - 0.16
    dome = [ring(c, c, q * math.cos(t), 1.55 + 0.26 * math.sin(t), 64) for t in (0, 0.25, 0.5, 0.8, 1.1, 1.4, 1.54)]
    obj = k.loft(dome, m["tank"])
    for face in obj.data.polygons:
        face.use_smooth = len(face.vertices) == 4
    for i in range(16):
        a = 2 * math.pi * i / 16
        points = [(c + q * math.cos(t) * math.cos(a), c + q * math.cos(t) * math.sin(a), 1.557 + 0.26 * math.sin(t)) for t in (0, 0.4, 0.8, 1.2, 1.5)]
        for p, s in zip(points, points[1:]):
            k.tube(p, s, 0.008, 0.008, m["tank2"], 4)
    k.tube((c, c, 1.8), (c, c, 1.92), 0.07, 0.07, m["iron"], 10)
    # Geleideframe van twaalf kolommen met drie ringen en kruisschoren.
    posts = ring(c, c, r + 0.13, 0, 12)
    for i, (x, y, _) in enumerate(posts):
        p, s, _ = posts[(i + 1) % 12]
        lattice(k, (x, y, 0.4), (x, y, 2.42), 0.075, m["crane"], 0.012, 11)
        for z in (1.06, 1.74, 2.4):
            k.tube((x, y, z), (p, s, z), 0.022, 0.022, m["crane"], 6)
        for lo, hi in ((0.42, 1.06), (1.06, 1.74), (1.74, 2.4)):
            k.tube((x, y, lo), (p, s, hi), 0.006, 0.006, m["cable"], 4)
            k.tube((p, s, lo), (x, y, hi), 0.006, 0.006, m["cable"], 4)
        k.ball((x, y, 2.46), 0.045, m["crane"], 1, 1)
    # Leidingen en een afsluiter vooraan.
    for a, b in (((3.3, 3.3, 0.12), (3.3, 3.86, 0.12)), ((3.3, 3.86, 0.12), (2.3, 3.86, 0.12))):
        k.tube(a, b, 0.05, 0.05, m["iron"], 10)
    k.tube((2.8, 3.86, 0.12), (2.8, 3.86, 0.32), 0.022, 0.022, m["iron"], 8)
    k.tube((2.8, 3.86, 0.31), (2.8, 3.86, 0.33), 0.08, 0.08, m["pump"], 12)
    return k


def garage():
    """Garage uit de jaren dertig met een afdak (4x3)."""
    k, m = Kit("garage"), paints()
    x0, x1, y0, y1, wall = 0.2, 3.7, 0.25, 1.62, 0.82
    k.box(0.1, 3.9, 1.5, 2.94, 0, 0.012, m["concrete"], bevel=0)
    walls(k, x0, x1, y0, y1, wall, 0, m["ivory"], m)
    k.box(x0 - 0.04, x1 + 0.04, y0 - 0.04, y1 + 0.04, wall - 0.02, wall + 0.05, m["stone"])
    k.box(x0 + 0.06, x1 - 0.06, y0 + 0.06, y1 - 0.08, wall + 0.05, wall + 0.06, m["char"], bevel=0)
    # Getrapte voorgevel met opschrift.
    k.box(0.7, 2.5, y1 - 0.1, y1 + 0.03, wall, wall + 0.34, m["ivory"])
    k.box(1.1, 2.1, y1 - 0.1, y1 + 0.03, wall + 0.34, wall + 0.48, m["ivory"])
    k.box(0.68, 2.52, y1 - 0.11, y1 + 0.045, wall + 0.3, wall + 0.35, m["band"])
    letters(k, m, 0.86, 2.34, y1 + 0.036, wall + 0.12)
    for a in (0.42, 1.42):
        k.box(a, a + 0.8, y1 - 0.01, y1 + 0.012, 0.02, 0.6, m["char"], bevel=0.003)
        k.box(a - 0.03, a + 0.83, y1, y1 + 0.03, 0.6, 0.66, m["band"])
    for i in range(8):
        k.box(1.42 + i * 0.1, 1.51 + i * 0.1, y1 + 0.01, y1 + 0.03, 0.02, 0.6, m["blue"], bevel=0.003)
    k.box(0.5, 1.14, y1 - 0.3, y1 + 0.0, 0.02, 0.24, m["blue"], bevel=0.03)
    door(k, 2.44, 2.62, 0.46, "y", y1, m["blue"], m)
    k.box(2.76, 3.52, y1, y1 + 0.02, 0.16, 0.54, m["white"])
    for i in range(3):
        k.box(2.79 + i * 0.245, 3.01 + i * 0.245, y1 + 0.005, y1 + 0.028, 0.19, 0.51, m["glass"], bevel=0.002)
    row_of_windows(k, m, (0.42, 0.82, 1.22), x1, 0.24, 0.24, 0.3, "x")
    # Afdak op twee kolommen, met de pompen eronder.
    k.box(2.2, 3.82, y1, 2.7, 0.7, 0.77, m["ivory"], bevel=0.02)
    k.box(2.18, 3.84, y1, 2.72, 0.755, 0.79, m["band"], bevel=0.01)
    for x in (2.34, 3.68):
        k.tube((x, 2.56, 0), (x, 2.56, 0.7), 0.045, 0.045, m["ivory"], 12)
    k.box(2.2, 3.82, 2.36, 2.76, 0, 0.05, m["stone"])
    # Banden, vaten en een werkbank.
    for i, (x, y) in enumerate(((0.3, 1.8), (0.33, 2.02))):
        for j in range(4 - i):
            tyre(k, m, x, y, 0.03 + j * 0.055)
    for x, y in ((1.3, 1.78), (1.24, 1.93)):
        k.tube((x, y, 0), (x, y, 0.22), 0.07, 0.07, m["pump"], 14, bevel=0.004)
    return k


def petrol_pumps():
    """Twee benzinepompen op een stoepje, met vaten en een reclamebord (2x1)."""
    k, m = Kit("petrol_pumps"), paints()
    k.box(0.1, 1.9, 0.12, 0.86, 0, 0.05, m["stone"])
    for x in (0.55, 1.05):
        pump(k, m, x, 0.5)
    for x, y in ((1.5, 0.32), (1.68, 0.4), (1.55, 0.56)):
        k.tube((x, y, 0.05), (x, y, 0.28), 0.08, 0.08, m["pump"], 14, bevel=0.004)
    k.tube((0.24, 0.3, 0), (0.24, 0.3, 0.95), 0.018, 0.018, m["iron"], 7)
    k.tube((0.24, 0.29, 1.03), (0.24, 0.31, 1.03), 0.15, 0.15, m["white"], 22)
    k.tube((0.24, 0.31, 1.03), (0.24, 0.316, 1.03), 0.11, 0.11, m["pump"], 22)
    return k


def pump(k, m, x, y):
    k.box(x - 0.075, x + 0.075, y - 0.055, y + 0.055, 0.05, 0.4, m["pump"], bevel=0.015)
    k.box(x - 0.05, x + 0.05, y + 0.05, y + 0.06, 0.26, 0.37, m["white"], bevel=0.002)
    k.tube((x, y, 0.4), (x, y, 0.45), 0.02, 0.02, m["char"], 8)
    k.ball((x, y, 0.51), 0.06, m["lamp"], 1, 2)
    points = [(x + 0.08, y, 0.3), (x + 0.13, y + 0.01, 0.16), (x + 0.11, y + 0.02, 0.1), (x + 0.09, y + 0.03, 0.24)]
    for a, b in zip(points, points[1:]):
        k.tube(a, b, 0.01, 0.01, m["cable"], 6)


def tyre(k, m, x, y, z):
    n = 14
    p = [(x + 0.085 * math.cos(2 * math.pi * i / n), y + 0.085 * math.sin(2 * math.pi * i / n), z) for i in range(n)]
    for a, b in zip(p, p[1:] + p[:1]):
        k.tube(a, b, 0.028, 0.028, m["cable"], 7)


def sawmill():
    """Zagerij: open loods met cirkelzaag, boomstammen en gestapelde planken (5x3)."""
    k, m = Kit("sawmill"), paints()
    m["plank"] = material("fresh_plank", (196, 160, 106), (172, 136, 86), scale=9, dirt=0.4)
    m["bark"] = material("log_bark", (98, 78, 58), (74, 58, 44), scale=8, bump=0.8, bump_scale=30)
    rng = random.Random(4)
    for x in (0.3, 1.24, 2.18, 3.12):
        for y in (0.35, 1.75):
            k.box(x - 0.04, x + 0.04, y - 0.04, y + 0.04, 0, 0.84, m["timber"])
            for s in (-1, 1):
                if 0.3 < x + s * 0.3 < 3.12:
                    k.tube((x, y, 0.56), (x + s * 0.24, y, 0.82), 0.02, 0.02, m["timber"], 5)
    k.box(0.28, 3.14, 0.3, 0.36, 0, 0.84, m["tar"], bevel=0.003)
    tiled(k, 0.26, 3.16, 0.35, 1.75, 0.82, 1.32, m["sheet"], m, 0.14, False)
    # Zaagbank met blad, half onder het dak vandaan.
    k.box(0.5, 3.0, 1.3, 1.66, 0.28, 0.33, m["timber"], bevel=0.004)
    for x in (0.6, 1.4, 2.2, 2.9):
        k.box(x, x + 0.06, 1.34, 1.62, 0, 0.28, m["timber"], bevel=0.004)
    k.tube((1.7, 1.47, 0.34), (1.7, 1.485, 0.34), 0.21, 0.21, m["iron"], 26)
    k.tube((1.9, 1.52, 0.42), (2.96, 1.52, 0.42), 0.085, 0.085, m["bark"], 12)
    # Machinehuis met schoorsteentje.
    walls(k, 3.5, 4.7, 0.35, 1.55, 0.78, 1.24, m["brick2"], m)
    tiled(k, 3.5, 4.7, 0.35, 1.55, 0.78, 1.24, m["red"], m, 0.07)
    door(k, 3.7, 3.94, 0.48, "y", 1.55, m["green"], m)
    row_of_windows(k, m, (4.2,), 1.55, 0.26, 0.26, 0.28, "y")
    row_of_windows(k, m, (0.55, 1.06), 4.7, 0.26, 0.24, 0.28, "x")
    k.tube((3.36, 0.6, 0), (3.36, 0.6, 2.05), 0.075, 0.062, m["iron"], 12)
    k.loft([ring(3.36, 0.6, 0.1, 2.05, 10), ring(3.36, 0.6, 0.02, 2.17, 10)], m["iron"])
    # Stammen in piramide.
    for layer in range(3):
        for i in range(4 - layer):
            y, z = 2.18 + i * 0.19 + layer * 0.095, 0.095 + layer * 0.165
            a, b = 0.3 + rng.uniform(-0.05, 0.05), 2.1 + rng.uniform(-0.08, 0.1)
            k.tube((a, y, z), (b, y, z), 0.095, 0.088, m["bark"], 12)
            k.tube((b, y, z), (b + 0.006, y, z), 0.078, 0.078, m["plank"], 12)
    # Planken met latjes ertussen.
    for bx, by, n in ((2.6, 2.12, 7), (3.7, 2.12, 5), (3.7, 2.56, 8)):
        for layer in range(n):
            for i in range(3):
                y = by + i * 0.12
                k.box(bx + rng.uniform(-0.02, 0.02), bx + 0.92 + rng.uniform(-0.03, 0.03), y, y + 0.11, layer * 0.055, layer * 0.055 + 0.035, m["plank"], bevel=0.002)
            for x in (bx + 0.1, bx + 0.76):
                k.box(x, x + 0.04, by, by + 0.35, layer * 0.055 + 0.035, layer * 0.055 + 0.055, m["timber"], bevel=0)
    dust = material("sawdust", (206, 176, 122), (188, 156, 104), scale=9, bump=0.8, bump_scale=40, dirt=0.2)
    mound(k, dust, 1.2, 1.95, 0.42, 0.18, 0.18)
    mound(k, dust, 2.76, 2.74, 0.2, 0.15, 0.12, 2)
    return k


def power_station():
    """Elektriciteitscentrale: machinehal met hoge ramen, ketelhuis, twee schoorstenen en transformatoren (6x4)."""
    from waterside import arched
    k, m = Kit("power_station"), paints()
    m["insulator"] = material("insulator", (150, 92, 66), (126, 74, 54), scale=6, roughness=0.3, dirt=0.3)
    # Ketelhuis achterin, hoger dan de hal.
    walls(k, 0.25, 4.3, 0.25, 1.3, 1.86, 0, m["brick2"], m)
    k.box(0.2, 4.35, 0.2, 1.35, 1.84, 1.94, m["stone"])
    k.box(0.32, 4.22, 0.32, 1.22, 1.94, 1.95, m["char"], bevel=0)
    k.box(0.7, 3.8, 0.55, 1.0, 1.94, 2.16, m["glass"], bevel=0.004)
    for i in range(12):
        k.box(0.7 + i * 0.28, 0.72 + i * 0.28, 0.54, 1.01, 1.94, 2.17, m["iron"], bevel=0)
    for y in (0.42, 0.86):
        for z in (0.3, 1.1):
            arched(k, m, 4.3, y, z, 0.24, 0.56, "x")
    for x in (1.2, 3.1):
        stack(k, m, x, 0.42, 4.0, 0.2)
    # Machinehal.
    x0, x1, y0, y1, wall, ridge = 0.25, 4.6, 1.3, 2.75, 1.16, 1.6
    walls(k, x0, x1, y0, y1, wall, ridge, m["brick"], m)
    tiled(k, x0, x1, y0, y1, wall, ridge, m["slate"], m, 0.05)
    k.box(x0 + 0.5, x1 - 0.5, (y0 + y1) / 2 - 0.12, (y0 + y1) / 2 + 0.12, ridge - 0.03, ridge + 0.14, m["glass"], bevel=0.004)
    k.box(x0 + 0.46, x1 - 0.46, (y0 + y1) / 2 - 0.16, (y0 + y1) / 2 + 0.16, ridge + 0.14, ridge + 0.17, m["slate"])
    for i in range(7):
        x = x0 + i * 0.708
        k.box(x, x + 0.1, y1, y1 + 0.06, 0, wall - 0.08, m["brick2"], bevel=0.005)
        if i < 6 and i != 4:
            arched(k, m, x + 0.2, y1 + 0.01, 0.2, 0.42, 0.78)
    k.box(x0 - 0.01, x1 + 0.01, y1, y1 + 0.07, wall - 0.13, wall - 0.03, m["quoin"], bevel=0.005)
    door(k, 3.24, 3.72, 0.7, "y", y1 + 0.01, m["green"], m, True)
    for y in (1.5, 2.14):
        arched(k, m, x1, y, 0.2, 0.4, 0.78, "x")
    letters(k, m, 3.1, 3.86, y1 + 0.03, 0.82)
    # Transformatoren met isolatoren en een mast.
    k.box(4.8, 5.85, 0.6, 3.5, 0, 0.03, m["concrete"], bevel=0.005)
    for y in (0.8, 1.7, 2.6):
        k.box(5.0, 5.6, y, y + 0.5, 0.03, 0.5, m["tank"], bevel=0.015)
        for i in range(8):
            k.box(5.6, 5.66, y + 0.03 + i * 0.058, y + 0.06 + i * 0.058, 0.08, 0.45, m["tank2"], bevel=0)
            k.box(5.03 + i * 0.068, 5.06 + i * 0.068, y + 0.5, y + 0.56, 0.08, 0.45, m["tank2"], bevel=0)
        for i in range(3):
            q = 5.12 + i * 0.18
            for s in range(5):
                k.tube((q, y + 0.25, 0.5 + s * 0.035), (q, y + 0.25, 0.525 + s * 0.035), 0.036 - s * 0.003, 0.03 - s * 0.003, m["insulator"], 10)
            k.tube((q, y + 0.25, 0.66), (q, y + 0.25, 0.74), 0.008, 0.008, m["cable"], 5)
    for x in (4.95, 5.7):
        lattice(k, (x, 3.3, 0), (x, 3.3, 1.7), 0.13, m["crane"], 0.012, 8)
    lattice(k, (4.8, 3.3, 1.6), (5.85, 3.3, 1.6), 0.1, m["crane"], 0.01, 7)
    for i in range(3):
        q = 5.0 + i * 0.32
        for s in range(4):
            k.tube((q, 3.3, 1.52 - s * 0.035), (q, 3.3, 1.5 - s * 0.035), 0.03, 0.03, m["insulator"], 8)
        last = (q, 3.3, 1.38)
        for j in range(1, 9):
            f = j / 8
            p = (q + (5.12 + i * 0.18 - q) * f, 3.3 - 0.45 * f, 1.38 - 0.64 * f - 0.18 * math.sin(math.pi * f))
            k.tube(last, p, 0.006, 0.006, m["cable"], 4)
            last = p
    # Kolenberg met een transportband naar het ketelhuis.
    mound(k, m["char"], 1.1, 3.35, 0.8, 0.46, 0.5, 4)
    rng = random.Random(2)
    for _ in range(70):
        a, r = rng.uniform(0, math.tau), rng.uniform(0.8, 1.15)
        k.ball((1.1 + 0.78 * r * math.cos(a), 3.35 + 0.44 * r * math.sin(a), 0.02), rng.uniform(0.02, 0.04), m["char"], 0.8, 1)
    for x in (2.4, 2.85, 3.3):
        tyre(k, m, x, 3.3, 0.03)
        for j in range(3):
            k.tube((x, 3.3, 0.03 + j * 0.07), (x, 3.3, 0.06 + j * 0.07), 0.12, 0.12, m["timber"], 16)
    life(k, y1 + 0.06, [("barrel", 4.3)], 4)
    return k
