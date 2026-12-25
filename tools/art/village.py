"""Meer soorten huizen, boerderijen en bedrijven voor dorp en platteland. Maten in cellen.

Style kiest steeds een andere combinatie van muren, dak en verf.
"""
import math
import random

from countryside import chimney, door, paints, stepped_gable, thatched, tiled, walls
from hay import halms, heap, straws
from homestead import firewood_side, ivy, life
from scenery import window
from studio import Kit, material


def looks(m, style):
    """Muur, dak en verf per stijl."""
    return ((m["brick"], m["red"], m["green"]), (m["plaster"], m["slate"], m["blue"]), (m["brick2"], m["red"], m["white"]),
            (m["plaster"], m["red"], m["green"]))[style]


def hipped(k, x0, x1, y0, y1, wall, top, inset, mat, over=0.08, rows=9):
    """Schilddak met zichtbare rijen pannen; inset bepaalt hoe spits het is."""
    a, b, c, d = x0 - over, x1 + over, y0 - over, y1 + over
    mid = (c + d) / 2
    ix, iy = inset, mid - c - 0.02

    def ring(f, z, out=0.0):
        return [(a + ix * f - out, c + iy * f - out, z), (b - ix * f + out, c + iy * f - out, z),
                (b - ix * f + out, d - iy * f + out, z), (a + ix * f - out, d - iy * f + out, z)]
    k.loft([ring(0, wall - 0.03), ring(0, wall), ring(1, top)], mat)
    for r in range(rows):
        f0, f1 = r / rows, (r + 1) / rows
        z0, z1 = wall + (top - wall) * f0, wall + (top - wall) * f1
        k.loft([ring(f0, z0, 0.006), ring(f0, z0 + 0.026, 0.012), ring(f1, z1 + 0.006, 0.0)], mat)


def row_of_windows(k, m, xs, y, z, w, h, face, paint=None):
    for x in xs:
        args = (x, y) if face == "y" else (y, x)
        window(k, *args, z, w, h, face, m["white"], m["glass"], paint)


def cottage(style=0):
    """Klein arbeidershuisje (2x2)."""
    k, m = Kit("cottage"), paints()
    mat, roof, paint = looks(m, style)
    x0, x1, y0, y1, wall, ridge = 0.22, 1.78, 0.36, 1.6, 0.5, 1.12
    if style == 1:
        walls(k, x0, x1, y0, y1, wall, 0, mat, m)
        thatched(k, x0, x1, y0, y1, wall, ridge, m, 0.3)
    else:
        walls(k, x0, x1, y0, y1, wall, ridge, mat, m)
        tiled(k, x0, x1, y0, y1, wall, ridge, roof, m)
        window(k, x1, 0.91, 0.66, 0.13, 0.15, "x", m["white"], m["glass"])
    row_of_windows(k, m, (0.4, 1.36), y1, 0.18, 0.17, 0.2, "y", paint)
    door(k, 0.86, 1.04, 0.4, "y", y1, paint, m)
    row_of_windows(k, m, (0.56, 1.14), x1, 0.18, 0.16, 0.2, "x")
    chimney(k, 0.5, 0.98, 0.85, 1.32, m, 0.08)
    k.tube((1.24, y1 + 0.1, 0), (1.24, y1 + 0.1, 0.17), 0.06, 0.06, m["timber"], 14, bevel=0.004)
    k.box(0.8, 1.1, y1 + 0.01, y1 + 0.13, 0, 0.03, m["stone"])
    life(k, y1, [("bench", 0.3), ("tools", 1.54)] if style % 2 else [("wood", 0.3), ("pots", 1.42)], style + 7)
    if style != 1:
        ivy(k, x1, y0 + 0.16, 0.5, 0.26, style, "x")
    return k


def villa(style=0):
    """Notariswoning met schilddak en erker (2x2)."""
    k, m = Kit("villa"), paints()
    mat, roof, paint = looks(m, style)
    x0, x1, y0, y1, wall = 0.2, 1.74, 0.22, 1.7, 1.0
    walls(k, x0, x1, y0, y1, wall, 0, mat, m)
    k.box(x0 - 0.03, x1 + 0.03, y0 - 0.03, y1 + 0.03, 0.52, 0.56, m["stone"], bevel=0.004)
    k.box(x0 - 0.06, x1 + 0.06, y0 - 0.06, y1 + 0.06, wall - 0.04, wall + 0.02, m["white"], bevel=0.006)
    hipped(k, x0, x1, y0, y1, wall + 0.02, 1.52, 0.6, roof)
    row_of_windows(k, m, (0.36, 0.86, 1.36), y1, 0.64, 0.18, 0.25, "y", paint)
    row_of_windows(k, m, (0.36, 1.36), y1, 0.18, 0.18, 0.26, "y", paint)
    door(k, 0.84, 1.06, 0.42, "y", y1, paint, m)
    k.box(0.76, 1.14, y1, y1 + 0.16, 0, 0.06, m["stone"])
    k.box(0.76, 1.14, y1, y1 + 0.14, 0.45, 0.49, m["white"])
    for x in (0.78, 1.12):
        k.tube((x, y1 + 0.12, 0.05), (x, y1 + 0.12, 0.46), 0.018, 0.018, m["white"], 10)
    k.box(x1 - 0.01, x1 + 0.17, 0.66, 1.26, 0.06, 0.5, m["white"])
    k.box(x1, x1 + 0.18, 0.7, 1.22, 0.18, 0.44, m["glass"], bevel=0.002)
    for y in (0.7, 0.87, 1.04, 1.21):
        k.box(x1, x1 + 0.187, y - 0.008, y + 0.008, 0.16, 0.46, m["white"], bevel=0.001)
    k.box(x1 - 0.01, x1 + 0.2, 0.63, 1.29, 0.5, 0.54, m["slate"])
    row_of_windows(k, m, (0.44, 0.88, 1.3), x1, 0.64, 0.17, 0.25, "x", paint)
    for x, y in ((0.55, 0.6), (1.35, 0.75)):
        chimney(k, x, y, 1.15, 1.72, m, 0.075)
    life(k, y1, [("pots", 0.24), ("bench", 1.24)], style + 4)
    ivy(k, x0 + 0.1, y1, 0.92, 0.34, style + 11)
    return k


