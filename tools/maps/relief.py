"""Glooiende heuvels waar iedereen overheen kan.

De hoogte is in cellen: een heuvel van 2 is zo hoog als twee cellen lang zijn. Een kaart met
heuvels krijgt drie extra bestanden in assets/maps, vier pixels per cel:

- _h: de hoogte per plek, voor de spelregels.
- _l: hoeveel cellen verder naar voren de grond ligt die je op een plek van het scherm ziet,
  voor terrain.gdshader. Met BORDER cellen extra rondom.
- _s: licht, hoogte en steilte voor de kleur van de grond, ook met die rand.

De eerste twee zijn getallen van 16 bits (half float), verdeeld over rood en groen. Relief in
src/world/relief.gd leest ze.
"""
import math

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

from terrain import Canvas, curve

PIXELS = 4
BORDER = 32
# Gelijk aan PIXELS_PER_HEIGHT in relief.gd: zoveel gaat het beeld per cel hoogte omhoog.
LIFT = 78.0
# Steiler dan dit, en de grond achter een top verdwijnt uit beeld. 64 / LIFT is de grens.
STEEPEST = 0.62
# Zon links op het scherm, net als de schaduwen van de sprites.
SUN = np.array([-0.62, 0.38, 0.69])
# Voor de slagschaduw staat de zon lager: zo valt de hoogte beter op.
SHADOW_RISE = 0.38
SHADOW_REACH = 24
# De shader kent de hoogte als deel van dit aantal cellen, zie HIGHEST in terrain.gdshader.
HIGHEST = 10.0


