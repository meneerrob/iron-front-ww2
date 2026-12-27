"""Houwitsers op rupsbanden: M12 GMC en Hummel. Maten in meters, voorkant richting +x.

Het kanon zit vast aan het voertuig, dus er is geen losse koepel. In plaats daarvan zijn
er vier houdingen: rijden, loop halverwege, loop omhoog en terugslag.
"""
import math

from studio import Kit, material
from vehicles import METERS, add_track, bedroll, bolts, branches, cable, crew, cross, handle, jerrycan, lamp, machine_gun, pack, paints, seam, shovel, spare_links, star

# Per houding: hoek van de loop in graden, terugslag in meters en hoe ver het anker is gezakt.
POSES = ((3, 0.0, 0.0), (13, 0.0, 0.6), (24, 0.0, 1.0), (24, 0.62, 1.0))


class Gun:
    """Bouwt onderdelen langs de as van de loop: d naar voren, up omhoog, y opzij."""

    def __init__(self, k, m, pivot, degrees, recoil):
        self.k, self.m, self.pivot, self.recoil = k, m, pivot, recoil
        self.cos, self.sin = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))

    def at(self, d, up=0.0, y=0.0):
        return (self.pivot[0] + d * self.cos - up * self.sin, y, self.pivot[1] + d * self.sin + up * self.cos)

    def tube(self, d0, d1, r0, r1, mat, up=0.0, y=0.0, moves=True, **options):
        back = self.recoil if moves else 0.0
        return self.k.tube(self.at(d0 - back, up, y), self.at(d1 - back, up, y), r0, r1, self.m[mat], options.pop("sides", 20), **options)

    def slab(self, d0, d1, up0, up1, y0, y1, mat, moves=False, bevel=0.02):
        back = self.recoil if moves else 0.0
        corners = [self.at(d - back, up) for d, up in ((d0, up0), (d1, up0), (d1, up1), (d0, up1))]
        return self.k.profile([(x, z) for x, _, z in corners], y0, y1, self.m[mat], bevel=bevel)


