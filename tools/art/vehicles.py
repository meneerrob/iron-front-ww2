"""Voertuigen. Maten in meters, voorkant richting +x."""
import math

from studio import Kit, material

METERS = 1 / 5.8  # cellen per meter


def paints(side):
    worn = dict(wear=0.35, dirt=0.8, chips=0.85, streaks=0.55, streak_scale=4.0, dust=0.42, mud=(0.62, 0.7))
    if side == "us":
        body = material("us_body", (99, 101, 54), (74, 80, 40), scale=0.9, contrast=0.55, **worn)
        dark = material("us_dark", (66, 68, 40), (50, 53, 32), scale=2, chips=0.6, mud=(0.5, 0.7), dirt=0.8)
        light = material("us_light", (122, 122, 72), (100, 102, 58), scale=2, chips=0.7, dust=0.3)
    else:
        # Grijs met donkere vlekken, licht genoeg om op te vallen.
        body = material("de_body", (104, 112, 120), (68, 76, 86), scale=0.8, contrast=0.85, **worn)
        dark = material("de_dark", (62, 67, 74), (46, 50, 57), scale=2, chips=0.6, mud=(0.5, 0.7), dirt=0.8)
        light = material("de_light", (134, 142, 148), (108, 116, 124), scale=2, chips=0.7, dust=0.3)
    return {
        "body": body,
        "dark": dark,
        "light": light,
        "track": material("track", (78, 70, 62), (112, 88, 62), scale=5, metallic=0.45, roughness=0.5, dirt=0.9, chips=0.9, chip_color=(176, 170, 160)),
        "rubber": material("rubber", (40, 38, 36), (88, 74, 54), scale=2.4, contrast=0.4, roughness=0.9, dirt=0.6),
        "steel": material("steel", (66, 66, 68), metallic=0.7, roughness=0.38, dirt=0.3, chips=0.8, chip_color=(190, 188, 182)),
        "canvas": material("canvas", (156, 140, 98), (118, 106, 70), scale=3, contrast=0.8, roughness=0.95, bump=0.9, bump_scale=9, dirt=0.9),
        "tarp": material("tarp", (92, 100, 66), (70, 78, 48), scale=3, contrast=0.8, roughness=0.95, bump=1.0, bump_scale=7, dirt=0.9),
        "wood": material("wood", (148, 106, 64), (98, 68, 40), scale=8, contrast=0.8, chips=0.5, dirt=0.8),
        "glass": material("glass", (150, 175, 185), roughness=0.12, dirt=0.2, bump=0),
        "white": material("white", (226, 224, 210), (180, 176, 156), scale=7, contrast=0.8, dirt=0.4),
        "black": material("black", (24, 24, 24), dirt=0.2),
        "red": material("tail", (150, 34, 26), dirt=0.2),
        "leaf": material("camo_leaf", (86, 104, 44), (62, 80, 32), scale=9, dirt=0.3),
        "leaf2": material("camo_leaf2", (116, 120, 58), (88, 96, 44), scale=9, dirt=0.3),
        "rope": material("rope", (178, 160, 120), scale=12, dirt=0.5),
    }


# --- Uitrusting en beslag ------------------------------------------------------


def bolts(k, m, start, end, count, radius=0.032, mat="light"):
    """Rij klinknagels of bouten tussen twee punten."""
    for i in range(count):
        t = i / max(1, count - 1)
        k.ball(tuple(a + (b - a) * t for a, b in zip(start, end)), radius, m[mat], 0.8, 1)


def seam(k, m, start, end, width=0.022):
    """Lasnaad of kier: een dun donker lijntje op het pantser."""
    k.tube(start, end, width, width, m["black"], 5)


def handle(k, m, start, end, out):
    """Handgreep die een stukje van het oppervlak af staat."""
    a, b = (tuple(p + o for p, o in zip(at, out)) for at in (start, end))
    for p, q in ((start, a), (a, b), (b, end)):
        k.tube(p, q, 0.024, 0.024, m["steel"], 6)


def cable(k, m, points, radius=0.034):
    """Sleepkabel langs een reeks punten, met ogen aan de uiteinden."""
    for p, q in zip(points, points[1:]):
        k.tube(p, q, radius, radius, m["steel"], 7)
    for p in (points[0], points[-1]):
        k.ball(p, radius * 2.2, m["steel"], 0.6, 1)


def shovel(k, m, x, y, z, length=1.0):
    k.tube((x, y, z), (x + length * 0.72, y, z), 0.028, 0.028, m["wood"], 7)
    k.box(x + length * 0.7, x + length, y - 0.1, y + 0.1, z - 0.02, z + 0.025, m["steel"], bevel=0.02)
    k.box(x - 0.05, x, y - 0.08, y + 0.08, z - 0.02, z + 0.02, m["wood"])


def bedroll(k, m, start, end, radius=0.13, mat="canvas", straps=2):
    """Opgerolde deken of dekzeil met riemen."""
    k.tube(start, end, radius, radius, m[mat], 14, bevel=0.03)
    for i in range(straps):
        t = (i + 0.6) / (straps + 0.2)
        a = [p + (q - p) * (t - 0.02) for p, q in zip(start, end)]
        b = [p + (q - p) * (t + 0.02) for p, q in zip(start, end)]
        k.tube(a, b, radius * 1.09, radius * 1.09, m["black"], 14)


def pack(k, m, x, y, z, size=0.3, mat="canvas"):
    """Ransel met klep en gesp."""
    k.box(x - size / 2, x + size / 2, y - size / 2, y + size / 2, z, z + size * 0.85, m[mat], bevel=0.06)
    k.box(x - size * 0.54, x + size * 0.54, y - size * 0.3, y + size * 0.54, z + size * 0.6, z + size * 0.92, m[mat], bevel=0.05)
    k.box(x - 0.025, x + 0.025, y + size * 0.52, y + size * 0.58, z + size * 0.3, z + size * 0.75, m["black"], bevel=0)


def branches(k, m, spots, seed=3):
    """Takken als camouflage, losjes op het pantser."""
    k.leaves(spots, 60 * len(spots), 0.085, [m["leaf"], m["leaf2"], m["leaf"]], seed)


def lamp(k, m, x, y, z, radius=0.12):
    """Koplamp met beschermbeugel."""
    k.tube((x - 0.12, y, z), (x, y, z), radius * 0.7, radius, m["dark"], 14)
    k.tube((x, y, z), (x + 0.02, y, z), radius * 0.85, radius * 0.85, m["white"], 14)
    for s in (-1, 1):
        k.tube((x - 0.1, y + s * radius * 1.4, z - 0.12), (x + 0.08, y + s * radius * 1.2, z + radius * 1.3), 0.016, 0.016, m["steel"], 5)
    k.tube((x + 0.08, y - radius * 1.2, z + radius * 1.3), (x + 0.08, y + radius * 1.2, z + radius * 1.3), 0.016, 0.016, m["steel"], 5)


def track_path(half, low, top, radius):
    """Punten langs de buitenkant van een rupsband, als gesloten lus (x, z)."""
    points = []
    corners = [(-half + radius, low + radius * 1.35, 90, 235), (-half * 0.72, low, None, None),
               (half * 0.68, low, None, None), (half - radius, low + radius * 1.5, 300, 450)]
    for x, z, a0, a1 in corners:
        if a0 is None:
            points.append((x, z))
            continue
        for i in range(8):
            t = math.radians(a0 + (a1 - a0) * i / 7)
            points.append((x + radius * math.cos(t), z + radius * math.sin(t)))
    return points


def add_track(kit, m, side, inner, outer, half, top, wheels, wheel_radius, drive=0.34):
    y0, y1 = sorted((side * inner, side * outer))
    outline = track_path(half, 0.04, top, drive)
    kit.profile(outline, y0 + 0.03, y1 - 0.03, m["track"])
    # Schakels rondom.
    loop = outline + [outline[0]]
    step, carried = 0.155, 0.0
    for (xa, za), (xb, zb) in zip(loop, loop[1:]):
        length = math.hypot(xb - xa, zb - za)
        if length < 1e-6:
            continue
        dx, dz = (xb - xa) / length, (zb - za) / length
        while carried < length:
            x, z = xa + dx * carried, za + dz * carried
            nx, nz = dz, -dx  # naar buiten
            w, h = 0.058, 0.045
            kit.profile([(x - dx * w - nx * 0.02, z - dz * w - nz * 0.02), (x + dx * w - nx * 0.02, z + dz * w - nz * 0.02),
                         (x + dx * w + nx * h, z + dz * w + nz * h), (x - dx * w + nx * h, z - dz * w + nz * h)],
                        y0, y1, m["track"])
            carried += step
        carried -= length
    face = side * (outer + 0.005)
    span = half * 1.42
    for i in range(wheels):
        x = -half * 0.72 + span * i / (wheels - 1)
        kit.tube((x, side * (outer - 0.06), wheel_radius + 0.1), (x, face + side * 0.05, wheel_radius + 0.1),
                 wheel_radius, wheel_radius, m["rubber"], bevel=0.015)
        kit.tube((x, face, wheel_radius + 0.1), (x, face + side * 0.075, wheel_radius + 0.1),
                 wheel_radius * 0.76, wheel_radius * 0.7, m["body"], bevel=0.015)
        kit.tube((x, face, wheel_radius + 0.1), (x, face + side * 0.11, wheel_radius + 0.1),
                 wheel_radius * 0.24, wheel_radius * 0.2, m["dark"])
        for j in range(5):
            t = 2 * math.pi * j / 5 + i
            k_at = (x + wheel_radius * 0.48 * math.cos(t), face + side * 0.075, wheel_radius + 0.1 + wheel_radius * 0.48 * math.sin(t))
            kit.ball(k_at, wheel_radius * 0.12, m["dark"], 1, 1)
    for x, r in ((-half + drive, drive * 0.86), (half - drive, drive * 0.86)):
        z = 0.04 + drive * 1.4
        kit.tube((x, side * (outer - 0.06), z), (x, face + side * 0.06, z), r, r * 0.95, m["dark"], bevel=0.02)
        kit.tube((x, face, z), (x, face + side * 0.1, z), r * 0.4, r * 0.35, m["body"])
        for j in range(8):
            t = 2 * math.pi * j / 8
            kit.ball((x + r * 0.7 * math.cos(t), face + side * 0.06, z + r * 0.7 * math.sin(t)), 0.04, m["light"], 1, 1)