class Relief:
    def __init__(self, w, h, seed):
        self.w, self.h, self.seed = w, h, seed
        self.c = Canvas(w, h, PIXELS)
        self.parts, self.pads, self.roads = [], [], []

    def ridge(self, points, flat=0.0):
        """Heuvelrug langs punten (x, y, hoogte, halve breedte), met een vlakke top van flat
        cellen aan weerszijden van de rug. Eén punt is een losse heuvel."""
        self.parts.append(([tuple(map(float, p)) for p in points], flat))

    def level(self, x, y, w, h):
        """Hier moet het vlak zijn, bijvoorbeeld voor een gebouw."""
        self.pads.append((x, y, w, h))

    def road(self, line, width):
        self.roads.append((np.asarray(line), width))

    def build(self):
        c = self.c
        # Kromme lijnen in plaats van rechte: verschuif de plekken een beetje.
        x = c.x + c.noise(self.seed + 31, 13.0) * 1.5 + c.noise(self.seed + 32, 5.0) * 0.35
        y = c.y + c.noise(self.seed + 33, 13.0) * 1.5 + c.noise(self.seed + 34, 5.0) * 0.35
        total = np.zeros(x.shape)
        for points, flat in self.parts:
            total += self._ridge(points, flat, x, y) ** 4
        # Ook in het dal golft het land een beetje.
        rolling = np.clip(0.34 + 0.5 * c.noise(self.seed + 35, 11.0), 0, None)
        height = (total + rolling ** 4) ** 0.25
        height *= 1 + 0.07 * c.noise(self.seed + 36, 6.0) + 0.05 * c.noise(self.seed + 37, 2.8)
        height = gaussian_filter(height, 2.0)
        height = self._cut_roads(height)
        groups = self._group_pads()
        height = self._cut_pads(height, groups)
        # Een vlakke plek zakt mee met de grond die te steil was, tot alles past.
        for _ in range(14):
            height = self._flatten(self._soften(height), groups, np.min)
        for size in (2.0, 1.4, 1.0):
            height = self._flatten(gaussian_filter(height, size), groups, np.mean)
        height = gaussian_filter(height, 0.7)
        self.height = np.clip(height, 0, None)
        return self.height

    @staticmethod
    def _soften(height):
        """Verlaagt alles wat te steil is. De kant naar de kijker toe mag het steilst zijn, want
        daar verdwijnt niets uit beeld."""
        slopes = {-2: 0.42, -1: 0.42, 0: 0.85, 1: 1.1, 2: 1.3}
        steps = [(dy, dx, math.hypot(dx, dy) * slopes[dx + dy] / PIXELS) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dx or dy]
        for _ in range(48):
            wide = np.pad(height, 1, mode="edge")
            lower = np.min([wide[1 + dy:1 + dy + height.shape[0], 1 + dx:1 + dx + height.shape[1]] + rise for dy, dx, rise in steps], axis=0)
            if (lower >= height - 1e-4).all():
                break
            height = np.minimum(height, lower)
        return height

    def _ridge(self, points, flat, x, y):
        line = np.array(points)
        if len(points) > 1:
            spine = curve([p[:2] for p in points], 0.25)
            _, near = cKDTree(spine).query(line[:, :2])
            along = np.arange(len(spine))
            tops, widths = np.interp(along, near, line[:, 2]), np.interp(along, near, line[:, 3])
            kernel = 8.0
            tops, widths = gaussian_filter(tops, kernel, mode="nearest"), gaussian_filter(widths, kernel, mode="nearest")
        else:
            spine, tops, widths = line[:, :2], line[:, 2], line[:, 3]
        # Een zacht gemiddelde over de rug, anders zie je vouwen waar de dichtstbijzijnde plek springt.
        best = np.zeros(x.shape)
        step = 1 if len(spine) < 3 else 3
        for (sx, sy), top, width in zip(spine[::step], tops[::step], widths[::step]):
            d = np.clip((np.hypot(x - sx, y - sy) - flat) / max(width - flat, 1e-6), 0, 1)
            best = np.maximum(best, top * 0.5 * (1 + np.cos(math.pi * d)))
        return best

    def sample(self, field, x, y):
        return map_coordinates(field, [(np.asarray(y) + 0.5) * PIXELS - 0.5, (np.asarray(x) + 0.5) * PIXELS - 0.5], order=1, mode="reflect")

    def _cut_roads(self, height):
        """Wegen liggen vlak in de dwarsrichting en golven niet mee met elke bult."""
        for line, width in self.roads:
            along = gaussian_filter(self.sample(height, line[:, 0], line[:, 1]), 14.0, mode="nearest")
            away, near = cKDTree(line).query(np.stack([self.c.x.ravel(), self.c.y.ravel()], -1), distance_upper_bound=9)
            found = np.isfinite(away)
            level = np.zeros(away.shape)
            level[found] = along[near[found]]
            t = np.clip((away - width / 2 - 0.2) / 3.8, 0, 1)
            keep = np.where(found, t * t * (3 - 2 * t), 1).reshape(height.shape)
            height = height * keep + gaussian_filter(level.reshape(height.shape), 0.8) * (1 - keep)
        return height

    def _group_pads(self):
        """Gebouwen staan vlak. Wat vlak naast elkaar staat, krijgt dezelfde hoogte."""
        groups = []
        for pad in self.pads:
            near = [g for g in groups if any(self._touch(pad, other) for other in g)]
            groups = [g for g in groups if not any(g is other for other in near)] + [[pad] + [p for g in near for p in g]]
        masks = []
        for group in groups:
            inside = np.zeros(self.c.x.shape, bool)
            for x, y, w, h in group:
                inside |= (self.c.x > x - 0.9) & (self.c.x < x + w - 0.1) & (self.c.y > y - 0.9) & (self.c.y < y + h - 0.1)
            masks.append(inside)
        return masks

    @staticmethod
    def _flatten(height, masks, choose):
        height = height.copy()
        for inside in masks:
            height[inside] = choose(height[inside])
        return height

    def _cut_pads(self, height, masks):
        """Trekt de grond rond een vlakke plek vloeiend naar dezelfde hoogte."""
        weights, level = np.zeros(height.shape), np.zeros(height.shape)
        strongest = np.ones(height.shape)
        for inside in masks:
            t = np.clip(distance_transform_edt(~inside) / PIXELS / 5.0, 0, 1)
            pull = 1 - t * t * (3 - 2 * t)
            sharp = pull ** 3 + 1e4 * inside
            weights += sharp
            level += sharp * height[inside].mean()
            strongest = np.minimum(strongest, 1 - pull)
        return height * strongest + (1 - strongest) * level / np.maximum(weights, 1e-9)

    @staticmethod
    def _touch(a, b, gap=2):
        return a[0] < b[0] + b[2] + gap and b[0] < a[0] + a[2] + gap and a[1] < b[1] + b[3] + gap and b[1] < a[1] + a[3] + gap

    def check(self):
        down, right = np.gradient(self.height, 1 / PIXELS)
        away = float((right + down).max())
        steepest = float(np.hypot(right, down).max())
        print(f"  hoogste {self.height.max():.2f}, steilste {steepest:.2f}, van je af {away:.2f}")
        y, x = np.unravel_index((right + down).argmax(), self.height.shape)
        print(f"  steilst van je af op {x / PIXELS:.0f},{y / PIXELS:.0f}")
        assert away < STEEPEST, "achter een top verdwijnt grond uit beeld"

    def write(self, folder, name):
        self.check()
        _save_numbers(folder / f"{name}_h.png", self.height)
        pad = BORDER * PIXELS
        wide = np.pad(self.height, pad, mode="symmetric")
        rows, columns = np.mgrid[0:wide.shape[0], 0:wide.shape[1]].astype(float)
        # Zoek hoe ver naar voren de grond ligt die hier te zien is.
        low, high = np.zeros(wide.shape), np.full(wide.shape, wide.max() * LIFT / 64 + 0.1)
        for _ in range(16):
            middle = (low + high) / 2
            ground = map_coordinates(wide, [rows + middle * PIXELS, columns + middle * PIXELS], order=1, mode="nearest") * LIFT / 64
            low, high = np.where(ground > middle, middle, low), np.where(ground > middle, high, middle)
        _save_numbers(folder / f"{name}_l.png", (low + high) / 2)
        self._write_light(folder / f"{name}_s.png", self._add_gullies(wide, pad))

    def _add_gullies(self, wide, pad):
        """Geultjes en ribbels die langs de helling omlaag lopen. Alleen voor het licht."""
        smooth = gaussian_filter(wide, 4)
        down, right = np.gradient(smooth, 1 / PIXELS)
        steep = np.hypot(right, down)
        noise = np.pad(self.c.noise(self.seed + 38, 1.1) + 0.6 * self.c.noise(self.seed + 39, 0.6), pad, mode="symmetric")
        rows, columns = np.mgrid[0:wide.shape[0], 0:wide.shape[1]].astype(float)
        streaks = np.zeros(wide.shape)
        reach = 2.2 * PIXELS
        for t in np.linspace(-reach, reach, 15):
            streaks += map_coordinates(noise, [rows + down / np.maximum(steep, 0.05) * t, columns + right / np.maximum(steep, 0.05) * t], order=1, mode="nearest")
        return wide + streaks / 15 * np.clip((steep - 0.12) / 0.4, 0, 1) * 0.3

    @staticmethod
    def _write_light(path, wide):
        down, right = np.gradient(wide, 1 / PIXELS)
        facing = (-right * SUN[0] - down * SUN[1] + SUN[2]) / np.sqrt(1 + right ** 2 + down ** 2) / SUN[2]
        # Een dal is iets donkerder dan een rug.
        hollow = np.clip((gaussian_filter(wide, 3.5 * PIXELS) - wide) * 0.28, -0.08, 0.16)
        light = (facing - 1) * 1.3 - hollow - 0.3 * _cast_shadow(wide)
        # Nooit helemaal zwart of wit: troepen moeten zichtbaar blijven.
        light = 1 + np.where(light < 0, 0.5 * np.tanh(light / 0.5), 0.45 * np.tanh(light / 0.45))
        layers = [np.clip(light / 2, 0, 1), np.clip(wide / HIGHEST, 0, 1), np.clip(np.hypot(right, down), 0, 1)]
        # Een beetje ruis tegen banen in de kleurovergang.
        grain = np.random.default_rng(1).uniform(-0.5, 0.5, wide.shape)
        Image.fromarray(np.stack([np.clip(layer * 255 + grain, 0, 255).round().astype(np.uint8) for layer in layers], -1)).save(path)


def _cast_shadow(wide):
    """Waar een heuvel de zon wegneemt, van 0 tot 1 met een zachte rand."""
    rows, columns = np.mgrid[0:wide.shape[0], 0:wide.shape[1]].astype(float)
    down, right = SUN[1::-1] / np.hypot(SUN[0], SUN[1])
    above = np.full(wide.shape, -np.inf)
    for t in np.arange(0.5, SHADOW_REACH, 0.5):
        there = map_coordinates(wide, [rows + down * t * PIXELS, columns + right * t * PIXELS], order=1, mode="nearest")
        above = np.maximum(above, there - wide - t * SHADOW_RISE)
    return gaussian_filter(np.clip(above / 0.35, 0, 1), 1.6)


def _save_numbers(path, field):
    raw = field.astype("<f2").view(np.uint8).reshape(*field.shape, 2)
    Image.fromarray(np.dstack([raw, np.zeros(field.shape, np.uint8)])).save(path)
