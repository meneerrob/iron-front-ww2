"""Het bos: groepjes bomen, omgevallen stammen en wat er tussen de bomen staat.
Maten in cellen, oorsprong op de achterste hoek van de voetafdruk."""
import math
import random

import buildings
from scenery import boulder, leaf_mats, pine, tree
from studio import Kit, P, material
from wildwood import SPECIES as WILD

# Plek van elke boom in een groepje van twee bij twee cellen.
SPOTS = {
    1: [(0.45, 0.5, "tree"), (1.45, 0.42, "pine"), (0.55, 1.5, "birch"), (1.5, 1.45, "tree")],
    2: [(0.5, 0.42, "pine"), (1.5, 0.6, "pine"), (0.98, 1.2, "tree"), (0.35, 1.6, "pine")],
    3: [(0.6, 0.55, "tree"), (1.55, 0.9, "tree"), (0.7, 1.55, "tree")],
    4: [(0.4, 0.4, "birch"), (1.2, 0.5, "tree"), (0.5, 1.35, "pine"), (1.55, 1.5, "birch")],
    5: [(0.45, 0.6, "pine"), (1.4, 0.4, "tree"), (1.0, 1.05, "pine"), (0.5, 1.6, "tree"), (1.6, 1.55, "pine")],
    # Alleen varianten, zie ObstacleType.variants.
    6: [(0.45, 0.45, "chestnut"), (1.5, 0.45, "rowan"), (0.5, 1.5, "larch"), (1.45, 1.45, "tree")],
    7: [(0.4, 0.5, "larch"), (1.4, 0.45, "pine"), (1.0, 1.1, "larch"), (0.4, 1.55, "pine"), (1.6, 1.5, "larch")],
    8: [(0.5, 0.5, "chestnut"), (1.5, 0.7, "birch"), (0.6, 1.5, "rowan"), (1.5, 1.55, "tree")],
}


def bark():
    return material("bark", (92, 74, 54), (62, 48, 36), scale=12, bump=0.8, bump_scale=24, dirt=0.3)


def grove(number):
    """Dicht groepje bomen met varens en struiken eronder (2x2)."""
    rng, kit = random.Random(number * 7), Kit("grove")
    for i, (x, y, kind) in enumerate(SPOTS[number]):
        seed = number * 11 + i
        plant = WILD[kind](seed) if kind in WILD else pine(seed) if kind == "pine" else tree(seed, kind)
        plant.root.location = P(x, y)
        plant.root.rotation_euler.z = rng.uniform(0, 6.3)
        plant.root.scale *= rng.uniform(0.94, 1.12)
        kit.objects += plant.objects
    undergrowth(kit, rng, 2, 2, 12)
    return kit


def undergrowth(kit, rng, w, h, count):
    blobs = [(rng.uniform(0.2, w - 0.2), rng.uniform(0.2, h - 0.2), rng.uniform(0.02, 0.07), rng.uniform(0.06, 0.13)) for _ in range(count)]
    kit.leaves(blobs, 420 * count, 0.02, leaf_mats("birch" if count % 2 else "tree"), 3)


def fallen(number, w=2, h=2):
    """Omgevallen stammen en stronken; units kunnen eroverheen."""
    rng, kit = random.Random(number * 5), Kit("fallen")
    wood = material("cut_wood", (188, 150, 100), (160, 122, 78), scale=14, dirt=0.3)
    needles = leaf_mats("pine" if number % 2 else "tree")
    count = 3 if w > 1 else 1
    for i in range(count):
        x, y = rng.uniform(0.25, w - 0.25), rng.uniform(0.25, h - 0.25)
        top = rng.uniform(0.1, 0.17)
        kit.tube((x, y, 0), (x, y, top), 0.085, 0.07, bark(), 12)
        for j in range(7):  # splinters
            t = j * 0.9
            kit.tube((x + 0.045 * math.cos(t), y + 0.045 * math.sin(t), top - 0.02), (x + 0.05 * math.cos(t), y + 0.05 * math.sin(t), top + rng.uniform(0.02, 0.09)), 0.018, 0.003, wood, 5)
        turn = rng.uniform(-0.5, 0.5) + (0.8 if number % 2 else 2.4)
        length = min(w, 1.7) * rng.uniform(0.65, 0.85)
        cx, cy = min(max(x, 0.5), w - 0.5), min(max(y, 0.5), h - 0.5)
        dx, dy = math.cos(turn) * length / 2, math.sin(turn) * length / 2
        kit.tube((cx - dx, cy - dy, 0.06), (cx + dx, cy + dy, 0.05), 0.065, 0.03, bark(), 10)
        kit.tube((cx - dx * 1.02, cy - dy * 1.02, 0.06), (cx - dx, cy - dy, 0.06), 0.055, 0.06, wood, 10)
        crown = [(cx + dx * rng.uniform(0.3, 1.0), cy + dy * rng.uniform(0.3, 1.0), 0.04, rng.uniform(0.08, 0.15)) for _ in range(6)]
        kit.leaves(crown, 900, 0.03, needles, number + i)
    return kit