def rowhouses(style=0):
    """Rij van vier dorpswoningen, elk met een eigen gevel (4x2)."""
    k, m = Kit("row"), paints()
    y0, y1, mid = 0.3, 1.66, 0.98
    order = ((0, 1, 2, 3), (1, 2, 3, 0))[style]
    for i, look in enumerate(order):
        mat, roof, paint = looks(m, look)
        x0 = 0.14 + i * 0.93
        x1 = x0 + 0.93
        wall = 0.86 + (0.0, 0.1, 0.04, 0.12)[i]
        ridge = wall + 0.58
        walls(k, x0, x1, y0, y1, wall, ridge, mat, m)
        tiled(k, x0 + 0.06, x1 - 0.06, y0, y1, wall, ridge, roof, m, 0.06)
        paint = m["timber"] if paint == m["white"] else paint
        door(k, x0 + 0.1, x0 + 0.27, 0.42, "y", y1, paint, m)
        row_of_windows(k, m, (x0 + 0.48,), y1, 0.16, 0.26, 0.27, "y")
        row_of_windows(k, m, (x0 + 0.16, x0 + 0.56), y1, 0.56, 0.17, 0.23, "y", paint if look % 2 else None)
        # Dakkapel.
        if i % 2 == 0:
            z = wall + 0.18
            k.box(x0 + 0.33, x0 + 0.61, y1 - 0.36, y1 - 0.08, z - 0.1, z + 0.22, m["white"])
            k.box(x0 + 0.37, x0 + 0.57, y1 - 0.09, y1 - 0.07, z, z + 0.18, m["glass"])
            k.box(x0 + 0.3, x0 + 0.64, y1 - 0.4, y1 - 0.04, z + 0.22, z + 0.25, m["slate"])
        chimney(k, x0 + 0.05, mid - 0.12, ridge - 0.2, ridge + 0.24, m, 0.07)
        k.box(x0 + 0.06, x0 + 0.31, y1 + 0.01, y1 + 0.12, 0, 0.035, m["stone"])
    x1 = 0.14 + 4 * 0.93
    row_of_windows(k, m, (0.56, 1.16), x1, 0.56, 0.17, 0.23, "x")
    row_of_windows(k, m, (0.86,), x1, 0.17, 0.2, 0.26, "x")
    k.box(0.1, 3.9, y1 + 0.02, y1 + 0.24, 0, 0.018, m["yard"], bevel=0)
    life(k, y1, [("pots", 0.6), ("bench", 1.5), ("bicycle", 2.4), ("crates", 3.42)] if style == 0 else [("bicycle", 0.5), ("pots", 1.72), ("wood", 2.42), ("bench", 3.42)], style + 9)
    ivy(k, x1, y0 + 0.2, 0.78, 0.34, style + 2, "x")
    return k


