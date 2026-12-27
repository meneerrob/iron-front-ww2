"""Alles op en rond het vliegveld van missie 7, het landstation en luchtafweer en radar
van de speler. Maten in cellen, oorsprong op de achterste hoek van de voetafdruk."""
import math
import random

import buildings
import luftwaffe
import wrecks
from countryside import chimney, door, tiled
from homestead import ivy, life
from normandy import mats as country_mats
from normandy import row_of_windows, stone_walls
from scenery import leaf_mats, window
from studio import Kit, P, material
from vehicles import star


def mats():
    """Duitse gebouwen van beton en golfplaat, met vlekken verf als camouflage."""
    m = buildings.us_mats()
    m |= {
        "render": material("field_render", (150, 146, 126), (104, 110, 82), scale=1.1, contrast=0.9, dirt=0.8, bump=0.4, bump_scale=14, chips=0.5, chip_size=0.01, streaks=0.55, streak_scale=11, mud=(0.08, 0.5)),
        "sheet": material("field_sheet", (104, 110, 82), (74, 80, 62), scale=0.8, contrast=0.95, metallic=0.2, roughness=0.6, dirt=0.7, streaks=0.5, streak_scale=8, chips=0.5, chip_color=(140, 92, 62), chip_size=0.008, dust=0.2),
        "door": material("field_door", (88, 96, 84), (72, 78, 70), scale=1.5, contrast=0.7, dirt=0.7, streaks=0.6, streak_scale=9, chips=0.8, chip_color=(150, 100, 70), chip_size=0.007),
        "grey": material("field_grey", (112, 118, 118), (84, 90, 92), scale=2.2, contrast=0.8, wear=0.3, dirt=0.7, chips=0.7, chip_size=0.007, streaks=0.5, streak_scale=11, dust=0.2),
        "concrete": material("field_concrete", (158, 154, 142), (124, 120, 108), scale=3, contrast=0.8, dirt=0.8, bump=0.5, bump_scale=16, chips=0.4),
        "red": material("field_red", (168, 48, 38), (140, 40, 34), scale=5, dirt=0.4, chips=0.6),
        "mesh": material("field_mesh", (120, 124, 122), metallic=0.6, roughness=0.5, dirt=0.2, bump=0),
        "cavity": material("field_cavity", (34, 34, 34), (22, 22, 24), scale=2, dirt=0, bump=0),
        "lamp": material("lit", (232, 196, 116), (196, 156, 84), scale=6, dirt=0, bump=0, emission=0.35),
    }
    return m


def roof_cross(k, m, x, y, z, radius):
    """Balkenkreuz op een plat dak."""
    for size, thick, up, mat in ((1.0, 0.38, 0.003, "white"), (0.9, 0.22, 0.006, "dark")):
        a, b = radius * size, radius * thick
        k.box(x - a, x + a, y - b, y + b, z, z + up, m[mat], bevel=0)
        k.box(x - b, x + b, y - a, y + a, z, z + up, m[mat], bevel=0)


def dish(k, m, center, radius, depth, aim, frame="grey"):
    """Schotel van gaas op ribben. Aim is (richting, helling) in radialen, in de maten van het spel."""
    turn, tilt = aim
    forward = (math.cos(turn) * math.cos(tilt), math.sin(turn) * math.cos(tilt), math.sin(tilt))
    side = (-math.sin(turn), math.cos(turn), 0.0)
    up = (side[1] * forward[2] - side[2] * forward[1], side[2] * forward[0] - side[0] * forward[2], side[0] * forward[1] - side[1] * forward[0])
    if up[2] < 0:
        up = tuple(-u for u in up)

    def at(a, r, out=0.0):
        d = depth * r * r + out
        return tuple(center[i] + (side[i] * math.cos(a) + up[i] * math.sin(a)) * radius * r + forward[i] * d for i in range(3))
    # Gaas: dunne ringen en ribben, met een half dicht vlak erachter.
    n, rows = 28, 6
    points = [at(0, 0, -0.012)] + [at(2 * math.pi * i / n, (r + 1) / rows, -0.012) for r in range(rows) for i in range(n)]
    faces = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)]
    faces += [(1 + r * n + i, 1 + r * n + (i + 1) % n, 1 + (r + 1) * n + (i + 1) % n, 1 + (r + 1) * n + i) for r in range(rows - 1) for i in range(n)]
    k.poly(points, faces, m[frame], smooth=True)
    for i in range(n):
        a = 2 * math.pi * i / n
        for r in range(rows):
            if r or i % 4 == 0:
                k.tube(at(a, r / rows), at(a, (r + 1) / rows), 0.0045, 0.0045, m["mesh"], 4)
    for r in range(1, rows + 1):
        thick = 0.014 if r == rows else 0.0045
        for i in range(n):
            k.tube(at(2 * math.pi * i / n, r / rows), at(2 * math.pi * (i + 1) / n, r / rows), thick, thick, m["steel" if r == rows else "mesh"], 5)
    # Dipool in het brandpunt, op drie steunen.
    focus = at(0, 0, radius * 0.75)
    for i in range(3):
        k.tube(at(2 * math.pi * i / 3 + 0.5, 0.75), focus, 0.006, 0.006, m["steel"], 5)
    k.tube(at(0, 0), focus, 0.012, 0.01, m["steel"], 8)
    k.tube(tuple(f - s * 0.09 for f, s in zip(focus, side)), tuple(f + s * 0.09 for f, s in zip(focus, side)), 0.016, 0.016, m["red"], 8)
    return at


