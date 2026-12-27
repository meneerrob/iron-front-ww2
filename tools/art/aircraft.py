"""P-47 Thunderbolt voor de luchtaanval. Maten in meters, neus richting +x."""
import math

import studio
from studio import Kit, material
from vehicles import star

METERS = 1 / 6.4
FRAMES = 4
DIRECTIONS = 16
SIZE, ANCHOR = (300, 230), (150, 120)
# Vliegrichting in cellen; op het scherm schuin naar rechtsboven.
HEADING = math.atan2(-1.0, 0.0)


def ellipse(x, ry, rz, z=0.0, n=20):
    return [(x, ry * math.cos(2 * math.pi * i / n), z + rz * math.sin(2 * math.pi * i / n)) for i in range(n)]


def thunderbolt(spin=0.0, is_turning=True):
    kit = Kit("p47", METERS)
    olive = material("p47_olive", (98, 100, 66), (80, 82, 54), scale=1.2, wear=0.4, dirt=0.4)
    grey = material("p47_grey", (150, 152, 146), (132, 134, 130), scale=1.5, dirt=0.3)
    dark = material("p47_dark", (44, 44, 42), roughness=0.5)
    glass = material("glass", (150, 175, 185), roughness=0.12, dirt=0.2, bump=0)
    white = material("invasion_white", (224, 222, 210), dirt=0.2)
    black = material("invasion_black", (34, 34, 34), dirt=0.2)
    steel = material("steel", (62, 62, 62), metallic=0.7, roughness=0.42, dirt=0.3, wear=0.5)
    kit.loft([ellipse(4.6, 0.56, 0.62), ellipse(4.3, 0.74, 0.86), ellipse(3.0, 0.76, 0.95), ellipse(1.0, 0.68, 0.98, 0.05), ellipse(-1.5, 0.5, 0.78, 0.1),
              ellipse(-3.6, 0.26, 0.45, 0.2), ellipse(-5.2, 0.06, 0.16, 0.3)], olive, smooth=True)
    kit.tube((4.55, 0, 0), (4.66, 0, 0), 0.5, 0.5, dark, 20)
    kit.tube((4.6, 0, 0), (5.1, 0, 0), 0.2, 0.05, steel, 14)
    for i in range(4):
        t = spin + i * math.pi / 2
        for d in range(5 if is_turning else 1):  # een vegende schroef
            a, dim = t - d * 0.11, 1.95 - d * 0.02
            kit.tube((4.92, 0.12 * math.cos(a), 0.12 * math.sin(a)), (4.92, dim * math.cos(a), dim * math.sin(a)), 0.055, 0.03, dark, 5)
    # Elliptische vleugels met invasiestrepen.
    def wing(side, spans, mat, lift=0.0):
        def section(y):
            f = max(0.0, 1 - (y / 6.3) ** 2) ** 0.5
            chord, front = 2.75 * f + 0.05, 1.75 * f + 0.1
            z = -0.3 + 0.075 * y
            return [(front, side * y, z), (front - chord * 0.3, side * y, z + 0.17 * f + lift), (front - chord, side * y, z), (front - chord * 0.4, side * y, z - 0.12 * f - lift)]
        kit.loft([section(y) for y in spans], mat, smooth=False)
    for side in (-1, 1):
        wing(side, [0.4 + 5.85 * i / 14 for i in range(15)], olive)
        for i in range(5):
            wing(side, [2.0 + i * 0.36, 2.36 + i * 0.36], white if i % 2 == 0 else black, 0.012)
        for i in range(4):
            kit.tube((1.4, side * (1.35 + i * 0.16), -0.2), (2.1, side * (1.35 + i * 0.16), -0.2), 0.035, 0.03, steel, 6)
        star(kit, {"white": white}, (0.3, side * 4.75, 0.24), 0.52)
        kit.poly([(-4.0, side * 0.1, 0.36), (-4.5, side * 1.9, 0.36), (-5.1, side * 1.95, 0.36), (-5.2, side * 0.1, 0.36)], [(0, 1, 2, 3)], olive)
    kit.loft([[(-3.9, y, 0.5), (-4.7, y, 2.0), (-5.35, y, 1.95), (-5.45, y, 0.4)] for y in (-0.05, 0.05)], olive, bevel=0.03)
    for i in range(5):
        x = -2.1 - i * 0.3
        f = 1 - (abs(x) - 1.5) / 6.2
        kit.loft([ellipse(x, 0.53 * f + 0.0, 0.79 * f + 0.02, 0.12), ellipse(x - 0.3, 0.5 * f, 0.75 * f + 0.02, 0.13)], white if i % 2 == 0 else black, smooth=True)
    kit.loft([ellipse(1.5, 0.05, 0.05, 0.95), ellipse(1.0, 0.36, 0.42, 1.0), ellipse(0.1, 0.38, 0.5, 1.02), ellipse(-0.8, 0.2, 0.2, 0.95)], glass, smooth=True)
    for y in (-1.9, 0.0, 1.9):
        z = -0.72 if y else -1.15
        kit.loft([ellipse(1.4, 0.03, 0.03), ellipse(1.1, 0.2, 0.2), ellipse(-0.2, 0.2, 0.2), ellipse(-0.8, 0.06, 0.06)], dark, smooth=True).location = (0, y, z)
    kit.box(-0.1, 0.2, -0.05, 0.05, -1.0, -0.8, grey)
    return kit


def landing_gear(kit):
    steel, dark = material("steel", (62, 62, 62)), material("p47_dark", (44, 44, 42), roughness=0.5)
    for side in (-1, 1):
        kit.tube((0.9, side * 2.3, -0.2), (1.0, side * 2.3, -1.9), 0.07, 0.06, steel, 8)
        kit.tube((1.0, side * 2.3 - 0.13, -1.95), (1.0, side * 2.3 + 0.13, -1.95), 0.42, 0.42, dark, 20, bevel=0.04)
    kit.tube((-4.3, 0, 0.0), (-4.4, 0, -0.5), 0.05, 0.05, steel, 6)
    kit.tube((-4.4, -0.07, -0.55), (-4.4, 0.07, -0.55), 0.18, 0.18, dark, 14)


def grounded(scale):
    """Met stilstaande schroef op zijn wielen, om te parkeren."""
    kit = thunderbolt(0.4, False)
    landing_gear(kit)
    kit.root.scale = (scale, scale, scale)
    return kit


def draw(sheet, shot):
    frames = []
    for i in range(FRAMES):
        studio.reset(24)
        kit = thunderbolt(i * math.pi / 2 / FRAMES)
        kit.root.rotation_euler.z = -HEADING
        frames.append(shot(SIZE, ANCHOR))
    sheet("p47", frames)


def draw_ground(sheet, shot):
    """Zestien richtingen op zijn wielen, om te taxiën en op te stijgen. De eerste is het oosten."""
    frames = []
    for i in range(DIRECTIONS):
        studio.reset(24)
        kit = thunderbolt(0.3)
        landing_gear(kit)
        kit.root.rotation_euler.z = -i * 2 * math.pi / DIRECTIONS
        frames.append(shot(SIZE, ANCHOR))
    sheet("p47_ground", frames)


def draw_landing(sheet, shot):
    """Hetzelfde toestel met de poten uit en de neus naar rechtsonder, voor een landing."""
    frames = []
    for i in range(FRAMES + 1):
        studio.reset(24)
        # Het laatste beeld heeft een stilstaande schroef.
        kit = thunderbolt(i * math.pi / 2 / FRAMES, i < FRAMES)
        landing_gear(kit)
        frames.append(shot(SIZE, ANCHOR))
    sheet("p47_landing", frames)
