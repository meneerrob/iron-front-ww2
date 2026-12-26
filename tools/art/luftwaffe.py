"""Duitse vliegtuigen, geparkeerd en in de lucht. Maten in meters, neus richting +x.

Alleen het Balkenkreuz als kenteken, zie de besluiten in CLAUDE.md.
"""
import math

import aircraft
import studio
from aircraft import FRAMES, METERS, ellipse
from studio import Kit, material

PARKED = 1 / 5.8
# Vliegrichting in cellen; op het scherm schuin naar linksboven.
HEADING = math.pi


def paints():
    worn = dict(dirt=0.5, chips=0.7, chip_size=0.012, chip_color=(172, 174, 170), dust=0.15)
    return {
        "green": material("rlm_71", (118, 126, 92), (102, 110, 80), scale=1.4, contrast=0.4, **worn),
        "dark": material("rlm_70", (72, 82, 66), (62, 70, 56), scale=1.4, contrast=0.4, **worn),
        "grey": material("rlm_74", (108, 116, 116), (96, 104, 104), scale=1.4, contrast=0.4, **worn),
        "violet": material("rlm_75", (142, 146, 146), (128, 132, 134), scale=1.4, contrast=0.4, **worn),
        "side": material("rlm_76", (158, 168, 172), (126, 136, 138), scale=1.1, contrast=0.9, dirt=0.4, streaks=0.4),
        "yellow": material("rlm_04", (214, 166, 44), (190, 144, 38), scale=3, dirt=0.4, chips=0.4),
        "white": material("mark_white", (226, 226, 216), dirt=0.3),
        "black": material("mark_black", (30, 30, 30), dirt=0.2),
        "spinner": material("rlm_70_prop", (48, 58, 48), roughness=0.5, dirt=0.3),
        "tyre": material("tyre", (38, 36, 34), roughness=0.9, dirt=0.4),
        "steel": material("steel", (62, 62, 62), metallic=0.7, roughness=0.42, dirt=0.3, wear=0.5),
        "glass": material("glass", (150, 175, 185), roughness=0.12, dirt=0.15, bump=0),
        "frame": material("canopy_frame", (62, 70, 60), dirt=0.2),
        "soot": material("soot", (36, 32, 30), dirt=0, roughness=0.95),
        "red": material("mark_red", (164, 38, 30), dirt=0.3),
    }