def hangar():
    """Hangar met een rond dak van golfplaat en half open schuifdeuren (6x4)."""
    m, k = mats(), Kit("hangar")
    x0, x1, y0, y1, wall, rise = 0.2, 5.8, 0.25, 3.5, 0.55, 1.15
    mid, half = (x0 + x1) / 2, (x1 - x0) / 2

    def arch(y, grow=0.0, n=30):
        return [(mid - (half + grow) * math.cos(math.pi * i / n), y, wall + (rise + grow) * math.sin(math.pi * i / n)) for i in range(n + 1)]
    k.box(0.08, 5.92, 0.12, 3.92, 0, 0.035, m["concrete"], bevel=0.01)
    for x in (1.5, 3.0, 4.5):
        k.box(x - 0.006, x + 0.006, 3.5, 3.9, 0.03, 0.0365, m["crack"], bevel=0)
    # Wanden van beton met steunberen, daarop het dak van golfplaat.
    k.box(x1 - 0.12, x1, y0, y1, 0, wall + 0.02, m["render"], bevel=0.008)
    k.box(x0, x0 + 0.12, y0, y1, 0, wall + 0.02, m["render"], bevel=0.008)
    k.box(x0, x1, y0, y0 + 0.1, 0, wall + 0.02, m["render"], bevel=0.008)
    for i in range(6):
        y = y0 + 0.12 + i * (y1 - y0 - 0.24) / 5
        k.loft([[(x1 - 0.02, y - 0.06, 0), (x1 + 0.12, y - 0.06, 0), (x1, y - 0.06, wall)], [(x1 - 0.02, y + 0.06, 0), (x1 + 0.12, y + 0.06, 0), (x1, y + 0.06, wall)]], m["render"], bevel=0.004)
    for i in range(5):
        y = y0 + 0.26 + i * (y1 - y0 - 0.24) / 5
        k.box(x1, x1 + 0.012, y, y + 0.36, 0.26, 0.44, m["door"], bevel=0.004)
        k.box(x1 + 0.004, x1 + 0.016, y + 0.02, y + 0.34, 0.28, 0.42, m["glass"] if i in (1, 4) else m["pane"], bevel=0)
        for j in range(1, 4):
            k.box(x1 + 0.006, x1 + 0.022, y + 0.09 * j - 0.005, y + 0.09 * j + 0.005, 0.27, 0.43, m["door"], bevel=0)
    ribs = int((y1 - y0) / 0.055)
    rings = [arch(y0 - 0.05 + (y1 - y0 + 0.1) * i / ribs, 0.014 if i % 2 else 0.0) for i in range(ribs + 1)]
    points, n = [p for ring in rings for p in ring], len(rings[0])
    k.poly(points, [(r * n + i, r * n + i + 1, r * n + n + i + 1, r * n + n + i) for r in range(ribs) for i in range(n - 1)], m["sheet"], smooth=True)
    # Naden tussen de platen, ontluchters op de nok en een dakgoot.
    for y in (y0 - 0.04, y0 + 0.8, y0 + 1.62, y0 + 2.44, y1 + 0.04):
        ring = arch(y, 0.022)
        for a, b in zip(ring, ring[1:]):
            k.tube(a, b, 0.016, 0.016, m["steel"], 5)
    for y in (0.75, 1.55, 2.35, 3.1):
        buildings.vent(k, m, mid, y, wall + rise, 0.11)
    k.tube((x1 + 0.03, y0, wall + 0.01), (x1 + 0.03, y1, wall + 0.01), 0.024, 0.024, m["steel"], 7)
    k.tube((x1 + 0.04, y1 - 0.12, wall), (x1 + 0.04, y1 - 0.12, 0.03), 0.018, 0.018, m["steel"], 7)
    # Gevel met een brede opening; de schuifdeuren staan half open.
    open0, open1, height = 1.05, 4.95, 1.08
    ring = arch(y1 - 0.02)
    front = [(x0, y1 - 0.02, 0), (open0, y1 - 0.02, 0), (open0, y1 - 0.02, height), (open1, y1 - 0.02, height), (open1, y1 - 0.02, 0), (x1, y1 - 0.02, 0)] + ring[::-1]
    k.poly(front + [(p[0], y1 - 0.1, p[2]) for p in front], [tuple(range(len(front)))], m["render"])
    back = arch(y0 + 0.12, -0.06)
    k.poly([(x0 + 0.1, y0 + 0.12, 0), *back, (x1 - 0.1, y0 + 0.12, 0)], [tuple(range(len(back) + 2))], m["cavity"])
    k.box(open0 - 0.7, open1 + 0.7, y1 - 0.01, y1 + 0.09, height, height + 0.09, m["steel"], bevel=0.008)
    for a, y in ((0.42, 0.055), (0.98, 0.02), (4.3, 0.02), (4.88, 0.055)):
        k.box(a, a + 0.66, y1 + y - 0.015, y1 + y + 0.015, 0.03, height, m["door"], bevel=0.004)
        for j in range(5):
            k.box(a + 0.03 + j * 0.145, a + 0.05 + j * 0.145, y1 + y + 0.012, y1 + y + 0.03, 0.05, height - 0.02, m["door"], bevel=0.002)
        for z in (0.1, 0.56, 0.98):
            k.box(a + 0.01, a + 0.65, y1 + y + 0.012, y1 + y + 0.034, z, z + 0.03, m["door"], bevel=0.002)
        k.box(a + 0.1, a + 0.56, y1 + y + 0.014, y1 + y + 0.026, 0.68, 0.86, m["pane"], bevel=0)
    # Bovenlicht in de boog, met roeden, en een nummerbord.
    fan = [(mid - 1.35 * math.cos(math.pi * i / 16), y1 + 0.004, 1.24 + 0.3 * math.sin(math.pi * i / 16)) for i in range(17)]
    k.poly(fan, [tuple(range(17))], m["glass"])
    for i in range(1, 16, 2):
        k.tube((fan[i][0], y1 + 0.012, 1.24), (fan[i][0], y1 + 0.012, fan[i][2]), 0.009, 0.009, m["steel"], 4)
    for a, b in zip(fan, fan[1:]):
        k.tube(a, b, 0.018, 0.018, m["steel"], 5)
    for x in (1.35, 4.65):
        k.tube((x, y1, 1.36), (x, y1 + 0.16, 1.4), 0.01, 0.01, m["steel"], 6)
        k.tube((x, y1 + 0.16, 1.35), (x, y1 + 0.16, 1.41), 0.06, 0.015, m["door"], 12)
        k.ball((x, y1 + 0.16, 1.35), 0.024, m["lamp"], 1, 2)
    # Binnen staat een jager met zijn neus in de opening.
    plane = luftwaffe.messerschmitt()
    plane.root.rotation_euler = (0, -math.radians(11), -math.pi / 2)
    plane.root.location = P(2.9, 2.75, 0.035 + 1.78 * luftwaffe.PARKED)
    k.objects += plane.objects
    # Werkplaats ervoor: vaten, kisten, een trap en banden.
    for x, y in ((0.3, 3.68), (0.5, 3.72), (0.38, 3.86)):
        buildings.drum(k, m, x, y, 0.035)
    buildings.crate(k, m, 5.42, 3.62, 0.035, 0.2)
    buildings.crate(k, m, 5.64, 3.64, 0.035, 0.16)
    buildings.crate(k, m, 5.45, 3.63, 0.21, 0.14)
    for z in range(3):
        buildings.tyre(k, m, 5.2, 3.76, 0.06 + z * 0.045)
    buildings.worn_pad(k, m, 6, 4, 5, slabs=False, stains=((2.2, 3.72, 0.12), (3.8, 3.7, 0.09)))
    return k


