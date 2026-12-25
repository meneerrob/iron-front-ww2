"""Ondersteunende gebouwen: hulppost en commandopost. Maten in cellen, oorsprong op de achterste hoek."""
import math

import buildings
from studio import Kit, material


def emblem(k, at, across, up, size, green, white):
    """Wit kruis op groen, in het vlak van de richtingen across en up; at is het midden."""
    def corner(a, b, lift):
        normal = (across[1] * up[2] - across[2] * up[1], across[2] * up[0] - across[0] * up[2], across[0] * up[1] - across[1] * up[0])
        return tuple(at[i] + across[i] * a * size + up[i] * b * size + normal[i] * lift for i in range(3))
    k.poly([corner(-1, -1, 0), corner(1, -1, 0), corner(1, 1, 0), corner(-1, 1, 0)], [(0, 1, 2, 3)], green)
    arm, reach = 0.24, 0.72
    outline = [(-arm, -reach), (arm, -reach), (arm, -arm), (reach, -arm), (reach, arm), (arm, arm), (arm, reach), (-arm, reach), (-arm, arm), (-reach, arm), (-reach, -arm), (-arm, -arm)]
    k.poly([corner(a, b, 0.006) for a, b in outline], [tuple(range(12))], white)


def stretcher(k, m, x, y, z, length=0.44):
    """Brancard langs x."""
    k.box(x + 0.05, x + length - 0.05, y + 0.02, y + 0.16, z + 0.035, z + 0.048, m["canvas"], bevel=0.004)
    for dy in (0.015, 0.165):
        k.tube((x, y + dy, z + 0.045), (x + length, y + dy, z + 0.045), 0.009, 0.009, m["wood"], 6)
        for dx in (0.08, length - 0.08):
            k.tube((x + dx, y + dy, z), (x + dx, y + dy, z + 0.045), 0.007, 0.007, m["steel"], 5)