def inn(style=0):
    """Dorpscafé met uithangbord en terras (3x2)."""
    k, m = Kit("inn"), paints()
    mat, roof, paint = looks(m, (3, 0)[style])
    x0, x1, y0, y1, wall, ridge = 0.2, 2.7, 0.24, 1.5, 0.96, 1.56
    walls(k, x0, x1, y0, y1, wall, ridge, mat, m)
    tiled(k, x0, x1, y0, y1, wall, ridge, roof, m)
    row_of_windows(k, m, (0.36, 0.84, 1.32, 1.8, 2.28), y1, 0.6, 0.17, 0.24, "y", paint)
    for x in (0.34, 1.78):
        k.box(x, x + 0.66, y1, y1 + 0.02, 0.13, 0.48, m["white"])
        for i in range(3):
            k.box(x + 0.03 + i * 0.207, x + 0.2 + i * 0.207, y1 + 0.005, y1 + 0.028, 0.16, 0.45, m["glass"], bevel=0.002)
    door(k, 1.26, 1.5, 0.45, "y", y1, paint, m)
    k.box(0.9, 1.9, y1, y1 + 0.035, 0.505, 0.565, m["green"])
    # Uithangbord aan de kopse kant.
    k.tube((x1, 1.3, 0.92), (x1 + 0.24, 1.3, 0.92), 0.01, 0.01, m["char"], 6)
    k.box(x1 + 0.06, x1 + 0.24, 1.29, 1.31, 0.7, 0.88, m["hay"], bevel=0.004)
    row_of_windows(k, m, (0.42, 1.06), x1, 0.6, 0.17, 0.24, "x", paint)
    row_of_windows(k, m, (0.42, 1.06), x1, 0.18, 0.17, 0.26, "x", paint)
    window(k, x1, 0.8, 1.12, 0.13, 0.16, "x", m["white"], m["glass"])
    for x in (0.55, 2.3):
        chimney(k, x, 0.8, 1.32, 1.82, m, 0.08)
    k.box(0.15, 2.8, y1 + 0.01, 1.96, 0, 0.018, m["yard"], bevel=0)
    for x in (0.55, 1.05, 2.0, 2.45):
        k.tube((x, 1.76, 0), (x, 1.76, 0.14), 0.014, 0.014, m["char"], 8)
        k.tube((x, 1.76, 0.14), (x, 1.76, 0.155), 0.085, 0.085, m["white"], 18)
        for dx in (-0.14, 0.14):
            k.box(x + dx - 0.035, x + dx + 0.035, 1.725, 1.795, 0, 0.085, m["timber"], bevel=0.004)
    for x, y in ((2.62, 1.64), (2.74, 1.78)):
        k.tube((x, y, 0), (x, y, 0.17), 0.06, 0.06, m["timber"], 14, bevel=0.006)
    life(k, y1, [("crates", 0.98), ("bicycle", 2.24)], style + 13)
    ivy(k, x0 + 0.08, y1, 0.9, 0.26, style + 6)
    return k


def smithy():
    """Smederij met open voorkant, vuur en afdak (3x2)."""
    k, m = Kit("smithy"), paints()
    glow = material("forge", (255, 150, 60), (255, 90, 30), dirt=0, bump=0, emission=2.5)
    iron = material("wheel_iron", (70, 68, 66), metallic=0.5, roughness=0.5, dirt=0.5)
    x0, x1, y0, y1, wall, ridge = 0.2, 1.9, 0.3, 1.6, 0.66, 1.26
    walls(k, x0, x1, y0, y1, wall, ridge, m["brick2"], m)
    tiled(k, x0, x1, y0, y1, wall, ridge, m["red"], m)
    k.box(0.46, 1.18, y1 - 0.02, y1 + 0.012, 0.03, 0.54, m["char"], bevel=0.002)
    k.box(0.62, 0.92, y1 + 0.006, y1 + 0.02, 0.18, 0.3, glow, bevel=0.002)
    k.box(0.4, 1.24, y1, y1 + 0.03, 0.54, 0.6, m["timber"])
    for x in (0.42, 1.2):
        k.box(x, x + 0.03, y1, y1 + 0.24, 0.03, 0.54, m["green"])
    row_of_windows(k, m, (1.48,), y1, 0.24, 0.2, 0.2, "y")
    chimney(k, 0.52, 0.86, 0.9, 1.72, m, 0.14)
    # Afdak met wagenwielen en houtvoorraad.
    k.poly([(x1, 0.4, 0.62), (2.78, 0.4, 0.46), (2.78, 1.56, 0.46), (x1, 1.56, 0.62)], [(0, 1, 2, 3)], m["slate"])
    k.poly([(x1, 0.4, 0.65), (2.78, 0.4, 0.49), (2.78, 1.56, 0.49), (x1, 1.56, 0.65)], [(0, 1, 2, 3)], m["slate"])
    for y in (0.44, 0.98, 1.52):
        k.tube((2.72, y, 0), (2.72, y, 0.48), 0.025, 0.025, m["timber"], 8)
    for i in range(4):
        for j in range(5 - i):
            k.tube((2.05, 0.5 + 0.1 * j + 0.05 * i, 0.05 + 0.085 * i), (2.55, 0.5 + 0.1 * j + 0.05 * i, 0.05 + 0.085 * i), 0.046, 0.046, m["timber"], 9)
    for at, lean in ((1.98, 0.1), (2.3, 0.12)):
        for i in range(16):
            a, b = 2 * math.pi * i / 16, 2 * math.pi * (i + 1) / 16
            p = [(at + 0.17 * math.cos(t), 1.66 - lean * math.sin(t) * 0.6, 0.18 + 0.17 * math.sin(t)) for t in (a, b)]
            k.tube(p[0], p[1], 0.017, 0.017, iron, 6)
            if i % 2 == 0:
                k.tube((at, 1.66, 0.18), p[0], 0.011, 0.011, m["timber"], 5)
        k.tube((at, 1.63, 0.18), (at, 1.7, 0.18), 0.032, 0.032, m["timber"], 10)
    k.box(1.42, 1.66, 1.72, 1.82, 0, 0.1, m["timber"])
    k.box(1.4, 1.7, 1.73, 1.81, 0.1, 0.17, iron, bevel=0.015)
    life(k, y1, [("tools", 0.22)], 3)
    return k