def control_tower():
    """Verkeerstoren: twee lagen met een glazen kamer en omloop op het dak (3x2)."""
    m, k = mats(), Kit("tower")
    k.box(0.06, 2.94, 0.06, 1.94, 0, 0.04, m["concrete"], bevel=0.01)
    k.box(0.2, 2.75, 0.25, 1.65, 0.03, 0.78, m["render"], bevel=0.01)
    k.box(0.14, 2.81, 0.19, 1.71, 0.78, 0.85, m["concrete"], bevel=0.01)
    k.box(0.95, 2.3, 0.35, 1.5, 0.84, 1.55, m["render"], bevel=0.01)
    k.box(0.72, 2.53, 0.12, 1.73, 1.55, 1.63, m["concrete"], bevel=0.012)
    # Ramen met betonnen lateien; een deel is verlicht.
    for i, x in enumerate((0.36, 0.78, 1.72, 2.14)):
        window(k, x, 1.65, 0.34, 0.24, 0.26, "y", m["frame"], m["glass"] if i in (0, 3) else m["pane"])
        k.box(x - 0.04, x + 0.28, 1.65, 1.68, 0.62, 0.66, m["concrete"], bevel=0.004)
    for i, y in enumerate((0.45, 0.86, 1.26)):
        window(k, 2.75, y, 0.34, 0.22, 0.26, "x", m["frame"], m["glass"] if i == 1 else m["pane"])
        k.box(2.75, 2.78, y - 0.04, y + 0.26, 0.62, 0.66, m["concrete"], bevel=0.004)
    for x in (1.1, 1.5, 1.9):
        window(k, x, 1.5, 1.04, 0.22, 0.26, "y", m["frame"], m["glass"] if x == 1.5 else m["pane"])
    for y in (0.55, 1.05):
        window(k, 2.3, y, 1.04, 0.22, 0.26, "x", m["frame"], m["pane"])
    # Deur met zandzakken.
    k.box(1.22, 1.52, 1.65, 1.675, 0.04, 0.5, m["door"], bevel=0.005)
    k.box(1.14, 1.6, 1.65, 1.84, 0.53, 0.57, m["concrete"], bevel=0.006)
    buildings.wall_lamp(k, m, 1.62, 1.65, 0.5)
    buildings.sandbags(k, m, [(1.02, 1.74 + i * 0.12, math.pi / 2) for i in range(2)] + [(1.74, 1.74 + i * 0.12, math.pi / 2) for i in range(2)] + [(2.86, 0.35 + i * 0.145, math.pi / 2) for i in range(8)], 4, 3)
    # Omloop met reling.
    for x in [0.75 + i * 1.75 / 8 for i in range(9)]:
        for y in (0.15, 1.7):
            k.tube((x, y, 1.62), (x, y, 1.84), 0.009, 0.009, m["steel"], 5)
    for y in [0.15 + i * 1.55 / 7 for i in range(8)]:
        for x in (0.75, 2.5):
            k.tube((x, y, 1.62), (x, y, 1.84), 0.009, 0.009, m["steel"], 5)
    for z in (1.73, 1.84):
        for a, b in (((0.75, 0.15), (2.5, 0.15)), ((2.5, 0.15), (2.5, 1.7)), ((2.5, 1.7), (0.75, 1.7)), ((0.75, 1.7), (0.75, 0.15))):
            k.tube((*a, z), (*b, z), 0.009, 0.009, m["steel"], 5)
    # Glazen kamer: schuine ruiten met stijlen en een overstekend dak.
    low, high = (1.05, 2.2, 0.42, 1.42), (0.99, 2.26, 0.36, 1.48)
    ring = lambda box, z: [(box[0], box[2], z), (box[1], box[2], z), (box[1], box[3], z), (box[0], box[3], z)]
    k.loft([ring(low, 1.62), ring(low, 1.76)], m["grey"], bevel=0.005)
    k.loft([ring(low, 1.76), ring(high, 2.06)], m["glass"])
    for t in [i / 6 for i in range(7)]:
        k.tube((low[0] + (low[1] - low[0]) * t, low[3] + 0.004, 1.76), (high[0] + (high[1] - high[0]) * t, high[3] + 0.004, 2.06), 0.013, 0.013, m["grey"], 5)
        k.tube((low[1] + 0.004, low[2] + (low[3] - low[2]) * t, 1.76), (high[1] + 0.004, high[2] + (high[3] - high[2]) * t, 2.06), 0.013, 0.013, m["grey"], 5)
    k.box(0.88, 2.37, 0.25, 1.59, 2.06, 2.13, m["sheet"], bevel=0.015)
    buildings.vent(k, m, 1.25, 0.6, 2.13, 0.09)
    # Mast met windzak en een lamp, en een draaibaar baken.
    k.tube((2.1, 0.5, 2.12), (2.1, 0.5, 2.95), 0.013, 0.008, m["steel"], 7)
    k.ball((2.1, 0.5, 2.96), 0.02, m["red"], 1, 2)
    for i in range(5):
        x, r = 2.1 - i * 0.09, 0.055 - i * 0.006
        k.tube((x, 0.5 + i * 0.03, 2.82 - i * i * 0.008), (x - 0.09, 0.53 + i * 0.03, 2.82 - (i + 1) ** 2 * 0.008), r, r - 0.006, m["red"] if i % 2 == 0 else m["white"], 12)
    k.tube((1.5, 0.95, 2.12), (1.5, 0.95, 2.2), 0.07, 0.07, m["steel"], 14)
    k.tube((1.47, 0.95, 2.26), (1.56, 0.98, 2.28), 0.075, 0.085, m["grey"], 16)
    k.ball((1.565, 0.98, 2.28), 0.06, m["lamp"], 0.9, 2)
    # Laag dak: antennes, een ladder en een luchtafweermitrailleur achter zakken.
    buildings.antenna(k, m, 0.42, 0.45, 0.85, 0.75)
    buildings.ladder(k, m, 0.9, 0.9, 0.85, 1.6, "x")
    for i in range(7):
        a = math.pi * 2 * i / 7
        k.ball((0.55 + 0.2 * math.cos(a), 1.32 + 0.2 * math.sin(a), 0.89), (0.08, 0.055), m["sand"], 0.7, 2)
    k.tube((0.55, 1.32, 0.85), (0.55, 1.32, 1.06), 0.014, 0.014, m["steel"], 6)
    k.tube((0.45, 1.27, 1.03), (0.75, 1.42, 1.2), 0.018, 0.012, m["steel"], 7)
    buildings.crate(k, m, 0.24, 1.72, 0.04, 0.17)
    buildings.drum(k, m, 0.56, 1.8, 0.04)
    k.leaves([(0.25 + i * 0.35, 0.2, 0.03, 0.05) for i in range(7)], 200, 0.017, leaf_mats("hedge")[:3], 4)
    return k