def first_aid_post():
    """Grote hospitaaltent met luifel, brancards en een bord met een wit kruis (2x2)."""
    m, k = buildings.mats(), Kit("aid")
    buildings.pad(k, m, 2, 2, "earth")
    buildings.worn_pad(k, m, 2, 2, 7, slabs=False)
    cloth = ((132, 136, 126), (98, 104, 98)) if buildings.side == "de" else ((150, 142, 100), (112, 106, 72))
    canvas = material(f"aid_tent_{buildings.side}", *cloth, scale=5, contrast=0.8, roughness=0.95, dirt=0.7, bump=0.8, bump_scale=9)
    green = material("aid_green", (38, 104, 62), (30, 86, 52), scale=5, dirt=0.4)
    white = material("aid_white", (236, 234, 222), dirt=0.2)
    dark, wood = m["dark"], m["wood"]
    x0, x1, y0, y1, ridge, wall = 0.16, 1.42, 0.2, 1.32, 0.86, 0.34
    mid = (y0 + y1) / 2
    # Het dak hangt tussen de stokken iets door.
    rings = []
    for i in range(9):
        x = x0 + (x1 - x0) * i / 8
        sag = 0.035 * abs(math.sin(math.pi * i / 4))
        rings.append([(x, y0, 0.03), (x, y0 + 0.01, wall), (x, y0 - 0.05, wall - 0.01), (x, (y0 + mid) / 2, (wall + ridge) / 2 - sag), (x, mid, ridge - sag),
                      (x, (mid + y1) / 2, (wall + ridge) / 2 - sag), (x, y1 + 0.05, wall - 0.01), (x, y1 - 0.01, wall), (x, y1, 0.03)])
    k.loft(rings, canvas, bevel=0.004)
    # Donkere ingang met opgeslagen flappen, en binnen brandt licht.
    front = x1 + 0.006
    k.poly([(front, mid - 0.2, 0.03), (front, mid - 0.2, 0.4), (front, mid, 0.6), (front, mid + 0.2, 0.4), (front, mid + 0.2, 0.03)], [(0, 1, 2, 3, 4)], dark)
    k.box(front, front + 0.004, mid - 0.13, mid + 0.13, 0.2, 0.38, m["glass"], bevel=0)
    for s in (-1, 1):
        k.poly([(front + 0.004, mid + s * 0.2, 0.03), (front + 0.004, mid + s * 0.2, 0.42), (front + 0.08, mid + s * 0.34, 0.4), (front + 0.08, mid + s * 0.34, 0.03)], [(0, 1, 2, 3)], canvas)
    # Luifel op twee stokken.
    k.poly([(x1, mid - 0.32, 0.6), (x1, mid + 0.32, 0.6), (1.76, mid + 0.34, 0.5), (1.76, mid - 0.34, 0.5)], [(0, 1, 2, 3)], canvas)
    for s in (-1, 1):
        k.tube((1.75, mid + s * 0.33, 0.03), (1.75, mid + s * 0.33, 0.53), 0.011, 0.011, wood, 6)
        k.tube((1.75, mid + s * 0.33, 0.5), (1.92, mid + s * 0.4, 0.03), 0.004, 0.004, m["rope"], 4)
    for x in (x0 + 0.04, x1 - 0.02):
        k.tube((x, mid, ridge - 0.02), (x, mid, ridge + 0.1), 0.014, 0.012, wood, 7)
    for i in range(6):
        x = 0.2 + i * 0.235
        for y, out in ((y0 - 0.04, 0.06), (y1 + 0.04, 1.5)):
            k.tube((x, y, wall), (x, out, 0.03), 0.004, 0.004, m["rope"], 4)
            k.tube((x, out, 0.02), (x, out, 0.07), 0.011, 0.011, wood, 5)
    # Het kruis ligt groot op het dakvlak, zodat het van boven meteen opvalt.
    slope = math.hypot(y1 + 0.05 - mid, ridge - wall)
    down = ((y1 + 0.05 - mid) / slope, -(ridge - wall) / slope)
    emblem(k, (0.78, mid + 0.3, ridge - 0.3 * (ridge - wall) / (y1 + 0.05 - mid) + 0.022), (-1, 0, 0), (0, -down[0], -down[1]), 0.2, green, white)
    # Bord bij de ingang.
    for y in (1.42, 1.72):
        k.tube((1.82, y, 0.03), (1.82, y, 0.62), 0.012, 0.012, wood, 6)
    k.box(1.8, 1.83, 1.4, 1.74, 0.3, 0.62, wood, bevel=0.004)
    emblem(k, (1.836, 1.57, 0.46), (0, 1, 0), (0, 0, 1), 0.145, green, white)
    # Brancards, kisten met verband, watervat en een wastafel.
    stretcher(k, m, 0.5, 1.6, 0.03)
    stretcher(k, m, 1.08, 1.66, 0.03)
    for x, y, z, s in ((0.14, 1.62, 0.03, 0.2), (0.16, 1.63, 0.2, 0.15), (1.6, 0.12, 0.03, 0.2), (1.6, 0.36, 0.03, 0.16)):
        buildings.crate(k, m, x, y, z, s)
    buildings.drum(k, m, 1.84, 0.3, 0.03)
    k.box(0.15, 0.31, 1.632, 1.636, 0.24, 0.32, green, bevel=0)
    buildings.sandbags(k, m, [(1.9, 0.62 + i * 0.14, math.pi / 2) for i in range(2)], 2, 5)
    k.tube((0.42, 0.56, 0.6), (0.42, 0.56, 0.98), 0.026, 0.026, m["steel"], 10)
    k.tube((0.42, 0.56, 0.97), (0.42, 0.56, 1.01), 0.042, 0.03, m["steel"], 10)
    return k