def plate(k, m, corners, thickness, mat="body", inside="dark"):
    """Pantserplaat van vier hoeken, met een donkere binnenkant naar het midden van het voertuig."""
    (ax, ay, az), (bx, by, bz), _, (dx, dy, dz) = corners
    u, v = (bx - ax, by - ay, bz - az), (dx - ax, dy - ay, dz - az)
    n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
    length = math.sqrt(sum(c * c for c in n))
    back = [tuple(p[i] - n[i] / length * thickness for i in range(3)) for p in corners]
    k.poly(list(corners) + back, [(0, 1, 2, 3), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m[mat], bevel=0.008)
    lifted = [tuple(p[i] - n[i] / length * 0.004 for i in range(3)) for p in back]
    k.poly(lifted, [(0, 1, 2, 3)], m[inside])


def gunner(k, side, x, y, floor, lean=0.0):
    """Staand bemanningslid: benen eronder, bovenlijf uit crew()."""
    crew(k, side, x, y, floor + 0.78)
    cloth = material("us_cloth" if side == "us" else "de_cloth", (146, 134, 88))
    boots = material("gunner_boots", (58, 44, 32), dirt=0.6)
    for s in (-1, 1):
        k.tube((x + lean * s, y + s * 0.1, floor + 0.2), (x, y + s * 0.09, floor + 0.82), 0.085, 0.11, cloth, 10)
        k.tube((x + lean * s, y + s * 0.1, floor), (x + lean * s, y + s * 0.1, floor + 0.24), 0.085, 0.08, boots, 10)


def shell(k, m, x, y, z, body, band, length=0.62, radius=0.085):
    """Granaat van 15 cm, rechtop, met koperen band en ontsteker."""
    k.tube((x, y, z), (x, y, z + length * 0.55), radius, radius, body, 12)
    k.tube((x, y, z + length * 0.55), (x, y, z + length * 0.92), radius, radius * 0.35, body, 12)
    k.tube((x, y, z + length * 0.92), (x, y, z + length), radius * 0.35, radius * 0.18, m["steel"], 8)
    k.tube((x, y, z + 0.06), (x, y, z + 0.1), radius * 1.05, radius * 1.05, band, 12)


def louvres(k, m, x0, x1, y0, y1, z, count):
    """Rooster in het motordek."""
    k.box(x0, x1, y0, y1, z, z + 0.03, m["black"], bevel=0.006)
    step = (x1 - x0) / count
    for i in range(count):
        k.box(x0 + i * step, x0 + (i + 0.55) * step, y0 + 0.03, y1 - 0.03, z + 0.02, z + 0.07, m["body"], bevel=0.008)
    for y in (y0, y1):
        k.box(x0 - 0.02, x1 + 0.02, y - 0.02, y + 0.02, z, z + 0.075, m["light"], bevel=0.008)


def m12(pose=0):
    """155mm Gun Motor Carriage M12: motor in het midden, open platform met het kanon achterop."""
    degrees, recoil, spade = POSES[pose]
    m, k = paints("us"), Kit("hull", METERS)
    for side in (-1, 1):
        add_track(k, m, side, 0.84, 1.3, 2.85, 1.0, 6, 0.27)
        # Drie wielstellen met veren per kant, elk met een steunrol erboven.
        for i in range(3):
            x = -1.65 + i * 1.62
            y0, y1 = sorted((side * 1.24, side * 1.4))
            k.profile([(x - 0.34, 0.42), (x + 0.34, 0.42), (x + 0.2, 0.78), (x - 0.2, 0.78)], y0, y1, m["body"], bevel=0.03)
            k.tube((x, side * 1.22, 0.86), (x, side * 1.42, 0.86), 0.1, 0.1, m["dark"], 14, bevel=0.012)
            for s in (-0.12, 0.12):
                k.tube((x + s, side * 1.41, 0.48), (x + s, side * 1.41, 0.72), 0.045, 0.045, m["steel"], 8)
    k.box(-2.6, 2.4, -0.86, 0.86, 0.42, 1.05, m["dark"])
    # Neus: gegoten deksel van de aandrijving in drie delen, dan de schuine voorkant.
    k.tube((2.28, -0.84, 0.82), (2.28, 0.84, 0.82), 0.36, 0.36, m["body"], bevel=0.05)
    for y in (-0.28, 0.28):
        k.tube((2.28, y - 0.03, 0.82), (2.28, y + 0.03, 0.82), 0.39, 0.39, m["light"], bevel=0.01)
        bolts(k, m, (2.56, y - 0.07, 1.06), (2.67, y - 0.07, 0.8), 4, 0.028)
    k.profile([(-0.62, 1.02), (-0.62, 1.52), (0.72, 1.56), (0.82, 1.72), (1.42, 1.72), (2.38, 1.02)], -1.28, 1.28, m["body"], bevel=0.04)
    # Bestuurdersruimte met kijkluiken en ronde luiken op het dak.
    for y in (-0.62, 0.62):
        k.profile([(1.2, 1.5), (1.2, 1.84), (1.5, 1.84), (1.78, 1.46)], y - 0.3, y + 0.3, m["body"], bevel=0.035)
        k.box(1.6, 1.68, y - 0.17, y + 0.17, 1.64, 1.7, m["black"], bevel=0.01)
        k.tube((1.12, y, 1.72), (1.12, y, 1.82), 0.27, 0.25, m["body"], 20, bevel=0.02)
        handle(k, m, (1.04, y - 0.1, 1.82), (1.04, y + 0.1, 1.82), (0, 0, 0.08))
        k.box(0.8, 0.9, y - 0.12, y + 0.12, 1.71, 1.8, m["light"], bevel=0.015)
    crew(k, "us", 1.12, -0.62, 1.42)
    k.tube((0.86, -0.62, 1.84), (0.72, -0.62, 2.06), 0.26, 0.26, m["light"], 18)
    seam(k, m, (0.84, -1.22, 1.73), (0.84, 1.22, 1.73))
    # Motordek met roosters, vuldoppen en brandblusser.
    for y in (-0.78, 0.06):
        louvres(k, m, -0.52, 0.58, y, y + 0.72, 1.55, 8)
    for y in (-1.06, 1.06):
        k.tube((0.35, y, 1.55), (0.35, y, 1.62), 0.09, 0.09, m["steel"], 12)
    k.tube((-0.4, -1.06, 1.66), (0.05, -1.06, 1.66), 0.08, 0.08, m["red"], 12, bevel=0.02)
    # Open gevechtsruimte: bodem met antislip en lage zijwanden die naar achteren aflopen.
    k.box(-2.78, -0.6, -1.28, 1.28, 1.0, 1.08, m["dark"], bevel=0.01)
    for i in range(8):
        k.box(-2.7 + i * 0.26, -2.66 + i * 0.26, -1.18, 1.18, 1.08, 1.095, m["steel"], bevel=0)
    for side in (-1, 1):
        y0, y1 = sorted((side * 1.22, side * 1.29))
        k.profile([(-2.78, 1.02), (-2.78, 1.42), (-1.95, 1.5), (-1.75, 1.84), (-0.62, 1.84), (-0.62, 1.02)], y0, y1, m["body"], bevel=0.012)
        k.box(-1.78, -0.6, side * 1.255 - 0.045, side * 1.255 + 0.045, 1.82, 1.87, m["light"], bevel=0.01)
        for x in (-2.45, -1.9, -1.3):
            k.box(x - 0.025, x + 0.025, side * 1.2 - 0.03, side * 1.2 + 0.03, 1.08, 1.46, m["light"], bevel=0.008)
        star(k, m, (-1.15, side * 1.3, 1.42), 0.28, "y")
    k.box(-0.66, -0.6, -1.24, 1.24, 1.05, 1.72, m["body"], bevel=0.012)
    # Granaten langs de linkerwand, kokers met kruit langs de rechter.
    olive = material("us_shell", (88, 90, 48), (70, 72, 38), scale=5, chips=0.4, dirt=0.4)
    yellow = material("us_shell_mark", (214, 176, 62), dirt=0.3)
    for i in range(5):
        shell(k, m, -2.6 + i * 0.2, 1.06, 1.09, olive, yellow)
    k.box(-2.72, -1.68, 0.95, 0.98, 1.22, 1.27, m["steel"], bevel=0.005)
    for i in range(3):
        for j in range(2):
            z = 1.2 + j * 0.2
            y = -1.08 + (i % 2) * 0.0 + j * 0.02
            k.tube((-2.62 + i * 0.36, y, z), (-2.32 + i * 0.36, y, z), 0.09, 0.09, m["canvas"], 12, bevel=0.01)
    # Kanon op zijn voetstuk, met schuin schild. Dat draait mee, maar kantelt niet.
    px, pz = -1.3, 2.02
    k.tube((px, 0, 1.08), (px, 0, 1.4), 0.52, 0.42, m["body"], 24, bevel=0.02)
    bolts(k, m, (px - 0.4, -0.38, 1.12), (px - 0.4, 0.38, 1.12), 5, 0.035)
    for side in (-1, 1):
        y0, y1 = sorted((side * 0.27, side * 0.37))
        k.profile([(px - 0.42, 1.36), (px + 0.4, 1.36), (px + 0.17, pz + 0.16), (px - 0.17, pz + 0.16)], y0, y1, m["body"], bevel=0.025)
        k.tube((px, side * 0.36, pz), (px, side * 0.42, pz), 0.14, 0.12, m["light"], 16, bevel=0.012)
        # Handwielen voor hoogte en zijrichting.
        for x, z in ((px - 0.34, pz - 0.22), (px - 0.1, pz - 0.42)):
            k.tube((x, side * 0.38, z), (x, side * 0.54, z), 0.02, 0.02, m["steel"], 6)
            for i in range(10):
                a, b = 2 * math.pi * i / 10, 2 * math.pi * (i + 1) / 10
                k.tube((x + 0.13 * math.cos(a), side * 0.54, z + 0.13 * math.sin(a)), (x + 0.13 * math.cos(b), side * 0.54, z + 0.13 * math.sin(b)), 0.016, 0.016, m["steel"], 5)
        front, wing = -0.72, -1.3
        for z0, z1, inner in ((1.5, 2.62, 0.26),):
            corners = [(front, side * inner, z0), (front - 0.06, side * 0.78, z0), (front - 0.16, side * 0.78, z1 - 0.06), (front - 0.1, side * inner, z1)]
            plate(k, m, corners if side > 0 else corners[::-1], 0.045)
            corners = [(front - 0.06, side * 0.78, z0), (wing, side * 1.12, z0 + 0.1), (wing - 0.06, side * 1.08, z1 - 0.3), (front - 0.16, side * 0.78, z1 - 0.06)]
            plate(k, m, corners if side > 0 else corners[::-1], 0.045)
        bolts(k, m, (front + 0.01, side * 0.34, 1.62), (front - 0.03, side * 0.72, 1.62), 4, 0.028)
        bolts(k, m, (front - 0.07, side * 0.34, 2.5), (front - 0.12, side * 0.72, 2.46), 4, 0.028)
    k.box(-0.78, -0.72, 0.42, 0.58, 2.12, 2.22, m["black"], bevel=0.006)
    g = Gun(k, m, (px, pz), degrees, recoil)
    g.slab(-0.55, 1.75, -0.36, -0.14, -0.2, 0.2, "body")
    g.tube(-0.4, 1.72, 0.1, 0.1, "steel", -0.42, moves=False)
    g.slab(1.6, 1.78, -0.4, 0.06, -0.24, 0.24, "dark")
    for y in (-0.17, 0.17):
        g.tube(-0.3, 1.5, 0.045, 0.045, "light", -0.11, y, moves=False, sides=10)
    g.tube(-0.98, -0.52, 0.27, 0.27, "body", bevel=0.03)
    g.tube(-1.06, -0.96, 0.18, 0.18, "steel", bevel=0.02)
    g.tube(-0.52, 0.95, 0.225, 0.2, "body", bevel=0.015)
    g.tube(0.95, 2.1, 0.17, 0.145, "body", bevel=0.012)
    g.tube(2.1, 4.12, 0.135, 0.105, "body")
    g.tube(4.06, 4.24, 0.135, 0.13, "steel", bevel=0.02)
    g.tube(4.235, 4.25, 0.088, 0.088, "black")
    g.tube(0.9, 1.0, 0.215, 0.215, "light", bevel=0.012)
    g.tube(2.05, 2.15, 0.16, 0.16, "light", bevel=0.012)
    # Veren die de zware loop in evenwicht houden.
    for y in (-0.36, 0.36):
        k.tube((px + 0.48, y, 1.42), g.at(1.0, -0.26, y * 0.7), 0.07, 0.055, m["steel"], 10)
    k.box(px - 0.3, px - 0.16, 0.43, 0.55, pz + 0.1, pz + 0.36, m["dark"], bevel=0.015)
    k.tube((px - 0.24, 0.49, pz + 0.36), (px - 0.24, 0.49, pz + 0.48), 0.03, 0.03, m["steel"], 8)
    # Steun op het dek, waar de loop onderweg in rust.
    if pose == 0:
        for y in (-0.34, 0.34):
            k.tube((1.0, y, 1.72), (1.06, y * 0.4, 2.02), 0.035, 0.03, m["steel"], 8)
        k.box(1.0, 1.12, -0.17, 0.17, 1.98, 2.04, m["steel"], bevel=0.015)
    else:
        for y in (-0.34, 0.34):
            k.tube((1.0, y, 1.75), (0.62, y * 0.4, 1.66), 0.035, 0.03, m["steel"], 8)
    # Anker achterop: rechtop onderweg, in de grond bij het schieten.
    angle = math.radians(82 - 118 * spade)
    c, s = math.cos(angle), math.sin(angle)

    def arm(d, up, y):
        return (-2.72 - d * c + up * s, y, 0.92 + d * s + up * c)
    for y in (-0.72, 0.72):
        k.tube(arm(0, 0, y), arm(0.95, 0, y), 0.075, 0.065, m["body"], 10, bevel=0.01)
        k.tube((-2.7, y * 0.7, 1.1), arm(0.6, 0, y * 0.7), 0.04, 0.03, m["steel"], 8)
        k.ball(arm(0, 0, y), 0.11, m["light"], 1, 2)
    blade = [arm(d, up, y) for y in (-1.12, 1.12) for d, up in ((0.62, -0.05), (1.08, -0.28), (1.12, -0.24), (0.66, 0.0))]
    k.poly(blade, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m["body"], bevel=0.01)
    for i in range(5):
        y = -0.88 + i * 0.44
        k.tube(arm(0.66, 0.02, y), arm(1.08, -0.2, y), 0.035, 0.02, m["light"], 6)
    # Bemanning aan het kanon.
    gunner(k, "us", -1.62, 0.72, 1.09, 0.05)
    gunner(k, "us", -2.28, -0.42, 1.09, 0.08)
    gunner(k, "us", -1.9, -0.86, 1.09)
    # Uitrusting en bepakking.
    for side in (-1, 1):
        lamp(k, m, 2.1, side * 0.98, 1.36)
        k.box(2.36, 2.95, side * 1.07 - 0.25, side * 1.07 + 0.25, 1.06, 1.1, m["body"], bevel=0.02)
        k.box(-2.8, 2.38, side * 1.07 - 0.25, side * 1.07 + 0.25, 1.0, 1.04, m["body"], bevel=0.012)
        bolts(k, m, (-2.65, side * 1.3, 1.1), (2.1, side * 1.3, 1.1), 17)
        bolts(k, m, (-0.5, side * 1.3, 1.46), (1.4, side * 1.3, 1.46), 8, 0.028)
        seam(k, m, (0.1, side * 1.285, 1.05), (0.1, side * 1.285, 1.5))
        k.box(-2.83, -2.78, side * 0.98 - 0.08, side * 0.98 + 0.08, 1.2, 1.3, m["red"])
        k.tube((2.55, side * 0.55, 0.62), (2.72, side * 0.55, 0.62), 0.1, 0.1, m["steel"], 10)
        k.box(0.25, 1.15, side * 1.36 - 0.07, side * 1.36 + 0.07, 1.1, 1.42, m["wood"] if side > 0 else m["dark"], bevel=0.02)
    bedroll(k, m, (-0.55, 1.4, 1.52), (0.9, 1.4, 1.52), 0.13, "canvas", 3)
    bedroll(k, m, (-0.5, -1.4, 1.52), (0.5, -1.4, 1.52), 0.13, "tarp", 3)
    for i in range(3):
        pack(k, m, -1.62 + i * 0.4, -1.42, 1.3, 0.32, ("tarp", "canvas", "canvas")[i])
        pack(k, m, -2.52 + i * 0.4, 1.4, 1.02, 0.3, ("canvas", "tarp", "canvas")[i])
    jerrycan(k, m, -2.66, -1.42, 1.06)
    jerrycan(k, m, -2.42, -1.42, 1.06)
    spare_links(k, m, 1.92, -0.42, 1.36, 5, 1.0)
    for i in range(4):
        k.ball((2.16, -0.52 + i * 0.35, 1.26), (0.15, 0.18), m["canvas"], 0.62, 2)
    shovel(k, m, -0.35, 1.13, 1.58, 1.05)
    cable(k, m, [(-0.45, -1.16, 1.6), (0.5, -1.18, 1.6), (0.95, -1.12, 1.76), (1.5, -1.02, 1.72), (2.2, -0.35, 1.22)])
    k.tube((0.7, 1.14, 1.55), (0.5, 1.16, 2.9), 0.016, 0.007, m["steel"], 6)
    return k


def hummel(pose=0):
    """Hummel: 15 cm sFH 18 in een hoge, open bovenbouw op een verlengd onderstel."""
    degrees, recoil, spade = POSES[pose]
    degrees -= 1
    m, k = paints("de"), Kit("hull", METERS)
    for side in (-1, 1):
        add_track(k, m, side, 0.98, 1.4, 2.95, 1.0, 8, 0.22, 0.32)
        for i in range(3):
            x = -1.35 + i * 1.25
            k.tube((x, side * 1.2, 0.98), (x, side * 1.42, 0.98), 0.09, 0.09, m["rubber"])
        for i in range(4):  # veerpakketten tussen de wielparen
            x = -1.83 + i * 1.19
            k.box(x - 0.24, x + 0.24, side * 1.42 - 0.04, side * 1.42 + 0.04, 0.42, 0.52, m["dark"], bevel=0.02)
        k.box(-2.95, 2.8, side * 1.2 - 0.25, side * 1.2 + 0.25, 1.06, 1.1, m["body"], bevel=0.012)
        for x in (-2.95, 2.72):
            k.box(x, x + 0.1, side * 1.2 - 0.25, side * 1.2 + 0.25, 0.9, 1.1, m["light"], bevel=0.02)
    k.box(-2.75, 2.45, -1.0, 1.0, 0.42, 1.08, m["dark"])
    # Lange, schuine neus met de kap van de bestuurder links.
    k.profile([(-0.2, 1.05), (-0.2, 1.62), (1.05, 1.56), (1.5, 1.4), (2.72, 1.02), (2.6, 0.8)], -1.16, 1.16, m["body"], bevel=0.03)
    k.profile([(0.75, 1.5), (0.75, 1.86), (1.32, 1.86), (1.52, 1.4)], -1.0, -0.24, m["body"], bevel=0.03)
    k.box(1.36, 1.47, -0.84, -0.42, 1.62, 1.7, m["black"], bevel=0.01)
    k.box(1.34, 1.43, -0.9, -0.36, 1.7, 1.76, m["light"], bevel=0.012)
    k.box(0.86, 1.22, -0.82, -0.44, 1.86, 1.9, m["light"], bevel=0.015)
    handle(k, m, (1.0, -0.72, 1.9), (1.0, -0.54, 1.9), (0, 0, 0.08))
    for y in (-0.55, 0.55):  # remluiken op de neus
        k.box(1.72, 2.12, y - 0.2, y + 0.2, 1.25, 1.33, m["dark"], bevel=0.02)
        handle(k, m, (1.92, y - 0.1, 1.33), (1.92, y + 0.1, 1.33), (0, 0, 0.06))
    louvres(k, m, 0.0, 0.66, 0.12, 1.0, 1.58, 5)
    # Luchtinlaten aan de zijkant, naast de motor in het midden.
    for side in (-1, 1):
        y0, y1 = sorted((side * 1.14, side * 1.38))
        k.box(-0.3, 1.0, y0, y1, 1.1, 1.52, m["body"], bevel=0.025)
        for i in range(6):
            k.box(-0.16 + i * 0.18, -0.06 + i * 0.18, side * 1.39 - 0.015, side * 1.39 + 0.015, 1.18, 1.46, m["black"], bevel=0.005)
    # Hoge bovenbouw, van boven en van achteren open voor de bemanning.
    x0, x1, low, high, top = -2.78, -0.12, 1.4, 1.1, 2.62
    k.box(x0, x1, -1.02, 1.02, 1.06, 1.14, m["dark"], bevel=0.01)
    for side in (-1, 1):
        def wall(xa, xb, za, zb, ta, tb):
            def at(x, z):
                f = (z - 1.1) / (top - 1.1)
                return (x, side * (low + (high - low) * f), z)
            corners = [at(xa, za), at(xa, ta), at(xb, tb), at(xb, zb)]
            plate(k, m, corners if side > 0 else corners[::-1], 0.05)
        wall(x0, x1, 1.1, 1.1, 2.32, top)
        # Voorplaat naast het kanon.
        corners = [(x1, side * low, 1.1), (x1 - 0.18, side * high, top), (x1 - 0.18, side * 0.36, top), (x1, side * 0.36, 1.1)]
        plate(k, m, corners if side > 0 else corners[::-1], 0.05)
        # Rand, klinknagels, naden en beugels.
        k.tube((x0, side * (high + 0.06), 2.32), (x1 - 0.17, side * high, top), 0.032, 0.032, m["light"], 8)
        for z, y in ((1.2, 1.385), (2.12, 1.205)):
            bolts(k, m, (x0 + 0.12, side * y, z), (x1 - 0.12, side * y, z), 13, 0.03)
        for x in (-1.95, -1.05):
            seam(k, m, (x, side * 1.4, 1.14), (x, side * 1.16, 2.38))
        for i in range(4):
            handle(k, m, (-0.42, side * 1.37 - side * i * 0.055, 1.34 + i * 0.28), (-0.22, side * 1.37 - side * i * 0.055, 1.34 + i * 0.28), (0, side * 0.07, 0.01))
        k.box(-2.5, -2.05, side * 1.4 - 0.09, side * 1.4 + 0.09, 1.12, 1.42, m["body"], bevel=0.025)
        # Balkenkreuz, schuin op de zijplaat.
        for size, thick, lift, mat in ((0.24, 0.1, 0.012, "white"), (0.2, 0.05, 0.018, "black")):
            for dx, dz in ((size, thick), (thick, size)):
                def on(x, z):
                    return (x, side * (low + (high - low) * (z - 1.1) / (top - 1.1) + lift), z)
                k.poly([on(-1.5 - dx, 1.74 - dz), on(-1.5 + dx, 1.74 - dz), on(-1.5 + dx, 1.74 + dz), on(-1.5 - dx, 1.74 + dz)], [(0, 1, 2, 3)], m[mat])
        lamp(k, m, 2.4, side * 1.12, 1.26, 0.11)
        bolts(k, m, (0.0, side * 1.1, 1.62), (1.0, side * 1.1, 1.58), 7, 0.028)
        k.box(-2.99, -2.95, side * 1.2 - 0.07, side * 1.2 + 0.07, 0.94, 1.03, m["red"])
    # Achterwand: lage klep met twee deuren.
    corners = [(x0, -low, 1.1), (x0, -1.17, 1.98), (x0, 1.17, 1.98), (x0, low, 1.1)]
    plate(k, m, corners[::-1], 0.05)
    seam(k, m, (x0 - 0.01, 0, 1.14), (x0 - 0.01, 0, 1.96))
    for y in (-0.5, 0.5):
        k.box(x0 - 0.05, x0, y - 0.05, y + 0.05, 1.3, 1.4, m["light"], bevel=0.01)
        k.box(x0 - 0.05, x0, y - 0.05, y + 0.05, 1.7, 1.8, m["light"], bevel=0.01)
    # Kanon: affuit, wieg, remcilinder onder de loop en luchtveer erboven.
    px, pz = -1.0, 2.1
    for side in (-1, 1):
        y0, y1 = sorted((side * 0.27, side * 0.37))
        k.profile([(px - 0.42, 1.12), (px + 0.5, 1.12), (px + 0.18, pz + 0.16), (px - 0.18, pz + 0.16)], y0, y1, m["dark"], bevel=0.02)
        k.tube((px, side * 0.36, pz), (px, side * 0.42, pz), 0.13, 0.11, m["light"], 16)
        k.tube((px + 0.55, side * 0.46, 1.4), (px + 0.4, side * 0.4, 2.36), 0.085, 0.085, m["body"], 14, bevel=0.015)
        k.tube((px - 0.3, side * 0.38, pz - 0.2), (px - 0.3, side * 0.56, pz - 0.2), 0.02, 0.02, m["steel"], 6)
        k.tube((px - 0.3, side * 0.55, pz - 0.2), (px - 0.3, side * 0.58, pz - 0.2), 0.14, 0.14, m["steel"], 14)
    g = Gun(k, m, (px, pz), degrees, recoil)
    g.slab(-0.5, 1.85, -0.3, -0.16, -0.21, 0.21, "body")
    g.tube(-0.35, 1.95, 0.1, 0.1, "dark", -0.36, moves=False, bevel=0.012)
    g.tube(-0.25, 1.75, 0.085, 0.085, "body", 0.3, moves=False, bevel=0.012)
    g.slab(1.55, 1.7, -0.42, 0.38, -0.2, 0.2, "light")
    g.slab(-1.0, -0.5, -0.24, 0.24, -0.25, 0.25, "steel", moves=True, bevel=0.03)
    g.slab(-0.9, -0.74, -0.18, 0.16, 0.25, 0.4, "light", moves=True)
    g.tube(-0.5, 1.4, 0.2, 0.18, "body", bevel=0.012)
    g.tube(1.4, 3.86, 0.145, 0.118, "body")
    g.tube(3.8, 4.0, 0.145, 0.145, "steel", bevel=0.02)
    g.tube(3.995, 4.01, 0.088, 0.088, "black")
    g.tube(1.36, 1.46, 0.195, 0.195, "light", bevel=0.01)
    # Schildje dat met het kanon mee kantelt en de opening afdekt.
    g.slab(0.8, 0.86, 0.12, 0.62, -0.44, 0.44, "body")
    g.slab(0.8, 0.86, -0.5, 0.12, -0.44, -0.19, "body")
    g.slab(0.8, 0.86, -0.5, 0.12, 0.19, 0.44, "body")
    for y in (-0.36, 0.36):
        for up in (-0.38, 0.0, 0.5):
            k.ball(g.at(0.87, up, y), 0.032, m["light"], 1, 1)
    # Steun op de neus voor onderweg.
    if pose == 0:
        for y in (-0.5, 0.5):
            k.tube((1.9, y, 1.28), (1.78, y * 0.3, 2.02), 0.04, 0.035, m["steel"], 8)
        k.box(1.7, 1.86, -0.18, 0.18, 1.98, 2.05, m["steel"], bevel=0.015)
    else:
        for y in (-0.5, 0.5):
            k.tube((1.9, y, 1.3), (2.5, y * 0.3, 1.16), 0.04, 0.035, m["steel"], 8)
        k.box(2.44, 2.58, -0.18, 0.18, 1.12, 1.18, m["steel"], bevel=0.015)
    # Granaten in rekken en kisten met hulzen.
    grey = material("de_shell", (70, 78, 70), (52, 60, 54), scale=5, chips=0.4, dirt=0.4)
    copper = material("de_shell_band", (186, 116, 62), dirt=0.3)
    for i in range(4):
        shell(k, m, -2.62 + i * 0.2, 0.98, 1.15, grey, copper)
        shell(k, m, -2.62 + i * 0.2, -0.98, 1.15, grey, copper)
    brass = material("brass_case", (196, 156, 74), (150, 112, 50), scale=6, metallic=0.4, dirt=0.4)
    for i in range(3):
        k.tube((-2.6 + i * 0.21, 0.72, 1.15), (-2.6 + i * 0.21, 0.72, 1.42), 0.09, 0.085, brass, 12, bevel=0.01)
    # Bemanning, schaarkijker en MG 34.
    gunner(k, "de", -1.42, -0.72, 1.14, 0.05)
    gunner(k, "de", -2.25, 0.36, 1.14, 0.08)
    gunner(k, "de", -1.3, 0.78, 1.14)
    for s in (-0.04, 0.04):
        k.tube((-0.55, -0.74 + s, 2.3), (-0.55, -0.74 + s * 2.2, 2.86), 0.028, 0.028, m["dark"], 8)
        k.ball((-0.53, -0.74 + s * 2.2, 2.86), 0.036, m["glass"], 1, 2)
    machine_gun(k, m, -0.5, 2.72, 0.92, 1.05, 0.035)
    # Bepakking, reserveonderdelen en camouflage.
    spare_links(k, m, 1.5, 0.22, 1.42, 5, 1.0)
    for i in range(3):
        k.box(2.18, 2.4, -0.3 + i * 0.22, -0.12 + i * 0.22, 1.15, 1.24, m["track"], bevel=0.02)
    for y in (-1.27, 1.27):
        k.tube((1.35, y, 1.3), (1.35, y, 1.42) if False else (1.36, y, 1.34), 0.21, 0.21, m["rubber"], 20, bevel=0.02)
        k.tube((1.36, y, 1.34), (1.36, y, 1.4), 0.13, 0.11, m["body"], 16)
    jerrycan(k, m, -1.8, 1.42, 1.12)
    jerrycan(k, m, -1.56, 1.42, 1.12)
    jerrycan(k, m, -1.7, -1.44, 1.12)
    k.box(-1.35, -0.75, -1.5, -1.28, 1.12, 1.34, m["wood"], bevel=0.02)
    shovel(k, m, 1.6, 1.3, 1.16, 0.95)
    cable(k, m, [(-0.05, -1.06, 1.66), (0.6, -1.08, 1.62), (1.4, -1.08, 1.46), (2.2, -0.9, 1.24), (2.62, -0.45, 1.06)])
    bedroll(k, m, (x0 - 0.14, -0.95, 2.02), (x0 - 0.14, 0.55, 2.02), 0.14, "tarp", 3)
    for y in (-0.8, -0.35, 0.35):
        pack(k, m, x0 - 0.16, y, 1.46, 0.32, "canvas" if y < 0 else "tarp")
    # De emmer die altijd achterop hing.
    k.tube((x0 - 0.16, 0.92, 1.2), (x0 - 0.16, 0.92, 1.46), 0.1, 0.13, m["steel"], 14)
    k.tube((-2.86, -0.62, 0.86), (-2.86, 0.62, 0.86), 0.13, 0.13, m["steel"], 14, bevel=0.02)
    k.tube((-2.6, 1.08, 2.34), (-2.8, 1.1, 3.6), 0.014, 0.006, m["steel"], 6)
    branches(k, m, [(0.45, -0.72, 1.7, 0.2), (-0.32, 0.98, 2.62, 0.17), (-2.5, -1.22, 2.34, 0.18), (2.2, 0.72, 1.24, 0.16)], 21)
    return k