def airfield_fence(length=4):
    """Hoog hek van gaas aan betonnen palen, met prikkeldraad bovenop (4x1)."""
    m, k = mats(), Kit("airfield_fence")
    y, top = 0.5, 0.46
    for x in range(length + 1):
        x = min(max(x, 0.03), length - 0.03)
        k.box(x - 0.025, x + 0.025, y - 0.025, y + 0.025, 0, top, m["concrete"], bevel=0.006)
        k.tube((x, y, top - 0.01), (x, y + 0.09, top + 0.1), 0.02, 0.014, m["concrete"], 5)
    for i in range(3):
        for x in range(length):
            k.tube((x, y + 0.03 * i, top + 0.02 + i * 0.036), (x + 1, y + 0.03 * i, top + 0.02 + i * 0.036), 0.005, 0.005, m["steel"], 4)
            for j in range(9):
                a = x + (j + 0.5) / 9
                k.tube((a - 0.012, y + 0.03 * i, top + 0.006 + i * 0.036), (a + 0.012, y + 0.03 * i, top + 0.034 + i * 0.036), 0.003, 0.003, m["steel"], 3)
    # Ruiten van draad.
    pitch, low, high = 0.08, 0.02, top - 0.03
    rise = high - low
    for i in range(int(length / pitch) + int(rise / pitch) + 1):
        for way in (1, -1):
            a = i * pitch - (rise if way > 0 else 0)
            b = a + rise
            c, d = max(a, 0), min(b, length)
            if d <= c:
                continue
            za, zb = (low + (c - a), low + (d - a)) if way > 0 else (high - (c - a), high - (d - a))
            k.tube((c, y, za), (d, y, zb), 0.0036, 0.0036, m["mesh"], 3)
    for z in (low, high):
        k.tube((0, y, z), (length, y, z), 0.007, 0.007, m["steel"], 4)
    k.leaves([(0.2 + i * 0.4, y, 0.01, 0.05) for i in range(length * 2 + 1)], 160, 0.018, leaf_mats("hedge")[:3], 8)
    return k


def gate_post():
    """Wachthuisje met schuine strepen en een geheven slagboom (1x1)."""
    m, k = mats(), Kit("gate")
    k.box(0.12, 0.62, 0.16, 0.62, 0, 0.62, m["white"], bevel=0.006)
    for i in range(4):
        z = 0.02 + i * 0.16
        k.poly([(0.12, 0.6245, z), (0.62, 0.6245, z + 0.12), (0.62, 0.6245, z + 0.2), (0.12, 0.6245, z + 0.08)], [(0, 1, 2, 3)], m["red"])
        k.poly([(0.6245, 0.16, z + 0.0), (0.6245, 0.62, z + 0.11), (0.6245, 0.62, z + 0.19), (0.6245, 0.16, z + 0.08)], [(0, 1, 2, 3)], m["red"])
    k.box(0.625, 0.632, 0.26, 0.52, 0.0, 0.5, m["cavity"], bevel=0)
    k.box(0.26, 0.48, 0.625, 0.632, 0.32, 0.46, m["glass"], bevel=0)
    k.loft([[(0.04, 0.08, 0.62), (0.72, 0.08, 0.62), (0.72, 0.7, 0.62), (0.04, 0.7, 0.62)], [(0.33, 0.35, 0.8), (0.41, 0.35, 0.8), (0.41, 0.43, 0.8), (0.33, 0.43, 0.8)]], m["sheet"], bevel=0.008)
    k.box(0.72, 0.86, 0.72, 0.86, 0, 0.3, m["grey"], bevel=0.01)
    for i in range(9):
        a, b = i / 9, (i + 1) / 9
        at = lambda t: (0.79, 0.8 + 0.42 * (t - 0.15), 0.27 + 1.25 * (t - 0.12))
        k.tube(at(a), at(b), 0.022, 0.022, m["red"] if i % 2 == 0 else m["white"], 8)
    k.box(0.75, 0.83, 0.66, 0.76, 0.08, 0.2, m["steel"], bevel=0.01)
    buildings.wall_lamp(k, m, 0.55, 0.62, 0.56)
    buildings.sandbags(k, m, [(0.16 + i * 0.145, 0.88, 0) for i in range(4)], 3, 9)
    return k