def log_pile():
    """Gezaagde stammen op een stapel (3x1)."""
    rng, kit = random.Random(4), Kit("logs")
    wood = material("cut_wood", (188, 150, 100), (160, 122, 78), scale=14, dirt=0.3)
    for row, n in enumerate((5, 4, 3, 2)):
        for i in range(n):
            y, z = 0.17 + row * 0.08 + i * 0.165, 0.085 + row * 0.145
            a, b = 0.14 + rng.uniform(0, 0.08), 2.86 - rng.uniform(0, 0.08)
            kit.tube((a, y, z), (b, y, z), 0.083, 0.078, bark(), 14)
            kit.tube((b, y, z), (b + 0.004, y, z), 0.07, 0.07, wood, 14)
    for x in (0.5, 2.5):
        for y in (0.06, 0.94):
            kit.tube((x, y, 0), (x, y, 0.42), 0.035, 0.03, bark(), 8)
    return kit


def lookout_tower():
    """Houten uitkijktoren van de houtvesters, boven de boomtoppen uit (2x2)."""
    rng, kit = random.Random(12), Kit("lookout")
    beam = material("lookout_beam", (112, 84, 56), (80, 60, 40), scale=9, dirt=0.5, bump=0.5, bump_scale=20)
    plank = material("lookout_plank", (150, 118, 80), (118, 90, 60), scale=11, dirt=0.5)
    roof = material("lookout_roof", (92, 78, 62), (66, 56, 46), scale=12, dirt=0.4, bump=0.6, bump_scale=18)
    sand = material("sandbag", (164, 146, 106), (140, 122, 86), scale=8, dirt=0.7, bump=0.4)
    dark = material("tent_dark", (34, 32, 26), dirt=0)
    floor, top = 2.15, 2.86

    def leg(sx, sy, z):
        spread = 0.68 - 0.24 * z / floor
        return (1 + sx * spread, 1 + sy * spread, z)
    corners = ((-1, -1), (1, -1), (1, 1), (-1, 1))
    levels = (0.08, 0.78, 1.48, floor)
    for sx, sy in corners:
        kit.box(1 + sx * 0.68 - 0.09, 1 + sx * 0.68 + 0.09, 1 + sy * 0.68 - 0.09, 1 + sy * 0.68 + 0.09, 0, 0.07, sand)
        kit.tube(leg(sx, sy, 0), leg(sx, sy, floor), 0.055, 0.045, beam, 10)
        kit.tube((1 + sx * 0.5, 1 + sy * 0.5, floor), (1 + sx * 0.5, 1 + sy * 0.5, top), 0.03, 0.03, beam, 8)
    for a, b in zip(corners, corners[1:] + corners[:1]):
        for low, high in zip(levels, levels[1:]):
            kit.tube(leg(*a, high), leg(*b, high), 0.03, 0.03, beam, 8)
            kit.tube(leg(*a, low), leg(*b, high), 0.022, 0.022, beam, 7)
            kit.tube(leg(*b, low), leg(*a, high), 0.022, 0.022, beam, 7)
    # Vloer van losse planken met een borstwering eromheen.
    for i in range(11):
        x = 0.4 + i * 0.11
        kit.box(x, x + 0.1, 0.38 + rng.uniform(-0.02, 0.02), 1.62 + rng.uniform(-0.02, 0.02), floor, floor + 0.04, plank, bevel=0.004)
    for i in range(10):
        t = 0.42 + i * 0.117
        for x0, x1, y0, y1 in ((t, t + 0.105, 1.55, 1.58), (t, t + 0.105, 0.42, 0.45), (1.55, 1.58, t, t + 0.105), (0.42, 0.45, t, t + 0.105)):
            if x0 == 1.55 and 3 < i < 6:  # opening voor de ladder
                continue
            kit.box(x0, x1, y0, y1, floor + 0.04, floor + 0.33 + rng.uniform(-0.015, 0.015), plank, bevel=0.003)
    for a, b in (((0.45, 1.6), (1.55, 1.6)), ((1.6, 0.45), (1.6, 0.85)), ((1.6, 1.15), (1.6, 1.55))):
        kit.tube((*a, floor + 0.34), (*b, floor + 0.34), 0.022, 0.022, beam, 7)
    # Kijker op een statief, tegen de voorkant.
    for t in range(3):
        kit.tube((1.0, 1.3, floor + 0.34), (1.0 + 0.1 * math.cos(t * 2.1), 1.3 + 0.1 * math.sin(t * 2.1), floor + 0.04), 0.009, 0.009, dark, 5)
    kit.tube((0.96, 1.22, floor + 0.38), (1.02, 1.46, floor + 0.38), 0.03, 0.04, dark, 10)
    # Schuin dak van overlappende planken.
    for side in (-1, 1):
        for row in range(5):
            y0, y1 = 0.72 - row * 0.145, 0.72 - (row + 1) * 0.145 - 0.03
            z0, z1 = top + 0.4 - (0.72 - y0) * 0.55, top + 0.4 - (0.72 - y1) * 0.55
            a, b = 1 + side * (0.72 - y0), 1 + side * (0.72 - y1)
            lift = 0.012 * row
            kit.loft([[(x, a, z0 - lift), (x, b, z1 - lift), (x, b, z1 - lift + 0.025), (x, a, z0 - lift + 0.025)] for x in (0.3, 1.0, 1.7)], roof, bevel=0.004)
    kit.tube((0.28, 1, top + 0.415), (1.72, 1, top + 0.415), 0.03, 0.03, beam, 8)
    # Ladder aan de rechterkant.
    for y in (0.93, 1.07):
        kit.tube((1.86, y, 0), (1.56, y, floor + 0.2), 0.017, 0.017, beam, 6)
    for i in range(19):
        z = 0.1 + i * 0.112
        x = 1.86 - 0.3 * z / (floor + 0.2)
        kit.tube((x, 0.92, z), (x, 1.08, z), 0.011, 0.011, beam, 5)
    return kit


