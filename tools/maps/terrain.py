"""Bochten, vlakken en grondverf voor de kaarten.

Wegen en rivieren zijn vloeiende lijnen, akkers en pleinen gedraaide vlakken. Uit
de afstand tot die vormen volgt per cel het terrein, en op zes pixels per cel de
grondverf die terrain.gdshader kleurt. Hele getallen zijn het midden van een cel.
"""
import math

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates, zoom
from scipy.spatial import cKDTree

PIXELS = 6


def curve(points, step=0.2):
    """Vloeiende lijn door alle punten (Catmull-Rom). Tussen twee punten met dezelfde
    x of y blijft hij recht, zoals bij een brug."""
    corners = [np.array(p, float) for p in points]
    points = corners[:1]
    for a, b in zip(corners, corners[1:]):
        if (a == b).any():
            points += [a + (b - a) * t for t in (0.08, 0.2, 0.8, 0.92)]
        points.append(b)
    points = [2 * points[0] - points[1], *points, 2 * points[-1] - points[-2]]
    result = []
    for a, b, c, d in zip(points, points[1:], points[2:], points[3:]):
        t = [0.0]
        for p, q in ((a, b), (b, c), (c, d)):
            t.append(t[-1] + max(np.linalg.norm(q - p), 1e-6) ** 0.5)
        n = max(2, int(np.linalg.norm(c - b) / step))
        for i in range(n):
            u = t[1] + (t[2] - t[1]) * i / n
            a1 = (t[1] - u) / (t[1] - t[0]) * a + (u - t[0]) / (t[1] - t[0]) * b
            a2 = (t[2] - u) / (t[2] - t[1]) * b + (u - t[1]) / (t[2] - t[1]) * c
            a3 = (t[3] - u) / (t[3] - t[2]) * c + (u - t[2]) / (t[3] - t[2]) * d
            b1 = (t[2] - u) / (t[2] - t[0]) * a1 + (u - t[0]) / (t[2] - t[0]) * a2
            b2 = (t[3] - u) / (t[3] - t[1]) * a2 + (u - t[1]) / (t[3] - t[1]) * a3
            result.append((t[2] - u) / (t[2] - t[1]) * b1 + (u - t[1]) / (t[2] - t[1]) * b2)
    result.append(points[-2])
    return np.array(result)


class Canvas:
    """Rekent afstanden uit op de cellen of op de pixels van de grondverf."""

    def __init__(self, w, h, pixels):
        self.w, self.h, self.pixels = w, h, pixels
        axis_x = (np.arange(w * pixels) + 0.5) / pixels - 0.5
        axis_y = (np.arange(h * pixels) + 0.5) / pixels - 0.5
        self.x, self.y = np.meshgrid(axis_x, axis_y)

    def line(self, points):
        """Afstand tot een lijn."""
        distance, _ = cKDTree(points).query(np.stack([self.x.ravel(), self.y.ravel()], -1), distance_upper_bound=14)
        return np.minimum(distance, 14).reshape(self.x.shape)

    def box(self, x, y, w, h, angle=0.0, wobble=None):
        """Getekende afstand tot een gedraaide rechthoek met midden x, y; binnen is negatief."""
        c, s = math.cos(angle), math.sin(angle)
        u, v = (self.x - x) * c + (self.y - y) * s, (self.y - y) * c - (self.x - x) * s
        dx, dy = np.abs(u) - w / 2, np.abs(v) - h / 2
        return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0)

    def ellipse(self, x, y, rx, ry, angle=0.0):
        c, s = math.cos(angle), math.sin(angle)
        u, v = ((self.x - x) * c + (self.y - y) * s) / rx, ((self.y - y) * c - (self.x - x) * s) / ry
        return (np.hypot(u, v) - 1) * min(rx, ry)

    def noise(self, seed, size=9.0):
        """Zachte ruis tussen ongeveer -1 en 1, gelijk op cellen en pixels."""
        rng = np.random.default_rng(seed)
        n = int(max(self.w, self.h) / size) + 6
        field = gaussian_filter(rng.normal(size=(n, n)), 0.6)
        field /= field.std() * 1.7
        return map_coordinates(field, [self.y / size + 2, self.x / size + 2], order=3, mode="nearest")

    def mask(self, cells):
        """Afstand tot de gevulde cellen van een raster, in cellen."""
        if not cells.any():
            return np.full(self.x.shape, 14.0)
        big = np.kron(cells, np.ones((self.pixels, self.pixels), bool))
        return distance_transform_edt(~big) / self.pixels


def cover(distance, softness=1.0):
    return np.clip(0.5 - distance / softness, 0, 1)


def save(path, *layers):
    data = np.stack([np.clip(layer * 255, 0, 255).round().astype(np.uint8) for layer in layers], -1)
    Image.fromarray(data).save(path)