def radar_station():
    """Duitse radarpost: een grote schotel op een betonnen sokkel, met een bunker (3x3)."""
    m, k = mats(), Kit("radar")
    x, y = 1.25, 1.25
    k.ball((1.5, 1.5, -0.03), (1.45, 1.45), m["earth"], 0.035, 4)
    octagon = lambda r, z: [(x + r * math.cos(math.pi * (i + 0.5) / 4), y + r * math.sin(math.pi * (i + 0.5) / 4), z) for i in range(8)]
    k.loft([octagon(0.78, 0), octagon(0.74, 0.32)], m["concrete"], bevel=0.015)
    k.loft([octagon(0.66, 0.32), octagon(0.62, 0.42)], m["render"], bevel=0.01)
    k.tube((x, y, 0.42), (x, y, 0.5), 0.42, 0.42, m["steel"], 30, bevel=0.01)
    # Draaibare cabine met armen die de schotel dragen.
    turn, tilt = math.radians(62), math.radians(24)
    c, s = math.cos(turn), math.sin(turn)
    place = lambda a, b, z: (x + a * c - b * s, y + a * s + b * c, z)
    k.loft([[place(a, b, z) for a, b in ((-0.34, -0.3), (0.2, -0.3), (0.2, 0.3), (-0.34, 0.3))] for z in (0.5, 0.98)], m["grey"], bevel=0.02)
    k.loft([[place(a, b, z) for a, b in ((-0.37, -0.33), (0.23, -0.33), (0.23, 0.33), (-0.37, 0.33))] for z in (0.98, 1.02)], m["sheet"], bevel=0.01)
    for b in (-0.34, 0.34):
        k.loft([[place(-0.1, b - 0.025, 0.6), place(0.14, b - 0.025, 0.6), place(0.1, b - 0.025, 1.3), place(-0.02, b - 0.025, 1.3)],
                [place(-0.1, b + 0.025, 0.6), place(0.14, b + 0.025, 0.6), place(0.1, b + 0.025, 1.3), place(-0.02, b + 0.025, 1.3)]], m["grey"], bevel=0.008)
    center = place(0.12, 0, 1.28)
    at = dish(k, m, center, 0.86, 0.26, (turn, tilt))
    # Ribben en tegengewicht achter de schotel.
    for i in range(8):
        a = 2 * math.pi * i / 8
        k.tube(at(a, 0.08, -0.17), at(a, 0.85, -0.03), 0.013, 0.01, m["steel"], 5)
    k.tube(place(-0.02, -0.38, 1.26), place(-0.02, 0.38, 1.26), 0.04, 0.04, m["steel"], 12)
    k.box(x - 0.32, x - 0.08, y - 0.34, y - 0.1, 1.02, 1.12, m["grey"], bevel=0.02)
    # Trap op de sokkel.
    for i in range(4):
        k.box(1.96 + i * 0.0, 2.2 - i * 0.055, 1.12, 1.4, i * 0.08, i * 0.08 + 0.08, m["concrete"], bevel=0.005)
    # Bunker voor de bediening, half in de grond, met aggregaat en kabels.
    k.box(1.75, 2.8, 2.0, 2.75, 0, 0.42, m["render"], bevel=0.012)
    k.box(1.68, 2.87, 1.93, 2.82, 0.42, 0.52, m["concrete"], bevel=0.02)
    k.box(2.8, 2.815, 2.2, 2.46, 0.0, 0.36, m["door"], bevel=0.004)
    window(k, 1.9, 2.75, 0.2, 0.24, 0.13, "y", m["grey"], m["glass"])
    window(k, 2.36, 2.75, 0.2, 0.24, 0.13, "y", m["grey"], m["pane"])
    buildings.wall_lamp(k, m, 2.8, 2.56, 0.36, "x")
    roof_cross(k, m, 2.28, 2.38, 0.523, 0.18)
    buildings.antenna(k, m, 1.85, 2.1, 0.52, 0.62)
    buildings.pipe(k, m, [(1.98, 1.5, 0.05), (2.3, 1.62, 0.05), (2.3, 2.0, 0.05), (2.3, 2.0, 0.3)], 0.02, "dark")
    k.box(0.25, 0.78, 2.3, 2.66, 0.06, 0.36, m["grey"], bevel=0.02)
    for i in range(6):
        k.box(0.3 + i * 0.075, 0.34 + i * 0.075, 2.66, 2.668, 0.14, 0.3, m["cavity"], bevel=0)
    k.tube((0.36, 2.42, 0.36), (0.36, 2.42, 0.52), 0.022, 0.022, m["rust"], 8)
    buildings.pipe(k, m, [(0.78, 2.45, 0.1), (1.25, 2.4, 0.03), (1.75, 2.4, 0.03)], 0.018, "dark")
    for a, b in ((0.95, 2.72), (1.14, 2.74)):
        buildings.drum(k, m, a, b, 0.02)
    ring = [(0.32 + i * 0.145, 2.86, 0) for i in range(9)] + [(2.92, 1.0 + i * 0.145, math.pi / 2) for i in range(6)]
    buildings.sandbags(k, m, ring, 3, 6)
    k.leaves([(0.2 + 0.3 * i, 0.35, 0.03, 0.07) for i in range(8)], 320, 0.02, leaf_mats("hedge")[:3], 5)
    return k


def searchlight():
    """Zoeklicht op een onderstel; de bundel zelf komt uit het spel (1x1)."""
    m, k = mats(), Kit("searchlight")
    k.box(0.2, 0.8, 0.28, 0.72, 0.08, 0.13, m["grey"], bevel=0.01)
    for x, y in ((0.3, 0.24), (0.7, 0.24), (0.3, 0.76), (0.7, 0.76)):
        k.tube((x, y - 0.03, 0.09), (x, y + 0.03, 0.09), 0.09, 0.09, m["dark"], 16, bevel=0.01)
        k.tube((x, y - 0.034, 0.09), (x, y + 0.034, 0.09), 0.045, 0.045, m["grey"], 12)
    k.tube((0.5, 0.5, 0.13), (0.5, 0.5, 0.18), 0.15, 0.15, m["steel"], 20)
    for s in (-1, 1):
        k.box(0.46, 0.54, 0.5 + s * 0.235 - 0.015, 0.5 + s * 0.235 + 0.015, 0.16, 0.46, m["grey"], bevel=0.008)
    k.box(0.44, 0.56, 0.27, 0.73, 0.16, 0.2, m["grey"], bevel=0.008)
    # Trommel, bijna recht omhoog, met een geribde achterkant en een heldere lens.
    axis = (0.24, 0.24, 0.94)
    at = lambda d: tuple(c + a * d for c, a in zip((0.5, 0.5, 0.44), axis))
    k.tube(at(-0.15), at(0.16), 0.2, 0.215, m["grey"], 30, bevel=0.012)
    k.tube(at(-0.2), at(-0.15), 0.1, 0.2, m["steel"], 24)
    for d in (-0.1, 0.0, 0.1):
        k.tube(at(d - 0.008), at(d + 0.008), 0.222, 0.222, m["steel"], 30)
    lens = material("lens", (246, 244, 226), dirt=0, bump=0, emission=1.6)
    k.tube(at(0.15), at(0.168), 0.19, 0.19, lens, 30, smooth=False)
    for i in range(7):
        b = (i - 3) * 0.055
        reach = math.sqrt(0.19 ** 2 - b * b)
        c = at(0.172)
        k.tube((c[0] - reach * 0.97, c[1] + b, c[2] + reach * 0.24 - b * 0.24), (c[0] + reach * 0.97, c[1] + b, c[2] - reach * 0.24 - b * 0.24), 0.005, 0.005, m["steel"], 4)
    buildings.pipe(k, m, [(0.56, 0.66, 0.16), (0.8, 0.86, 0.02), (0.96, 0.9, 0.02)], 0.012, "dark")
    buildings.crate(k, m, 0.06, 0.8, 0, 0.13)
    return k


