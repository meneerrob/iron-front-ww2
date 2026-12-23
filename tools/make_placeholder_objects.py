#!/usr/bin/env python3
"""Maakt tijdelijke sprites voor units en obstakels. Vereist: pip install pillow numpy

Eenvoudige 3D-modellen worden met dezelfde 2:1-projectie als het terrein
getekend. Zo kloppen verhoudingen en richtingen zonder handmatig tekenwerk.
Maten zijn in cellen; x en y volgen de celruimte, z is omhoog.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUTPUT = Path(__file__).parent.parent / "assets/placeholder"
SCALE = 4  # Vier keer groter tekenen en verkleinen geeft gladde randen.
HALF_W, HALF_H = 64.0, 32.0
HEIGHT = 64.0 * math.sqrt(2) * math.cos(math.radians(30))
TO_CAMERA = np.array([math.cos(math.radians(30)) / math.sqrt(2)] * 2 + [0.5])
LIGHT = np.array([-0.25, 0.55, 0.8]) / np.linalg.norm([-0.25, 0.55, 0.8])
DIRECTIONS = 8

OLIVE, OLIVE_DARK, TRACK = (98, 100, 62), (78, 80, 50), (52, 49, 44)
STEEL, SKIN, KHAKI, CLOTH = (60, 60, 56), (196, 152, 118), (138, 122, 84), (104, 102, 68)
WOOD, STONE, ROOF, DARK = (92, 68, 44), (176, 164, 142), (138, 74, 56), (48, 44, 42)
GREY, GREY_DARK, FIELD = (104, 112, 122), (74, 80, 90), (88, 96, 86)
LEAF = [(62, 92, 42), (72, 104, 48), (54, 82, 38)]


class Model:
    """Verzameling driehoeken met een kleur."""

    def __init__(self) -> None:
        self.triangles: list[tuple[np.ndarray, tuple]] = []

    def polygon(self, points, color) -> None:
        pts = [np.array(p, dtype=float) for p in points]
        for i in range(1, len(pts) - 1):
            self.triangles.append((np.array([pts[0], pts[i], pts[i + 1]]), color))

    def loft(self, lower, upper, color) -> None:
        """Verbindt twee gelijke ringen en sluit de uiteinden."""
        n = len(lower)
        for i in range(n):
            j = (i + 1) % n
            self.polygon([lower[i], lower[j], upper[j], upper[i]], color)
        self.polygon(lower, color)
        self.polygon(upper, color)

    def box(self, x0, x1, y0, y1, z0, z1, color) -> None:
        ring = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
        self.loft([(x, y, z0) for x, y in ring], [(x, y, z1) for x, y in ring], color)

    def side_profile(self, profile, y0, y1, color) -> None:
        """Zijaanzicht (x, z), uitgerekt over de breedte."""
        self.loft([(x, y0, z) for x, z in profile], [(x, y1, z) for x, z in profile], color)

    def tube(self, start, end, r0, r1, color, sides=14) -> None:
        a, b = np.array(start, float), np.array(end, float)
        axis = (b - a) / np.linalg.norm(b - a)
        u = np.cross(axis, [0, 0, 1] if abs(axis[2]) < 0.9 else [1, 0, 0])
        u /= np.linalg.norm(u)
        v = np.cross(axis, u)
        angles = [2 * math.pi * i / sides for i in range(sides)]
        ring = lambda c, r: [c + r * (math.cos(t) * u + math.sin(t) * v) for t in angles]
        self.loft(ring(a, r0), ring(b, r1), color)

    def ball(self, center, radius, color, squash=1.0, sides=12) -> None:
        def point(i, j):
            t, p = math.pi * i / 8, 2 * math.pi * j / sides
            return (
                center[0] + radius * math.sin(t) * math.cos(p),
                center[1] + radius * math.sin(t) * math.sin(p),
                center[2] + radius * squash * math.cos(t),
            )

        for i in range(8):
            for j in range(sides):
                self.polygon(
                    [point(i, j), point(i + 1, j), point(i + 1, j + 1), point(i, j + 1)], color
                )


def render(model, size, anchor, angle=0.0, scale=1.0, shadow=None, grain=4, seed=1) -> Image.Image:
    """Anchor is de pixel waar het punt (0, 0, 0) van het model terechtkomt."""
    w, h = size[0] * SCALE, size[1] * SCALE
    rgb, depth = np.zeros((h, w, 3), np.float32), np.full((h, w), -1e9, np.float32)
    turn = np.array(
        [[math.cos(angle), -math.sin(angle), 0], [math.sin(angle), math.cos(angle), 0], [0, 0, 1]]
    )
    for triangle, color in model.triangles:
        p = triangle @ turn.T * scale
        normal = np.cross(p[1] - p[0], p[2] - p[0])
        length = np.linalg.norm(normal)
        if length < 1e-12:
            continue
        normal /= length
        if normal @ TO_CAMERA < 0:
            normal = -normal
        light = 0.5 + 0.62 * max(0.0, float(normal @ LIGHT))
        sx = ((p[:, 0] - p[:, 1]) * HALF_W + anchor[0]) * SCALE
        sy = ((p[:, 0] + p[:, 1]) * HALF_H - p[:, 2] * HEIGHT + anchor[1]) * SCALE
        x0, x1 = max(0, int(sx.min())), min(w, int(sx.max()) + 2)
        y0, y1 = max(0, int(sy.min())), min(h, int(sy.max()) + 2)
        area = (sx[1] - sx[0]) * (sy[2] - sy[0]) - (sx[2] - sx[0]) * (sy[1] - sy[0])
        if x0 >= x1 or y0 >= y1 or abs(area) < 1e-9:
            continue
        gy, gx = np.mgrid[y0:y1, x0:x1] + 0.5
        b1 = ((gx - sx[0]) * (sy[2] - sy[0]) - (sx[2] - sx[0]) * (gy - sy[0])) / area
        b2 = ((sx[1] - sx[0]) * (gy - sy[0]) - (gx - sx[0]) * (sy[1] - sy[0])) / area
        d = p @ TO_CAMERA
        z = d[0] + b1 * (d[1] - d[0]) + b2 * (d[2] - d[0])
        hit = (b1 >= -1e-6) & (b2 >= -1e-6) & (b1 + b2 <= 1 + 1e-6) & (z > depth[y0:y1, x0:x1])
        depth[y0:y1, x0:x1][hit] = z[hit]
        rgb[y0:y1, x0:x1][hit] = np.array(color) * light

    noise = np.random.default_rng(seed).normal(0, grain, (size[1], size[0]))
    rgb += np.repeat(np.repeat(noise, SCALE, 0), SCALE, 1)[..., None]
    alpha = np.where(depth > -1e8, 255, 0)
    body = Image.fromarray(np.dstack([rgb.clip(0, 255), alpha]).astype(np.uint8))
    # Verkleinen met vooraf vermenigvuldigde kleur voorkomt donkere randen.
    body = body.convert("RGBa").resize(size, Image.Resampling.BOX).convert("RGBA")
    if shadow is None:
        return body
    ground = Image.new("L", size, 0)
    rx, ry, dx, dy = shadow
    cx, cy = anchor[0] + dx, anchor[1] + dy
    ImageDraw.Draw(ground).ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=110)
    result = Image.new("RGBA", size, (12, 14, 8, 0))
    result.putalpha(ground.filter(ImageFilter.GaussianBlur(3)))
    result.alpha_composite(body)
    return result


def tank_hull(length, width, top, wheels, hull, color, dark) -> Model:
    """Romp in meters, voorkant richting +x. Hull is het zijaanzicht (x, z)."""
    m = Model()
    half = length / 2
    track = [(-half, 0.55), (-half * 0.84, 0.05), (half * 0.78, 0.05),
             (half, 0.6), (half * 0.94, top), (-half * 0.94, top)]
    for side in (-1, 1):
        inner, outer = side * (width - 0.5), side * width
        m.side_profile(track, min(inner, outer), max(inner, outer), TRACK)
        for i in range(wheels):
            x = -half * 0.7 + i * (half * 1.4) / (wheels - 1)
            m.tube((x, side * (width - 0.02), 0.36), (x, side * (width + 0.06), 0.36),
                   half * 0.62 / wheels, half * 0.62 / wheels, dark)
    m.box(-half * 0.87, half * 0.84, -width + 0.5, width - 0.5, 0.4, top, dark)
    m.side_profile(hull, -width + 0.02, width - 0.02, color)
    return m


def sherman_hull() -> Model:
    hull = [(-2.75, 0.98), (-2.65, 1.62), (1.35, 1.72), (2.55, 0.98)]
    m = tank_hull(5.5, 1.3, 0.98, 6, hull, OLIVE, OLIVE_DARK)
    m.box(-2.5, -1.35, -0.85, 0.85, 1.6, 1.7, OLIVE_DARK)
    return m


def sherman_turret() -> Model:
    m = Model()
    m.tube((0.05, 0, 1.68), (0.0, 0, 2.42), 1.08, 0.88, OLIVE, 18)
    m.box(-1.35, -0.6, -0.5, 0.5, 1.95, 2.35, OLIVE)
    m.box(0.8, 1.25, -0.42, 0.42, 1.82, 2.32, OLIVE_DARK)
    m.tube((1.2, 0, 2.08), (3.35, 0, 2.12), 0.11, 0.08, STEEL, 10)
    m.tube((-0.2, -0.35, 2.4), (-0.2, -0.35, 2.55), 0.32, 0.3, OLIVE_DARK)
    return m


def stuart_hull() -> Model:
    hull = [(-2.1, 0.85), (-2.1, 1.45), (0.95, 1.5), (1.35, 1.1), (2.1, 0.85)]
    m = tank_hull(4.3, 1.12, 0.85, 4, hull, OLIVE, OLIVE_DARK)
    m.box(-2.0, -1.0, -0.7, 0.7, 1.45, 1.56, OLIVE_DARK)
    return m


def stuart_turret() -> Model:
    m = Model()
    m.tube((-0.05, 0, 1.48), (-0.05, 0, 2.1), 0.8, 0.72, OLIVE, 8)
    m.box(0.6, 0.92, -0.26, 0.26, 1.6, 2.0, OLIVE_DARK)
    m.tube((0.9, 0, 1.82), (2.1, 0, 1.84), 0.075, 0.06, STEEL, 10)
    m.tube((-0.25, 0.2, 2.08), (-0.25, 0.2, 2.26), 0.28, 0.26, OLIVE_DARK)
    return m


def panzer_hull() -> Model:
    hull = [(-2.85, 0.95), (-2.8, 1.5), (1.45, 1.55), (1.6, 1.12), (2.75, 0.95)]
    m = tank_hull(5.8, 1.42, 0.95, 8, hull, GREY, GREY_DARK)
    m.box(-2.7, -1.2, -0.9, 0.9, 1.5, 1.62, GREY_DARK)
    for side in (-1, 1):
        # Balkenkreuz: wit kruis met een smaller zwart kruis erop.
        for size, thick, y, color in ((0.26, 0.1, 1.405, (210, 208, 198)), (0.2, 0.05, 1.41, DARK)):
            for dx, dz in ((size, thick), (thick, size)):
                m.polygon([(0.2 - dx, side * y, 1.25 - dz), (0.2 + dx, side * y, 1.25 - dz),
                           (0.2 + dx, side * y, 1.25 + dz), (0.2 - dx, side * y, 1.25 + dz)], color)
    return m


def panzer_turret() -> Model:
    m = Model()
    low = [(1.0, -0.85), (1.0, 0.85), (0.1, 1.05), (-0.95, 0.85), (-0.95, -0.85), (0.1, -1.05)]
    m.loft([(x, y, 1.55) for x, y in low], [(x * 0.88, y * 0.82, 2.25) for x, y in low], GREY)
    m.box(-1.6, -0.9, -0.6, 0.6, 1.65, 2.1, GREY_DARK)
    m.box(0.9, 1.2, -0.38, 0.38, 1.68, 2.12, GREY_DARK)
    m.tube((1.2, 0, 1.92), (3.6, 0, 1.96), 0.1, 0.08, STEEL, 10)
    m.tube((3.6, 0, 1.96), (3.85, 0, 1.96), 0.14, 0.14, STEEL, 10)
    m.tube((-0.55, 0, 2.2), (-0.55, 0, 2.5), 0.34, 0.32, GREY_DARK)
    return m


def soldier(cloth, trousers, helmet, weapon, step=0.0) -> Model:
    """Ongeveer 1 hoog, voorkant richting +x. Step is de beenstand, -1 tot 1."""
    m = Model()
    for side in (-1, 1):
        reach = side * step * 0.17 + (0.05 if side > 0 else -0.05) * (1 - abs(step))
        lift = 0.05 * max(0.0, side * step)
        hip, foot = (0.0, side * 0.08, 0.44), (reach, side * 0.085, 0.05 + lift)
        m.tube(hip, foot, 0.075, 0.06, trousers, 8)
        m.box(reach - 0.05, reach + 0.12, side * 0.085 - 0.05, side * 0.085 + 0.05,
              lift, lift + 0.08, WOOD)
    m.tube((0, 0, 0.4), (0.02, 0, 0.76), 0.15, 0.18, cloth)
    m.box(-0.27, -0.12, -0.13, 0.13, 0.46, 0.74, trousers)
    m.tube((0.02, 0.18, 0.7), (0.22, 0.1, 0.55), 0.06, 0.05, cloth, 8)
    m.tube((0.02, -0.18, 0.7), (0.16, -0.08, 0.5), 0.06, 0.05, cloth, 8)
    m.ball((0.03, 0, 0.86), 0.095, SKIN)
    m.ball((0.02, 0, 0.91), 0.14, helmet, 0.75)
    if weapon == "bazooka":
        m.tube((-0.42, -0.17, 0.78), (0.48, -0.17, 0.82), 0.05, 0.05, OLIVE_DARK, 10)
    else:
        m.tube((0.06, -0.14, 0.52), (0.5, 0.12, 0.62), 0.03, 0.022, WOOD, 8)
    return m


def house() -> Model:
    """Voetafdruk 3x2, oorsprong op de achterste hoek."""
    m = Model()
    x0, x1, y0, y1, wall, ridge = 0.12, 2.88, 0.12, 1.88, 0.72, 1.3
    m.box(x0, x1, y0, y1, 0, wall, STONE)
    middle = (y0 + y1) / 2
    for x in (x0, x1):
        m.polygon([(x, y0, wall), (x, y1, wall), (x, middle, ridge)], STONE)
    for y in (y0 - 0.08, y1 + 0.08):
        low = wall - 0.05
        m.polygon(
            [(x0 - 0.06, y, low), (x1 + 0.06, y, low),
             (x1 + 0.06, middle, ridge + 0.03), (x0 - 0.06, middle, ridge + 0.03)], ROOF
        )
    e = 0.006  # Net voor de muur, zodat het zichtbaar blijft.
    for x in (0.45, 0.95, 2.05, 2.5):
        m.polygon([(x, y1 + e, 0.3), (x + 0.2, y1 + e, 0.3),
                   (x + 0.2, y1 + e, 0.54), (x, y1 + e, 0.54)], DARK)
    m.polygon([(1.42, y1 + e, 0), (1.72, y1 + e, 0), (1.72, y1 + e, 0.54), (1.42, y1 + e, 0.54)], WOOD)
    for y in (0.5, 1.25):
        m.polygon([(x1 + e, y, 0.3), (x1 + e, y + 0.22, 0.3),
                   (x1 + e, y + 0.22, 0.54), (x1 + e, y, 0.54)], DARK)
    m.box(0.6, 0.82, 0.7, 0.92, 0.9, 1.55, (120, 84, 70))
    return m


def pad(m, w, h, color=(120, 116, 104)) -> None:
    m.box(0.06, w - 0.06, 0.06, h - 0.06, 0, 0.05, color)


def crate(m, x, y, z, size=0.2, color=(134, 104, 62)) -> None:
    m.box(x, x + size, y, y + size, z, z + size * 0.85, color)
    m.box(x - 0.01, x + size + 0.01, y - 0.01, y + size + 0.01,
          z + size * 0.38, z + size * 0.5, (104, 78, 46))


def hut(m, x0, x1, y0, y1, base, color) -> None:
    """Halfronde golfplaten loods in de lengte van x."""
    middle, radius = (y0 + y1) / 2, (y1 - y0) / 2
    arc = [(middle - radius * math.cos(math.pi * i / 12), base + radius * 0.95 * math.sin(math.pi * i / 12))
           for i in range(13)]
    for i in range(12):
        shade = 1.0 if i % 2 else 0.93
        tint = tuple(c * shade for c in color)
        (ya, za), (yb, zb) = arc[i], arc[i + 1]
        m.polygon([(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)], tint)
    for x in (x0, x1):
        m.polygon([(x, y, z) for y, z in arc], tuple(c * 0.9 for c in color))


def door(m, x, y0, y1, z0, z1, color=DARK) -> None:
    """Deur of raam op een muur die naar +x kijkt."""
    m.polygon([(x, y0, z0), (x, y1, z0), (x, y1, z1), (x, y0, z1)], color)


def front(m, y, x0, x1, z0, z1, color=DARK) -> None:
    """Deur of raam op een muur die naar +y kijkt."""
    m.polygon([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], color)


def construction_yard() -> Model:
    m = Model()
    pad(m, 3, 3)
    m.box(0.25, 1.75, 0.25, 1.6, 0.05, 0.85, STONE)
    m.box(0.2, 1.8, 0.2, 1.65, 0.85, 0.93, (112, 106, 92))
    m.box(0.55, 1.1, 0.5, 1.0, 0.93, 1.15, OLIVE)
    for x in (0.4, 0.75, 1.35):
        front(m, 1.606, x, x + 0.2, 0.45, 0.68)
    front(m, 1.606, 1.02, 1.26, 0.05, 0.55, WOOD)
    door(m, 1.756, 0.45, 1.25, 0.05, 0.65)
    # Bouwkraan.
    m.box(2.15, 2.55, 0.5, 0.9, 0.05, 0.25, OLIVE_DARK)
    m.tube((2.35, 0.7, 0.25), (2.35, 0.7, 1.55), 0.06, 0.05, (176, 140, 52), 6)
    m.tube((2.35, 0.35, 1.5), (2.35, 2.35, 1.62), 0.05, 0.035, (176, 140, 52), 6)
    m.tube((2.35, 0.7, 1.85), (2.35, 2.2, 1.62), 0.012, 0.012, STEEL, 4)
    m.tube((2.35, 0.7, 1.5), (2.35, 0.7, 1.85), 0.03, 0.02, (176, 140, 52), 6)
    m.box(2.2, 2.5, 0.25, 0.5, 1.38, 1.56, STEEL)
    m.tube((2.35, 2.1, 1.6), (2.35, 2.1, 0.75), 0.012, 0.012, DARK, 4)
    crate(m, 2.22, 1.98, 0.5, 0.24)
    for x, y in ((0.4, 2.1), (0.7, 2.1), (0.4, 2.42)):
        crate(m, x, y, 0.05, 0.24)
    crate(m, 0.52, 2.2, 0.26, 0.22)
    for i in range(4):
        m.box(1.2, 1.95, 2.15 + i * 0.13, 2.25 + i * 0.13, 0.05, 0.13, WOOD)
    return m


def power_plant() -> Model:
    m = Model()
    pad(m, 2, 2)
    brick = (142, 92, 74)
    m.box(0.2, 1.3, 0.2, 1.75, 0.05, 0.75, brick)
    m.box(0.15, 1.35, 0.15, 1.8, 0.75, 0.82, (104, 98, 88))
    for y in (0.5, 1.05):
        m.tube((0.55, y, 0.8), (0.55, y, 1.75), 0.15, 0.11, (156, 104, 84), 14)
        m.tube((0.55, y, 1.62), (0.55, y, 1.7), 0.135, 0.135, (196, 188, 172), 14)
    for x in (0.35, 0.65, 0.95):
        front(m, 1.756, x, x + 0.18, 0.3, 0.6, (212, 190, 116))
    for y in (0.4, 0.8, 1.2):
        door(m, 1.306, y, y + 0.2, 0.3, 0.6, (212, 190, 116))
    for y in (0.35, 0.95, 1.5):
        m.box(1.5, 1.78, y, y + 0.28, 0.05, 0.36, (96, 104, 102))
        for dx in (0.06, 0.2):
            m.tube((1.5 + dx, y + 0.14, 0.36), (1.5 + dx, y + 0.14, 0.52), 0.03, 0.02, (186, 180, 168), 6)
    return m


def supply_depot() -> Model:
    m = Model()
    pad(m, 3, 2)
    hut(m, 0.2, 1.95, 0.25, 1.4, 0.05, (122, 124, 106))
    door(m, 1.956, 0.55, 1.1, 0.05, 0.5)
    m.box(2.0, 2.75, 0.3, 1.3, 0.05, 0.14, (136, 128, 112))
    for x, y, z in ((2.1, 0.4, 0.14), (2.38, 0.4, 0.14), (2.1, 0.68, 0.14), (2.22, 0.5, 0.33)):
        crate(m, x, y, z, 0.22)
    for x in (0.35, 0.62, 0.89):
        m.tube((x, 1.65, 0.05), (x, 1.65, 0.33), 0.1, 0.1, (92, 62, 48), 12)
    for x in (1.3, 1.58, 1.86):
        crate(m, x, 1.55, 0.05, 0.24)
    return m


def barracks() -> Model:
    m = Model()
    pad(m, 2, 2, (128, 118, 92))
    for y in (0.15, 1.02):
        hut(m, 0.2, 1.5, y, y + 0.78, 0.05, OLIVE)
        door(m, 1.506, y + 0.27, y + 0.51, 0.05, 0.36, WOOD)
    # Vlaggenmast met neutrale groene vlag.
    m.tube((1.78, 1.0, 0.05), (1.78, 1.0, 1.35), 0.02, 0.014, (200, 196, 184), 6)
    m.polygon([(1.78, 1.0, 1.32), (1.78, 1.42, 1.28), (1.78, 1.42, 1.06), (1.78, 1.0, 1.1)], (72, 112, 60))
    for y in (0.2, 0.36, 1.6, 1.76):
        m.box(1.62, 1.92, y, y + 0.1, 0.05, 0.15, (170, 152, 112))
    return m


def war_factory() -> Model:
    m = Model()
    pad(m, 3, 3)
    wall = (134, 130, 112)
    m.box(0.2, 2.2, 0.2, 2.8, 0.05, 0.95, wall)
    # Zaagtanddak.
    for i in range(3):
        x = 0.2 + i * 0.667
        m.side_profile([(x, 0.95), (x, 1.32), (x + 0.667, 0.95)], 0.2, 2.8, OLIVE)
        door(m, x - 0.004, 0.3, 2.7, 1.0, 1.26, (168, 184, 186))
    door(m, 2.206, 0.75, 2.25, 0.05, 0.78)
    for i in range(6):
        m.box(2.2, 2.24, 0.75 + i * 0.25, 0.87 + i * 0.25, 0.68, 0.8, (190, 152, 48))
    for x in (0.4, 0.85, 1.3, 1.75):
        front(m, 2.806, x, x + 0.26, 0.4, 0.68, (168, 184, 186))
    m.box(2.35, 2.6, 2.45, 2.75, 0.05, 0.22, STEEL)
    for y in (0.25, 0.42):
        m.tube((2.45, y, 0.12), (2.85, y, 0.12), 0.07, 0.07, STEEL, 10)
    return m


def gun_nest() -> Model:
    m, sand = Model(), (164, 146, 106)
    m.tube((0.5, 0.5, 0), (0.5, 0.5, 0.06), 0.42, 0.42, (112, 100, 74), 20)
    for layer in range(3):
        for i in range(14):
            t = 2 * math.pi * (i + 0.5 * (layer % 2)) / 14
            x, y = 0.5 + 0.38 * math.cos(t), 0.5 + 0.38 * math.sin(t)
            shade = 0.92 + 0.08 * ((i + layer) % 3)
            m.ball((x, y, 0.05 + layer * 0.075), 0.085, tuple(c * shade for c in sand), 0.55, 8)
    m.tube((0.5, 0.5, 0.05), (0.5, 0.5, 0.24), 0.13, 0.1, STEEL, 12)
    return m


def field_gun(color, dark) -> Model:
    """Draaiend deel van het geschut, in cellen, oorsprong onder het draaipunt."""
    m = Model()
    m.box(-0.14, 0.1, -0.09, 0.09, 0.22, 0.36, dark)
    m.box(0.08, 0.12, -0.24, 0.24, 0.16, 0.46, color)
    m.tube((0.05, 0, 0.32), (0.68, 0, 0.36), 0.032, 0.022, STEEL, 10)
    m.tube((0.64, 0, 0.357), (0.72, 0, 0.363), 0.036, 0.036, STEEL, 10)
    return m


def supply_point() -> Model:
    m = Model()
    m.box(0.12, 1.88, 0.12, 1.88, 0, 0.03, (126, 108, 76))
    for x, y, z, size in (
        (0.25, 0.25, 0.03, 0.32), (0.62, 0.25, 0.03, 0.32), (0.25, 0.62, 0.03, 0.32),
        (0.42, 0.38, 0.3, 0.3), (0.62, 0.64, 0.03, 0.3), (1.2, 0.3, 0.03, 0.34),
        (1.2, 0.7, 0.03, 0.28), (0.3, 1.25, 0.03, 0.34), (0.7, 1.3, 0.03, 0.28),
        (1.25, 0.42, 0.32, 0.26),
    ):
        crate(m, x, y, z, size)
    for x, y in ((1.2, 1.2), (1.42, 1.2), (1.2, 1.42), (1.42, 1.42), (1.64, 1.3)):
        m.tube((x, y, 0.03), (x, y, 0.33), 0.1, 0.1, (74, 92, 70), 12)
    m.box(1.58, 1.8, 0.3, 1.0, 0.03, 0.2, OLIVE)
    return m


def truck() -> Model:
    m = Model()
    for x in (-1.75, -1.0, 1.75):
        for side in (-1, 1):
            m.tube((x, side * 0.7, 0.42), (x, side * 1.02, 0.42), 0.42, 0.42, TRACK, 14)
            m.tube((x, side * 1.0, 0.42), (x, side * 1.05, 0.42), 0.18, 0.18, OLIVE, 10)
    m.box(-2.4, 2.5, -0.55, 0.55, 0.55, 0.75, OLIVE_DARK)
    m.box(1.25, 2.55, -0.62, 0.62, 0.7, 1.35, OLIVE)
    m.box(0.35, 1.25, -0.95, 0.95, 0.7, 1.95, OLIVE)
    m.box(1.25, 1.27, -0.8, 0.8, 1.42, 1.85, (150, 168, 170))
    m.box(-2.6, 0.25, -1.02, 1.02, 0.8, 1.25, OLIVE_DARK)
    arc = [(-1.0, 1.25), (-0.95, 1.85), (-0.6, 2.2), (0, 2.3), (0.6, 2.2), (0.95, 1.85), (1.0, 1.25)]
    m.loft([(-2.55, y, z) for y, z in arc], [(0.2, y, z) for y, z in arc], (136, 128, 92))
    return m


def hedge(width: int, height: int) -> Model:
    m, rng = Model(), np.random.default_rng(7)
    m.box(0.16, width - 0.16, 0.16, height - 0.16, 0, 0.3, LEAF[2])
    for _ in range(26 * width * height):
        center = (rng.uniform(0.24, width - 0.24), rng.uniform(0.24, height - 0.24))
        size = rng.uniform(0.12, 0.2)
        m.ball((*center, rng.uniform(0.14, 0.4)), size, LEAF[rng.integers(3)], sides=8)
    return m


def tree() -> Model:
    m, rng = Model(), np.random.default_rng(3)
    m.tube((0.5, 0.5, 0), (0.5, 0.5, 0.8), 0.07, 0.05, WOOD)
    for _ in range(34):
        t, r = rng.uniform(0, 2 * math.pi), 0.26 * math.sqrt(rng.uniform())
        center = (0.5 + r * math.cos(t), 0.5 + r * math.sin(t), rng.uniform(0.75, 1.3))
        m.ball(center, rng.uniform(0.13, 0.2), LEAF[rng.integers(3)], sides=8)
    return m


def save_sheet(name, models, size, anchor, scale, shadow=None, directions=8) -> None:
    """Eén kolom per richting, één rij per model (de animatiestappen)."""
    sheet = Image.new("RGBA", (size[0] * directions, size[1] * len(models)))
    for row, model in enumerate(models):
        for i in range(directions):
            frame = render(model, size, anchor, i * 2 * math.pi / directions, scale, shadow)
            sheet.paste(frame, (i * size[0], row * size[1]))
    sheet.save(OUTPUT / name)


def save_tank(name, hull, turret) -> None:
    size, anchor, scale = (144, 112), (72, 68), 1 / 5.8
    save_sheet(f"{name}_hull.png", [hull], size, anchor, scale, (46, 24, 0, 2))
    save_sheet(f"{name}_turret.png", [turret], size, anchor, scale, None, 16)
    save_icon(name, f"{name}_hull.png", (size[0] * 2, 0), f"{name}_turret.png", (0, 0), size)


def save_icon(name, base, corner, turret, offset, size) -> None:
    """Icoon voor het bouwmenu: basis met koepel, schuin naar linksvoor."""
    icon = Image.new("RGBA", (144, 112))
    body = Image.open(OUTPUT / base).crop((*corner, corner[0] + size[0], corner[1] + size[1]))
    icon.alpha_composite(body, offset)
    icon.alpha_composite(Image.open(OUTPUT / turret).crop((144 * 4, 0, 144 * 5, 112)))
    icon.crop(icon.getbbox()).save(OUTPUT / f"{name}_icon.png")


def save_soldier(name, cloth, trousers, helmet, weapon) -> None:
    # Rij 0 staat stil, rijen 1 tot en met 4 zijn een looppas.
    steps = [0.0, 1.0, 0.0, -1.0, 0.0]
    models = [soldier(cloth, trousers, helmet, weapon, step) for step in steps]
    save_sheet(f"{name}.png", models, (64, 64), (32, 50), 0.5, (12, 6, 1, 0))


def save_building(name, model, width, height, top) -> None:
    """Anker is de achterste hoek van de voetafdruk: (height * 64 + 8, top)."""
    size = ((width + height) * 64 + 16, (width + height) * 32 + top + 8)
    render(model, size, (height * 64 + 8, top)).save(OUTPUT / name)


def main() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    save_tank("m4_sherman", sherman_hull(), sherman_turret())
    save_tank("m5_stuart", stuart_hull(), stuart_turret())
    save_tank("panzer_iv", panzer_hull(), panzer_turret())
    save_soldier("rifle_infantry", CLOTH, KHAKI, OLIVE_DARK, "rifle")
    save_soldier("bazooka_infantry", CLOTH, KHAKI, OLIVE_DARK, "bazooka")
    save_soldier("german_infantry", FIELD, (74, 78, 72), (58, 62, 58), "rifle")
    save_sheet("supply_truck.png", [truck()], (144, 112), (72, 68), 1 / 5.8, (42, 22, 0, 2))
    save_building("construction_yard.png", construction_yard(), 3, 3, 120)
    save_building("power_plant.png", power_plant(), 2, 2, 120)
    save_building("supply_depot.png", supply_depot(), 3, 2, 72)
    save_building("barracks.png", barracks(), 2, 2, 72)
    save_building("war_factory.png", war_factory(), 3, 3, 104)
    save_building("gun_nest.png", gun_nest(), 1, 1, 24)
    save_building("supply_point.png", supply_point(), 2, 2, 40)
    save_sheet("gun_us.png", [field_gun(OLIVE, OLIVE_DARK)], (144, 112), (72, 68), 1, None, 16)
    save_sheet("gun_german.png", [field_gun(GREY, GREY_DARK)], (144, 112), (72, 68), 1, None, 16)
    # Het draaipunt van het geschut ligt op het midden van de voetafdruk.
    save_icon("gun_turret", "gun_nest.png", (0, 0), "gun_us.png", (0, 12), (144, 96))
    # Anker: achterste hoek van de voetafdruk. Marge rondom voor overstekende delen.
    render(house(), (336, 272), (136, 104)).save(OUTPUT / "house.png")
    render(hedge(5, 1), (400, 256), (72, 56)).save(OUTPUT / "hedge_x.png")
    render(hedge(1, 5), (400, 256), (328, 56)).save(OUTPUT / "hedge_y.png")
    render(tree(), (144, 176), (72, 104), shadow=(30, 15, 0, 32)).save(OUTPUT / "tree.png")


if __name__ == "__main__":
    main()
