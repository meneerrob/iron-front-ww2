"""Aggregaat: een zware dieselgenerator op een aanhanger, met alles wat erbij hoort (2x2).

Maten in cellen, oorsprong op de achterste hoek. De lange open kant wijst naar linksonder,
zodat de motor en de dynamo te zien zijn; de radiateur zit rechts.
"""
import math

import buildings
from studio import Kit, material

# Omkasting van de aanhanger.
X0, X1, Y0, Y1, FLOOR, ROOF = 0.2, 1.52, 0.3, 0.98, 0.25, 0.86


def extra():
    return {
        "engine": material("engine", (96, 108, 98), (66, 74, 68), scale=5, contrast=0.8, metallic=0.3, roughness=0.5, dirt=0.9, chips=0.5, streaks=0.5, streak_scale=12),
        "copper": material("copper", (176, 104, 58), (124, 72, 44), scale=9, contrast=0.8, metallic=0.5, roughness=0.45, dirt=0.6),
        "red": material("fuel_red", (158, 52, 38), (112, 40, 30), scale=5, dirt=0.7, chips=0.6, chip_size=0.006),
        "rubber": material("tyre_rubber", (48, 46, 43), (34, 33, 32), scale=8, dirt=0.4, mud=(0.05, 0.6)),
        "dial": material("dial", (232, 228, 210), dirt=0, bump=0),
        "ember": material("lamp_green", (110, 190, 96), dirt=0, bump=0, emission=0.4),
    }


def wheel(k, m, x, y0, y1, r=0.125):
    z = 0.03 + r
    k.tube((x, y0, z), (x, y1, z), r, r, m["rubber"], 24, bevel=0.012)
    k.tube((x, y1, z), (x, y1 + 0.006, z), r * 0.62, r * 0.55, m["olive"], 18)
    k.tube((x, y1, z), (x, y1 + 0.022, z), r * 0.2, r * 0.16, m["steel"], 10)
    for i in range(6):
        t = math.pi * i / 3
        k.ball((x + r * 0.4 * math.cos(t), y1 + 0.007, z + r * 0.4 * math.sin(t)), 0.007, m["steel"], 1, 1)


def trailer(k, m):
    for y in (Y0 + 0.08, Y1 - 0.08):
        k.box(X0 - 0.03, X1 + 0.03, y - 0.025, y + 0.025, 0.17, 0.22, m["steel"], bevel=0.004)
    k.box(X0, X1, Y0, Y1, 0.215, FLOOR, m["olive2"], bevel=0.006)
    for x in (0.42, 0.7, 1.26):
        k.tube((x, Y0 + 0.02, 0.155), (x, Y1 - 0.02, 0.155), 0.016, 0.016, m["steel"], 8)
        wheel(k, m, x, Y0 - 0.02, Y0 + 0.06)
        wheel(k, m, x, Y1 - 0.08, Y1 + 0.0)
    # Dissel, neergelegd op een blok, en steunpoten op planken.
    for y in (Y0 + 0.12, Y1 - 0.12):
        k.tube((X1, y, 0.18), (1.86, (Y0 + Y1) / 2, 0.12), 0.016, 0.014, m["olive2"], 8)
    k.tube((1.85, 0.64, 0.12), (1.92, 0.64, 0.12), 0.03, 0.03, m["steel"], 12)
    k.box(1.8, 1.9, 0.56, 0.72, 0.03, 0.09, m["wood"], bevel=0.005)
    for x in (X0 + 0.05, 1.02, X1 - 0.04):
        k.tube((x, Y1 - 0.01, 0.05), (x, Y1 - 0.01, 0.24), 0.014, 0.014, m["steel"], 8)
        k.box(x - 0.055, x + 0.055, Y1 - 0.06, Y1 + 0.05, 0.03, 0.052, m["wood"], bevel=0.004)