def fuel_dump():
    """Brandstoftank op betonnen steunen, met vaten en een kar met bommen (3x2)."""
    m, k = mats(), Kit("fuel")
    k.ball((1.5, 1.0, -0.03), (1.45, 0.95), m["earth"], 0.04, 4)
    for x in (0.55, 1.2, 1.85):
        k.box(x - 0.06, x + 0.06, 0.3, 0.86, 0, 0.24, m["concrete"], bevel=0.01)
    k.tube((0.3, 0.58, 0.45), (2.1, 0.58, 0.45), 0.29, 0.29, m["sheet"], 34, bevel=0.03)
    for x in (0.34, 0.9, 1.5, 2.06):
        k.tube((x - 0.014, 0.58, 0.45), (x + 0.014, 0.58, 0.45), 0.3, 0.3, m["steel"], 34)
    k.tube((1.2, 0.58, 0.72), (1.2, 0.58, 0.8), 0.08, 0.08, m["steel"], 14)
    buildings.pipe(k, m, [(2.1, 0.62, 0.32), (2.3, 0.62, 0.32), (2.3, 0.62, 0.05), (2.3, 1.1, 0.05)], 0.02)
    k.tube((2.3, 0.6, 0.32), (2.3, 0.66, 0.32), 0.045, 0.045, m["red"], 12)
    buildings.ladder(k, m, 0.62, 0.9, 0.02, 0.62)
    rng = random.Random(4)
    for i in range(4):
        for j in range(2):
            buildings.drum(k, m, 2.5 + j * 0.2, 0.24 + i * 0.2, 0.02, "rust" if rng.random() < 0.3 else "drum")
    # Bommenkar.
    k.box(0.45, 1.65, 1.35, 1.65, 0.12, 0.17, m["grey"], bevel=0.01)
    for x in (0.65, 1.45):
        for y in (1.32, 1.68):
            k.tube((x, y - 0.025, 0.08), (x, y + 0.025, 0.08), 0.08, 0.08, m["dark"], 16)
    k.tube((1.65, 1.5, 0.14), (2.05, 1.5, 0.05), 0.014, 0.014, m["steel"], 6)
    for x in (0.52, 1.1):
        for y in (1.42, 1.58):
            for a, b, r0, r1 in ((0.0, 0.07, 0.02, 0.06), (0.07, 0.3, 0.06, 0.068), (0.3, 0.42, 0.068, 0.025)):
                k.tube((x + a, y, 0.235), (x + b, y, 0.235), r0, r1, m["olive2"], 14)
            k.box(x + 0.4, x + 0.48, y - 0.05, y + 0.05, 0.23, 0.24, m["olive2"], bevel=0)
            k.box(x + 0.4, x + 0.48, y - 0.005, y + 0.005, 0.185, 0.285, m["olive2"], bevel=0)
    buildings.sandbags(k, m, [(0.2 + i * 0.145, 1.88, 0) for i in range(14)], 3, 12)
    k.leaves([(0.25 + i * 0.3, 0.2, 0.03, 0.06) for i in range(9)], 260, 0.018, leaf_mats("hedge")[:3], 3)
    return k


def fuel_wreck():
    """Uitgebrande en opengescheurde brandstoftank."""
    k, m, rng = fuel_dump(), wrecks.burnt(), random.Random(12)
    for obj in list(k.objects):
        kind = obj.data.materials[0].name
        if kind.startswith(("camo", "leaf", "bush")) or (kind == "field_sheet" and rng.random() < 0.3):
            wrecks.remove(k, obj)
        elif kind not in ("sandbag", "field_concrete", "dirt"):
            obj.data.materials[0] = m[rng.choice(("metal", "dark"))]
    wrecks.crumple(k, 0.09, 4.0)
    return k


def country_station():
    """Klein landstation: één verdieping met een hoger middenstuk en een luifel (4x2)."""
    m, k = country_mats(), Kit("halt")
    slate, paint, front = m["slate"], m["green"], 1.45
    stone_walls(k, 0.2, 3.8, 0.35, front, 0.72, 1.22, m)
    tiled(k, 0.2, 3.8, 0.35, front, 0.72, 1.22, slate, m, 0.08)
    stone_walls(k, 1.4, 2.6, 0.28, front + 0.08, 1.12, 1.62, m)
    tiled(k, 1.4, 2.6, 0.28, front + 0.08, 1.12, 1.62, slate, m, 0.07)
    row_of_windows(k, m, (0.42, 0.92, 2.86, 3.34), front, 0.2, 0.22, 0.36, "y", paint)
    row_of_windows(k, m, (1.62, 2.12), front + 0.08, 0.72, 0.2, 0.28, "y", paint)
    row_of_windows(k, m, (0.68,), 3.8, 0.22, 0.24, 0.36, "x", paint)
    door(k, 1.84, 2.16, 0.52, "y", front + 0.08, paint, m, True)
    chimney(k, 0.62, 0.9, 0.95, 1.5, m, 0.08)
    chimney(k, 3.3, 0.9, 0.95, 1.5, m, 0.08)
    iron = material("cast_iron", (52, 74, 62), (42, 60, 50), scale=6, wear=0.3)
    pane = material("canopy", (150, 170, 172), roughness=0.15, dirt=0.4, bump=0)
    k.poly([(1.3, front + 0.08, 0.68), (2.7, front + 0.08, 0.68), (2.7, 1.92, 0.58), (1.3, 1.92, 0.58)], [(0, 1, 2, 3)], pane)
    for i in range(7):
        x = 1.3 + i * 1.4 / 6
        k.tube((x, front + 0.08, 0.69), (x, 1.92, 0.59), 0.01, 0.01, iron, 5)
    k.box(1.28, 2.72, 1.9, 1.94, 0.55, 0.61, iron, bevel=0.004)
    for x in (1.34, 2.66):
        k.tube((x, 1.88, 0), (x, 1.88, 0.57), 0.02, 0.016, iron, 9)
    white, black = m["white"], material("clock_hand", (24, 24, 24), dirt=0)
    for x in (0.62, 3.2):  # naamborden
        k.box(x - 0.02, x + 0.42, front + 0.01, front + 0.03, 0.6, 0.7, white, bevel=0.003)
        for i in range(6):
            k.box(x + 0.04 + i * 0.058, x + 0.075 + i * 0.058, front + 0.03, front + 0.034, 0.63, 0.67, black, bevel=0)
    k.tube((2.6, 0.9, 1.2), (2.625, 0.9, 1.2), 0.1, 0.1, white, 22)
    for angle, length in ((0.5, 0.07), (2.2, 0.05)):
        k.tube((2.632, 0.9, 1.2), (2.632, 0.9 - length * math.cos(angle), 1.2 + length * math.sin(angle)), 0.008, 0.006, black, 5)
    lamp = material("lamp_glow", (255, 226, 160), dirt=0, bump=0, emission=1.2)
    for x in (1.62, 2.38):
        k.tube((x, 1.8, 0.5), (x, 1.8, 0.53), 0.04, 0.012, iron, 12)
        k.ball((x, 1.8, 0.5), 0.02, lamp, 1, 2)
    life(k, front, [("bench", 0.5), ("sacks", 1.16), ("crates", 2.86), ("bicycle", 3.3)], 6)
    ivy(k, 0.24, front, 0.62, 0.22, 7)
    ivy(k, 3.8, 1.2, 0.66, 0.26, 11, "x")
    return k


# --- Voor de speler ---------------------------------------------------------------