def command_post():
    """Bunker van balken en zandzakken met zendmast, kaartentafel en veldtelefoon (2x2)."""
    m, k = buildings.mats(), Kit("command")
    buildings.pad(k, m, 2, 2, "earth")
    buildings.worn_pad(k, m, 2, 2, 11, slabs=False)
    x0, x1, y0, y1, top = 0.2, 1.24, 0.2, 1.3, 0.5
    k.box(x0, x1, y0, y1, 0.03, top, m["wall"], bevel=0.015)
    # Houten balken langs de muren, met een kijkspleet aan de voorkant.
    for i in range(8):
        k.box(x1, x1 + 0.03, y0 + 0.02 + i * 0.137, y0 + 0.13 + i * 0.137, 0.03, 0.27, m["wood"], bevel=0.006)
        k.box(x0 + 0.02 + i * 0.129, x0 + 0.125 + i * 0.129, y1, y1 + 0.03, 0.03, 0.27, m["wood"], bevel=0.006)
    for a, b in ((0.28, 0.6), (0.98, 1.2)):
        k.box(x1 + 0.002, x1 + 0.01, a, b, 0.31, 0.4, m["glass"], bevel=0)
    k.box(0.36, 0.92, y1 + 0.002, y1 + 0.01, 0.31, 0.4, m["glass"], bevel=0)
    # Deur met luifel.
    k.box(x1 + 0.025, x1 + 0.045, 0.66, 0.92, 0.03, 0.42, m["olive2"], bevel=0.006)
    k.box(x1, x1 + 0.2, 0.6, 0.98, 0.44, 0.47, m["olive"], bevel=0.006)
    buildings.wall_lamp(k, m, x1 + 0.03, 0.79, 0.44, "x")
    # Zwaar dak: balken, aarde en een rand van zandzakken.
    k.box(x0 - 0.06, x1 + 0.08, y0 - 0.06, y1 + 0.08, top, top + 0.07, m["wood"], bevel=0.012)
    k.box(x0, x1, y0, y1, top + 0.06, top + 0.12, m["earth"], bevel=0.03)
    rim = [(x1 + 0.0, y0 + 0.07 + i * 0.145, math.pi / 2) for i in range(8)] + [(x0 + 0.07 + i * 0.145, y1 + 0.0, 0.0) for i in range(7)]
    for x, y, turn in rim:
        for layer in range(2):
            k.ball((x + (0.02 if layer else 0), y, top + 0.1 + layer * 0.055), (0.05, 0.075) if turn else (0.075, 0.05), m["sand"], 0.62, 2)
    buildings.roof_mark(k, m, 0.62, 0.72, top + 0.125, 0.2)
    # Zendmast van vakwerk met tuidraden en dwarsantennes.
    mx, my, height = 0.42, 0.42, 1.2
    legs = [(mx + 0.07 * math.cos(a), my + 0.07 * math.sin(a)) for a in (0.3, 2.4, 4.5)]
    for x, y in legs:
        k.tube((x, y, top + 0.1), (mx + (x - mx) * 0.4, my + (y - my) * 0.4, top + height), 0.009, 0.006, m["steel"], 6)
    for i in range(9):
        f0, f1 = i / 9, (i + 1) / 9
        for j in range(3):
            a, b = legs[j], legs[(j + 1) % 3]
            p = tuple(c + (v - c) * (1 - 0.6 * f0) for v, c in zip(a, (mx, my))) + (top + 0.1 + (height - 0.1) * f0,)
            q = tuple(c + (v - c) * (1 - 0.6 * f1) for v, c in zip(b, (mx, my))) + (top + 0.1 + (height - 0.1) * f1,)
            k.tube(p, q, 0.0045, 0.0045, m["steel"], 4)
    k.tube((mx, my, top + height), (mx, my, top + height + 0.42), 0.008, 0.004, m["steel"], 6)
    for z, reach in ((0.02, 0.2), (0.14, 0.15), (0.25, 0.1)):
        k.tube((mx - reach, my, top + height + z), (mx + reach, my, top + height + z), 0.005, 0.005, m["steel"], 5)
    k.ball((mx, my, top + height + 0.425), 0.016, material("mast_lamp", (206, 62, 40), dirt=0), 1, 2)
    for x, y in ((1.2, 0.26), (0.26, 1.26), (1.18, 1.24)):
        k.tube((mx, my, top + height * 0.86), (x, y, top + 0.14), 0.003, 0.003, m["steel"], 4)
    # Schaarkijker van de artilleriewaarnemer op het dak.
    for a in (0.2, 2.3, 4.4):
        k.tube((1.0, 0.98, top + 0.32), (1.0 + 0.09 * math.cos(a), 0.98 + 0.09 * math.sin(a), top + 0.12), 0.006, 0.006, m["wood"], 5)
    for dy in (-0.03, 0.03):
        k.tube((1.0, 0.98 + dy, top + 0.31), (1.0, 0.98 + dy * 2, top + 0.46), 0.013, 0.013, m["olive2"], 8)
        k.ball((1.014, 0.98 + dy * 2, top + 0.45), 0.012, m["pane"], 1, 2)
    # Kaartentafel onder een camouflagenet, met radio en veldtelefoon.
    k.box(1.44, 1.84, 1.26, 1.56, 0.23, 0.25, m["wood"], bevel=0.004)
    for x in (1.47, 1.81):
        for y in (1.29, 1.53):
            k.tube((x, y, 0.03), (x, y, 0.23), 0.01, 0.01, m["wood"], 5)
    paper = material("map_paper", (222, 212, 176), (186, 190, 146), scale=9, contrast=0.9, dirt=0.2)
    k.box(1.47, 1.74, 1.29, 1.53, 0.251, 0.255, paper, bevel=0)
    red = material("map_red", (176, 44, 32), dirt=0)
    for x0_, y0_, x1_, y1_ in ((1.5, 1.33, 1.62, 1.42), (1.62, 1.42, 1.7, 1.38), (1.55, 1.5, 1.68, 1.47)):
        k.tube((x0_, y0_, 0.257), (x1_, y1_, 0.257), 0.004, 0.004, red, 4)
    k.box(1.76, 1.83, 1.3, 1.44, 0.25, 0.34, m["olive2"], bevel=0.005)
    k.tube((1.8, 1.32, 0.34), (1.8, 1.32, 0.62), 0.003, 0.002, m["steel"], 4)
    buildings.camo_net(k, m, ((1.36, 1.14), (1.94, 1.66)), 0.62, 0.05, 6)
    # Telefoonpaal met draad naar het dak.
    k.tube((1.8, 0.24, 0.03), (1.8, 0.24, 0.92), 0.018, 0.014, m["wood"], 8)
    k.box(1.79, 1.81, 0.12, 0.36, 0.82, 0.85, m["wood"], bevel=0.004)
    for y in (0.14, 0.24, 0.34):
        k.tube((1.8, y, 0.85), (1.8, y, 0.885), 0.01, 0.008, m["white"], 6)
        k.tube((1.8, y, 0.875), (1.18, 0.3 + y * 0.4, top + 0.16), 0.003, 0.003, m["dark"], 4)
    # Kabelhaspel, kisten, hulzen en zandzakken bij de ingang.
    k.tube((1.5, 0.3, 0.13), (1.66, 0.3, 0.13), 0.05, 0.05, m["dark"], 14)
    for x in (1.49, 1.65):
        k.tube((x, 0.3, 0.13), (x + 0.015, 0.3, 0.13), 0.1, 0.1, m["wood"], 16)
    for x, y, z, s in ((0.24, 1.6, 0.03, 0.2), (0.48, 1.62, 0.03, 0.17), (0.28, 1.64, 0.2, 0.15)):
        buildings.crate(k, m, x, y, z, s)
    for i in range(6):
        k.tube((0.86 + i * 0.075, 1.72, 0.03), (0.86 + i * 0.075, 1.72, 0.2), 0.028, 0.026, m["yellow"], 10)
    buildings.sandbags(k, m, [(1.62, 0.56 + i * 0.14, math.pi / 2) for i in range(4)], 3, 8)
    buildings.drum(k, m, 0.72, 1.86, 0.03)
    return k