def tent(side="de"):
    """Legertent met openstaande flap (2x2)."""
    kit = Kit("tent")
    canvas = material(f"{side}_tent", *(((118, 118, 92), (92, 94, 72)) if side == "de" else ((134, 128, 88), (108, 104, 70))), scale=5, dirt=0.6, bump=0.4, bump_scale=14)
    dark = material("tent_dark", (34, 32, 26), dirt=0)
    wood = material("pole", (108, 82, 54), scale=9)
    x0, x1, y0, y1, ridge, side_z = 0.2, 1.8, 0.35, 1.65, 0.72, 0.16
    mid = (y0 + y1) / 2
    kit.loft([[(x, y0, 0), (x, y0, side_z), (x, mid, ridge), (x, y1, side_z), (x, y1, 0)] for x in (x0, 0.6, 1.0, 1.4, x1)], canvas, bevel=0.006)
    kit.poly([(x1 + 0.006, mid - 0.2, 0), (x1 + 0.006, mid, ridge - 0.12), (x1 + 0.006, mid + 0.2, 0)], [(0, 1, 2)], dark)
    kit.poly([(x1 + 0.01, mid + 0.2, 0), (x1 + 0.01, mid, ridge - 0.12), (x1 + 0.16, mid + 0.42, 0.02)], [(0, 1, 2)], canvas)
    for x in (x0, x1):
        kit.tube((x, mid, 0), (x, mid, ridge + 0.05), 0.016, 0.014, wood, 7)
    for x in (0.3, 0.8, 1.3, 1.75):
        for y, out in ((y0, 0.12), (y1, 1.88)):
            kit.tube((x, y, side_z), (x, out, 0), 0.006, 0.006, wood, 5)
            kit.tube((x, out, 0), (x, out, 0.05), 0.012, 0.012, wood, 5)
    return kit