def cross(k, m, x, y, z, size, face="z", side=1, tilt=0.0):
    """Balkenkreuz op een vleugel (z) of op de romp (y). Tilt is de helling van de vleugel."""
    for length, thick, lift, mat in ((1.0, 0.36, 0.0, "white"), (0.94, 0.2, 0.012, "black")):
        for a, b in ((length, thick), (thick, length)):
            a, b = a * size, b * size
            if face == "z":
                corners = [(x + i * a, y + j * b, z + lift + j * b * tilt) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            else:
                corners = [(x + i * a, y + side * lift, z + j * b) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            k.poly(corners, [(0, 1, 2, 3)], m[mat])


def fuselage(k, m, rings, base, patch=None, patches=()):
    """Romp uit ringen (x, halve breedte, halve hoogte, z), met camouflagevlakken over de rug."""
    def at(x):
        for a, b in zip(rings, rings[1:]):
            if b[0] <= x <= a[0]:
                t = (a[0] - x) / (a[0] - b[0])
                return [p + (q - p) * t for p, q in zip(a[1:], b[1:])]
        return rings[-1][1:]
    k.loft([ellipse(*ring, 24) for ring in rings], base, smooth=True)
    for start, end, skew in patches:
        # Een zadel over de bovenste helft, net buiten de huid.
        strips = []
        for i in range(9):
            t = i / 8
            row = []
            for j in range(13):
                a = math.radians(8 + 164 * j / 12)
                x = start + (end - start) * t + skew * (j / 12 - 0.5)
                ry, rz, z = at(x)
                row.append((x, (ry + 0.012) * math.cos(a), z + (rz + 0.012) * math.sin(a)))
            strips.append(row)
        points = [p for row in strips for p in row]
        k.poly(points, [(i * 13 + j, i * 13 + j + 1, i * 13 + j + 14, i * 13 + j + 13) for i in range(8) for j in range(12)], patch, smooth=True)
    return at


def wing(k, stations, side, mat, lift=0.0):
    """Vleugel uit doorsneden (y, voorrand, koorde, z, dikte)."""
    rings = []
    for y, front, chord, z, thick in stations:
        t = thick / 2
        rings.append([(front, side * y, z), (front - chord * 0.08, side * y, z + t * 0.8 + lift), (front - chord * 0.3, side * y, z + t * 1.2 + lift), (front - chord * 0.65, side * y, z + t * 0.75 + lift),
                      (front - chord, side * y, z), (front - chord * 0.6, side * y, z - t * 0.6), (front - chord * 0.2, side * y, z - t * 0.8)])
    return k.loft(rings, mat)


def between(stations, y):
    for a, b in zip(stations, stations[1:]):
        if a[0] <= y <= b[0]:
            t = (y - a[0]) / (b[0] - a[0])
            return tuple(p + (q - p) * t for p, q in zip(a, b))
    return stations[-1]


def painted_wing(k, m, stations, side, base, patch, bands, flap=0.24):
    """Vleugel met schuine camouflagebanen, klepnaden en paneellijnen."""
    wing(k, stations, side, base)
    for y0, y1, skew in bands:
        for i in range(6):
            a, b = i / 6, (i + 1) / 6
            points = []
            for y, part in ((y0 + skew * a, a), (y1 + skew * a, a), (y1 + skew * b, b), (y0 + skew * b, b)):
                y = min(max(y, stations[0][0]), stations[-1][0])
                _, front, chord, z, thick = between(stations, y)
                # Hoogte van het bovenvlak op deze plek van de koorde.
                part = min(max(part, 0.03), 0.97)
                shape = [(0, 0), (0.08, 0.4), (0.3, 0.6), (0.65, 0.375), (1, 0)]
                up = next(p + (q - p) * (part - c) / (d - c) for (c, p), (d, q) in zip(shape, shape[1:]) if c <= part <= d)
                points.append((front - chord * part, side * y, z + thick * up + 0.012))
            k.poly(points, [(0, 1, 2, 3)], patch)
    # Naad van de kleppen en van de panelen.
    for (ya, *_), (yb, *_) in zip(stations, stations[1:]):
        for part, height in ((1 - flap, 0.29), (0.32, 0.6)):
            ends = []
            for y in (ya, yb):
                _, front, chord, z, thick = between(stations, y)
                ends.append((front - chord * part, side * y, z + thick * height + 0.012))
            k.tube(*ends, 0.014 if part > 0.5 else 0.008, 0.014 if part > 0.5 else 0.008, m["black"], 4)


def propeller(k, m, x, z, radius, y=0.0, spin=None, blades=3, phase=0.5):
    """Stilstaande schroef, of met spin een vegende."""
    k.loft([ellipse(x + 0.62, 0.02, 0.02, z, 16), ellipse(x + 0.42, 0.16, 0.16, z, 16), ellipse(x + 0.15, 0.27, 0.27, z, 16), ellipse(x - 0.05, 0.31, 0.31, z, 16)], m["spinner"], smooth=True).location = (0, -y, 0)
    for i in range(blades):
        a = (phase if spin is None else spin) + i * 2 * math.pi / blades
        for d in range(1 if spin is None else 6):
            t = a - d * 0.11
            c, s = math.cos(t), math.sin(t)
            if spin is None:
                k.loft([[(x + 0.12 + e * 0.05, y + r * c - e * w * s, z + r * s + e * w * c) for e in (-1, 1)] + [(x + 0.17 + e * -0.05, y + r * c + e * w * s, z + r * s - e * w * c) for e in (-1, 1)]
                        for r, w in ((0.2, 0.07), (radius * 0.5, 0.15), (radius * 0.85, 0.13), (radius, 0.05))], m["spinner"])
            else:
                k.tube((x + 0.12, y + 0.2 * c, z + 0.2 * s), (x + 0.12, y + radius * c, z + radius * s), 0.05, 0.03, m["spinner"], 5)


def leg(k, m, top, foot, radius=0.33, spat=False):
    """Poot met band; met spat een stroomlijnkap, zoals bij de Stuka."""
    x, y, z = foot
    k.tube(top, (x, y, z + radius), 0.06, 0.05, m["steel"], 8)
    k.tube((x, y - 0.09, z + radius), (x, y + 0.09, z + radius), radius, radius, m["tyre"], 20, bevel=0.04)
    k.tube((x, y - 0.1, z + radius), (x, y + 0.1, z + radius), radius * 0.5, radius * 0.5, m["steel"], 14)
    if spat:
        k.loft([[(cx + r * 0.62, y + w, cz), (cx + r * 0.2, y + w * 1.5, cz), (cx - r * 0.9, y, cz), (cx + r * 0.2, y - w * 1.5, cz), (cx + r * 0.62, y - w, cz)]
                for cx, cz, r, w in ((x, z + 0.24, 0.6, 0.14), (x, z + 0.62, 0.62, 0.17), (x - 0.05, z + 0.95, 0.4, 0.12), (top[0], top[2], 0.42, 0.12))], m["green"], bevel=0.03)


def canopy(k, m, rings, bars):
    k.loft([ellipse(*ring, 20) for ring in rings], m["glass"], smooth=True)
    for x, ry, rz, z in bars:
        for i in range(10):
            a, b = math.pi * i / 10, math.pi * (i + 1) / 10
            k.tube((x, ry * math.cos(a), z + rz * math.sin(a)), (x, ry * math.cos(b), z + rz * math.sin(b)), 0.025, 0.025, m["frame"], 4)
    k.tube((bars[0][0], 0, bars[0][3] + bars[0][2]), (bars[-1][0], 0, bars[-1][3] + bars[-1][2]), 0.022, 0.022, m["frame"], 4)


def tail(k, m, x, z, span, chord, height, mat, fin, tip=None):
    """Staartvlak en kielvlak; x is de voorrand."""
    for side in (-1, 1):
        wing(k, [(0.05, x, chord, z, 0.12), (span * 0.8, x - chord * 0.22, chord * 0.7, z, 0.08), (span, x - chord * 0.42, chord * 0.42, z, 0.04)], side, mat)
        k.tube((x - chord * 0.62, side * 0.1, z + 0.045), (x - chord * 0.66, side * span * 0.85, z + 0.035), 0.013, 0.013, m["black"], 4)
    outline = [(x + 0.35, z), (x - chord * 0.5, z + height * 0.82), (x - chord * 0.72, z + height), (x - chord * 1.15, z + height * 0.9), (x - chord * 1.28, z + height * 0.3), (x - chord * 1.1, z - 0.1)]
    k.profile(outline, -0.05, 0.05, fin, bevel=0.03)
    k.tube((x - chord * 0.78, 0.056, z), (x - chord * 0.78, 0.056, z + height * 0.94), 0.013, 0.013, m["black"], 4)
    if tip:
        k.profile([(x - chord * 0.8, z), (x - chord * 0.8, z + height * 0.97), (x - chord * 1.13, z + height * 0.89), (x - chord * 1.26, z + height * 0.3), (x - chord * 1.12, z)], -0.056, 0.056, tip, bevel=0.02)


def exhausts(k, m, x, z, y, side, count=6):
    for i in range(count):
        k.tube((x - i * 0.2, side * y, z), (x - i * 0.2 - 0.1, side * (y + 0.12), z - 0.02), 0.045, 0.045, m["steel"], 7)
    k.poly([(x - count * 0.2, side * (y + 0.03), z + 0.08), (x - count * 0.2 - 2.0, side * (y + 0.05), z + 0.05), (x - count * 0.2 - 2.0, side * (y + 0.05), z - 0.16), (x - count * 0.2, side * (y + 0.03), z - 0.08)], [(0, 1, 2, 3)], m["soot"])


def messerschmitt(spin=None):
    """Bf 109 G: smalle jager met gele neus."""
    m, k = paints(), Kit("bf109", PARKED if spin is None else METERS)
    fuselage(k, m, [(3.0, 0.32, 0.36, 0.0), (2.6, 0.42, 0.5, 0.0), (1.5, 0.45, 0.62, 0.0), (0.3, 0.45, 0.7, 0.05), (-1.2, 0.38, 0.6, 0.1), (-3.0, 0.24, 0.42, 0.18), (-5.2, 0.07, 0.2, 0.28)], m["side"], m["grey"],
             [(2.5, 1.2, 0.5), (0.0, -1.6, -0.6), (-2.6, -4.2, 0.4)])
    fuselage(k, m, [(3.02, 0.33, 0.37, -0.01), (2.62, 0.43, 0.51, -0.01), (2.2, 0.445, 0.555, -0.01)], m["yellow"])
    stations = [(0.35, 1.0, 2.1, -0.42, 0.3), (2.5, 0.72, 1.75, -0.2, 0.22), (4.3, 0.48, 1.3, -0.02, 0.15), (4.95, 0.12, 0.6, 0.05, 0.07)]
    for side in (-1, 1):
        painted_wing(k, m, stations, side, m["violet"], m["grey"], [(0.9, 2.0, 0.8), (3.0, 4.0, -0.6)])
        cross(k, m, 0.0, side * 3.4, 0.03, 0.42, tilt=side * 0.12)
        k.tube((0.8, side * 2.35, -0.24), (1.35, side * 2.35, -0.24), 0.035, 0.03, m["steel"], 7)
        k.box(-0.1, 0.55, side * 1.7 - 0.35, side * 1.7 + 0.35, -0.5, -0.32, m["violet"], bevel=0.05)
        exhausts(k, m, 2.3, 0.16, 0.42, side)
        cross(k, m, -2.0, side * 0.36, 0.14, 0.34, "y", side)
        if spin is None:
            leg(k, m, (0.75, side * 0.55, -0.4), (0.95, side * 1.05, -1.72), 0.32)
    k.box(1.2, 2.2, -0.16, 0.16, -0.78, -0.55, m["side"], bevel=0.06)
    canopy(k, m, [(1.0, 0.06, 0.05, 0.62), (0.55, 0.3, 0.42, 0.62), (-0.5, 0.31, 0.46, 0.62), (-1.0, 0.24, 0.3, 0.6)], [(0.6, 0.29, 0.42, 0.62), (0.05, 0.31, 0.46, 0.62), (-0.5, 0.315, 0.47, 0.62)])
    k.tube((-1.1, 0, 0.85), (-1.1, 0, 1.45), 0.02, 0.012, m["steel"], 5)
    k.tube((-1.1, 0, 1.42), (-5.0, 0, 1.35), 0.006, 0.006, m["black"], 3)
    tail(k, m, -4.0, 0.42, 1.5, 0.95, 1.1, m["grey"], m["side"], m["yellow"])
    propeller(k, m, 2.95, 0.0, 1.5, spin=spin)
    if spin is None:
        k.tube((-4.4, 0, 0.0), (-4.55, 0, -0.42), 0.035, 0.03, m["steel"], 6)
        k.tube((-4.6, -0.05, -0.5), (-4.6, 0.05, -0.5), 0.14, 0.14, m["tyre"], 12)
    return k


def stuka(spin=None):
    """Ju 87: geknikte vleugels en vaste poten met kappen."""
    m, k = paints(), Kit("ju87", PARKED if spin is None else METERS)
    fuselage(k, m, [(3.9, 0.36, 0.42, 0.0), (3.5, 0.5, 0.66, -0.06), (2.2, 0.54, 0.74, -0.04), (0.8, 0.54, 0.74, 0.0), (-1.0, 0.46, 0.68, 0.05), (-3.2, 0.28, 0.46, 0.14), (-6.4, 0.07, 0.2, 0.28)], m["green"], m["dark"],
             [(3.2, 1.6, 0.7), (-1.4, -2.8, -0.6), (-4.0, -5.6, 0.5)])
    k.box(2.5, 3.6, -0.34, 0.34, -0.98, -0.6, m["green"], bevel=0.1)
    k.box(3.58, 3.63, -0.28, 0.28, -0.92, -0.66, m["black"], bevel=0.02)
    # Eerst schuin omlaag, vanaf de poten weer omhoog.
    stations = [(0.4, 1.35, 2.9, -0.35, 0.42), (2.0, 1.2, 2.75, -0.78, 0.4), (4.6, 0.75, 2.2, -0.36, 0.28), (6.5, 0.4, 1.6, -0.06, 0.18), (6.9, 0.1, 0.9, 0.0, 0.08)]
    for side in (-1, 1):
        painted_wing(k, m, stations, side, m["green"], m["dark"], [(0.7, 1.9, 0.0), (2.9, 4.2, 0.9), (5.4, 6.2, -0.5)])
        cross(k, m, -0.1, side * 5.0, -0.16, 0.55, tilt=side * 0.16)
        # Losse duikremmen en rolroeren onder de achterrand.
        k.box(-1.95, -1.72, min(side * 2.3, side * 6.3), max(side * 2.3, side * 6.3), -0.45, -0.41, m["dark"], bevel=0.01)
        for y in (2.6, 4.0, 5.4):
            k.tube((-1.4, side * y, -0.5), (-1.85, side * y, -0.45), 0.03, 0.03, m["steel"], 5)
        k.box(0.3, 0.95, side * 3.5 - 0.02, side * 3.5 + 0.02, -0.95, -0.72, m["steel"], bevel=0)
        k.loft([ellipse(1.1, 0.03, 0.03, -1.02, 12), ellipse(0.85, 0.13, 0.13, -1.02, 12), ellipse(0.1, 0.13, 0.13, -1.02, 12), ellipse(-0.35, 0.03, 0.03, -1.02, 12)], m["black"], smooth=True).location = (0, -side * 3.5, 0)
        exhausts(k, m, 3.1, 0.12, 0.5, side)
        cross(k, m, -2.7, side * 0.4, 0.14, 0.4, "y", side)
        leg(k, m, (0.9, side * 2.0, -0.8), (1.0, side * 2.0, -2.3), 0.36, True)
        # Gele band om de vleugeltip.
        wing(k, [(6.2, 0.47, 1.72, -0.1, 0.2), (6.52, 0.4, 1.6, -0.05, 0.18)], side, m["yellow"], 0.02)
    canopy(k, m, [(1.7, 0.1, 0.08, 0.66), (1.1, 0.42, 0.62, 0.62), (-0.6, 0.44, 0.66, 0.62), (-1.7, 0.36, 0.44, 0.6), (-2.1, 0.12, 0.12, 0.62)],
           [(1.1, 0.43, 0.63, 0.62), (0.55, 0.445, 0.65, 0.62), (0.0, 0.45, 0.66, 0.62), (-0.6, 0.45, 0.67, 0.62), (-1.15, 0.41, 0.57, 0.61), (-1.7, 0.37, 0.45, 0.6)])
    k.tube((-1.75, 0, 0.9), (-2.7, 0, 1.15), 0.035, 0.025, m["steel"], 7)
    k.tube((-0.5, 0, 1.2), (-0.5, 0, 1.75), 0.02, 0.014, m["steel"], 5)
    fuselage(k, m, [(-4.55, 0.205, 0.375, 0.19), (-5.0, 0.175, 0.34, 0.215)], m["yellow"])
    tail(k, m, -5.1, 0.45, 2.45, 1.35, 1.25, m["green"], m["dark"])
    for side in (-1, 1):
        k.tube((-5.6, side * 1.3, 0.42), (-5.6, side * 0.15, 0.0), 0.035, 0.035, m["steel"], 6)
    # De zware bom onder de romp.
    k.loft([ellipse(2.1, 0.04, 0.04, -1.12, 14), ellipse(1.75, 0.2, 0.2, -1.12, 14), ellipse(0.6, 0.23, 0.23, -1.12, 14), ellipse(-0.1, 0.05, 0.05, -1.12, 14)], m["black"], smooth=True)
    propeller(k, m, 3.85, 0.0, 1.7, spin=spin)
    if spin is None:
        k.tube((-5.6, 0, 0.0), (-5.75, 0, -0.45), 0.045, 0.04, m["steel"], 6)
        k.tube((-5.8, -0.06, -0.55), (-5.8, 0.06, -0.55), 0.17, 0.17, m["tyre"], 12)
    return k


def junkers(spin=None):
    """Ju 88: tweemotorige bommenwerper met glazen neus."""
    m, k = paints(), Kit("ju88", PARKED if spin is None else METERS)
    fuselage(k, m, [(4.6, 0.3, 0.32, -0.12), (4.1, 0.58, 0.68, -0.08), (2.6, 0.66, 0.9, 0.0), (0.5, 0.66, 0.92, 0.0), (-2.0, 0.56, 0.8, 0.05), (-5.0, 0.36, 0.52, 0.16), (-9.0, 0.1, 0.22, 0.32)], m["green"], m["dark"],
             [(2.0, 0.4, 0.8), (-1.6, -3.4, -0.8), (-5.0, -7.0, 0.6)])
    stations = [(0.5, 1.9, 3.9, -0.25, 0.62), (3.0, 1.55, 3.3, -0.2, 0.5), (6.5, 0.85, 2.35, 0.12, 0.34), (9.2, 0.25, 1.5, 0.38, 0.2), (10.0, -0.2, 0.7, 0.45, 0.08)]
    for side in (-1, 1):
        painted_wing(k, m, stations, side, m["green"], m["dark"], [(1.0, 2.0, 0.0), (4.4, 6.0, 1.2), (7.8, 9.0, -0.7)])
        cross(k, m, -0.35, side * 7.0, 0.36, 0.72, tilt=side * 0.095)
        cross(k, m, -3.6, side * 0.49, 0.12, 0.5, "y", side)
        # Motorgondel met ringvormige radiateur.
        y = side * 2.75
        nacelle = k.loft([ellipse(4.2, 0.42, 0.42, -0.2, 22), ellipse(4.05, 0.56, 0.56, -0.2, 22), ellipse(3.2, 0.6, 0.62, -0.2, 22), ellipse(1.6, 0.52, 0.6, -0.24, 22), ellipse(-0.8, 0.36, 0.46, -0.3, 22), ellipse(-2.4, 0.06, 0.1, -0.2, 22)], m["dark"], smooth=True)
        nacelle.location = (0, -y, 0)
        k.tube((4.18, y, -0.2), (4.24, y, -0.2), 0.42, 0.42, m["black"], 22)
        k.loft([ellipse(3.6, 0.595, 0.605, -0.2, 22), ellipse(3.35, 0.605, 0.618, -0.2, 22)], m["yellow"], smooth=True).location = (0, -y, 0)
        for s in (-1, 1):
            for i in range(6):
                k.tube((3.0 - i * 0.2, y + s * 0.55, 0.05), (2.9 - i * 0.2, y + s * 0.68, 0.03), 0.045, 0.045, m["steel"], 6)
        k.poly([(1.8, y - 0.35, 0.2), (1.8, y + 0.35, 0.2), (-1.4, y + 0.25, 0.09), (-1.4, y - 0.25, 0.09)], [(0, 1, 2, 3)], m["soot"])
        propeller(k, m, 4.2, -0.2, 1.8, y, spin, phase=0.5 + side * 0.4)
        # Bommen tussen romp en motor.
        k.loft([ellipse(2.2, 0.04, 0.04, -0.95, 14), ellipse(1.85, 0.2, 0.2, -0.95, 14), ellipse(0.7, 0.23, 0.23, -0.95, 14), ellipse(0.0, 0.05, 0.05, -0.95, 14)], m["black"], smooth=True).location = (0, -side * 1.4, 0)
        if spin is None:
            leg(k, m, (1.0, y, -0.5), (1.2, y, -2.35), 0.55)
            for s in (-1, 1):
                k.box(0.0, 1.7, y + s * 0.42 - 0.02, y + s * 0.42 + 0.02, -1.25, -0.6, m["dark"], bevel=0.02)
    # Glazen neus van losse ruiten, en de cockpit erachter.
    canopy(k, m, [(4.95, 0.12, 0.14, -0.16), (4.6, 0.36, 0.42, -0.12), (4.12, 0.595, 0.695, -0.08)], [(4.9, 0.16, 0.18, -0.15), (4.6, 0.37, 0.43, -0.12), (4.35, 0.5, 0.58, -0.1), (4.12, 0.6, 0.7, -0.08)])
    for i in range(7):
        a = math.pi * i / 6
        k.tube((4.9, 0.16 * math.cos(a), -0.15 + 0.18 * math.sin(a)), (4.12, 0.6 * math.cos(a), -0.08 + 0.7 * math.sin(a)), 0.022, 0.022, m["frame"], 4)
    canopy(k, m, [(3.9, 0.2, 0.1, 0.55), (3.3, 0.52, 0.66, 0.62), (2.0, 0.55, 0.7, 0.66), (1.2, 0.46, 0.5, 0.7), (0.8, 0.14, 0.14, 0.8)], [(3.3, 0.53, 0.67, 0.62), (2.7, 0.55, 0.69, 0.64), (2.0, 0.56, 0.71, 0.66), (1.5, 0.51, 0.6, 0.68)])
    for y in (-0.2, 0.2):
        k.tube((1.0, y, 1.0), (0.1, y * 1.3, 1.25), 0.03, 0.022, m["steel"], 6)
    k.box(0.9, 2.9, 0.05, 0.6, -1.25, -0.85, m["green"], bevel=0.12)
    fuselage(k, m, [(-6.4, 0.285, 0.44, 0.21), (-6.9, 0.25, 0.4, 0.23)], m["yellow"])
    k.tube((-0.4, 0, 0.9), (-0.4, 0, 1.6), 0.025, 0.018, m["steel"], 5)
    tail(k, m, -7.4, 0.42, 4.0, 2.1, 2.2, m["green"], m["dark"])
    if spin is None:
        k.tube((-7.4, 0, 0.0), (-7.5, 0, -0.62), 0.06, 0.05, m["steel"], 6)
        k.tube((-7.55, -0.08, -0.7), (-7.55, 0.08, -0.7), 0.24, 0.24, m["tyre"], 14)
    return k


# Per toestel: bouwfunctie, voetafdruk, zwaartepunt in cellen, stahoogte (m) en hoek op de grond.
PARKING = {
    "bf109": (messerschmitt, (2, 2), (1.0, 1.12), 1.78, 11),
    "ju87": (stuka, (3, 3), (1.5, 1.72), 2.34, 9),
    "p47": (lambda: aircraft.grounded(PARKED), (3, 3), (1.5, 1.72), 2.37, 9),
    "ju88": (junkers, (4, 3), (2.0, 1.85), 2.42, 8),
}


def parked(name):
    """Op zijn wielen, met de neus naar de startbaan (+y), wiggen en een stel vaten ernaast."""
    build, _, (x, y), height, pitch = PARKING[name]
    k = build()
    k.root.rotation_mode = "XYZ"
    k.root.rotation_euler = (0, -math.radians(pitch), -math.pi / 2)
    k.root.location = studio.P(x, y, height * PARKED)
    return k


def draw(name, build, sheet, shot):
    """Vier standen van de schroef, in de vliegrichting van een bombardement."""
    frames = []
    for i in range(FRAMES):
        studio.reset(24)
        kit = build(i * 2 * math.pi / 3 / FRAMES)
        kit.root.rotation_euler.z = -HEADING
        frames.append(shot((420, 320), (210, 170)))
    sheet(name, frames)