def housing(k, m):
    # Achterwand en dichte kopkant; de zijkant staat open.
    k.box(X0, X1, Y0, Y0 + 0.02, FLOOR, ROOF, m["olive"], bevel=0.004)
    k.box(X0, X0 + 0.02, Y0, Y1, FLOOR, ROOF, m["olive"], bevel=0.004)
    k.box(X0 + 0.02, X1 - 0.03, Y0 + 0.02, Y0 + 0.03, FLOOR, ROOF, m["dark"], bevel=0)
    for x in (X0 + 0.015, 0.8, X1 - 0.015):
        k.box(x - 0.018, x + 0.018, Y1 - 0.03, Y1, FLOOR, ROOF, m["olive2"], bevel=0.004)
    k.box(X0, X1, Y1 - 0.025, Y1 + 0.004, FLOOR, FLOOR + 0.05, m["olive2"], bevel=0.004)
    k.box(X0, X1, Y1 - 0.025, Y1 + 0.004, ROOF - 0.04, ROOF, m["olive2"], bevel=0.004)
    # Flauw gebogen dak met ribben.
    mid, half = (Y0 + Y1) / 2, (Y1 - Y0) / 2 + 0.03
    arch = [(mid - half + 2 * half * i / 14, ROOF + 0.07 * (1 - (2 * i / 14 - 1) ** 2)) for i in range(15)]
    k.loft([[(x, y, z) for y, z in arch] + [(x, mid + half, ROOF - 0.012), (x, mid - half, ROOF - 0.012)] for x in (X0 - 0.03, X1 + 0.03)], m["olive"])
    for i in range(7):
        x = X0 + 0.02 + i * (X1 - X0 - 0.04) / 6
        for (ya, za), (yb, zb) in zip(arch, arch[1:]):
            k.tube((x, ya, za + 0.002), (x, yb, zb + 0.002), 0.008, 0.008, m["olive2"], 6)
    # Opengeklapte luiken, omhoog gezet met een stang.
    for a, b in ((X0 + 0.04, 0.77), (0.83, X1 - 0.04)):
        out, up = Y1 + 0.2, ROOF + 0.02
        k.poly([(a, Y1, ROOF - 0.01), (b, Y1, ROOF - 0.01), (b, out, up), (a, out, up),
                (a, Y1, ROOF + 0.006), (b, Y1, ROOF + 0.006), (b, out, up + 0.016), (a, out, up + 0.016)],
               [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m["olive"], bevel=0.003)
        for x in (a + 0.04, b - 0.04):
            k.tube((x, Y1, 0.6), (x, out - 0.02, up), 0.006, 0.006, m["steel"], 6)
        for i in range(5):
            x = a + (b - a) * (i + 1) / 6
            k.box(x - 0.028, x + 0.028, Y1 + 0.05, Y1 + 0.15, ROOF + 0.012, ROOF + 0.028, m["olive2"], bevel=0.004)
    # Radiateur met verticale lamellen, vulkop en bumper.
    k.box(X1 - 0.03, X1, Y0, Y1, FLOOR, ROOF, m["olive2"], bevel=0.004)
    k.box(X1, X1 + 0.012, Y0 + 0.07, Y1 - 0.07, FLOOR + 0.07, ROOF - 0.07, m["dark"], bevel=0)
    for i in range(17):
        y = Y0 + 0.085 + i * (Y1 - Y0 - 0.17) / 16
        k.box(X1 + 0.004, X1 + 0.026, y - 0.007, y + 0.007, FLOOR + 0.06, ROOF - 0.06, m["iron"], bevel=0.002)
    for z in (FLOOR + 0.055, (FLOOR + ROOF) / 2, ROOF - 0.055):
        k.box(X1, X1 + 0.032, Y0 + 0.05, Y1 - 0.05, z - 0.011, z + 0.011, m["olive"], bevel=0.003)
    for y in (Y0 + 0.055, Y1 - 0.055):
        k.box(X1, X1 + 0.032, y - 0.012, y + 0.012, FLOOR + 0.045, ROOF - 0.045, m["olive"], bevel=0.003)
    k.tube((X1 - 0.07, mid, ROOF + 0.06), (X1 - 0.07, mid, ROOF + 0.1), 0.03, 0.03, m["steel"], 12)


def engine(k, m):
    """Zescilinder diesel links, dynamo met koperwikkeling rechts van het midden."""
    y, front = 0.72, 0.9
    k.box(0.27, 0.78, y - 0.12, y + 0.11, FLOOR + 0.02, 0.5, m["engine"], bevel=0.012)
    k.box(0.29, 0.76, y - 0.09, y + 0.08, 0.5, 0.62, m["engine"], bevel=0.012)
    for i in range(6):
        x = 0.325 + i * 0.08
        k.box(x - 0.03, x + 0.03, y - 0.06, y + 0.06, 0.62, 0.665, m["iron"], bevel=0.008)
        k.tube((x, y + 0.08, 0.57), (x, y + 0.135, 0.55), 0.016, 0.016, m["rust"], 8)
        k.tube((x, y + 0.02, 0.665), (x, y + 0.02, 0.69), 0.008, 0.008, m["copper"], 6)
        k.tube((x, y + 0.02, 0.69), (x + 0.02, y + 0.12, 0.42), 0.004, 0.004, m["copper"], 5)
    k.tube((0.29, y + 0.145, 0.55), (0.77, y + 0.145, 0.55), 0.024, 0.024, m["rust"], 12)
    for i in range(3):  # inspectieluikjes op het carter
        k.box(0.31 + i * 0.155, 0.42 + i * 0.155, y + 0.11, y + 0.12, 0.31, 0.42, m["iron"], bevel=0.005)
    k.tube((0.34, front, 0.33), (0.34, front, 0.46), 0.03, 0.03, m["yellow"], 12)
    k.tube((0.42, front, 0.33), (0.42, front, 0.46), 0.03, 0.03, m["yellow"], 12)
    # Vliegwiel achter een beugel.
    k.tube((0.83, y, 0.46), (0.885, y, 0.46), 0.18, 0.18, m["red"], 30, bevel=0.008)
    k.tube((0.885, y, 0.46), (0.9, y, 0.46), 0.05, 0.05, m["steel"], 14)
    # Dynamo: ronde romp met koelribben, koperen wikkeling en klemmenkast.
    k.tube((0.94, y, 0.46), (1.3, y, 0.46), 0.17, 0.17, m["iron"], 30, bevel=0.01)
    for i in range(8):
        k.tube((0.965 + i * 0.027, y, 0.46), (0.975 + i * 0.027, y, 0.46), 0.182, 0.182, m["olive2"], 30)
    k.tube((1.19, y, 0.46), (1.26, y, 0.46), 0.178, 0.178, m["copper"], 30)
    for i in range(24):
        t = 2 * math.pi * i / 24
        c, s = 0.182 * math.cos(t), 0.182 * math.sin(t)
        k.tube((1.19, y + c, 0.46 + s), (1.26, y + c, 0.46 + s), 0.006, 0.006, m["dark"], 5)
    k.tube((1.3, y, 0.46), (1.4, y, 0.46), 0.1, 0.07, m["steel"], 20)
    k.box(0.96, 1.36, y - 0.12, y + 0.13, FLOOR, 0.31, m["steel"], bevel=0.006)
    k.box(1.0, 1.16, y - 0.05, y + 0.09, 0.62, 0.72, m["olive"], bevel=0.008)


def exhausts(k, m):
    """Twee uitlaten met geluiddemper; hier komt in het spel de rook uit."""
    for x, top in ((0.42, 1.36), (0.7, 1.27)):
        y = 0.52
        k.tube((x, y, ROOF + 0.05), (x, y, ROOF + 0.09), 0.062, 0.05, m["steel"], 16)
        k.tube((x, y, ROOF + 0.06), (x, y, top), 0.026, 0.026, m["rust"], 14)
        k.tube((x, y, ROOF + 0.14), (x, y, ROOF + 0.34), 0.06, 0.06, m["iron"], 20, bevel=0.012)
        for z in (0.17, 0.31):
            k.tube((x, y, ROOF + z - 0.007), (x, y, ROOF + z + 0.007), 0.065, 0.065, m["steel"], 20)
        k.tube((x, y, top - 0.012), (x, y, top + 0.003), 0.034, 0.034, m["rust"], 14)
        k.tube((x, y, top + 0.002), (x, y, top + 0.004), 0.022, 0.022, m["dark"], 12)
        # Regenklepje dat openstaat.
        k.tube((x - 0.03, y, top + 0.004), (x - 0.055, y, top + 0.052), 0.004, 0.004, m["steel"], 5)
        k.tube((x - 0.034, y, top + 0.008), (x - 0.04, y, top + 0.012), 0.036, 0.036, m["steel"], 12)


def without_loose_exhaust(kit):
    """Bij schade valt het dak onder de voorste uitlaat weg; wat er nog zweeft gaat dan ook weg."""
    for obj in list(kit.objects):
        xs, ys, zs = zip(*(obj.matrix_basis @ v.co for v in obj.data.vertices)) if len(obj.data.vertices) else ((0,),) * 3
        if min(xs) > 0.58 and max(xs) < 0.82 and min(ys) > -0.62 and max(ys) < -0.42 and min(zs) > ROOF + 0.03:
            kit.objects.remove(obj)
            obj.hide_render = True
    return kit


def switchboard(k, m):
    """Schakelkast met meters, handels en lampjes, onder een afdakje; van hier gaan de kabels weg."""
    x0, x1, y0, y1 = 1.18, 1.36, 1.3, 1.78
    k.box(x0, x1, y0, y1, 0.07, 0.56, m["olive"], bevel=0.008)
    k.box(x0 - 0.03, x1 + 0.03, y0 - 0.02, y1 + 0.02, 0.03, 0.075, m["wood"], bevel=0.005)
    k.box(x1, x1 + 0.008, y0 + 0.03, y1 - 0.03, 0.12, 0.53, m["iron"], bevel=0.003)
    for i in range(3):
        y = y0 + 0.1 + i * 0.14
        k.tube((x1 + 0.006, y, 0.455), (x1 + 0.024, y, 0.455), 0.046, 0.046, m["steel"], 20)
        k.tube((x1 + 0.024, y, 0.455), (x1 + 0.027, y, 0.455), 0.037, 0.037, m["dial"], 20)
        k.tube((x1 + 0.03, y, 0.44), (x1 + 0.03, y + 0.02 - i * 0.015, 0.482), 0.003, 0.003, m["dark"], 4)
        k.ball((x1 + 0.012, y, 0.375), 0.013, m[("ember", "glass", "red")[i]], 1, 2)
        k.box(x1 + 0.006, x1 + 0.02, y - 0.025, y + 0.025, 0.18, 0.33, m["dark"], bevel=0.003)
        k.tube((x1 + 0.015, y, 0.25), (x1 + 0.07, y, 0.29 if i != 1 else 0.21), 0.007, 0.007, m["steel"], 6)
        k.ball((x1 + 0.07, y, 0.29 if i != 1 else 0.21), 0.014, m["red"], 1, 2)
    k.poly([(x0 - 0.05, y0 - 0.05, 0.7), (x1 + 0.12, y0 - 0.05, 0.62), (x1 + 0.12, y1 + 0.05, 0.62), (x0 - 0.05, y1 + 0.05, 0.7),
            (x0 - 0.05, y0 - 0.05, 0.715), (x1 + 0.12, y0 - 0.05, 0.635), (x1 + 0.12, y1 + 0.05, 0.635), (x0 - 0.05, y1 + 0.05, 0.715)],
           [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m["olive"], bevel=0.003)
    for y in (y0, y1):
        k.tube((x0 + 0.01, y, 0.55), (x0 + 0.01, y, 0.7), 0.008, 0.008, m["steel"], 6)
        k.tube((x1 - 0.01, y, 0.55), (x1 - 0.01, y, 0.65), 0.008, 0.008, m["steel"], 6)
    # Geel waarschuwingsbord met bliksemschicht op de zijkant.
    k.box(x0 + 0.03, x1 - 0.03, y1 + 0.001, y1 + 0.006, 0.27, 0.45, m["yellow"], bevel=0)
    bolt = [(0.075, 0.435), (0.1, 0.435), (0.088, 0.375), (0.112, 0.375), (0.066, 0.285), (0.078, 0.35), (0.056, 0.35)]
    k.poly([(x0 + a, y1 + 0.009, z) for a, z in bolt], [tuple(range(7))], m["dark"])


def sagging(k, m, a, b, sag, radius=0.012, mat="dark", steps=12):
    points = [tuple(a[i] + (b[i] - a[i]) * f - (sag * 4 * f * (1 - f) if i == 2 else 0) for i in range(3)) for f in (j / steps for j in range(steps + 1))]
    for p, q in zip(points, points[1:]):
        k.tube(p, q, radius, radius, m[mat], 7)


def ground_cable(k, m, points, radius=0.013):
    """Dikke rubberkabel die in bochten over de grond ligt."""
    path = [tuple(p) + (0.042,) if len(p) == 2 else p for p in points]
    smooth = []
    for i in range(len(path) - 1):
        p0, p1, p2, p3 = path[max(0, i - 1)], path[i], path[i + 1], path[min(len(path) - 1, i + 2)]
        for j in range(8):
            t = j / 8
            smooth.append(tuple(0.5 * (2 * p1[n] + (p2[n] - p0[n]) * t + (2 * p0[n] - 5 * p1[n] + 4 * p2[n] - p3[n]) * t * t + (3 * p1[n] - p0[n] - 3 * p2[n] + p3[n]) * t ** 3) for n in range(3)))
    smooth.append(path[-1])
    for p, q in zip(smooth, smooth[1:]):
        k.tube(p, q, radius, radius, m["rubber"], 7)


def reel(k, m, x, y, r=0.17):
    """Haspel met kabel, as langs x."""
    z = 0.03 + r
    k.tube((x, y, z), (x + 0.17, y, z), r * 0.5, r * 0.5, m["wood"], 16)
    for i in range(8):
        k.tube((x + 0.012 + i * 0.019, y, z), (x + 0.026 + i * 0.019, y, z), r * 0.8, r * 0.8, m["rubber"], 24, bevel=0.004)
    for a in (x - 0.018, x + 0.17):
        k.tube((a, y, z), (a + 0.018, y, z), r, r, m["wood"], 26, bevel=0.003)
        k.tube((a - 0.002, y, z), (a + 0.021, y, z), r * 0.16, r * 0.16, m["steel"], 10)


def fuel(k, m):
    """Liggende brandstoftank op een bok, met slang naar de motor, en vaten ernaast."""
    y, z = 1.52, 0.33
    k.tube((0.2, y, z), (0.72, y, z), 0.15, 0.15, m["olive"], 28, bevel=0.02)
    k.tube((0.52, y, z), (0.6, y, z), 0.152, 0.152, m["red"], 28)
    for x in (0.27, 0.46, 0.65):
        k.tube((x - 0.01, y, z), (x + 0.01, y, z), 0.155, 0.155, m["steel"], 28)
    for x in (0.28, 0.64):
        for s in (-1, 1):
            k.tube((x, y + s * 0.15, 0.03), (x, y + s * 0.08, z - 0.1), 0.016, 0.016, m["wood"], 6)
        k.box(x - 0.02, x + 0.02, y - 0.13, y + 0.13, 0.15, 0.19, m["wood"], bevel=0.004)
    k.tube((0.46, y, z + 0.14), (0.46, y, z + 0.185), 0.032, 0.032, m["steel"], 12)
    k.tube((0.72, y, z - 0.08), (0.77, y, z - 0.08), 0.014, 0.014, m["copper"], 8)
    ground_cable(k, m, [(0.77, y, z - 0.08), (0.82, y - 0.06, 0.08), (0.78, 1.28, 0.042), (0.6, 1.12, 0.045), (0.56, 1.0, 0.16), (0.56, 0.92, 0.3)], 0.01)
    buildings.drum(k, m, 0.9, 1.72, 0.03)
    buildings.drum(k, m, 0.74, 1.84, 0.03)
    for i in range(3):  # jerrycans
        x = 0.22 + i * 0.085
        k.box(x, x + 0.06, 1.76, 1.88, 0.03, 0.2, m["olive2"], bevel=0.01)
        k.tube((x + 0.03, 1.78, 0.21), (x + 0.03, 1.86, 0.21), 0.007, 0.007, m["steel"], 6)


def power_pole(k, m):
    """Houten paal met isolatoren; de draden lopen naar de schakelkast."""
    x, y = 1.8, 0.2
    k.tube((x, y, 0.03), (x, y, 1.12), 0.024, 0.018, m["wood"], 10)
    k.box(x - 0.018, x + 0.018, y - 0.14, y + 0.2, 0.98, 1.015, m["wood"], bevel=0.004)
    for i, dy in enumerate((-0.11, 0.05, 0.17)):
        for j in range(2):
            k.tube((x, y + dy, 1.015 + j * 0.025), (x, y + dy, 1.035 + j * 0.025), 0.018 - j * 0.004, 0.014, m["white"], 10)
        at = (1.22, 1.4 + i * 0.14)
        k.tube((*at, 0.69), (*at, 0.75), 0.018, 0.012, m["white"], 10)
        sagging(k, m, (x, y + dy, 1.06), (*at, 0.75), 0.1, 0.0045)
    buildings.pipe(k, m, [(x, y, 0.86), (x + 0.0, y + 0.13, 0.9)], 0.008)
    k.tube((x, y + 0.13, 0.86), (x, y + 0.13, 0.91), 0.045, 0.012, m["olive2"], 14)
    k.ball((x, y + 0.13, 0.86), 0.02, m["glass"], 1, 2)


def generator():
    m, k = buildings.mats() | extra(), Kit("generator")
    buildings.pad(k, m, 2, 2, "earth")
    buildings.worn_pad(k, m, 2, 2, 3, slabs=False, stains=((0.62, 1.12, 0.1), (1.08, 1.12, 0.07), (0.86, 1.6, 0.08)))
    trailer(k, m)
    housing(k, m)
    engine(k, m)
    exhausts(k, m)
    switchboard(k, m)
    fuel(k, m)
    power_pole(k, m)
    buildings.roof_mark(k, m, 1.12, 0.64, ROOF + 0.072, 0.15)
    # Kabels van de dynamo naar de schakelkast en verder de basis in.
    for i in range(3):
        ground_cable(k, m, [(1.08 + i * 0.05, 0.84, 0.36), (1.07 + i * 0.05, 1.01, 0.2), (1.0 + i * 0.05, 1.14, 0.045), (1.05 + i * 0.03, 1.32 + i * 0.03, 0.042), (1.18, 1.42 + i * 0.09, 0.12)])
        ground_cable(k, m, [(1.36, 1.4 + i * 0.12, 0.1), (1.46, 1.42 + i * 0.11, 0.042), (1.6, 1.3 + i * 0.04), (1.72, 1.12 + i * 0.03), (1.9, 1.08 + i * 0.035)])
    reel(k, m, 1.62, 1.6, 0.16)
    buildings.sandbags(k, m, [(1.9, 1.3 + i * 0.14, math.pi / 2) for i in range(4)], 2, 5)
    buildings.sandbags(k, m, [(1.12 + i * 0.15, 1.92, 0.0) for i in range(5)], 2, 6)
    # Bluspoeder en gereedschapskist bij de motor.
    k.tube((0.12, 1.1, 0.03), (0.12, 1.1, 0.17), 0.032, 0.032, m["red"], 14, bevel=0.008)
    k.box(0.24, 0.44, 1.12, 1.22, 0.03, 0.11, m["olive2"], bevel=0.006)
    k.tube((0.29, 1.17, 0.125), (0.39, 1.17, 0.125), 0.006, 0.006, m["steel"], 6)
    return k