def jerrycan(k, m, x, y, z):
    k.box(x - 0.09, x + 0.09, y - 0.17, y + 0.17, z, z + 0.46, m["dark"], bevel=0.03)
    k.box(x - 0.02, x + 0.02, y - 0.1, y + 0.1, z + 0.46, z + 0.52, m["steel"], bevel=0.01)


def spare_links(k, m, x, y, z, count, slope=0.0):
    """Reserveschakels van de rups op het pantser."""
    for i in range(count):
        k.box(x, x + 0.2, y + i * 0.17, y + i * 0.17 + 0.14, z - slope * 0.1, z + 0.07, m["track"], bevel=0.02)


def star(kit, m, center, radius, normal="z", side=1):
    points = []
    for i in range(10):
        r = radius if i % 2 == 0 else radius * 0.4
        t = math.pi * i / 5 + math.pi / 2
        a, b = r * math.cos(t), r * math.sin(t)
        x, y, z = center
        points.append((x + a, y + b, z) if normal == "z" else (x + a, y, z + b))
    x, y, z = center
    points.append((x, y, z))
    kit.poly(points, [(i, (i + 1) % 10, 10) for i in range(10)], m["white"])


def sherman_hull():
    m, k = paints("us"), Kit("hull", METERS)
    for side in (-1, 1):
        add_track(k, m, side, 0.84, 1.3, 2.85, 1.0, 6, 0.27)
    k.box(-2.55, 2.4, -0.86, 0.86, 0.42, 1.05, m["dark"])
    k.profile([(-2.8, 1.02), (-2.72, 1.7), (1.3, 1.8), (2.42, 1.02)], -1.28, 1.28, m["body"], bevel=0.05)
    k.tube((2.28, -0.84, 0.82), (2.28, 0.84, 0.82), 0.36, 0.36, m["body"], bevel=0.05)
    # Motorluik, grill en uitrusting.
    k.box(-2.6, -1.35, -0.8, 0.8, 1.74, 1.79, m["dark"])
    for i in range(7):
        k.box(-2.5 + i * 0.16, -2.42 + i * 0.16, -0.7, 0.7, 1.78, 1.83, m["body"], bevel=0.008)
    for y in (-0.62, 0.62):
        k.tube((1.28, y, 1.74), (1.28, y, 1.86), 0.29, 0.27, m["body"], bevel=0.03)
        k.tube((2.02, y * 1.45, 1.34), (2.16, y * 1.45, 1.36), 0.1, 0.1, m["white"])
    k.tube((1.95, -0.62, 1.3), (2.32, -0.62, 1.3), 0.05, 0.035, m["steel"])
    k.box(-2.2, -1.2, 0.95, 1.24, 1.76, 1.95, m["canvas"], bevel=0.07)
    k.tube((-2.75, -0.7, 1.5), (-2.75, 0.7, 1.5), 0.16, 0.16, m["canvas"])
    k.box(-0.9, 0.1, -1.36, -1.29, 1.42, 1.5, m["wood"])
    k.box(-0.9, 0.3, 1.29, 1.36, 1.3, 1.36, m["steel"])
    for side in (-1, 1):
        star(k, m, (-1.4, side * 1.295, 1.38), 0.27, "y")
        k.box(-2.8, 2.35, side * 1.02 - 0.3, side * 1.02 + 0.3, 1.0, 1.04, m["body"])
    # Bepakking die de bemanning onderweg verzamelt.
    for y in (-1.0, 1.02):
        jerrycan(k, m, -2.5, y, 1.74)
    spare_links(k, m, 1.62, -0.42, 1.6, 5, 1.0)
    k.box(-1.95, -1.4, -1.22, -0.88, 1.76, 2.02, m["wood"], bevel=0.02)
    k.tube((-1.05, -1.18, 1.84), (0.35, -1.18, 1.84), 0.1, 0.1, m["canvas"])
    for x in (-0.8, -0.2, 0.2):
        k.tube((x - 0.02, -1.18, 1.84), (x + 0.02, -1.18, 1.84), 0.112, 0.112, m["dark"])
    k.tube((0.9, 0.95, 1.78), (0.9, 0.95, 1.9), 0.16, 0.16, m["steel"])
    # Pantserplaten met lasnaden en bouten, luiken met scharnieren en grepen.
    bolts(k, m, (2.46, -1.15, 1.03), (2.46, 1.15, 1.03), 11, 0.05)
    for side in (-1, 1):
        bolts(k, m, (-2.6, side * 1.3, 1.1), (2.1, side * 1.3, 1.1), 16)
        seam(k, m, (-0.35, side * 1.285, 1.05), (-0.35, side * 1.285, 1.74))
        k.box(-0.2, 1.05, side * 1.29 - 0.03, side * 1.29 + 0.03, 1.12, 1.66, m["light"], bevel=0.02)
        bolts(k, m, (-0.1, side * 1.33, 1.2), (0.95, side * 1.33, 1.2), 5)
        bolts(k, m, (-0.1, side * 1.33, 1.58), (0.95, side * 1.33, 1.58), 5)
        lamp(k, m, 2.12, side * 0.98, 1.42)
        k.box(2.36, 2.95, side * 1.07 - 0.25, side * 1.07 + 0.25, 1.06, 1.1, m["body"], bevel=0.02)
        k.box(-2.82, -2.76, side * 0.95 - 0.09, side * 0.95 + 0.09, 1.3, 1.4, m["red"])
        k.tube((2.55, side * 0.55, 0.62), (2.72, side * 0.55, 0.62), 0.1, 0.1, m["steel"], 10)
    for y in (-0.62, 0.62):
        handle(k, m, (1.2, y - 0.12, 1.86), (1.2, y + 0.12, 1.86), (0, 0, 0.09))
        k.box(1.4, 1.52, y - 0.12, y + 0.12, 1.72, 1.84, m["light"], bevel=0.02)
        seam(k, m, (0.86, y - 0.3, 1.785), (0.86, y + 0.3, 1.785))
    seam(k, m, (0.72, -1.22, 1.79), (0.72, 1.22, 1.79))
    seam(k, m, (-1.24, -1.22, 1.745), (-1.24, 1.22, 1.745))
    cable(k, m, [(-1.1, -0.98, 1.8), (0.1, -1.04, 1.82), (0.95, -1.08, 1.82), (1.5, -1.0, 1.74), (2.2, -0.35, 1.3)])
    shovel(k, m, -0.95, 1.12, 1.82, 1.15)
    bedroll(k, m, (-2.62, -0.62, 1.95), (-2.62, 0.62, 1.95), 0.17)
    bedroll(k, m, (-2.36, -0.5, 1.93), (-2.36, 0.42, 1.93), 0.13, "tarp")
    for y in (-0.35, 0.05, 0.4):
        pack(k, m, -2.92, y, 1.32, 0.34, "canvas" if y else "tarp")
    k.box(-1.9, -1.5, 0.45, 0.82, 1.8, 2.05, m["wood"], bevel=0.02)
    # Zandzakken op de neus, zoals bemanningen dat zelf deden.
    for i in range(5):
        k.ball((2.18, -0.68 + i * 0.34, 1.26), (0.16, 0.19), m["canvas"], 0.62, 2)
    for i in range(4):
        k.ball((1.98, -0.5 + i * 0.34, 1.43), (0.15, 0.18), m["canvas"], 0.62, 2)
    return k


def sherman_turret():
    m, k = paints("us"), Kit("turret", METERS)
    rings = []
    for z, r, back in ((1.78, 1.0, 1.0), (1.9, 1.12, 1.12), (2.2, 1.08, 1.16), (2.46, 0.9, 1.02), (2.56, 0.62, 0.7)):
        ring = []
        for i in range(24):
            t = 2 * math.pi * i / 24
            c, s = math.cos(t), math.sin(t)
            length = r * (back * 1.12 if c < 0 else 0.98)
            ring.append((c * length, s * r * 0.94, z))
        rings.append(ring)
    k.loft(rings, m["body"], smooth=True, bevel=0.0)
    k.box(0.72, 1.18, -0.5, 0.5, 1.92, 2.38, m["body"], bevel=0.12)
    k.tube((1.1, 0, 2.14), (1.55, 0, 2.15), 0.19, 0.15, m["body"], bevel=0.03)
    k.tube((1.5, 0, 2.15), (3.5, 0, 2.18), 0.105, 0.08, m["steel"])
    k.tube((3.42, 0, 2.18), (3.58, 0, 2.18), 0.1, 0.1, m["steel"], bevel=0.02)
    k.tube((-0.15, -0.38, 2.5), (-0.15, -0.38, 2.68), 0.36, 0.33, m["body"], bevel=0.03)
    k.tube((-0.15, -0.38, 2.68), (-0.15, -0.38, 2.71), 0.26, 0.26, m["dark"])
    k.tube((0.0, 0.42, 2.5), (0.0, 0.42, 2.6), 0.25, 0.23, m["body"], bevel=0.03)
    k.tube((-0.55, -0.1, 2.55), (-0.55, -0.1, 2.8), 0.03, 0.03, m["steel"])
    k.tube((-0.85, -0.1, 2.84), (0.15, -0.1, 2.86), 0.045, 0.025, m["steel"])
    k.box(-0.95, -0.55, -0.17, -0.03, 2.77, 2.9, m["steel"])
    k.box(-1.5, -1.15, -0.55, 0.55, 2.0, 2.3, m["canvas"], bevel=0.08)
    star(k, m, (-0.62, 0.28, 2.565), 0.26)
    k.tube((-0.95, 0.6, 2.4), (-1.2, 0.62, 3.6), 0.016, 0.008, m["steel"], 6)
    k.tube((-0.95, 0.6, 2.36), (-0.96, 0.6, 2.52), 0.05, 0.035, m["dark"], 8)
    bolts(k, m, (1.2, -0.42, 2.34), (1.2, 0.42, 2.34), 5, 0.04)
    bolts(k, m, (1.2, -0.42, 1.97), (1.2, 0.42, 1.97), 5, 0.04)
    for i in range(8):
        t = 2 * math.pi * i / 8
        k.box(-0.15 + 0.31 * math.cos(t) - 0.05, -0.15 + 0.31 * math.cos(t) + 0.05, -0.38 + 0.31 * math.sin(t) - 0.05, -0.38 + 0.31 * math.sin(t) + 0.05, 2.62, 2.72, m["dark"], bevel=0.01)
    k.tube((-0.42, -0.72, 2.72), (-0.16, -0.72, 2.74), 0.26, 0.26, m["light"], 16)
    handle(k, m, (-0.05, 0.36, 2.6), (0.08, 0.48, 2.6), (0, 0, 0.08))
    for x, y in ((0.55, -0.72), (0.55, 0.72), (-0.85, -0.7)):
        k.ball((x, y, 2.33), 0.075, m["light"], 1, 2)
    k.box(0.28, 0.46, 0.18, 0.36, 2.5, 2.63, m["dark"], bevel=0.02)
    k.box(0.3, 0.4, -0.22, -0.1, 2.52, 2.62, m["light"], bevel=0.02)
    bedroll(k, m, (-1.42, -0.5, 2.34), (-1.42, 0.5, 2.34), 0.12, "tarp")
    pack(k, m, -1.12, 0.78, 2.1, 0.28)
    k.tube((1.95, 0, 2.155), (2.1, 0, 2.158), 0.112, 0.11, m["light"], 14)
    crew(k, "us", -0.15, -0.38, 2.5)
    return k


