"""Voertuigen. Maten in meters, voorkant richting +x."""
import math

from studio import Kit, material

METERS = 1 / 5.8  # cellen per meter


def paints(side):
    if side == "us":
        body = material("us_body", (92, 92, 54), (70, 73, 41), scale=0.9, contrast=0.5, wear=0.5, dirt=0.75)
        dark = material("us_dark", (74, 74, 46), scale=2, wear=0.3)
    else:
        # Donkergeel met bruine en groene vlekken, grijs genoeg om op te vallen.
        body = material("de_body", (96, 102, 108), (66, 72, 80), scale=0.8, contrast=0.85, wear=0.5, dirt=0.65)
        dark = material("de_dark", (70, 74, 80), scale=2, wear=0.3)
    return {
        "body": body,
        "dark": dark,
        "track": material("track", (66, 60, 54), (92, 74, 54), scale=5, metallic=0.4, roughness=0.6, dirt=0.8),
        "rubber": material("rubber", (38, 36, 34), roughness=0.9, dirt=0.5),
        "steel": material("steel", (62, 62, 62), metallic=0.7, roughness=0.42, dirt=0.3, wear=0.5),
        "canvas": material("canvas", (140, 128, 92), (112, 104, 72), scale=3, roughness=0.95, bump=0.5, bump_scale=9),
        "wood": material("wood", (126, 92, 56), (92, 64, 38), scale=8),
        "glass": material("glass", (150, 175, 185), roughness=0.12, dirt=0.2, bump=0),
        "white": material("white", (222, 220, 206), (188, 184, 166), scale=6, dirt=0.4),
        "black": material("black", (28, 28, 28), dirt=0.2),
    }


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
    for x, r in ((-half + drive, drive * 0.86), (half - drive, drive * 0.86)):
        z = 0.04 + drive * 1.4
        kit.tube((x, side * (outer - 0.06), z), (x, face + side * 0.06, z), r, r * 0.95, m["dark"], bevel=0.02)
        kit.tube((x, face, z), (x, face + side * 0.1, z), r * 0.4, r * 0.35, m["body"])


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
    k.tube((-0.95, 0.6, 2.4), (-1.2, 0.62, 3.6), 0.012, 0.006, m["steel"], 6)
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
    return k