def school():
    """Dorpsschool met hoge ramen en klokkentorentje (4x2)."""
    k, m = Kit("school"), paints()
    x0, x1, y0, y1, wall = 0.2, 3.8, 0.28, 1.6, 0.86
    walls(k, x0, x1, y0, y1, wall, 0, m["brick"], m)
    k.box(x0 - 0.05, x1 + 0.05, y0 - 0.05, y1 + 0.05, wall - 0.05, wall + 0.01, m["white"], bevel=0.005)
    hipped(k, x0, x1, y0, y1, wall, 1.42, 0.7, m["slate"], 0.09, 10)
    for x in (0.34, 0.74, 1.14, 2.6, 3.0, 3.4):
        row_of_windows(k, m, (x,), y1, 0.24, 0.24, 0.46, "y")
    # Middenstuk met ingang.
    k.box(1.62, 2.42, y1 - 0.1, y1 + 0.12, 0, 0.98, m["brick2"])
    k.loft([[(1.6, y, 0.98), (2.44, y, 0.98), (2.02, y, 1.32)] for y in (y1 - 0.5, y1 + 0.13)], m["brick2"])
    for side in (1.56, 2.48):
        k.poly([(2.02, y1 - 0.5, 1.37), (2.02, y1 + 0.17, 1.37), (side, y1 + 0.17, 0.97), (side, y1 - 0.5, 0.97)], [(0, 1, 2, 3)], m["slate"])
    door(k, 1.86, 2.18, 0.5, "y", y1 + 0.12, m["green"], m)
    row_of_windows(k, m, (1.9,), y1 + 0.12, 0.64, 0.24, 0.24, "y")
    k.box(1.78, 2.26, y1 + 0.12, y1 + 0.26, 0, 0.05, m["stone"])
    for x in (0.4, 1.0):
        row_of_windows(k, m, (x,), x1, 0.24, 0.24, 0.46, "x")
    k.box(1.86, 2.18, 0.78, 1.1, 1.3, 1.62, m["white"])
    k.box(1.92, 2.12, 1.09, 1.11, 1.42, 1.58, m["char"], bevel=0.002)
    k.box(2.17, 2.19, 0.84, 1.04, 1.42, 1.58, m["char"], bevel=0.002)
    k.loft([[(1.82, 0.74, 1.62), (2.22, 0.74, 1.62), (2.22, 1.14, 1.62), (1.82, 1.14, 1.62)],
            [(2.01, 0.93, 1.98), (2.03, 0.93, 1.98), (2.03, 0.95, 1.98), (2.01, 0.95, 1.98)]], m["slate"])
    life(k, y1, [("bicycle", 0.8), ("bench", 2.62), ("pots", 3.36)], 8)
    ivy(k, x0 + 0.08, y1, 0.8, 0.3, 9)
    return k


def town_hall():
    """Raadhuis met trapgevels, bordes en torentje (3x2)."""
    k, m = Kit("hall"), paints()
    x0, x1, y0, y1, wall, ridge = 0.22, 2.7, 0.26, 1.56, 1.14, 1.76
    walls(k, x0, x1, y0, y1, wall, ridge, m["brick"], m)
    tiled(k, x0 + 0.05, x1 - 0.09, y0, y1, wall, ridge, m["slate"], m, 0.04)
    stepped_gable(k, x1 + 0.02, y0, y1, wall, ridge, m["brick"], m, 6)
    for z in (0.1, 0.6, 1.08):
        k.box(x0 - 0.015, x1 + 0.03, y0 - 0.015, y1 + 0.015, z, z + 0.035, m["stone"], bevel=0.003)
    for x in (0.4, 0.8, 1.86, 2.26):
        row_of_windows(k, m, (x,), y1, 0.2, 0.2, 0.32, "y", m["red"])
    for x in (0.4, 0.8, 1.32, 1.86, 2.26):
        row_of_windows(k, m, (x,), y1, 0.7, 0.2, 0.32, "y", m["red"])
    door(k, 1.3, 1.56, 0.56, "y", y1 + 0.005, m["green"], m)
    for i in range(3):
        k.box(1.1 + i * 0.05, 1.76 - i * 0.05, y1, y1 + 0.34 - i * 0.09, i * 0.035, (i + 1) * 0.035, m["stone"], bevel=0.004)
    for y in (0.42, 0.81, 1.2):
        row_of_windows(k, m, (y,), x1 + 0.02, 0.2, 0.19, 0.32, "x")
        row_of_windows(k, m, (y,), x1 + 0.02, 0.7, 0.19, 0.32, "x")
    row_of_windows(k, m, (0.84,), x1 + 0.02, 1.24, 0.14, 0.2, "x")
    c, d = 1.43, 0.91
    k.box(c - 0.2, c + 0.2, d - 0.2, d + 0.2, 1.5, 2.06, m["white"])
    k.box(c - 0.23, c + 0.23, d - 0.23, d + 0.23, 2.04, 2.09, m["stone"])
    k.tube((c, d + 0.2, 1.92), (c, d + 0.215, 1.92), 0.1, 0.1, m["plaster"], 20)
    k.tube((c + 0.2, d, 1.92), (c + 0.215, d, 1.92), 0.1, 0.1, m["plaster"], 20)
    for a, b in (((c, d + 0.22, 1.92), (c, d + 0.22, 1.99)), ((c, d + 0.22, 1.92), (c + 0.05, d + 0.22, 1.9)),
                 ((c + 0.22, d, 1.92), (c + 0.22, d, 1.99)), ((c + 0.22, d, 1.92), (c + 0.22, d + 0.05, 1.93))):
        k.tube(a, b, 0.008, 0.005, m["char"], 5)
    rings = []
    for r, z in ((0.25, 2.09), (0.24, 2.2), (0.13, 2.32), (0.1, 2.4), (0.015, 2.66)):
        rings.append([(c + r * math.cos(math.pi / 8 + i * math.pi / 4), d + r * math.sin(math.pi / 8 + i * math.pi / 4), z) for i in range(8)])
    k.loft(rings, m["slate"])
    k.tube((c, d, 2.64), (c, d, 2.82), 0.01, 0.008, m["char"], 6)
    life(k, y1, [("bench", 0.5), ("pots", 1.0), ("bicycle", 2.16)], 6)
    return k