def howitzer_pit():
    """Ingegraven stelling voor een zware houwitser, met camouflagenet op palen (3x3)."""
    rng, kit = random.Random(9), Kit("pit")
    earth = material("pit_earth", (112, 88, 60), (84, 64, 44), scale=5, dirt=0.3, bump=0.9, bump_scale=14)
    sand = material("sandbag", (164, 146, 106), (140, 122, 86), scale=8, dirt=0.7, bump=0.4)
    wood = material("crate_wood", (132, 100, 62), (104, 78, 48), scale=9, dirt=0.5)
    shell = material("shell", (112, 112, 96), (92, 92, 80), metallic=0.3, roughness=0.5)
    brass = material("brass", (176, 138, 66), metallic=0.8, roughness=0.35)
    kit.ball((1.5, 1.5, -0.02), (1.28, 1.28), earth, 0.03, 4)
    for ring, (radius, z) in enumerate(((1.3, 0.07), (1.27, 0.18), (1.31, 0.29))):
        n = 34
        for i in range(n):
            t = 2 * math.pi * (i + ring * 0.5) / n
            if 0.55 < t < 1.02:  # doorgang linksvoor
                continue
            x, y = 1.5 + radius * math.cos(t), 1.5 + radius * math.sin(t)
            bag = kit.ball((0, 0, 0), 0.11, sand, 0.55, 2)
            bag.location, bag.rotation_euler.z = P(x, y, z), -t + math.pi / 2 + rng.uniform(-0.1, 0.1)
            bag.scale = (1.25, 0.72, 1.0)
    for i in range(5):
        kit.tube((2.18 + (i % 3) * 0.1, 0.72 + (i // 3) * 0.12, 0.02), (2.18 + (i % 3) * 0.1, 0.72 + (i // 3) * 0.12, 0.26), 0.042, 0.04, brass, 10)
        kit.tube((2.18 + (i % 3) * 0.1, 0.72 + (i // 3) * 0.12, 0.26), (2.18 + (i % 3) * 0.1, 0.72 + (i // 3) * 0.12, 0.38), 0.04, 0.008, shell, 10)
    kit.box(0.62, 1.0, 2.05, 2.3, 0.02, 0.2, wood, bevel=0.01)
    kit.box(0.7, 1.05, 2.1, 2.32, 0.2, 0.36, wood, bevel=0.01)
    return kit


def howitzer(tilt=34):
    """15 cm houwitser op wielen, met schild. Voorkant richting +x, draait om de affuit."""
    kit = Kit("howitzer", 1.35)
    paint = material("de_gun", (112, 112, 88), (88, 90, 72), scale=6, contrast=0.8, wear=0.3, dirt=0.8, chips=0.9, chip_size=0.006, streaks=0.5, streak_scale=14, dust=0.35)
    dark = material("de_gun_dark", (62, 64, 54), scale=6, wear=0.3, metallic=0.5, roughness=0.42, chips=0.9, chip_color=(178, 174, 162), chip_size=0.005)
    tyre = material("gun_tyre", (46, 42, 38), dirt=0.6)
    for s in (-1, 1):
        kit.tube((0.0, s * 0.27, 0.22), (0.0, s * 0.35, 0.22), 0.22, 0.22, tyre, 26, bevel=0.015)
        kit.tube((0.0, s * 0.26, 0.22), (0.0, s * 0.36, 0.22), 0.15, 0.15, paint, 20, bevel=0.01)
        kit.tube((-0.05, s * 0.12, 0.24), (-0.95, s * 0.34, 0.05), 0.05, 0.04, paint, 10)
        kit.box(-1.03, -0.92, s * 0.34 - 0.08, s * 0.34 + 0.08, 0.0, 0.16, dark, bevel=0.01)
    kit.box(-0.18, 0.14, -0.22, 0.22, 0.2, 0.36, paint, bevel=0.02)
    kit.loft([[(0.12, -0.38, 0.16), (0.12, 0.38, 0.16), (0.02, 0.36, 0.66), (0.02, -0.36, 0.66)],
              [(0.145, -0.38, 0.16), (0.145, 0.38, 0.16), (0.045, 0.36, 0.66), (0.045, -0.36, 0.66)]], paint, bevel=0.006)
    a = math.radians(tilt)
    along = lambda d, up=0.0: (d * math.cos(a) - up * math.sin(a) - 0.05, 0, 0.42 + d * math.sin(a) + up * math.cos(a))
    kit.tube(along(-0.42), along(0.3), 0.085, 0.08, dark, 18, bevel=0.01)
    kit.tube(along(0.3), along(1.12), 0.058, 0.044, paint, 16)
    kit.tube(along(1.1), along(1.17), 0.052, 0.052, dark, 14)
    kit.tube(along(-0.3, -0.1), along(0.66, -0.1), 0.05, 0.045, paint, 12)
    kit.tube(along(-0.2, 0.1), along(0.5, 0.1), 0.04, 0.036, paint, 12)
    kit.box(-0.56, -0.38, -0.09, 0.09, 0.1, 0.32, dark, bevel=0.02)
    # Klinknagels op het schild, wielbouten, richtwiel en ringen om de loop.
    for i in range(7):
        for z, x in ((0.21, 0.148), (0.61, 0.066)):
            kit.ball((x, -0.33 + i * 0.11, z), 0.011, dark, 1, 1)
    for s in (-1, 1):
        for i in range(6):
            t = 2 * math.pi * i / 6
            kit.ball((0.1 * math.cos(t), s * 0.362, 0.22 + 0.1 * math.sin(t)), 0.014, dark, 1, 1)
        kit.tube((-0.4, s * 0.23, 0.2), (-0.62, s * 0.29, 0.15), 0.014, 0.014, dark, 6)
    kit.tube((-0.16, 0.24, 0.42), (-0.16, 0.26, 0.42), 0.07, 0.07, dark, 16)
    for d in (0.34, 0.62, 0.9):
        kit.tube(along(d), along(d + 0.025), 0.064 - d * 0.012, 0.064 - d * 0.012, dark, 14)
    return kit


# Hier staat het zoeklicht in de stelling, met de hoogte van het draaipunt.
LAMP = (0.12, 0.88, 0.27)


def flak_pit():
    """Stelling voor luchtafweer, even groot als die van ander geschut, met vooraan de
    voet van het zoeklicht (1x1). De lamp zelf draait en staat in flak_lamp()."""
    kit = buildings.gun_nest()
    m = buildings.mats()
    x, y, z = LAMP
    kit.tube((x, y, 0), (x, y, 0.03), 0.13, 0.115, m["earth"], 20)
    for i in range(3):
        t = i * 2 * math.pi / 3 + 0.4
        kit.tube((x, y, 0.13), (x + 0.1 * math.cos(t), y + 0.1 * math.sin(t), 0.02), 0.013, 0.011, m["steel"], 8)
    kit.tube((x, y, 0.1), (x, y, 0.16), 0.03, 0.03, m["steel"], 12)
    # Kabel naar de stelling.
    buildings.pipe(kit, m, [(x, y, 0.12), (x + 0.1, y - 0.02, 0.03), (0.3, 0.86, 0.03)], 0.008, "dark")
    return kit


def flak_lamp(lean):
    """Zoeklicht op een beugel; lean is hoe ver hij op het scherm uit het lood wijst, in graden.
    Draaipunt op de oorsprong."""
    m, kit = buildings.mats(), Kit("lamp")
    grey = material("lamp_grey", (112, 118, 112), (84, 90, 86), scale=5, contrast=0.8, dirt=0.6, chips=0.7, chip_size=0.004)
    lens = material("lens", (246, 244, 226), dirt=0, bump=0, emission=1.6)
    a = math.radians(lean)
    # Omhoog telt op het scherm minder mee dan opzij; zo klopt de hoek met de lichtbundel.
    side, up = math.sin(a), math.cos(a) / math.cos(math.radians(30))
    size = math.hypot(side, up)
    axis = (side / size * math.sqrt(0.5), -side / size * math.sqrt(0.5), up / size)
    at = lambda d: tuple(d * part for part in axis)
    # De beugel draait niet mee.
    kit.tube((0, 0, -0.14), (0, 0, -0.115), 0.05, 0.05, m["steel"], 14)
    for s in (-1, 1):
        d = s * 0.128 * math.sqrt(0.5)
        kit.tube((0, 0, -0.12), (d, d, -0.1), 0.012, 0.012, grey, 8)
        kit.tube((d, d, -0.1), (d, d, 0.02), 0.013, 0.013, grey, 8)
    kit.tube(at(-0.075), at(0.085), 0.108, 0.116, grey, 28, bevel=0.006)
    kit.tube(at(-0.105), at(-0.075), 0.055, 0.106, m["steel"], 22)
    for d in (-0.05, 0.075):
        kit.tube(at(d - 0.006), at(d + 0.006), 0.121, 0.121, m["steel"], 28)
    kit.tube(at(0.08), at(0.092), 0.102, 0.102, lens, 28, smooth=False)
    return kit


def flak(tilt=52):
    """Vierlingsgeschut op een driepoot, schuin omhoog. Voorkant richting +x.

    Staat hoog en met korte poten, om dezelfde reden als airfield.bofors()."""
    kit = Kit("flak", 0.8)
    kit.root.location.z = 0.12
    paint = material("de_gun", (112, 112, 88), (88, 90, 72), scale=6, contrast=0.8, wear=0.3, dirt=0.8, chips=0.9, chip_size=0.006, streaks=0.5, streak_scale=14, dust=0.35)
    dark = material("de_gun_dark", (62, 64, 54), scale=6, wear=0.3, metallic=0.5, roughness=0.42, chips=0.9, chip_color=(178, 174, 162), chip_size=0.005)
    for i in range(3):
        t = i * 2 * math.pi / 3 + math.pi
        kit.tube((0, 0, 0.12), (0.21 * math.cos(t), 0.21 * math.sin(t), 0.03), 0.04, 0.03, paint, 10)
        kit.tube((0.21 * math.cos(t), 0.21 * math.sin(t), 0.0), (0.21 * math.cos(t), 0.21 * math.sin(t), 0.05), 0.06, 0.06, dark, 12)
    kit.tube((0, 0, 0.08), (0, 0, 0.24), 0.13, 0.1, paint, 18, bevel=0.01)
    kit.box(-0.3, -0.16, -0.07, 0.07, 0.2, 0.25, dark, bevel=0.01)  # zitje
    a = math.radians(tilt)
    along = lambda d, y, up: (d * math.cos(a) - up * math.sin(a), y, 0.36 + d * math.sin(a) + up * math.cos(a))
    for s in (-1, 1):
        kit.box(-0.1, 0.1, s * 0.13 - 0.02, s * 0.13 + 0.02, 0.2, 0.44, paint, bevel=0.008)
        kit.loft([[(x, s * 0.05, 0.24), (x, s * 0.34, 0.24), (x - 0.05, s * 0.34, 0.54), (x - 0.05, s * 0.05, 0.5)] for x in (0.1, 0.115)], paint, bevel=0.004)
        for up in (-0.055, 0.055):
            y = s * 0.19
            kit.tube(along(-0.2, y, up), along(0.12, y, up), 0.036, 0.034, dark, 12, bevel=0.006)
            kit.tube(along(0.12, y, up), along(0.62, y, up), 0.017, 0.013, dark, 10)
            kit.tube(along(0.6, y, up), along(0.68, y, up), 0.022, 0.026, dark, 10)
        kit.box(-0.04, 0.05, s * 0.24, s * 0.31, 0.33, 0.45, dark, bevel=0.008)
    return kit
