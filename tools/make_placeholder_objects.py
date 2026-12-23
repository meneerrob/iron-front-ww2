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


def sherman() -> Model:
    """Maten in meters, voorkant richting +x."""
    m = Model()
    track = [(-2.75, 0.55), (-2.3, 0.05), (2.1, 0.05), (2.8, 0.6), (2.6, 0.98), (-2.6, 0.98)]
    for side in (-1, 1):
        inner, outer = side * 0.8, side * 1.3
        m.side_profile(track, min(inner, outer), max(inner, outer), TRACK)
        for i in range(6):
            x = -1.9 + i * 0.72
            m.tube((x, side * 1.28, 0.36), (x, side * 1.36, 0.36), 0.29, 0.29, OLIVE_DARK)
    m.box(-2.4, 2.3, -0.8, 0.8, 0.4, 1.0, OLIVE_DARK)
    hull = [(-2.75, 0.98), (-2.65, 1.62), (1.35, 1.72), (2.55, 0.98)]
    m.side_profile(hull, -1.28, 1.28, OLIVE)
    m.box(-2.5, -1.35, -0.85, 0.85, 1.6, 1.7, OLIVE_DARK)
    m.tube((0.05, 0, 1.68), (0.0, 0, 2.42), 1.08, 0.88, OLIVE, 18)
    m.box(-1.35, -0.6, -0.5, 0.5, 1.95, 2.35, OLIVE)
    m.box(0.8, 1.25, -0.42, 0.42, 1.82, 2.32, OLIVE_DARK)
    m.tube((1.2, 0, 2.08), (3.35, 0, 2.12), 0.11, 0.08, STEEL, 10)
    m.tube((-0.2, -0.35, 2.4), (-0.2, -0.35, 2.55), 0.32, 0.3, OLIVE_DARK)
    return m


def rifleman() -> Model:
    """Ongeveer 1 hoog, voorkant richting +x."""
    m = Model()
    m.box(-0.02, 0.12, 0.03, 0.14, 0.0, 0.42, KHAKI)
    m.box(-0.12, 0.02, -0.14, -0.03, 0.0, 0.42, KHAKI)
    m.box(-0.03, 0.16, 0.03, 0.14, 0.0, 0.08, WOOD)
    m.box(-0.13, 0.06, -0.14, -0.03, 0.0, 0.08, WOOD)
    m.tube((0, 0, 0.4), (0.02, 0, 0.76), 0.15, 0.18, CLOTH)
    m.box(-0.27, -0.12, -0.13, 0.13, 0.46, 0.74, KHAKI)
    m.tube((0.02, 0.18, 0.7), (0.22, 0.1, 0.55), 0.06, 0.05, CLOTH, 8)
    m.tube((0.02, -0.18, 0.7), (0.16, -0.08, 0.5), 0.06, 0.05, CLOTH, 8)
    m.ball((0.03, 0, 0.86), 0.095, SKIN)
    m.ball((0.02, 0, 0.91), 0.14, OLIVE_DARK, 0.75)
    m.tube((0.1, -0.16, 0.48), (0.42, 0.26, 0.66), 0.03, 0.022, WOOD, 8)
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


def save_directions(name, model, size, anchor, scale, shadow) -> None:
    sheet = Image.new("RGBA", (size[0] * DIRECTIONS, size[1]))
    for i in range(DIRECTIONS):
        frame = render(model, size, anchor, i * 2 * math.pi / DIRECTIONS, scale, shadow)
        sheet.paste(frame, (i * size[0], 0))
    sheet.save(OUTPUT / name)


def main() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    save_directions("m4_sherman.png", sherman(), (144, 112), (72, 68), 1 / 5.8, (46, 24, 0, 2))
    save_directions("rifle_infantry.png", rifleman(), (64, 64), (32, 50), 0.5, (12, 6, 1, 0))
    # Anker: achterste hoek van de voetafdruk. Marge rondom voor overstekende delen.
    render(house(), (336, 272), (136, 104)).save(OUTPUT / "house.png")
    render(hedge(5, 1), (400, 256), (72, 56)).save(OUTPUT / "hedge_x.png")
    render(hedge(1, 5), (400, 256), (328, 56)).save(OUTPUT / "hedge_y.png")
    render(tree(), (144, 176), (72, 104), shadow=(30, 15, 0, 32)).save(OUTPUT / "tree.png")


if __name__ == "__main__":
    main()