def bofors(tilt=48):
    """Amerikaans 40 mm-kanon op een kruisaffuit. Voorkant richting +x.

    Het spel tekent het kanon over de zandzakken heen; daarom staat het hoog, met korte poten."""
    kit = Kit("bofors", 0.72)
    kit.root.location.z = 0.12
    olive = material("us_gun", (100, 102, 60), (78, 82, 46), scale=5, contrast=0.8, wear=0.3, dirt=0.8, chips=0.9, chip_size=0.006, streaks=0.5, streak_scale=14, dust=0.3)
    dark = material("us_gun_dark", (60, 62, 44), scale=6, wear=0.3, metallic=0.5, roughness=0.42, chips=0.9, chip_color=(178, 174, 162), chip_size=0.005)
    brass = material("brass", (176, 138, 66), metallic=0.8, roughness=0.35)
    for i in range(4):
        t = i * math.pi / 2 + math.pi / 4
        c, s = math.cos(t), math.sin(t)
        kit.tube((0.08 * c, 0.08 * s, 0.1), (0.24 * c, 0.24 * s, 0.05), 0.036, 0.028, olive, 10)
        kit.tube((0.24 * c, 0.24 * s, 0), (0.24 * c, 0.24 * s, 0.05), 0.065, 0.055, dark, 14)
    kit.tube((0, 0, 0.08), (0, 0, 0.2), 0.15, 0.13, olive, 22, bevel=0.01)
    kit.tube((0, 0, 0.2), (0, 0, 0.225), 0.24, 0.24, dark, 26, bevel=0.005)
    a = math.radians(tilt)
    along = lambda d, y, up: (d * math.cos(a) - up * math.sin(a), y, 0.42 + d * math.sin(a) + up * math.cos(a))
    for s in (-1, 1):
        kit.loft([[(-0.14, s * 0.1 + e, 0.22), (0.12, s * 0.1 + e, 0.22), (0.07, s * 0.1 + e, 0.48), (-0.07, s * 0.1 + e, 0.48)] for e in (-0.018, 0.018)], olive, bevel=0.006)
        # Zitjes van de richters, met handwielen, en een schild.
        kit.box(-0.18, -0.06, s * 0.27 - 0.05, s * 0.27 + 0.05, 0.27, 0.3, dark, bevel=0.012)
        kit.box(-0.21, -0.18, s * 0.27 - 0.05, s * 0.27 + 0.05, 0.3, 0.4, dark, bevel=0.01)
        kit.tube((-0.12, s * 0.27, 0.22), (-0.12, s * 0.27, 0.27), 0.012, 0.012, dark, 6)
        kit.tube((0.02, s * 0.24, 0.36), (0.035, s * 0.24, 0.36), 0.055, 0.055, dark, 16)
        kit.loft([[(x, s * 0.09, 0.24), (x, s * 0.36, 0.24), (x - 0.06, s * 0.36, 0.52), (x - 0.06, s * 0.09, 0.56)] for x in (0.17, 0.182)], olive, bevel=0.004)
    kit.loft([[along(d, y, u) for y, u in ((-0.065, -0.06), (0.065, -0.06), (0.065, 0.07), (-0.065, 0.07))] for d in (-0.24, 0.16)], olive, bevel=0.012)
    kit.tube(along(0.16, 0, 0), along(0.42, 0, 0), 0.034, 0.028, dark, 14)
    kit.tube(along(0.42, 0, 0), along(0.86, 0, 0), 0.02, 0.016, dark, 12)
    kit.tube(along(0.84, 0, 0), along(0.94, 0, 0), 0.02, 0.036, dark, 14)
    for i in range(7):  # veer om de loop
        kit.tube(along(0.18 + i * 0.03, 0, 0), along(0.19 + i * 0.03, 0, 0), 0.042, 0.042, dark, 14)
    for i in range(4):  # patroonhouder
        kit.tube(along(-0.12 + i * 0.045, 0, 0.07), along(-0.12 + i * 0.045, 0, 0.19), 0.017, 0.012, brass, 8)
    return kit