def panzer_hull():
    m, k = paints("de"), Kit("hull", METERS)
    for side in (-1, 1):
        add_track(k, m, side, 0.98, 1.4, 2.95, 1.0, 8, 0.22, 0.32)
        for i in range(4):
            x = -1.5 + i * 0.95
            k.tube((x, side * 1.2, 0.98), (x, side * 1.42, 0.98), 0.09, 0.09, m["rubber"])
        k.box(-2.95, 2.75, side * 1.2 - 0.24, side * 1.2 + 0.24, 1.06, 1.1, m["body"])
        # Balkenkreuz.
        y = side * 1.206
        for size, thick, extra, mat in ((0.24, 0.1, 0.004, "white"), (0.2, 0.05, 0.008, "black")):
            for dx, dz in ((size, thick), (thick, size)):
                yy = y + side * extra
                k.poly([(-0.2 - dx, yy, 1.36 - dz), (-0.2 + dx, yy, 1.36 - dz),
                        (-0.2 + dx, yy, 1.36 + dz), (-0.2 - dx, yy, 1.36 + dz)], [(0, 1, 2, 3)], m[mat])
    k.box(-2.7, 2.4, -1.0, 1.0, 0.42, 1.08, m["dark"])
    k.profile([(-2.85, 1.05), (-2.8, 1.62), (1.45, 1.66), (1.55, 1.18), (2.72, 1.02)], -1.2, 1.2, m["body"], bevel=0.03)
    k.box(1.42, 1.5, -1.15, 1.15, 1.2, 1.62, m["body"])
    k.box(-2.7, -1.25, -0.95, 0.95, 1.64, 1.72, m["dark"])
    for i in range(3):
        for y in (-0.5, 0.5):
            k.box(-2.6 + i * 0.44, -2.26 + i * 0.44, y - 0.32, y + 0.32, 1.71, 1.75, m["body"])
    for y in (-0.55, 0.55):
        k.box(0.85, 1.28, y - 0.24, y + 0.24, 1.65, 1.7, m["dark"])
    k.tube((1.5, -0.62, 1.42), (1.85, -0.62, 1.42), 0.05, 0.035, m["steel"])
    k.ball((1.5, -0.62, 1.42), 0.13, m["body"])
    k.box(1.49, 1.54, 0.4, 0.75, 1.38, 1.5, m["black"])
    for i in range(9):
        k.box(1.72 + (i % 3) * 0.28, 1.94 + (i % 3) * 0.28, -0.72 + (i // 3) * 0.5, -0.32 + (i // 3) * 0.5,
              1.13 - (i % 3) * 0.035, 1.19 - (i % 3) * 0.035, m["track"])
    k.tube((-2.95, -0.55, 1.0), (-2.95, 0.55, 1.0), 0.15, 0.15, m["steel"])
    k.box(-1.0, 0.3, 1.21, 1.3, 1.14, 1.24, m["wood"])
    k.box(-2.4, -1.7, -1.38, -1.05, 1.1, 1.32, m["body"], bevel=0.03)
    for y in (-0.3, 0.12):
        jerrycan(k, m, -2.55, y, 1.74)
    k.tube((-1.5, -1.3, 1.24), (0.4, -1.3, 1.24), 0.11, 0.11, m["canvas"])
    for x in (-1.2, -0.5, 0.2):
        k.tube((x - 0.02, -1.3, 1.24), (x + 0.02, -1.3, 1.24), 0.122, 0.122, m["dark"])
    k.box(-0.9, -0.3, 1.0, 1.28, 1.64, 1.84, m["wood"], bevel=0.02)
    # Lasnaden, bouten, gereedschap en sleepkabel.
    for side in (-1, 1):
        bolts(k, m, (-2.8, side * 1.42, 1.13), (2.6, side * 1.42, 1.13), 15, 0.034)
        bolts(k, m, (-2.6, side * 1.21, 1.56), (1.3, side * 1.21, 1.56), 13, 0.03)
        for x in (-1.3, 0.55):
            seam(k, m, (x, side * 1.206, 1.12), (x, side * 1.206, 1.62))
        k.box(0.8, 1.2, side * 1.21 - 0.03, side * 1.21 + 0.03, 1.36, 1.5, m["black"], bevel=0.01)
        lamp(k, m, 2.35, side * 0.95, 1.3)
        for x in (-2.95, 2.68):
            k.box(x, x + 0.1, side * 1.2 - 0.24, side * 1.2 + 0.24, 0.92, 1.1, m["light"], bevel=0.02)
        k.box(-2.9, -2.84, side * 0.9 - 0.07, side * 0.9 + 0.07, 1.4, 1.5, m["red"])
    bolts(k, m, (1.58, -1.05, 1.24), (1.58, 1.05, 1.24), 9, 0.034)
    bolts(k, m, (1.52, -1.05, 1.58), (1.52, 1.05, 1.58), 9, 0.034)
    for y in (-0.55, 0.55):
        handle(k, m, (1.0, y - 0.1, 1.7), (1.0, y + 0.1, 1.7), (0, 0, 0.08))
        k.box(1.28, 1.36, y - 0.14, y + 0.14, 1.66, 1.72, m["light"])
    for i in range(3):
        for y in (-0.5, 0.5):
            for j in range(3):
                k.box(-2.56 + i * 0.44 + j * 0.09, -2.52 + i * 0.44 + j * 0.09, y - 0.26, y + 0.26, 1.75, 1.77, m["black"], bevel=0)
    cable(k, m, [(-2.5, 1.08, 1.72), (-1.6, 1.12, 1.7), (-1.15, 0.95, 1.72), (-1.05, -0.8, 1.72)])
    shovel(k, m, -2.5, -1.08, 1.72, 1.1)
    k.box(1.0, 1.35, 1.24, 1.42, 1.12, 1.3, m["wood"], bevel=0.02)
    k.tube((0.75, 1.32, 1.18), (0.95, 1.32, 1.18), 0.09, 0.09, m["red"], 12, bevel=0.02)
    bedroll(k, m, (-2.2, -0.55, 1.86), (-2.2, 0.55, 1.86), 0.14)
    bedroll(k, m, (-1.92, -0.42, 1.85), (-1.92, 0.5, 1.85), 0.12, "tarp")
    for y in (-0.72, 0.72):
        k.tube((-2.98, y, 1.2), (-2.98, y, 1.5), 0.09, 0.08, m["dark"], 12)
    return k


def panzer_turret():
    m, k = paints("de"), Kit("turret", METERS)
    low = [(1.02, -0.72), (1.02, 0.72), (0.35, 1.02), (-0.75, 0.94), (-0.98, 0.7), (-0.98, -0.7), (-0.75, -0.94), (0.35, -1.02)]
    k.loft([[(x, y, 1.66) for x, y in low], [(x * 0.92, y * 0.84, 2.3) for x, y in low]], m["body"], bevel=0.03)
    k.box(-1.62, -0.92, -0.72, 0.72, 1.74, 2.14, m["body"], bevel=0.05)
    k.box(0.92, 1.18, -0.44, 0.44, 1.76, 2.2, m["dark"], bevel=0.04)
    k.tube((1.1, 0, 2.0), (1.6, 0, 2.0), 0.17, 0.13, m["body"], bevel=0.02)
    k.tube((1.55, 0, 2.0), (3.85, 0, 2.04), 0.09, 0.075, m["steel"])
    k.tube((3.8, 0, 2.04), (4.15, 0, 2.045), 0.14, 0.14, m["steel"], bevel=0.03)
    k.tube((-0.6, 0, 2.28), (-0.6, 0, 2.62), 0.37, 0.34, m["body"], bevel=0.03)
    k.tube((-0.6, 0, 2.62), (-0.6, 0, 2.65), 0.26, 0.26, m["dark"])
    for i in range(5):
        t = 2 * math.pi * i / 5
        x, y = -0.6 + 0.36 * math.cos(t), 0.36 * math.sin(t)
        k.box(x - 0.06, x + 0.06, y - 0.06, y + 0.06, 2.42, 2.5, m["black"])
    for y in (-0.5, 0.5):
        k.box(0.1, 0.5, y - 0.18, y + 0.18, 2.29, 2.33, m["dark"])
    crew(k, "de", -0.6, 0, 2.4)
    spare_links(k, m, 0.62, -0.42, 2.28, 5)
    k.tube((-0.7, 0.72, 2.2), (-0.95, 0.74, 3.5), 0.012, 0.006, m["steel"], 6)
    # Bouten, luikscharnieren en hijsogen; een kist en helmen achterop.
    for side in (-1, 1):
        bolts(k, m, (-0.7, side * 0.93, 1.78), (0.3, side * 1.0, 1.78), 6, 0.032)
        k.box(-0.35, 0.05, side * 0.93 - 0.03, side * 0.93 + 0.03, 1.86, 2.2, m["light"], bevel=0.02)
        seam(k, m, (-0.15, side * 0.965, 1.88), (-0.15, side * 0.955, 2.18), 0.014)
        k.ball((0.5, side * 0.72, 2.32), 0.06, m["light"], 1, 2)
        k.ball((-0.78, side * 0.62, 2.32), 0.06, m["light"], 1, 2)
        k.ball((-1.66, side * 0.42, 1.94), (0.09, 0.15), m["dark"], 1.1, 2)
        for i in range(3):
            k.tube((0.66 + i * 0.1, side * 0.82, 2.16), (0.72 + i * 0.1, side * 0.96, 2.28), 0.045, 0.045, m["dark"], 8)
    bolts(k, m, (-1.55, -0.66, 2.16), (-1.0, -0.66, 2.16), 4, 0.03)
    seam(k, m, (-1.28, -0.7, 2.145), (-1.28, 0.7, 2.145))
    bolts(k, m, (1.2, -0.36, 2.14), (1.2, 0.36, 2.14), 4, 0.034)
    bedroll(k, m, (-1.3, -0.55, 2.25), (-1.3, 0.35, 2.25), 0.12)
    k.box(0.1, 0.24, 0.1, 0.24, 2.28, 2.4, m["dark"], bevel=0.02)
    k.tube((-0.22, -0.34, 2.5), (-0.22, -0.34, 2.76), 0.028, 0.028, m["steel"], 8)
    k.tube((-0.4, -0.34, 2.78), (0.5, -0.34, 2.8), 0.04, 0.024, m["steel"], 8)
    branches(k, m, [(-1.35, 0.55, 2.16, 0.17), (0.72, 0.62, 2.1, 0.13)], 5)
    return k


def stuart_hull():
    m, k = paints("us"), Kit("hull", METERS)
    for side in (-1, 1):
        add_track(k, m, side, 0.72, 1.12, 2.2, 0.9, 4, 0.31, 0.32)
        star(k, m, (-1.0, side * 1.085, 1.2), 0.22, "y")
    k.box(-2.0, 1.85, -0.74, 0.74, 0.4, 0.95, m["dark"])
    k.profile([(-2.15, 0.9), (-2.12, 1.48), (0.8, 1.54), (1.25, 1.12), (2.05, 0.92)], -1.07, 1.07, m["body"], bevel=0.04)
    k.tube((1.8, -0.72, 0.72), (1.8, 0.72, 0.72), 0.3, 0.3, m["body"], bevel=0.04)
    k.box(-2.05, -1.0, -0.72, 0.72, 1.48, 1.56, m["dark"])
    for i in range(5):
        k.box(-1.95 + i * 0.18, -1.86 + i * 0.18, -0.64, 0.64, 1.55, 1.6, m["body"], bevel=0.008)
    for y in (-0.45, 0.45):
        k.box(0.55, 0.92, y - 0.22, y + 0.22, 1.5, 1.6, m["body"], bevel=0.03)
        k.tube((1.42, y * 1.9, 1.16), (1.56, y * 1.9, 1.17), 0.085, 0.085, m["white"])
    k.tube((1.2, -0.45, 1.22), (1.6, -0.45, 1.24), 0.04, 0.03, m["steel"])
    k.box(-1.7, -0.9, 0.78, 1.02, 1.52, 1.72, m["canvas"], bevel=0.07)
    k.tube((-2.12, -0.5, 1.3), (-2.12, 0.5, 1.3), 0.14, 0.14, m["canvas"])
    for side in (-1, 1):
        bolts(k, m, (-2.0, side * 1.08, 0.98), (1.2, side * 1.08, 0.98), 12, 0.036)
        bolts(k, m, (-2.0, side * 1.08, 1.42), (0.7, side * 1.08, 1.42), 10, 0.03)
        seam(k, m, (-0.25, side * 1.075, 0.96), (-0.25, side * 1.075, 1.5))
        k.box(1.7, 2.3, side * 0.92 - 0.2, side * 0.92 + 0.2, 0.96, 1.0, m["body"], bevel=0.02)
        lamp(k, m, 1.62, side * 0.84, 1.2, 0.1)
        k.box(-2.17, -2.12, side * 0.8 - 0.07, side * 0.8 + 0.07, 1.1, 1.2, m["red"])
        k.tube((2.05, side * 0.45, 0.55), (2.22, side * 0.45, 0.55), 0.08, 0.08, m["steel"], 10)
    for y in (-0.45, 0.45):
        handle(k, m, (0.68, y - 0.1, 1.6), (0.68, y + 0.1, 1.6), (0, 0, 0.07))
    bolts(k, m, (1.3, -0.95, 1.13), (1.3, 0.95, 1.13), 9, 0.034)
    seam(k, m, (0.4, -1.0, 1.53), (0.4, 1.0, 1.53))
    shovel(k, m, -0.75, 0.9, 1.56, 0.95)
    cable(k, m, [(-1.9, -0.92, 1.53), (-0.8, -0.94, 1.54), (0.4, -0.9, 1.56), (0.95, -0.75, 1.42)])
    bedroll(k, m, (-1.98, -0.5, 1.7), (-1.98, 0.5, 1.7), 0.14)
    bedroll(k, m, (-1.72, -0.35, 1.7), (-1.72, 0.42, 1.7), 0.11, "tarp")
    for y in (-0.6, 0.1, 0.55):
        pack(k, m, -2.28, y, 1.05, 0.3, "canvas" if y != 0.1 else "tarp")
    jerrycan(k, m, -1.15, -0.55, 1.56)
    spare_links(k, m, 1.4, -0.34, 1.12, 4, 1.0)
    for i in range(3):
        k.ball((1.72, -0.34 + i * 0.32, 1.1), (0.14, 0.17), m["canvas"], 0.62, 2)
    return k


def stuart_turret():
    m, k = paints("us"), Kit("turret", METERS)
    ring = [(math.cos(2 * math.pi * i / 10 + 0.31), math.sin(2 * math.pi * i / 10 + 0.31)) for i in range(10)]
    k.loft([[(c * r - 0.08, s * r, z) for c, s in ring] for z, r in ((1.52, 0.8), (2.06, 0.76), (2.14, 0.66))], m["body"], bevel=0.025)
    k.box(0.55, 0.86, -0.3, 0.3, 1.64, 2.02, m["body"], bevel=0.08)
    k.tube((0.82, 0, 1.85), (1.15, 0, 1.86), 0.12, 0.09, m["body"], bevel=0.02)
    k.tube((1.1, 0, 1.86), (2.2, 0, 1.88), 0.06, 0.048, m["steel"])
    for y in (-0.3, 0.3):
        k.tube((-0.25, y, 2.12), (-0.25, y, 2.24), 0.26, 0.24, m["body"], bevel=0.025)
    k.tube((-0.75, 0, 2.05), (-0.75, 0, 2.42), 0.028, 0.028, m["steel"])
    k.tube((-1.0, 0, 2.45), (-0.05, 0, 2.47), 0.04, 0.022, m["steel"])
    k.tube((-0.65, -0.45, 2.1), (-0.85, -0.46, 3.0), 0.012, 0.006, m["steel"], 6)
    crew(k, "us", -0.25, 0.3, 1.98)
    for i in range(10):
        t = 2 * math.pi * i / 10 + 0.31
        k.ball((0.78 * math.cos(t) - 0.08, 0.78 * math.sin(t), 1.62), 0.034, m["light"], 1, 1)
        k.ball((0.755 * math.cos(t) - 0.08, 0.755 * math.sin(t), 1.98), 0.034, m["light"], 1, 1)
    star(k, m, (0.18, -0.3, 2.155), 0.17)
    k.tube((-0.52, 0.32, 2.24), (-0.5, 0.6, 2.4), 0.2, 0.2, m["light"], 14)
    handle(k, m, (-0.32, -0.36, 2.24), (-0.18, -0.24, 2.24), (0, 0, 0.07))
    k.box(0.28, 0.4, 0.02, 0.14, 2.13, 2.24, m["dark"], bevel=0.02)
    bedroll(k, m, (-0.98, -0.34, 1.86), (-0.98, 0.34, 1.86), 0.12, "tarp")
    bolts(k, m, (0.88, -0.24, 1.98), (0.88, 0.24, 1.98), 4, 0.03)
    return k


def truck(owner="us"):
    m, k = paints(owner), Kit("hull", METERS)
    for x in (-2.0, -1.12, 1.9):
        for side in (-1, 1):
            k.tube((x, side * 0.72, 0.46), (x, side * 1.04, 0.46), 0.45, 0.45, m["rubber"], 24, bevel=0.05)
            k.tube((x, side * 0.95, 0.46), (x, side * 1.07, 0.46), 0.25, 0.2, m["body"], bevel=0.02)
            k.tube((x, side * 1.0, 0.46), (x, side * 1.11, 0.46), 0.09, 0.08, m["dark"])
    for side in (-1, 1):
        k.box(-2.7, 2.6, side * 0.42 - 0.07, side * 0.42 + 0.07, 0.56, 0.76, m["dark"])
        k.box(1.35, 2.5, side * 0.86 - 0.22, side * 0.86 + 0.22, 0.92, 0.99, m["body"], bevel=0.03)
        k.box(0.3, 1.4, side * 0.98 - 0.1, side * 0.98 + 0.1, 0.66, 0.72, m["body"])
        k.tube((2.5, side * 0.72, 1.16), (2.62, side * 0.72, 1.16), 0.11, 0.11, m["white"])
        k.box(0.55, 1.15, side * 0.955 - 0.012, side * 0.955 + 0.012, 1.52, 1.9, m["glass"])
        if owner == "us":
            star(k, m, (0.85, side * 0.985, 1.18), 0.2, "y")
        else:
            for size, thick, extra, mat in ((0.17, 0.07, 0.036, "white"), (0.14, 0.035, 0.04, "black")):
                y = side * (0.95 + extra)
                k.box(0.85 - size, 0.85 + size, y - 0.004, y + 0.004, 1.18 - thick, 1.18 + thick, m[mat], bevel=0)
                k.box(0.85 - thick, 0.85 + thick, y - 0.004, y + 0.004, 1.18 - size, 1.18 + size, m[mat], bevel=0)
    k.box(1.35, 2.55, -0.6, 0.6, 0.76, 1.42, m["body"], bevel=0.09)
    for i in range(7):
        k.box(2.55, 2.59, -0.42 + i * 0.13, -0.36 + i * 0.13, 0.84, 1.34, m["dark"], bevel=0.004)
    k.box(2.6, 2.7, -1.0, 1.0, 0.62, 0.78, m["dark"], bevel=0.02)
    k.box(0.35, 1.35, -0.95, 0.95, 0.74, 1.46, m["body"], bevel=0.04)
    k.profile([(0.35, 1.46), (1.28, 1.46), (1.16, 2.02), (0.35, 2.06)], -0.93, 0.93, m["canvas"], bevel=0.06)
    k.poly([(1.297, -0.78, 1.52), (1.297, 0.78, 1.52), (1.2, 0.74, 1.95), (1.2, -0.74, 1.95)], [(0, 1, 2, 3)], m["glass"])
    k.box(-2.75, 0.22, -1.05, 1.05, 0.8, 0.92, m["dark"])
    k.box(-2.75, 0.22, -1.08, 1.08, 0.92, 1.3, m["wood"], bevel=0.015)
    for x in (-2.6, -1.9, -1.2, -0.5, 0.1):
        for side in (-1, 1):
            k.box(x - 0.04, x + 0.04, side * 1.09 - 0.03, side * 1.09 + 0.03, 0.8, 1.34, m["body"], bevel=0.008)
    rings = []
    for i in range(29):
        x = -2.72 + 2.9 * i / 28
        sag = 0.035 * math.cos(2 * math.pi * i / 7)  # doek tussen de bogen
        rings.append([(x, -1.05 * math.cos(math.pi * j / 14) * (1 + sag * 0.4),
                       1.3 + (1.12 + sag) * math.sin(math.pi * j / 14) ** 0.62) for j in range(15)])
    k.loft(rings, m["canvas"], smooth=True)
    # Touwen over het zeil, reservewiel, jerrycans, gereedschap en modderflappen.
    for x in (-2.35, -1.52, -0.69):
        points = [(x, -1.09 * math.cos(math.pi * j / 10), 1.3 + 1.19 * math.sin(math.pi * j / 10) ** 0.62) for j in range(11)]
        for p, q in zip(points, points[1:]):
            k.tube(p, q, 0.022, 0.022, m["rope"], 5)
    for side in (-1, 1):
        for i in range(9):
            k.tube((-2.65 + i * 0.34, side * 1.07, 1.5), (-2.65 + i * 0.34, side * 1.12, 1.22), 0.016, 0.016, m["rope"], 5)
        k.box(-2.72, -2.66, side * 0.88 - 0.2, side * 0.88 + 0.2, 0.3, 0.8, m["rubber"])
        k.box(-2.8, -2.75, side * 0.92 - 0.08, side * 0.92 + 0.08, 0.96, 1.05, m["red"])
        lamp(k, m, 2.64, side * 0.72, 1.16, 0.12)
        k.tube((1.32, side * 0.98, 1.6), (1.42, side * 1.22, 1.72), 0.018, 0.018, m["steel"], 5)
        k.box(1.4, 1.43, side * 1.24 - 0.08, side * 1.24 + 0.08, 1.62, 1.84, m["dark"], bevel=0.01)
        bolts(k, m, (0.42, side * 0.96, 0.84), (1.28, side * 0.96, 0.84), 5, 0.03)
        seam(k, m, (1.95, side * 0.605, 0.86), (1.95, side * 0.605, 1.36), 0.016)
        handle(k, m, (1.7, side * 0.6, 1.12), (2.2, side * 0.6, 1.12), (0, side * 0.04, 0))
    seam(k, m, (1.4, 0, 1.425), (2.52, 0, 1.425), 0.018)
    k.tube((0.12, -1.12, 0.62), (0.12, -1.3, 0.62), 0.36, 0.36, m["rubber"], 20, bevel=0.05)
    k.tube((0.12, -1.28, 0.62), (0.12, -1.33, 0.62), 0.18, 0.16, m["dark"], 14)
    for x in (-0.4, -0.12):
        jerrycan(k, m, x, 1.24, 0.72)
    shovel(k, m, -1.9, 1.13, 1.2, 1.1)
    k.box(0.4, 1.0, -0.6, 0.6, 2.02, 2.12, m["tarp"], bevel=0.05)
    bedroll(k, m, (0.7, -0.6, 2.18), (0.7, 0.6, 2.18), 0.12)
    return k


def wheel(k, m, x, side, inner, outer, radius):
    k.tube((x, side * inner, radius), (x, side * outer, radius), radius, radius, m["rubber"], 24, bevel=0.05)
    k.tube((x, side * (outer - 0.08), radius), (x, side * (outer + 0.03), radius), radius * 0.56, radius * 0.46, m["body"], bevel=0.02)
    k.tube((x, side * outer, radius), (x, side * (outer + 0.07), radius), radius * 0.2, radius * 0.17, m["dark"])


def cross(k, m, x, y, z, side):
    """Balkenkreuz op een zijkant."""
    for size, thick, extra, mat in ((0.2, 0.085, 0.012, "white"), (0.165, 0.042, 0.018, "black")):
        yy = side * (y + extra)
        k.box(x - size, x + size, yy - 0.004, yy + 0.004, z - thick, z + thick, m[mat], bevel=0)
        k.box(x - thick, x + thick, yy - 0.004, yy + 0.004, z - size, z + size, m[mat], bevel=0)


def machine_gun(k, m, x, z, y=0.0, length=1.5, jacket=0.045):
    """Zware mitrailleur met munitiekist, loop naar voren."""
    k.box(x - 0.45, x + 0.2, y - 0.07, y + 0.07, z - 0.08, z + 0.09, m["steel"], bevel=0.015)
    k.tube((x + 0.2, y, z + 0.02), (x + length * 0.62, y, z + 0.03), jacket, jacket, m["steel"], 14)
    k.tube((x + length * 0.6, y, z + 0.03), (x + length, y, z + 0.035), 0.028, 0.026, m["steel"], 10)
    k.box(x - 0.2, x + 0.12, y + 0.08, y + 0.28, z - 0.12, z + 0.08, m["dark"], bevel=0.015)
    for s in (-0.05, 0.05):
        k.tube((x - 0.45, y + s, z), (x - 0.6, y + s, z + 0.02), 0.018, 0.018, m["wood"], 8)


def greyhound_hull():
    m, k = paints("us"), Kit("hull", METERS * 1.08)
    for x in (-1.75, -0.72, 1.62):
        for side in (-1, 1):
            wheel(k, m, x, side, 0.78, 1.14, 0.47)
    k.profile([(-2.4, 0.75), (-2.45, 1.32), (-2.1, 1.52), (0.75, 1.56), (1.7, 1.3), (2.42, 0.98), (2.2, 0.55), (-2.2, 0.5)], -0.82, 0.82, m["body"], bevel=0.04)
    # Spatborden, achter met schorten.
    for side in (-1, 1):
        y0, y1 = sorted((side * 0.8, side * 1.22))
        k.profile([(-2.4, 0.86), (-2.36, 1.12), (-0.1, 1.12), (-0.02, 0.86), (-0.12, 1.05), (-2.3, 1.05)], y0, y1, m["body"], bevel=0.015)
        k.box(-2.36, -0.06, side * 1.2 - 0.02, side * 1.2 + 0.02, 0.8, 1.1, m["body"], bevel=0.01)
        k.profile([(0.98, 0.92), (1.1, 1.08), (2.1, 1.06), (2.32, 0.84), (2.28, 0.8), (2.06, 1.0), (1.14, 1.02), (1.03, 0.88)], y0, y1, m["body"], bevel=0.012)
        k.box(0.05, 0.98, side * 1.0 - 0.18, side * 1.0 + 0.18, 0.55, 0.95, m["body"], bevel=0.03)
        star(k, m, (-1.2, side * 1.225, 0.96), 0.13, "y")
        star(k, m, (0.3, side * 0.828, 1.24), 0.2, "y")
        k.tube((2.1, side * 0.6, 1.16), (2.24, side * 0.6, 1.16), 0.085, 0.085, m["white"])
    k.box(-2.3, -1.2, -0.62, 0.62, 1.5, 1.56, m["dark"])
    for i in range(5):
        k.box(-2.2 + i * 0.2, -2.1 + i * 0.2, -0.55, 0.55, 1.55, 1.6, m["body"], bevel=0.008)
    for y in (-0.38, 0.38):
        k.box(0.9, 1.35, y - 0.28, y + 0.28, 1.45, 1.6, m["body"], bevel=0.04)
        k.box(1.32, 1.4, y - 0.12, y + 0.12, 1.44, 1.52, m["black"])
    k.tube((-2.5, -0.5, 1.2), (-2.5, 0.5, 1.2), 0.13, 0.13, m["canvas"])
    k.box(-0.6, 0.3, 0.88, 1.14, 0.96, 1.16, m["canvas"], bevel=0.06)
    for side in (-1, 1):
        bolts(k, m, (-2.2, side * 1.23, 1.06), (-0.2, side * 1.23, 1.06), 9, 0.03)
        bolts(k, m, (-2.0, side * 0.83, 1.46), (0.7, side * 0.83, 1.46), 9, 0.03)
        seam(k, m, (-1.22, side * 1.225, 0.82), (-1.22, side * 1.225, 1.08), 0.016)
        lamp(k, m, 2.24, side * 0.6, 1.18, 0.1)
        k.box(-2.5, -2.45, side * 0.7 - 0.07, side * 0.7 + 0.07, 1.1, 1.2, m["red"])
        k.tube((2.05, side * 0.98, 1.06), (2.05, side * 1.1, 1.5), 0.014, 0.014, m["steel"], 5)
        jerrycan(k, m, 0.52, side * 1.1, 0.95)
    for y in (-0.38, 0.38):
        handle(k, m, (1.1, y - 0.1, 1.6), (1.1, y + 0.1, 1.6), (0, 0, 0.07))
    bolts(k, m, (1.72, -0.7, 1.31), (1.72, 0.7, 1.31), 8, 0.032)
    shovel(k, m, -2.0, 1.02, 1.14, 1.0)
    cable(k, m, [(-2.1, -1.0, 1.15), (-1.0, -1.02, 1.15), (-0.2, -0.98, 1.15), (0.1, -0.86, 1.3)])
    bedroll(k, m, (-2.02, -0.5, 1.72), (-2.02, 0.5, 1.72), 0.13, "tarp")
    for y in (-0.55, 0.0, 0.5):
        pack(k, m, -2.6, y, 1.2, 0.3, "canvas" if y else "tarp")
    for i in range(3):
        k.ball((1.95, -0.32 + i * 0.32, 1.24), (0.14, 0.17), m["canvas"], 0.62, 2)
    return k


def greyhound_turret():
    m, k = paints("us"), Kit("turret", METERS * 1.08)
    rings = [[(r * math.cos(2 * math.pi * i / 24) - 0.05, r * 0.94 * math.sin(2 * math.pi * i / 24), z) for i in range(24)]
             for z, r in ((1.54, 0.72), (1.95, 0.76), (2.06, 0.72), (2.06, 0.6), (1.72, 0.58))]
    k.loft(rings, m["body"], bevel=0.0)
    k.tube((-0.05, 0, 1.7), (-0.05, 0, 1.76), 0.56, 0.56, m["black"], 20)
    k.box(0.5, 0.82, -0.28, 0.28, 1.66, 2.0, m["body"], bevel=0.07)
    k.tube((0.78, -0.08, 1.84), (1.75, -0.08, 1.86), 0.05, 0.04, m["steel"])
    # De zware .50 Browning op een ring, met schutter erachter.
    k.tube((-0.1, 0.12, 1.9), (-0.1, 0.12, 2.32), 0.04, 0.035, m["steel"], 10)
    machine_gun(k, m, 0.1, 2.4, 0.12, 1.75, 0.055)
    crew(k, "us", -0.58, 0.08, 1.8)
    for i in range(14):
        t = 2 * math.pi * i / 14
        k.ball((0.765 * math.cos(t) - 0.05, 0.72 * math.sin(t), 1.88), 0.03, m["light"], 1, 1)
    bedroll(k, m, (-0.92, -0.32, 1.84), (-0.92, 0.32, 1.84), 0.11)
    k.tube((-0.55, 0.45, 2.04), (-0.72, 0.46, 3.0), 0.016, 0.007, m["steel"], 6)
    return k


def scout_hull():
    """Sd.Kfz. 222: hoekige pantserwagen op vier wielen."""
    m, k = paints("de"), Kit("hull", METERS * 1.12)
    for x in (-1.4, 1.42):
        for side in (-1, 1):
            wheel(k, m, x, side, 0.66, 0.99, 0.48)
    k.box(-2.0, 2.0, -0.6, 0.6, 0.45, 0.8, m["dark"], bevel=0.03)
    # Romp met knik halverwege de zijkant.
    low, middle, top = 0.62, 1.02, 1.56
    outline = [(-2.4, 0.55), (-0.95, 0.96), (0.85, 0.96), (2.4, 0.5)]

    def ring(scale_y, z, x0, x1):
        half = [(max(x0, min(x1, x)), y * scale_y) for x, y in outline]
        return [(x, y, z) for x, y in half] + [(x, -y, z) for x, y in reversed(half)]
    k.loft([ring(0.72, low, -2.15, 2.2), ring(1.0, middle, -2.4, 2.4), ring(0.66, top, -1.75, 1.0)], m["body"], bevel=0.02)
    for side in (-1, 1):
        y0, y1 = sorted((side * 0.62, side * 1.02))
        for x in (-1.4, 1.42):
            k.profile([(x - 0.62, 0.78), (x - 0.42, 1.03), (x + 0.42, 1.03), (x + 0.62, 0.78), (x + 0.57, 0.76), (x + 0.38, 0.97), (x - 0.38, 0.97), (x - 0.57, 0.76)],
                      y0, y1, m["body"], bevel=0.01)
        k.box(-0.62, 0.62, side * 0.93 - 0.1, side * 0.93 + 0.1, 0.62, 0.9, m["body"], bevel=0.03)
        k.tube((2.2, side * 0.6, 1.06), (2.34, side * 0.6, 1.06), 0.09, 0.09, m["black"])
        cross(k, m, -0.3, 0.83, 1.28, side)
        k.box(0.52, 0.8, side * 0.79 - 0.02, side * 0.79 + 0.02, 1.34, 1.42, m["black"])
    k.box(0.98, 1.3, -0.4, 0.4, 1.38, 1.5, m["dark"], bevel=0.02)
    for i in range(5):
        k.box(-2.1 + i * 0.17, -2.0 + i * 0.17, -0.34, 0.34, 1.33 + i * 0.05, 1.38 + i * 0.05, m["dark"], bevel=0.008)
    k.tube((-2.42, 0, 1.12), (-2.55, 0, 1.12), 0.4, 0.4, m["rubber"], 22, bevel=0.05)
    k.box(-0.2, 0.55, 0.97, 1.1, 0.92, 1.12, m["wood"], bevel=0.015)
    for side in (-1, 1):
        bolts(k, m, (-0.9, side * 0.97, 1.03), (0.85, side * 0.97, 1.03), 8, 0.032)
        bolts(k, m, (-0.8, side * 0.67, 1.52), (0.75, side * 0.67, 1.52), 7, 0.03)
        seam(k, m, (0.35, side * 0.95, 1.04), (0.35, side * 0.68, 1.54), 0.016)
        k.box(-2.42, -2.36, side * 0.42 - 0.06, side * 0.42 + 0.06, 0.86, 0.95, m["red"])
        k.tube((2.1, side * 0.86, 0.9), (2.1, side * 0.95, 1.45), 0.014, 0.014, m["steel"], 5)
        k.ball((2.1, side * 0.95, 1.46), 0.045, m["white"], 1, 2)
        lamp(k, m, 2.36, side * 0.6, 1.06, 0.1)
    jerrycan(k, m, 0.95, -0.95, 0.96)
    jerrycan(k, m, -0.75, -0.98, 0.92)
    shovel(k, m, -0.7, 1.03, 1.14, 0.95)
    bedroll(k, m, (-1.5, -0.4, 1.66), (-1.5, 0.4, 1.66), 0.13)
    bedroll(k, m, (-1.24, -0.34, 1.68), (-1.24, 0.4, 1.68), 0.11, "tarp")
    k.box(1.72, 1.95, -0.3, 0.3, 1.13, 1.17, m["light"], bevel=0.02)
    handle(k, m, (1.12, -0.12, 1.5), (1.12, 0.12, 1.5), (0, 0, 0.07))
    branches(k, m, [(1.62, 0.2, 1.2, 0.16), (-1.75, -0.32, 1.4, 0.18)], 8)
    return k


def scout_turret():
    m, k = paints("de"), Kit("turret", METERS * 1.12)

    def ring(r, z):
        return [(r * 1.12 * math.cos(math.pi / 10 + math.pi * i / 5) - 0.05, r * math.sin(math.pi / 10 + math.pi * i / 5), z) for i in range(10)]
    k.loft([ring(0.8, 1.52), ring(0.56, 1.94), ring(0.48, 1.94), ring(0.6, 1.62)], m["body"], bevel=0.012)
    k.tube((-0.05, 0, 1.6), (-0.05, 0, 1.66), 0.6, 0.6, m["black"], 20)
    # Opengeklapte gaasluiken tegen handgranaten.
    for side in (-1, 1):
        for i in range(5):
            x = -0.45 + i * 0.2
            k.tube((x, side * 0.5, 1.94), (x, side * 0.86, 2.16), 0.013, 0.013, m["steel"], 5)
        for f in (0.0, 0.5, 1.0):
            y, z = side * (0.5 + 0.36 * f), 1.94 + 0.22 * f
            k.tube((-0.45, y, z), (0.35, y, z), 0.016, 0.016, m["steel"], 5)
    k.tube((0.2, -0.1, 1.98), (1.35, -0.1, 2.0), 0.05, 0.035, m["steel"], 12)
    k.tube((1.33, -0.1, 2.0), (1.46, -0.1, 2.0), 0.055, 0.055, m["steel"], 12)
    machine_gun(k, m, 0.12, 2.06, 0.14, 1.55, 0.05)
    crew(k, "de", -0.42, 0.05, 1.68)
    for i in range(10):
        t = math.pi / 10 + math.pi * i / 5
        k.ball((0.8 * math.cos(t) - 0.05, 0.71 * math.sin(t), 1.66), 0.03, m["light"], 1, 1)
    return k


def halftrack_hull():
    """M3 halftrack: wielen voor, rupsen achter en een open laadbak met banken."""
    m, k = paints("us"), Kit("hull", METERS * 1.04)
    for side in (-1, 1):
        wheel(k, m, 1.85, side, 0.72, 1.02, 0.46)
    rear = Kit("rear", 1.0)
    for side in (-1, 1):
        add_track(rear, m, side, 0.7, 1.06, 1.18, 0.86, 4, 0.2, 0.27)
    rear.root.parent = k.root
    rear.root.location = (-1.25, 0, 0)
    k.objects += rear.objects
    k.box(-2.7, 2.5, -0.62, 0.62, 0.5, 0.86, m["dark"])
    # Motorkap met schuine neus en pantserluiken.
    k.profile([(1.0, 0.86), (1.0, 1.5), (2.42, 1.36), (2.55, 1.2), (2.55, 0.72)], -0.52, 0.52, m["body"], bevel=0.05)
    for i in range(6):
        k.box(2.55, 2.585, -0.42 + i * 0.15, -0.35 + i * 0.15, 0.78, 1.18, m["dark"], bevel=0.004)
    k.tube((2.72, -0.66, 0.7), (2.72, 0.66, 0.7), 0.13, 0.13, m["steel"], 16)
    k.box(2.55, 2.75, -0.8, 0.8, 0.56, 0.62, m["dark"], bevel=0.02)
    for side in (-1, 1):
        y0, y1 = sorted((side * 0.5, side * 1.06))
        k.profile([(1.18, 0.86), (1.4, 1.04), (2.2, 1.04), (2.44, 0.8), (2.4, 0.76), (2.17, 0.98), (1.43, 0.98), (1.24, 0.82)], y0, y1, m["body"], bevel=0.012)
        k.tube((2.3, side * 0.68, 1.12), (2.42, side * 0.68, 1.12), 0.1, 0.1, m["white"])
        # Pantserplaten van cabine en laadbak.
        w0, w1 = sorted((side * 1.0, side * 1.06))
        k.box(-2.62, 1.0, w0, w1, 0.86, 1.62, m["body"], bevel=0.012)
        k.box(0.2, 0.9, side * 1.065 - 0.012, side * 1.065 + 0.012, 0.92, 1.56, m["dark"], bevel=0.01)
        star(k, m, (-0.75, side * 1.075, 1.24), 0.25, "y")
        b0, b1 = sorted((side * 0.62, side * 0.98))
        k.box(-2.5, -0.15, b0, b1, 1.02, 1.14, m["wood"], bevel=0.015)
        k.box(-2.55, 0.85, side * 1.1 - 0.03, side * 1.1 + 0.03, 1.6, 1.64, m["body"], bevel=0.01)
        for i in range(3):
            k.box(-2.3 + i * 0.62, -1.82 + i * 0.62, side * 1.14 - 0.08, side * 1.14 + 0.08, 1.3, 1.56, m["canvas"], bevel=0.05)
        jerrycan(k, m, 0.55, side * 1.16, 0.95)
    k.box(-2.62, 1.0, -1.0, 1.0, 0.84, 0.9, m["dark"])
    k.box(-2.68, -2.6, -1.0, 1.0, 0.86, 1.6, m["body"], bevel=0.012)
    k.box(0.94, 1.0, -1.0, 1.0, 1.4, 1.62, m["body"], bevel=0.01)
    k.poly([(1.0, -0.94, 1.62), (1.0, 0.94, 1.62), (0.9, 0.9, 1.98), (0.9, -0.9, 1.98)], [(0, 1, 2, 3)], m["glass"])
    k.box(0.9, 0.96, -0.98, 0.98, 1.96, 2.02, m["body"], bevel=0.01)
    k.box(0.1, 0.45, -0.85, -0.2, 1.0, 1.35, m["canvas"], bevel=0.05)
    k.box(0.1, 0.45, 0.2, 0.85, 1.0, 1.35, m["canvas"], bevel=0.05)
    crew(k, "us", 0.3, 0.5, 1.16)
    # Bepakking, bouten en gereedschap van de infanterie aan boord.
    for side in (-1, 1):
        bolts(k, m, (-2.5, side * 1.07, 0.92), (0.9, side * 1.07, 0.92), 14, 0.03)
        bolts(k, m, (-2.5, side * 1.07, 1.54), (0.1, side * 1.07, 1.54), 11, 0.03)
        lamp(k, m, 2.44, side * 0.68, 1.12, 0.11)
        k.box(-2.72, -2.68, side * 0.86 - 0.07, side * 0.86 + 0.07, 1.0, 1.1, m["red"])
        seam(k, m, (1.7, side * 0.525, 0.9), (1.7, side * 0.525, 1.42), 0.016)
        for i in range(3):
            pack(k, m, (-2.25, -1.65, 0.0)[i], side * 1.2, 1.18, 0.34, ("canvas", "tarp", "canvas")[i])
    for y in (-0.6, 0.0, 0.6):
        pack(k, m, -2.85, y, 1.0, 0.36, "tarp" if y else "canvas")
    bedroll(k, m, (-2.76, -0.75, 1.52), (-2.76, 0.75, 1.52), 0.13, "canvas", 3)
    k.box(-1.6, -1.0, -0.24, 0.24, 0.9, 1.2, m["wood"], bevel=0.02)
    k.box(-0.8, -0.4, -0.2, 0.22, 0.9, 1.12, m["dark"], bevel=0.02)
    for i in range(3):
        k.tube((1.2, -0.3 + i * 0.3, 1.5), (2.2, -0.3 + i * 0.3, 1.41), 0.014, 0.014, m["black"], 5)
    k.tube((-2.6, 0.95, 1.6), (-2.75, 0.97, 2.7), 0.016, 0.007, m["steel"], 6)
    return k


def halftrack_turret():
    """Schutter met zware .50 Browning op een ring boven de cabine."""
    m, k = paints("us"), Kit("turret", METERS * 1.04)
    k.tube((0, 0, 1.86), (0, 0, 1.94), 0.52, 0.52, m["body"], 24, bevel=0.01)
    k.tube((0, 0, 1.87), (0, 0, 1.955), 0.44, 0.44, m["black"], 24)
    k.box(0.36, 0.5, -0.08, 0.08, 1.9, 2.2, m["steel"], bevel=0.02)
    machine_gun(k, m, 0.42, 2.3, 0.0, 1.65, 0.055)
    crew(k, "us", -0.2, 0.0, 1.72)
    return k


def luchs_hull():
    """Panzer II Luchs: lage verkenningstank met grote, overlappende loopwielen."""
    m, k = paints("de"), Kit("hull", METERS)
    for side in (-1, 1):
        add_track(k, m, side, 0.76, 1.16, 2.25, 0.95, 5, 0.37, 0.33)
        # Binnenste rij wielen, zichtbaar tussen de buitenste.
        for i in range(4):
            x = -2.25 * 0.72 + 2.25 * 1.42 * (i + 0.5) / 4
            k.tube((x, side * 1.0, 0.47), (x, side * 1.15, 0.47), 0.36, 0.36, m["rubber"], 22, bevel=0.015)
            k.tube((x, side * 1.14, 0.47), (x, side * 1.17, 0.47), 0.27, 0.25, m["body"], 20)
        k.box(-2.25, 2.1, side * 0.98 - 0.24, side * 0.98 + 0.24, 0.98, 1.02, m["body"], bevel=0.01)
        cross(k, m, -0.35, 1.06, 1.26, side)
    k.box(-2.05, 1.95, -0.76, 0.76, 0.42, 1.0, m["dark"])
    k.profile([(-2.25, 0.96), (-2.12, 1.5), (0.95, 1.54), (1.18, 1.16), (2.15, 0.96)], -1.06, 1.06, m["body"], bevel=0.03)
    k.box(1.0, 1.08, -0.98, 0.98, 1.18, 1.48, m["body"], bevel=0.02)
    for y in (-0.5, 0.5):
        k.box(1.08, 1.13, y - 0.2, y + 0.2, 1.28, 1.38, m["black"], bevel=0.01)
        k.box(0.5, 0.88, y - 0.21, y + 0.21, 1.52, 1.58, m["light"], bevel=0.02)
        handle(k, m, (0.68, y - 0.09, 1.58), (0.68, y + 0.09, 1.58), (0, 0, 0.07))
    # Motordek met roosters, uitlaat dwars achterop.
    k.box(-2.02, -0.95, -0.8, 0.8, 1.5, 1.56, m["dark"])
    for y in (-0.4, 0.4):
        for i in range(6):
            k.box(-1.92 + i * 0.16, -1.84 + i * 0.16, y - 0.3, y + 0.3, 1.55, 1.6, m["body"], bevel=0.006)
    k.tube((-2.3, -0.6, 1.22), (-2.3, 0.6, 1.22), 0.13, 0.13, m["steel"], 16, bevel=0.02)
    for side in (-1, 1):
        bolts(k, m, (-2.05, side * 1.07, 1.05), (1.05, side * 1.07, 1.05), 13, 0.03)
        bolts(k, m, (-2.0, side * 1.07, 1.46), (0.85, side * 1.07, 1.46), 11, 0.028)
        seam(k, m, (0.35, side * 1.065, 1.04), (0.35, side * 1.065, 1.5), 0.016)
        lamp(k, m, 1.72, side * 0.86, 1.2, 0.1)
        k.box(2.08, 2.14, side * 0.98 - 0.24, side * 0.98 + 0.24, 0.84, 1.02, m["light"], bevel=0.015)
        k.box(-2.28, -2.23, side * 0.82 - 0.06, side * 0.82 + 0.06, 1.3, 1.39, m["red"])
        k.tube((2.02, side * 0.4, 0.62), (2.18, side * 0.4, 0.62), 0.08, 0.08, m["steel"], 10)
    spare_links(k, m, 1.42, -0.42, 1.12, 5, 1.0)
    shovel(k, m, -0.85, 0.94, 1.57, 0.95)
    cable(k, m, [(-1.95, -0.95, 1.53), (-0.9, -0.96, 1.55), (0.3, -0.93, 1.57), (0.8, -0.8, 1.57)])
    jerrycan(k, m, -1.5, 0.93, 1.54)
    jerrycan(k, m, -1.25, 0.93, 1.54)
    k.box(-0.78, -0.35, -0.98, -0.72, 1.53, 1.72, m["wood"], bevel=0.02)
    bedroll(k, m, (-2.02, -0.5, 1.7), (-2.02, 0.5, 1.7), 0.13)
    bedroll(k, m, (-1.78, -0.42, 1.69), (-1.78, 0.36, 1.69), 0.11, "tarp")
    branches(k, m, [(1.62, 0.42, 1.1, 0.14), (-1.6, -0.62, 1.62, 0.15)], 6)
    return k


def luchs_turret():
    """Kleine zeshoekige koepel met een snelvuurkanon van 2 cm."""
    m, k = paints("de"), Kit("turret", METERS)
    low = [(0.8, -0.5), (0.8, 0.5), (0.3, 0.86), (-0.62, 0.8), (-0.92, 0.46), (-0.92, -0.46), (-0.62, -0.8), (0.3, -0.86)]
    k.loft([[(x, y, 1.54) for x, y in low], [(x * 0.84, y * 0.74, 2.12) for x, y in low]], m["body"], bevel=0.025)
    k.box(0.66, 0.9, -0.36, 0.36, 1.62, 2.02, m["dark"], bevel=0.05)
    k.tube((0.86, -0.06, 1.84), (1.2, -0.06, 1.85), 0.1, 0.07, m["body"], 14, bevel=0.015)
    k.tube((1.15, -0.06, 1.85), (2.05, -0.06, 1.87), 0.05, 0.038, m["steel"], 12)
    k.tube((2.02, -0.06, 1.87), (2.2, -0.06, 1.873), 0.066, 0.066, m["steel"], 12, bevel=0.012)
    k.tube((0.86, 0.2, 1.82), (1.32, 0.2, 1.83), 0.03, 0.024, m["steel"], 10)
    k.tube((-0.28, 0.12, 2.1), (-0.28, 0.12, 2.24), 0.33, 0.31, m["body"], bevel=0.025)
    k.tube((-0.28, 0.12, 2.24), (-0.28, 0.12, 2.26), 0.24, 0.24, m["black"])
    for i in range(6):
        t = 2 * math.pi * i / 6 + 0.3
        x, y = -0.28 + 0.31 * math.cos(t), 0.12 + 0.31 * math.sin(t)
        k.box(x - 0.05, x + 0.05, y - 0.05, y + 0.05, 2.15, 2.25, m["dark"], bevel=0.01)
    k.tube((-0.6, 0.12, 2.26), (-0.72, 0.12, 2.52), 0.24, 0.24, m["light"], 16)
    crew(k, "de", -0.28, 0.12, 1.98)
    for side in (-1, 1):
        bolts(k, m, (-0.55, side * 0.79, 1.6), (0.25, side * 0.84, 1.6), 6, 0.028)
        k.box(-0.2, 0.08, side * 0.75 - 0.03, side * 0.75 + 0.03, 1.8, 1.9, m["black"], bevel=0.01)
        for i in range(3):  # rookbussen
            k.tube((0.46 + i * 0.09, side * 0.66, 1.98), (0.54 + i * 0.09, side * 0.8, 2.12), 0.04, 0.04, m["dark"], 8)
    k.box(-1.22, -0.84, -0.42, 0.42, 1.66, 1.96, m["body"], bevel=0.04)
    bedroll(k, m, (-1.05, -0.36, 2.05), (-1.05, 0.36, 2.05), 0.1, "tarp")
    k.tube((-0.55, -0.45, 2.1), (-0.78, -0.47, 3.2), 0.012, 0.006, m["steel"], 6)
    k.box(0.2, 0.32, -0.36, -0.24, 2.1, 2.2, m["dark"], bevel=0.015)
    branches(k, m, [(-1.0, -0.42, 1.98, 0.12)], 4)
    return k


def sdkfz_251_hull():
    """Sd.Kfz. 251: halftrack met schuine pantserplaten, wielen voor en rupsen achter."""
    m, k = paints("de"), Kit("hull", METERS * 1.04)
    for side in (-1, 1):
        wheel(k, m, 1.95, side, 0.7, 0.98, 0.46)
    rear = Kit("rear", 1.0)
    for side in (-1, 1):
        add_track(rear, m, side, 0.66, 1.02, 1.62, 0.86, 5, 0.29, 0.27)
        for i in range(4):
            x = -1.62 * 0.72 + 1.62 * 1.42 * (i + 0.5) / 4
            rear.tube((x, side * 0.88, 0.39), (x, side * 1.01, 0.39), 0.28, 0.28, m["rubber"], 20, bevel=0.012)
            rear.tube((x, side * 1.0, 0.39), (x, side * 1.03, 0.39), 0.2, 0.18, m["body"], 18)
    rear.root.parent = k.root
    rear.root.location = (-0.98, 0, 0)
    k.objects += rear.objects
    k.box(-2.6, 2.4, -0.6, 0.6, 0.5, 0.88, m["dark"])

    # De zijkant knikt: onder naar buiten, boven weer naar binnen.
    def section(x, low, middle, top, z0, z1, z2):
        return [(x, -low, z0), (x, -middle, z1), (x, -top, z2), (x, top, z2), (x, middle, z1), (x, low, z0)]
    k.loft([section(0.72, 0.8, 1.0, 0.72, 0.84, 1.12, 1.56), section(1.35, 0.66, 0.78, 0.56, 0.84, 1.1, 1.44),
            section(2.5, 0.36, 0.44, 0.3, 0.74, 1.02, 1.24), section(2.72, 0.32, 0.36, 0.28, 0.8, 0.92, 1.0)], m["body"], bevel=0.02)
    # Laadbak: open bovenkant met een rand, dus wanden los.
    for side in (-1, 1):
        for y0, y1, z0, z1, mat in ((0.8, 1.02, 0.84, 1.14, "body"), (1.02, 0.78, 1.14, 1.68, "body")):
            for thick, color in ((0.0, mat), (0.05, "dark")):
                k.poly([(-2.5, side * (y0 - thick), z0), (0.78, side * (y0 - thick), z0), (0.78, side * (y1 - thick), z1), (-2.5, side * (y1 - thick), z1)],
                       [(0, 1, 2, 3)], m[color])
        k.box(-2.5, 0.78, side * 0.755 - 0.035, side * 0.755 + 0.035, 1.66, 1.7, m["light"], bevel=0.01)
        b0, b1 = sorted((side * 0.42, side * 0.74))
        k.box(-2.35, -0.2, b0, b1, 1.02, 1.12, m["wood"], bevel=0.015)
        for i in range(3):
            pack(k, m, -2.05 + i * 0.7, side * 0.55, 1.12, 0.3, ("tarp", "canvas", "tarp")[i])
        # Spatborden met staaklichten, bergkisten boven de rupsen en kruisen.
        y0, y1 = sorted((side * 0.52, side * 1.0))
        k.profile([(1.36, 0.88), (1.6, 1.04), (2.3, 1.04), (2.56, 0.8), (2.52, 0.76), (2.27, 0.98), (1.63, 0.98), (1.4, 0.82)], y0, y1, m["body"], bevel=0.012)
        k.tube((2.4, side * 0.92, 0.95), (2.4, side * 0.98, 1.5), 0.014, 0.014, m["steel"], 5)
        k.ball((2.4, side * 0.98, 1.51), 0.045, m["white"], 1, 2)
        lamp(k, m, 2.45, side * 0.68, 1.14, 0.1)
        for x0, x1 in ((-2.35, -1.5), (-1.42, -0.5), (-0.42, 0.5)):
            k.box(x0, x1, side * 1.04 - 0.1, side * 1.04 + 0.1, 0.9, 1.14, m["body"], bevel=0.025)
            k.box((x0 + x1) / 2 - 0.05, (x0 + x1) / 2 + 0.05, side * 1.145 - 0.01, side * 1.145 + 0.01, 1.02, 1.08, m["steel"], bevel=0)
        cross(k, m, -1.05, 0.93, 1.4, side)
        bolts(k, m, (-2.4, side * 0.99, 1.2), (0.7, side * 0.99, 1.2), 13, 0.028)
        bolts(k, m, (-2.4, side * 0.82, 1.6), (0.7, side * 0.82, 1.6), 13, 0.026)
        k.box(0.95, 1.18, side * 0.84 - 0.02, side * 0.84 + 0.02, 1.3, 1.37, m["black"], bevel=0)
        k.box(-2.7, -2.64, side * 0.6 - 0.06, side * 0.6 + 0.06, 1.0, 1.09, m["red"])
    k.box(-2.5, 0.78, -0.8, 0.8, 0.84, 0.9, m["dark"])
    # Schuine achterkant met dubbele deur.
    k.poly([(-2.5, -0.8, 0.84), (-2.5, 0.8, 0.84), (-2.72, 1.0, 1.14), (-2.5, 0.76, 1.68), (-2.5, -0.76, 1.68), (-2.72, -1.0, 1.14)],
           [(0, 1, 2, 3, 4, 5)], m["body"])
    seam(k, m, (-2.62, 0, 0.92), (-2.6, 0, 1.66), 0.018)
    for y in (-0.12, 0.12):
        handle(k, m, (-2.66, y, 1.2), (-2.66, y, 1.36), (-0.06, 0, 0))
    # Cabinedak, motorroosters en gereedschap.
    k.box(0.1, 0.78, -0.76, 0.76, 1.64, 1.7, m["body"], bevel=0.015)
    k.box(0.7, 0.8, -0.72, 0.72, 1.4, 1.66, m["body"], bevel=0.02)
    for y in (-0.38, 0.38):
        k.box(0.79, 0.83, y - 0.17, y + 0.17, 1.5, 1.6, m["black"], bevel=0.01)
        k.box(1.5, 2.1, y * 0.55 - 0.13, y * 0.55 + 0.13, 1.36, 1.41, m["light"], bevel=0.012)
    k.tube((2.68, -0.5, 0.74), (2.68, 0.5, 0.74), 0.07, 0.07, m["steel"], 12)
    shovel(k, m, -0.35, 1.17, 1.18, 0.95)
    jerrycan(k, m, -2.62, -0.62, 1.1)
    bedroll(k, m, (-2.66, -0.5, 1.72), (-2.66, 0.5, 1.72), 0.12, "canvas", 3)
    k.box(-1.5, -0.95, -0.2, 0.2, 0.9, 1.14, m["wood"], bevel=0.02)
    k.tube((-0.1, 0.72, 1.68), (-0.25, 0.74, 2.75), 0.014, 0.006, m["steel"], 6)
    branches(k, m, [(1.85, 0.14, 1.36, 0.16), (-2.3, 0.72, 1.7, 0.14)], 12)
    return k


def sdkfz_251_turret():
    """Schutter met een MG 42 achter een schild, op het cabinedak."""
    m, k = paints("de"), Kit("turret", METERS * 1.04)
    k.tube((0.1, 0, 1.68), (0.1, 0, 1.98), 0.05, 0.04, m["steel"], 10)
    machine_gun(k, m, 0.2, 2.06, 0.0, 1.5, 0.042)
    # Schuin schild in twee helften, met een spleet voor de loop.
    for side in (-1, 1):
        for x, mat in ((0.0, "body"), (-0.03, "dark")):
            k.poly([(0.5 + x, side * 0.07, 1.74), (0.36 + x, side * 0.52, 1.74), (0.24 + x, side * 0.44, 2.34), (0.4 + x, side * 0.07, 2.34)], [(0, 1, 2, 3)], m[mat])
        k.box(0.33, 0.37, side * 0.3 - 0.06, side * 0.3 + 0.06, 1.98, 2.04, m["light"], bevel=0.005)
    crew(k, "de", -0.42, 0.0, 1.5)
    return k


def crew(k, side, x, y, z):
    """Bovenlijf van een schutter in de koepel."""
    folds = dict(roughness=0.95, dirt=0.85, bump=0.9, bump_scale=8, contrast=0.8, dust=0.25)
    if side == "us":
        cloth = material("us_cloth", (146, 134, 88), (112, 104, 66), scale=6, **folds)
        helmet = material("us_helmet", (98, 104, 58), (66, 72, 40), scale=9, contrast=0.9, dirt=0.4, dust=0.35)
    else:
        cloth = material("de_cloth", (116, 128, 122), (84, 96, 92), scale=6, **folds)
        helmet = material("de_helmet", (88, 98, 100), (58, 66, 68), scale=9, contrast=0.9, dirt=0.4, dust=0.35)
    skin = material("skin", (212, 160, 124), (176, 122, 92), scale=9, dirt=0.5, bump=0)
    k.loft([[(x + rx * math.cos(2 * math.pi * i / 14), y + ry * math.sin(2 * math.pi * i / 14), z + dz) for i in range(14)]
            for dz, rx, ry in ((0, 0.17, 0.22), (0.36, 0.17, 0.27), (0.48, 0.09, 0.12))], cloth, smooth=True)
    k.ball((x + 0.04, y, z + 0.6), 0.13, skin, 1.1, 3)
    k.ball((x + 0.02, y, z + 0.66), (0.18, 0.165), helmet, 0.9, 3)
    for s in (-1, 1):
        k.tube((x, y + s * 0.24, z + 0.38), (x + 0.24, y + s * 0.22, z + 0.36), 0.07, 0.06, cloth, 10)
        k.tube((x + 0.24, y + s * 0.22, z + 0.36), (x + 0.42, y + s * 0.07, z + 0.5), 0.06, 0.05, cloth, 10)