def dairy():
    """Zuivelfabriek met hoge schoorsteen en laadperron (4x3)."""
    k, m = Kit("dairy"), paints()
    iron = material("roof_iron", (128, 122, 112), (112, 88, 70), scale=3, contrast=0.8, metallic=0.2, roughness=0.6, dirt=0.6)
    x0, x1, y0, y1 = 0.2, 3.1, 0.3, 2.3
    for i in range(2):
        a, b = y0 + i * 1.0, y0 + (i + 1) * 1.0
        walls(k, x0, x1, a, b, 0.84, 1.3, m["brick2"], m)
        tiled(k, x0, x1, a, b, 0.84, 1.3, m["red"] if i else m["slate"], m, 0.05)
        k.tube((x1, (a + b) / 2, 1.08), (x1 + 0.02, (a + b) / 2, 1.08), 0.09, 0.09, m["glass"], 18)
        row_of_windows(k, m, (a + 0.16, a + 0.62), x1, 0.32, 0.24, 0.32, "x")
    for i in range(4):
        x = 0.36 + i * 0.7
        k.box(x + 0.44, x + 0.54, y1, y1 + 0.05, 0, 0.84, m["brick2"])
        if i not in (1, 2):
            row_of_windows(k, m, (x + 0.02,), y1, 0.32, 0.36, 0.34, "y")
    door(k, 1.08, 1.46, 0.6, "y", y1, m["blue"], m)
    door(k, 1.78, 2.16, 0.6, "y", y1, m["blue"], m)
    k.box(0.9, 2.4, y1 + 0.02, y1 + 0.4, 0, 0.14, m["stone"])
    k.poly([(0.9, y1, 0.74), (2.4, y1, 0.74), (2.4, y1 + 0.42, 0.66), (0.9, y1 + 0.42, 0.66)], [(0, 1, 2, 3)], iron)
    for x in (0.95, 2.35):
        k.tube((x, y1 + 0.38, 0.14), (x, y1 + 0.38, 0.67), 0.016, 0.016, m["char"], 8)
    milk = material("churn", (156, 162, 166), metallic=0.6, roughness=0.4, dirt=0.4)
    for i in range(7):
        x, y = 1.1 + (i % 4) * 0.12, y1 + 0.2 + (i // 4) * 0.11
        k.tube((x, y, 0.14), (x, y, 0.25), 0.042, 0.04, milk, 12)
        k.tube((x, y, 0.25), (x, y, 0.31), 0.036, 0.026, milk, 12)
    # Ketelhuis met schoorsteen.
    walls(k, 3.1, 3.8, 0.4, 1.5, 0.66, 0, m["brick"], m)
    hipped(k, 3.1, 3.8, 0.4, 1.5, 0.66, 0.92, 0.36, m["slate"], 0.04, 5)
    row_of_windows(k, m, (0.56, 1.02), 3.8, 0.2, 0.24, 0.26, "x")
    cx, cy = 3.46, 1.86
    k.box(cx - 0.2, cx + 0.2, cy - 0.2, cy + 0.2, 0, 0.4, m["brick"])
    k.tube((cx, cy, 0.4), (cx, cy, 2.5), 0.15, 0.1, m["brick"], 20)
    for z in (0.44, 2.3, 2.46):
        r = 0.17 if z < 1 else 0.125
        k.tube((cx, cy, z), (cx, cy, z + 0.05), r, r, m["stone"], 20)
    life(k, y1, [("churns", 0.3), ("crates", 2.56)], 7)
    ivy(k, 3.8, 0.5, 0.6, 0.3, 5, "x")
    return k


def water_tower():
    """Bakstenen watertoren (2x2)."""
    k, m = Kit("tower"), paints()
    c = 1.0

    def ring(r, z, n=12):
        return [(c + r * math.cos(math.pi / n + 2 * math.pi * i / n), c + r * math.sin(math.pi / n + 2 * math.pi * i / n), z) for i in range(n)]
    k.loft([ring(0.6, 0), ring(0.56, 0.18)], m["plinth"])
    k.loft([ring(0.52, 0.18), ring(0.42, 1.45)], m["brick"])
    for i in range(12):
        t = math.pi / 12 + 2 * math.pi * i / 12
        k.tube((c + 0.53 * math.cos(t), c + 0.53 * math.sin(t), 0.18), (c + 0.44 * math.cos(t), c + 0.44 * math.sin(t), 1.45), 0.035, 0.035, m["brick2"], 6)
    k.loft([ring(0.42, 1.45), ring(0.64, 1.62)], m["stone"])
    k.loft([ring(0.64, 1.62), ring(0.64, 2.12)], m["plaster"])
    for z in (1.62, 2.08):
        k.loft([ring(0.67, z), ring(0.67, z + 0.05)], m["stone"])
    for r in range(6):
        k.loft([ring(0.71 * (1 - r / 6) + 0.02, 2.13 + 0.07 * r), ring(0.71 * (1 - r / 6), 2.155 + 0.07 * r), ring(0.71 * (1 - (r + 1) / 6) + 0.02, 2.2 + 0.07 * r)], m["slate"])
    k.tube((c, c, 2.5), (c, c, 2.72), 0.05, 0.012, m["char"], 8)
    door(k, c - 0.1, c + 0.1, 0.44, "x", c + 0.51, m["green"], m)
    for z in (0.62, 1.02):
        k.box(c + 0.44, c + 0.5, c - 0.05, c + 0.05, z, z + 0.2, m["glass"], bevel=0.003)
        k.box(c - 0.05, c + 0.05, c + 0.44, c + 0.5, z, z + 0.2, m["glass"], bevel=0.003)
    for i in range(12):
        t = 2 * math.pi * i / 12
        x, y = c + 0.625 * math.cos(t), c + 0.625 * math.sin(t)
        k.box(x - 0.04, x + 0.04, y - 0.04, y + 0.04, 1.78, 1.96, m["glass"], bevel=0.002)
    from_z, to_z = 0.0, 1.5
    for s in (-0.04, 0.04):
        k.tube((c + s, c + 0.6, from_z), (c + s, c + 0.49, to_z), 0.008, 0.008, m["char"], 5)
    for i in range(22):
        z = from_z + (i + 0.5) * (to_z - from_z) / 22
        k.tube((c - 0.04, c + 0.6 - 0.11 * z / to_z, z), (c + 0.04, c + 0.6 - 0.11 * z / to_z, z), 0.006, 0.006, m["char"], 4)
    life(k, 1.6, [("barrel", 0.72), ("wood", 1.2)], 3)
    return k


def square_farm(style=0):
    """Stolpboerderij: één groot piramidedak (3x3)."""
    k, m = Kit("stolp"), paints()
    mat, _, paint = looks(m, (0, 3)[style])
    x0, x1, y0, y1, wall = 0.24, 2.76, 0.24, 2.76, 0.52
    walls(k, x0, x1, y0, y1, wall, 0, mat, m)
    if style == 0:
        thatched(k, x0, x1, y0, y1, wall, 1.98, m, 1.24, 0.13)
        k.box(1.2, 1.8, 1.5, 2.86, 0.4, 0.98, mat)
    else:
        hipped(k, x0, x1, y0, y1, wall, 1.9, 1.26, m["red"], 0.12, 17)
        k.box(1.2, 1.8, 1.5, 2.86, 0.4, 0.98, mat)
    # Voordeur met spiegelgevel.
    k.loft([[(1.16, y, 0.98), (1.84, y, 0.98), (1.5, y, 1.3)] for y in (1.7, 2.88)], mat)
    for side in (1.12, 1.88):
        k.poly([(1.5, 1.7, 1.34), (1.5, 2.92, 1.34), (side, 2.92, 0.95), (side, 1.7, 0.95)], [(0, 1, 2, 3)], m["slate"])
    row_of_windows(k, m, (1.4,), 2.86, 0.62, 0.2, 0.24, "y")
    door(k, 1.38, 1.62, 0.44, "y", 2.86, paint, m)
    row_of_windows(k, m, (0.42, 0.86, 2.0, 2.42), y1, 0.17, 0.18, 0.22, "y", paint)
    door(k, 0.5, 1.1, 0.46, "x", x1, paint, m)
    row_of_windows(k, m, (1.5, 1.94, 2.38), x1, 0.17, 0.17, 0.2, "x")
    chimney(k, 1.5, 1.5, 1.7, 2.16, m, 0.11)
    k.box(0.1, 2.9, 2.9, 2.98, 0, 0.018, m["yard"], bevel=0)
    life(k, y1, [("churns", 0.64), ("wood", 2.0)], style + 3)
    firewood_side(k, x1, 1.6, 3, 0.5)
    return k


def long_farm(style=0):
    """Kop-hals-romp: hoog woonhuis met een lange schuur erachter (5x2)."""
    k, m = Kit("longfarm"), paints()
    mat, roof, paint = looks(m, (2, 1)[style])
    paint = m["green"] if style == 0 else paint
    # Schuur.
    walls(k, 0.2, 3.1, 0.2, 1.8, 0.5, 1.42, m["brick2"] if style else m["brick"], m)
    tiled(k, 0.2, 3.1, 0.2, 1.8, 0.5, 1.42, m["red"], m, 0.1)
    door(k, 0.5, 1.06, 0.44, "y", 1.8, paint, m)
    for x in (1.34, 1.74, 2.14, 2.54):
        row_of_windows(k, m, (x,), 1.8, 0.27, 0.16, 0.11, "y")
    # Hals en kop.
    walls(k, 3.05, 3.7, 0.5, 1.4, 0.62, 1.04, mat, m)
    tiled(k, 3.05, 3.7, 0.5, 1.4, 0.62, 1.04, roof, m, 0.04)
    row_of_windows(k, m, (3.3,), 1.4, 0.2, 0.17, 0.24, "y")
    walls(k, 3.66, 4.8, 0.3, 1.6, 0.82, 1.42, mat, m)
    tiled(k, 3.66, 4.8, 0.3, 1.6, 0.82, 1.42, roof, m, 0.06)
    row_of_windows(k, m, (3.84, 4.4), 1.6, 0.18, 0.18, 0.27, "y", paint)
    row_of_windows(k, m, (3.84, 4.4), 1.6, 0.54, 0.16, 0.2, "y")
    row_of_windows(k, m, (0.46, 1.22), 4.8, 0.18, 0.18, 0.27, "x", paint)
    row_of_windows(k, m, (0.84,), 4.8, 0.66, 0.18, 0.24, "x", paint)
    door(k, 0.86, 1.06, 0.44, "x", 4.8, paint, m)
    chimney(k, 3.86, 0.95, 1.2, 1.66, m, 0.08)
    chimney(k, 4.6, 0.95, 1.2, 1.66, m, 0.08)
    k.box(0.4, 3.0, 1.82, 1.97, 0, 0.018, m["yard"], bevel=0)
    life(k, 1.8, [("hay", 1.2), ("trough", 1.86), ("tools", 2.76)], style + 5)
    life(k, 1.6, [("bench", 4.02), ("pots", 4.56)], style + 8)
    ivy(k, 4.8, 0.36, 0.8, 0.22, style, "x")
    return k


def hay_barn():
    """Open kapschuur vol hooi en een boerenwagen (3x2)."""
    k, m = Kit("haybarn"), paints()
    x0, x1, y0, y1, wall, ridge = 0.2, 2.8, 0.24, 1.7, 0.72, 1.24
    for x in (x0, 1.07, 1.93, x1):
        for y in (y0, y1):
            k.box(x - 0.035, x + 0.035, y - 0.035, y + 0.035, 0, wall, m["timber"], bevel=0.005)
    k.box(x0, x1, y0 - 0.02, y0 + 0.02, 0, wall, m["tar"])
    for y in (y0, y1):
        k.box(x0 - 0.03, x1 + 0.03, y - 0.03, y + 0.03, wall - 0.05, wall + 0.01, m["timber"])
    k.loft([[(x, y0, wall), (x, y1, wall), (x, (y0 + y1) / 2, ridge - 0.02)] for x in (x1 - 0.02, x1)], m["tar"])
    tiled(k, x0, x1, y0, y1, wall, ridge, m["red"], m, 0.1, False)
    # Hooi tot onder de balken, met een losse berg ervoor.
    colors, rng = straws(), random.Random(7)
    k.box(0.3, 1.8, 0.34, 1.35, 0, 0.5, m["hay"], bevel=0.12)
    k.ball((1.0, 0.85, 0.42), (0.75, 0.5), m["hay"], 0.55, 4)
    spots = [((rng.uniform(0.3, 1.8), 1.36, rng.uniform(0.02, 0.62)), (rng.gauss(0, 0.8), 0.1, -0.7), (0, 1, 0.1)) for _ in range(5200)]
    spots += [((1.81, rng.uniform(0.36, 1.34), rng.uniform(0.02, 0.6)), (0.1, rng.gauss(0, 0.8), -0.7), (1, 0, 0.1)) for _ in range(2600)]
    halms(k, spots, colors["hay"], rng, 0.07)
    heap(k, m["hay"], colors, rng, 1.2, 1.5, 0.52, 0.25, 0.22, 3600)
    heap(k, m["hay"], colors, rng, 0.62, 1.62, 0.24, 0.14, 0.12, 1200)
    spots = [((rng.uniform(0.2, 2.9), rng.uniform(1.4, 1.98), 0.004), (rng.gauss(0, 1), rng.gauss(0, 1), 0), (0, 0, 1)) for _ in range(500)]
    halms(k, spots, colors["hay"], rng, 0.045)
    # Kar.
    k.box(2.05, 2.65, 0.75, 1.2, 0.2, 0.26, m["timber"])
    for y in (0.75, 1.2):
        k.box(2.05, 2.65, y - 0.012, y + 0.012, 0.26, 0.4, m["blue"], bevel=0.003)
        k.tube((2.35, y - 0.03, 0.17), (2.35, y + 0.06, 0.17), 0.17, 0.17, m["timber"], 18)
        k.tube((2.35, y - 0.04, 0.17), (2.35, y + 0.07, 0.17), 0.13, 0.13, m["char"], 18)
    k.tube((2.05, 0.97, 0.2), (1.9, 0.97, 0.02), 0.015, 0.012, m["timber"], 6)
    life(k, y1, [("tools", 1.98), ("hay", 0.32)], 4)
    return k


def greenhouse():
    """Kas van een tuinder (3x1)."""
    k, m = Kit("greenhouse"), paints()
    pane = material("pane_light", (176, 188, 186), (146, 162, 158), scale=3, roughness=0.08, dirt=0.2, bump=0)
    plants = material("plants", (74, 112, 52), (56, 88, 40), scale=20, bump=1.0, bump_scale=40)
    x0, x1, y0, y1, wall, ridge = 0.12, 2.88, 0.14, 0.86, 0.32, 0.58
    k.box(x0, x1, y0, y1, 0, 0.1, m["brick"])
    k.box(x0 + 0.02, x1 - 0.02, y0 + 0.02, y1 - 0.02, 0.1, wall, pane, bevel=0)
    mid = (y0 + y1) / 2
    k.loft([[(x, y0, wall), (x, y1, wall), (x, mid, ridge)] for x in (x0 + 0.02, x1 - 0.02)], pane)
    for i in range(13):
        x = x0 + (x1 - x0) * i / 12
        k.box(x - 0.008, x + 0.008, y1 - 0.01, y1 + 0.006, 0.1, wall, m["white"], bevel=0)
        k.tube((x, y1, wall), (x, mid, ridge + 0.006), 0.008, 0.008, m["white"], 5)
    k.tube((x0, mid, ridge + 0.008), (x1, mid, ridge + 0.008), 0.014, 0.014, m["white"], 6)
    k.tube((x0, y1, wall), (x1, y1, wall), 0.012, 0.012, m["white"], 6)
    for y in (0.3, 0.5, 0.7):
        k.box(x1 - 0.01, x1 + 0.006, y - 0.008, y + 0.008, 0.1, wall + 0.06, m["white"], bevel=0)
    for i in range(9):
        k.ball((0.35 + i * 0.28, 0.94, 0.02), (0.07, 0.04), plants, 1.4, 2)
    life(k, y1 - 0.02, [("barrel", 2.66)], 2)
    return k


def shed():
    """Houten schuurtje (1x1)."""
    k, m = Kit("shed"), paints()
    x0, x1, y0, y1 = 0.16, 0.84, 0.18, 0.8
    k.box(x0, x1, y0, y1, 0, 0.4, m["tar"], bevel=0.004)
    k.loft([[(x, y0, 0.39), (x, y1, 0.39), (x, 0.49, 0.62)] for x in (x0, x1)], m["tar"])
    tiled(k, x0, x1, y0, y1, 0.4, 0.62, m["red"], m, 0.05)
    door(k, 0.36, 0.6, 0.34, "y", y1, m["green"], m)
    window(k, x1, 0.4, 0.2, 0.14, 0.12, "x", m["white"], m["glass"])
    life(k, y1, [("tools", 0.18)], 6)
    return k


def well():
    """Waterput (1x1)."""
    k, m = Kit("well"), paints()
    k.tube((0.5, 0.5, 0), (0.5, 0.5, 0.2), 0.24, 0.23, m["stone"], 20, bevel=0.012)
    k.tube((0.5, 0.5, 0.2), (0.5, 0.5, 0.204), 0.17, 0.17, m["char"], 20)
    for x in (0.27, 0.73):
        k.box(x - 0.022, x + 0.022, 0.478, 0.522, 0, 0.56, m["timber"], bevel=0.004)
    tiled(k, 0.24, 0.76, 0.36, 0.64, 0.52, 0.68, m["red"], m, 0.05, False)
    k.tube((0.27, 0.5, 0.42), (0.73, 0.5, 0.42), 0.022, 0.022, m["timber"], 8)
    k.tube((0.5, 0.5, 0.24), (0.5, 0.5, 0.42), 0.005, 0.005, m["char"], 5)
    k.tube((0.8, 0.72, 0), (0.8, 0.72, 0.1), 0.045, 0.055, m["timber"], 12)
    return k