def radar_post():
    """Eigen radarpost: aanhanger met een veroverde schotel, aggregaat en tent (2x2).

    De schotel draait en is daarom een los vel, zie radar_dish().
    """
    m, k = buildings.mats(), Kit("radar_post")
    buildings.pad(k, m, 2, 2, "earth")
    buildings.worn_pad(k, m, 2, 2, 17, slabs=False)
    x0, x1, y0, y1, low, top = 0.28, 1.36, 0.3, 0.96, 0.2, 0.74
    # Wagen op wielen en stempels.
    k.box(x0 - 0.04, x1 + 0.04, y0 + 0.02, y1 - 0.02, low - 0.05, low, m["olive2"], bevel=0.008)
    k.box(x0, x1, y0, y1, low, top, m["olive"], bevel=0.02)
    k.box(x0 - 0.02, x1 + 0.02, y0 - 0.02, y1 + 0.02, top, top + 0.035, m["olive2"], bevel=0.012)
    for x in (0.52, 0.72, 1.1):
        k.tube((x, y1 - 0.06, 0.13), (x, y1 + 0.03, 0.13), 0.105, 0.105, m["dark"], 20, bevel=0.012)
        k.tube((x, y1 + 0.02, 0.13), (x, y1 + 0.036, 0.13), 0.055, 0.055, m["olive"], 14)
    for x, y in ((x0, y1 + 0.03), (x1, y1 + 0.03), (x1 + 0.02, y0 + 0.05)):
        k.tube((x, y, 0.05), (x, y, low), 0.014, 0.014, m["steel"], 7)
        k.tube((x, y, 0.04), (x, y, 0.055), 0.05, 0.05, m["steel"], 12)
    k.tube((x1 + 0.04, 0.63, 0.17), (1.72, 0.63, 0.09), 0.018, 0.018, m["steel"], 7)
    # Deur met trapje, ramen, roosters, kabelhaspel en gereedschap aan de zijkant.
    k.box(x1, x1 + 0.012, 0.44, 0.68, low + 0.02, low + 0.46, m["olive2"], bevel=0.004)
    k.box(x1 + 0.01, x1 + 0.018, 0.5, 0.62, low + 0.28, low + 0.4, m["glass"], bevel=0)
    for i in range(3):
        k.box(x1 + 0.02 + i * 0.045, x1 + 0.08 + i * 0.045, 0.45, 0.67, 0.155 - i * 0.05, 0.17 - i * 0.05, m["wood"], bevel=0.003)
    for x in (0.4, 1.08):
        k.box(x, x + 0.18, y1, y1 + 0.01, 0.5, 0.62, m["olive2"], bevel=0.003)
        k.box(x + 0.015, x + 0.165, y1 + 0.005, y1 + 0.014, 0.515, 0.605, m["glass"], bevel=0)
    for i in range(6):
        k.box(0.68, 0.94, y1, y1 + 0.012, 0.3 + i * 0.03, 0.315 + i * 0.03, m["olive2"], bevel=0.002)
    star(k, m, (0.81, y1 + 0.014, 0.57), 0.085, "y")
    # Sokkel van de draaibare schotel.
    k.tube((0.8, 0.63, top + 0.03), (0.8, 0.63, top + 0.09), 0.2, 0.17, m["steel"], 26, bevel=0.008)
    buildings.vent(k, m, 1.2, 0.46, top + 0.03, 0.07)
    k.tube((0.36, 0.38, top), (0.36, 0.38, top + 0.5), 0.008, 0.005, m["steel"], 5)
    # Aggregaat met kabels.
    k.box(1.5, 1.86, 1.14, 1.4, 0.08, 0.32, m["olive"], bevel=0.02)
    for i in range(5):
        k.box(1.86, 1.866, 1.17 + i * 0.045, 1.19 + i * 0.045, 0.13, 0.27, m["dark"], bevel=0)
    k.tube((1.58, 1.2, 0.32), (1.58, 1.2, 0.46), 0.018, 0.018, m["rust"], 8)
    buildings.pipe(k, m, [(1.5, 1.3, 0.1), (1.3, 1.24, 0.05), (1.2, 1.0, 0.05), (1.2, 0.97, 0.25)], 0.013, "dark")
    # Zeil op palen met een tafel vol kaarten en een veldtelefoon.
    cloth = [(0.24, 1.12, 0.6), (0.98, 1.12, 0.6), (0.98, 1.8, 0.44), (0.24, 1.8, 0.44)]
    k.poly(cloth + [(0.61, 1.12, 0.57), (0.61, 1.8, 0.41)], [(0, 4, 5, 3), (4, 1, 2, 5)], m["canvas"])
    for x in (0.25, 0.97):
        k.tube((x, 1.79, 0.04), (x, 1.79, 0.46), 0.011, 0.011, m["wood"], 6)
        k.tube((x, 1.13, 0.04), (x, 1.13, 0.61), 0.011, 0.011, m["wood"], 6)
        k.tube((x, 1.79, 0.44), (x + (0.1 if x > 0.5 else -0.1), 1.93, 0.04), 0.004, 0.004, m["rope"], 4)
    k.box(0.4, 0.84, 1.46, 1.72, 0.2, 0.22, m["wood"], bevel=0.004)
    for x, y in ((0.43, 1.49), (0.81, 1.49), (0.43, 1.69), (0.81, 1.69)):
        k.tube((x, y, 0.04), (x, y, 0.2), 0.01, 0.01, m["wood"], 5)
    k.box(0.46, 0.7, 1.5, 1.68, 0.221, 0.225, m["white"], bevel=0)
    k.box(0.73, 0.8, 1.55, 1.64, 0.22, 0.28, m["olive2"], bevel=0.006)
    for x, y in ((1.28, 1.72), (1.46, 1.76)):
        k.tube((x, y - 0.05, 0.13), (x, y + 0.05, 0.13), 0.035, 0.035, m["dark"], 12)
        for e in (-0.05, 0.05):
            k.tube((x, y + e - 0.006, 0.13), (x, y + e + 0.006, 0.13), 0.085, 0.085, m["wood"], 18)
    buildings.sandbags(k, m, [(1.9, 0.18 + i * 0.145, math.pi / 2) for i in range(6)] + [(1.14 + i * 0.145, 1.92, 0) for i in range(5)], 3, 8)
    buildings.crate(k, m, 1.62, 1.6, 0.045, 0.17)
    buildings.drum(k, m, 1.7, 0.98, 0.045)
    return k


def radar_dish():
    """Draaiende schotel van de eigen radarpost, met zijn voet op de oorsprong."""
    m = mats()
    olive = buildings.us_mats()["olive"]
    m |= {"frame": olive}
    k = Kit("radar_dish")
    k.tube((0, 0, 0), (0, 0, 0.16), 0.09, 0.075, olive, 18, bevel=0.006)
    for y in (-0.15, 0.15):
        k.loft([[(-0.06, y + e, 0.1), (0.07, y + e, 0.1), (0.05, y + e, 0.36), (-0.02, y + e, 0.36)] for e in (-0.014, 0.014)], olive, bevel=0.005)
    k.box(-0.07, 0.07, -0.16, 0.16, 0.08, 0.13, olive, bevel=0.008)
    k.box(-0.24, -0.06, -0.09, 0.09, 0.2, 0.36, olive, bevel=0.015)
    k.tube((0, -0.17, 0.34), (0, 0.17, 0.34), 0.022, 0.022, m["steel"], 10)
    at = dish(k, m, (0.05, 0, 0.36), 0.42, 0.13, (0.0, math.radians(20)), "frame")
    for i in range(6):
        a = 2 * math.pi * i / 6
        k.tube(at(a, 0.1, -0.09), at(a, 0.85, -0.02), 0.008, 0.007, m["steel"], 5)
    return k


# --- Wrakken -----------------------------------------------------------------------


def plane_wreck(name):
    """Uitgebrand toestel: door de poten gezakt, met een gebroken vleugel en brokstukken."""
    build, (w, h), (x, y), _, _ = luftwaffe.PARKING[name]
    rng, k, m = random.Random(len(name) * 7 + w), build(), wrecks.burnt()
    for obj in list(k.objects):
        kind = obj.data.materials[0].name
        low, high = wrecks.bounds(obj)
        if kind == "glass" or (max(b - a for a, b in zip(low, high)) < 0.5 and rng.random() < 0.55):
            wrecks.remove(k, obj)
            continue
        obj.data.materials[0] = m["de" if kind.startswith("rlm_7") else "metal" if kind in ("steel", "canopy_frame") else "dark"]
        # Eén vleugel is afgeknapt en ligt scheef naast de romp.
        if low[1] > 0.3 and high[0] > -4 and high[1] > 1.2:
            obj.rotation_euler.x = 0.16
            obj.rotation_euler.z = 0.12
            obj.location.z -= 0.25
    wrecks.crumple(k, 0.14, w * 3.1)
    k.root.rotation_euler = (math.radians(7), math.radians(5), -math.pi / 2 + 0.1)
    k.root.location = P(x, y, 0.62 / 5.8)
    debris = Kit("debris")
    for _ in range(22):
        a, r = rng.uniform(0, 6.3), rng.uniform(0.12, 0.4)
        px, py, s = w / 2 + math.cos(a) * r * w, h / 2 + math.sin(a) * r * h, rng.uniform(0.015, 0.05)
        debris.box(px - s, px + s, py - s * 0.6, py + s * 0.6, 0.0, rng.uniform(0.01, 0.03), m[rng.choice(("de", "metal", "dark"))], bevel=0.004)
    k.objects += debris.objects
    return k
