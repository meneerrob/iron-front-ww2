#!/usr/bin/env python3
"""Stelt de kaarten samen, controleert ze en schrijft data/maps/*.json met de
bijbehorende grondverf in assets/maps.

Gebruik: make_maps.py [--preview map] [naam ...]
Vereist: pip install numpy scipy pillow
"""
import heapq
import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter, label

import hills
from paths import STEP, PathFinder, doors
from relief import Relief
from terrain import PIXELS, Canvas, cover, curve, save

ROOT = Path(__file__).resolve().parents[2]
OUTPUT, PAINT = ROOT / "data/maps", ROOT / "assets/maps"
FOOTPRINTS = {
    "farmhouse": (4, 2), "farmhouse_y": (2, 4), "barn": (3, 2), "barn_y": (2, 3), "townhouse_1": (2, 2), "townhouse_1_y": (2, 2),
    "townhouse_2": (2, 2), "townhouse_2_y": (2, 2), "townhouse_3": (2, 2), "townhouse_3_y": (2, 2), "church": (4, 2),
    "house": (3, 2), "house_y": (2, 3), "hayrick": (2, 2), "windmill": (2, 2), "ruin": (3, 2), "stooks": (1, 1),
    "stone_house_1": (2, 2), "stone_house_2": (2, 2), "stone_house_3": (2, 2), "stone_house_1_y": (2, 2), "stone_house_2_y": (2, 2), "stone_house_3_y": (2, 2),
    "stone_farm_1": (4, 2), "stone_farm_2": (4, 2), "stone_farm_1_y": (2, 4), "stone_farm_2_y": (2, 4), "half_timbered_1": (3, 2), "half_timbered_2": (3, 2),
    "half_timbered_1_y": (2, 3), "half_timbered_2_y": (2, 3), "stone_barn": (3, 2), "stone_barn_y": (2, 3), "dovecote": (2, 2), "norman_church": (4, 2),
    "stone_wall": (4, 1), "stone_wall_y": (1, 4), "hedgehog": (1, 1), "barbed_wire": (4, 1), "barbed_wire_y": (1, 4), "beached_boat": (3, 1), "beached_boat_y": (1, 3),
    "fence": (4, 1), "fence_y": (1, 4), "hedge_x": (5, 1), "hedge_y": (1, 5),
    "bridge": (6, 2), "bridge_y": (2, 6),
    "cottage_1": (2, 2),
    "cottage_2": (2, 2), "cottage_3": (2, 2),
    "villa_1": (2, 2), "villa_2": (2, 2),
    "rowhouses_1": (4, 2), "rowhouses_2": (4, 2),
    "inn_1": (3, 2), "inn_2": (3, 2),
    "smithy": (3, 2), "school": (4, 2),
    "town_hall": (3, 2), "dairy": (4, 3),
    "square_farm_1": (3, 3), "square_farm_2": (3, 3),
    "long_farm_1": (5, 2), "long_farm_2": (5, 2),
    "hay_barn": (3, 2), "greenhouse": (3, 1),
    "water_tower": (2, 2), "shed": (1, 1),
    "well": (1, 1), "cottage_1_y": (2, 2),
    "cottage_2_y": (2, 2), "cottage_3_y": (2, 2),
    "villa_1_y": (2, 2), "villa_2_y": (2, 2),
    "rowhouses_1_y": (2, 4), "rowhouses_2_y": (2, 4),
    "inn_1_y": (2, 3), "inn_2_y": (2, 3),
    "smithy_y": (2, 3), "school_y": (2, 4),
    "square_farm_1_y": (3, 3), "square_farm_2_y": (3, 3),
    "long_farm_1_y": (2, 5), "long_farm_2_y": (2, 5),
    "hay_barn_y": (2, 3), "greenhouse_y": (1, 3),
    "ruin_y": (2, 3),
    **{f"grove_{i}": (2, 2) for i in range(1, 6)}, "tent": (2, 2), "tent_y": (2, 2), "log_pile": (3, 1), "log_pile_y": (1, 3), "lookout_tower": (2, 2),
    **{f"tree_{i}": (1, 1) for i in range(5)},
    **{f"bush_{i}": (1, 1) for i in range(4)},
    "garden_1": (2, 2), "garden_2": (2, 2), "monument": (2, 2), "cart": (2, 1), "cart_y": (1, 2), "signpost": (1, 1),
    "station": (8, 3), "signal_box": (2, 2), "goods_shed": (5, 3), "semaphore": (1, 1), "buffer_stop": (1, 1), "coal_heap": (2, 2),
    "boxcar": (3, 1), "flatcar": (3, 1), "flatcar_shells": (3, 1), "tank_car": (3, 1),
    "hangar": (6, 4), "control_tower": (3, 2), "airfield_fence": (4, 1), "airfield_fence_y": (1, 4), "gate_post": (1, 1), "radar_station": (3, 3),
    "castle": (9, 6), "castle_wall": (4, 1), "castle_wall_y": (1, 4), "wall_tower": (2, 2), "gate_tower": (2, 2), "searchlight": (1, 1), "fuel_dump": (3, 2), "country_station": (4, 2),
    "stone_ruin_1": (3, 2), "stone_ruin_1_y": (2, 3), "stone_ruin_2": (2, 2), "stone_ruin_2_y": (2, 2),
}

# Maten van grote gebouwen in een beginopstelling, met het erf aan de voorkant (`yard` in
# BuildingType) erbij. Luchtafweer is zelf 1x1, maar houdt hier de oude ruimte: zo blijven de
# kaarten gelijk als je ze opnieuw maakt.
LARGE = {"siege": (3, 3), "bunkers": (2, 2), "power": (2, 3), "barracks": (2, 3), "depots": (3, 3), "ammunition": (3, 3), "howitzers": (3, 3), "flaks": (2, 2), "aid_posts": (2, 3), "dumps": (3, 3), "ju88": (4, 3), "ju87": (3, 3), "bf109": (2, 2), "p47s": (3, 3)}
WET = ("water", "cliff")
GREEN = ("grass", "dirt")
RAIL = 4


class Map:
    def __init__(self, name, size, seed, origin=(0, 0)):
        """Origin is de cel van de grotere streek die hier linksboven ligt."""
        self.name, self.rng, self.seed, self.origin = name, random.Random(seed), seed, origin
        self.w, self.h = size
        self.data = {"size": [self.w, self.h], "terrain": [], "scenery": [], "obstacles": [], "supplies": []}
        self.taken = np.zeros((self.h, self.w), bool)
        self.houses = np.zeros((self.h, self.w), bool)
        self.greens = np.zeros((self.h, self.w), bool)
        # Bosgrond onder de bomen.
        self.wood = np.zeros((self.h, self.w), bool)
        self.problems, self.shapes = [], []
        self.roads, self.rivers, self.bridges, self.cliffs, self.fields, self.yards = [], [], [], [], [], []
        # Huizen aan een straat; daar is het paadje van steen.
        self.paved = set()
        # Doorwaadbare plekken in een rivier.
        self.fords = []
        # Witte strepen en cijfers op het beton van een vliegveld.
        self.marks = []
        self.cells, self.fine = Canvas(self.w, self.h, 1), Canvas(self.w, self.h, PIXELS)
        self.ground = np.full((self.h, self.w), "grass", dtype=object)
        # Alleen op een kaart met glooiende heuvels, zie relief.py.
        self.relief = None

    def local(self, points):
        return [(x - self.origin[0], y - self.origin[1]) for x, y in points]

    def inside(self, x, y):
        return 0 <= x < self.w and 0 <= y < self.h

    # --- Terrein -----------------------------------------------------------

    def road(self, points, width=2.0, kind="road"):
        line = curve(self.local(points))
        self.roads.append((line, width, kind))
        self.stamp(self.cells.line(line) - width / 2, "road" if kind == "road" else "dirt", over=("grass", "dirt", "sand"))
        return line

    def river(self, points, width=4.0):
        line = curve(self.local(points))
        self.rivers.append((line, width))
        self.stamp(self.cells.line(line) - width / 2, "water", over=("grass", "dirt", "sand", "road"))

    def ford(self, x, y, rx, ry):
        """Ondiepte in een rivier, waar iedereen doorheen kan."""
        shape = lambda c: c.ellipse(x, y, rx, ry) + c.noise(self.seed + 17, 2.5) * 0.25
        self.fords.append(shape)
        self.stamp(shape(self.cells), "dirt", over=("water",))

    def bridge(self, x, y, along="x"):
        """Brug over een recht stuk rivier. X, y is de eerste cel water van de oversteek."""
        x, y = self.local([(x, y)])[0]
        w, h = (4, 2) if along == "x" else (2, 4)
        self.ground[y:y + h, x:x + w] = "bridge"
        for j, i in ((y - 1, x), (y + h, x)) if along == "x" else ((y, x - 1), (y, x + w)):
            assert self.ground[j, i] == "water", f"{self.name}: brug {x},{y} ligt niet over water"
        self.data["scenery"].append(["bridge", x - 1, y] if along == "x" else ["bridge_y", x, y - 1])

    def railway(self, y, start, end):
        """Recht spoor langs x. Units kunnen eroverheen, maar er kan niets op gebouwd worden."""
        assert (end - start) % RAIL == 0, "een stuk rails is vier cellen lang"
        self.ground[y, start:end] = "rail"
        self.shapes.append(("dirt", lambda c: c.box((start + end - 1) / 2, y, end - start + 0.6, 1.3, 0) + c.noise(self.seed + 5, 2.0) * 0.3))
        self.data["scenery"] += [["rails", x, y] for x in range(start, end, RAIL)]

    def platform(self, y, start, count):
        """Perron; daar kunnen units gewoon over lopen."""
        self.ground[y, start:start + count * 6] = "road"
        self.data["scenery"] += [["platform", start + i * 6, y] for i in range(count)]

    def concrete(self, x, y, w, h):
        """Betonnen vlak van een vliegveld; de cellen tellen als weg."""
        self.ground[y:y + h, x:x + w] = "road"
        self.shapes.append(("concrete", lambda c: c.box(x + (w - 1) / 2, y + (h - 1) / 2, w, h) + c.noise(self.seed + 15, 1.6) * 0.09))

    def runway(self, x, y, w, h):
        """Startbaan langs x, met een middenstreep, drempels en het nummer van de baan."""
        self.concrete(x, y, w, h)
        middle = y + (h - 1) / 2
        self.marks += [(i, middle, 1.7, 0.2) for i in np.arange(x + 9.5, x + w - 9, 3.4)]
        for end in (x + 1.4, x + w - 2.4):
            self.marks += [(end, y + 0.35 + j * 0.86, 1.8, 0.34) for j in range(int(h / 0.86))]
        # 09 in het westen en 27 in het oosten: rechte streepjes, zoals op een rekenmachine.
        segments = {"0": "abcdef", "9": "abcdfg", "2": "abdeg", "7": "abc"}
        strokes = {"a": (-0.8, 0, 0.26, 1.1), "d": (0.8, 0, 0.26, 1.1), "g": (0, 0, 0.26, 1.1), "b": (-0.4, 0.45, 0.9, 0.26), "c": (0.4, 0.45, 0.9, 0.26), "e": (0.4, -0.45, 0.9, 0.26), "f": (-0.4, -0.45, 0.9, 0.26)}
        for start, number, turn in ((x + 5.2, "09", 1), (x + w - 6.2, "27", -1)):
            for i, digit in enumerate(number):
                for part in segments[digit]:
                    dx, dy, a, b = strokes[part]
                    self.marks.append((start - turn * dx, middle + turn * ((i - 0.5) * 1.8 + dy), a, b))

    def fence_in(self, x, y, w, h, gates, kind="airfield_fence"):
        """Hek of muur rond een gebied, met openingen op de stukken waar een poort staat."""
        assert w % 4 == 0 and h % 4 == 0, "een stuk hek is vier cellen lang"
        pieces = [(kind, x + i, j) for i in range(0, w, 4) for j in (y - 1, y + h)]
        pieces += [(f"{kind}_y", i, y + j) for j in range(0, h, 4) for i in (x - 1, x + w)]
        for piece in pieces:
            if piece[1:] in gates:
                self.reserve(piece[1], piece[2], *FOOTPRINTS[piece[0]])
            else:
                self.put(*piece, allowed=(*GREEN, "road"))

    def patch(self, x, y, rx, ry=None, kind="dirt", angle=0.0):
        """Ronde plek met een grillige rand."""
        x, y = self.local([(x, y)])[0]
        shape = lambda c: c.ellipse(x, y, rx, ry or rx, angle) + c.noise(self.seed + 7, 3.5) * (1.1 if kind == "cobble" else 0.5)
        self.shapes.append((kind, shape))
        self.stamp(shape(self.cells), "road" if kind == "cobble" else kind, over=("grass", "dirt", "sand") if kind != "sand" else ("grass", "dirt"))

    def shape(self, kind, distance, over=("grass", "dirt")):
        """Vlak uit een functie die van een canvas de afstand geeft."""
        self.shapes.append((kind, distance))
        self.stamp(distance(self.cells), kind, over)

    def stamp(self, distance, kind, over):
        self.ground[(distance < 0) & np.isin(self.ground, over)] = kind

    def hill(self, name, x, y):
        """Rotsheuvel met de achterste hoek van zijn voetafdruk op x, y. Zie hills.py."""
        x, y = self.local([(x, y)])[0]
        cells = hills.blocked(name)
        spots = [(x + i, y + j) for j, i in zip(*np.nonzero(cells))]
        if self.origin != (0, 0) and not all(self.inside(*spot) for spot in spots):
            return
        for i, j in spots:
            if self.inside(i, j):
                assert self.ground[j, i] in (*GREEN, "sand"), f"{self.name}: {name} raakt {self.ground[j, i]} op {i},{j}"
                self.ground[j, i] = "cliff"
        self.cliffs.append((name, x, y))
        self.data["scenery"].append([name, x, y])

    def field(self, x, y, w, h, kind, angle=0.0, hedged=True):
        """Akker met heggen. Wijkt vanzelf voor wegen, water en huizen."""
        x, y = self.local([(x, y)])[0]
        def shape(c):
            d = c.box(x, y, w, h, angle) + c.noise(self.seed + 3, 5.0) * 0.35
            for line, width, _ in self.roads:
                d = np.maximum(d, 1.1 + width / 2 - c.line(line))
            for line, width in self.rivers:
                d = np.maximum(d, 1.6 + width / 2 - c.line(line))
            return np.maximum(d, 1.2 - c.mask(blocked))
        blocked = self.taken.copy() | np.isin(self.ground, ("wheat", "plough", "cliff", "sand", "water", "road", "rail"))
        cells = shape(self.cells)
        self.fields.append((kind, shape, angle))
        self.stamp(cells, kind, GREEN)
        if hedged:
            self.hedge_around(cells, w, h)
        if kind == "wheat":
            for j, i in zip(*np.nonzero((cells > 0) & (cells < 1.0))):
                if self.rng.random() < 0.07 and self.can_put("stooks", i, j):
                    self.put("stooks", i, j)

    def hedge_around(self, cells, w, h):
        """Losse struiken en bomen langs de rand, met openingen."""
        gap = self.rng.uniform(0, 6.3)
        rim = [(j, i) for j, i in zip(*np.nonzero((cells > 0.15) & (cells < 1.15)))]
        if not rim:
            return
        cy, cx = np.mean(rim, axis=0)
        for j, i in rim:
            turn = (math.atan2(j - cy, i - cx) - gap) % (2 * math.pi / 3)
            if turn < 0.75 or self.rng.random() < 0.28:
                continue
            kind = f"tree_{self.rng.choice((0, 1, 3))}" if self.rng.random() < 0.09 else f"bush_{self.rng.choice((0, 1, 3, 0, 1))}"
            if self.can_put(kind, i, j, GREEN):
                self.put(kind, i, j)

    # --- Obstakels ---------------------------------------------------------

    def can_put(self, kind, x, y, allowed=GREEN, margin=0):
        w, h = FOOTPRINTS[kind]
        if x < 0 or y < 0 or x + w > self.w or y + h > self.h:
            return False
        near = self.taken[max(0, y - margin):y + h + margin, max(0, x - margin):x + w + margin]
        return not near.any() and np.isin(self.ground[y:y + h, x:x + w], allowed).all()

    def put(self, kind, x, y, allowed=GREEN):
        """In cellen van deze kaart."""
        w, h = FOOTPRINTS[kind]
        self.taken[y:y + h, x:x + w] = True
        green = kind.startswith(("tree", "bush", "hedge", "grove"))
        if not kind.startswith(("hedgehog", "barbed", "beached", "signpost", "stooks", "monument")):
            (self.greens if green else self.houses)[y:y + h, x:x + w] = True
        self.data["obstacles"].append([kind, int(x), int(y)])

    def place(self, *items, allowed=GREEN):
        """Vaste plekken, in cellen van de streek. Schuift zo nodig een paar cellen op."""
        for kind, x, y in items:
            x, y = self.local([(x, y)])[0]
            near = sorted(((dx, dy) for dx in range(-4, 5) for dy in range(-4, 5)), key=lambda d: math.hypot(*d))
            spot = next(((x + dx, y + dy) for dx, dy in near if self.can_put(kind, x + dx, y + dy, allowed)), None)
            if spot:
                self.put(kind, *spot)
            elif self.origin == (0, 0):
                self.problems.append(f"geen plaats voor {kind} op {x},{y}")

    def reserve(self, x, y, w, h):
        x, y = self.local([(x, y)])[0]
        self.taken[max(0, y):max(0, y + h), max(0, x):max(0, x + w)] = True

    def span(self, line, start, end, axis=0):
        """Welk deel van een weg tussen twee coördinaten van de streek ligt."""
        steps = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
        at = line[:, axis] + self.origin[axis]
        inside = np.nonzero((at >= start) & (at <= end))[0]
        return (steps[inside[0]] / steps[-1], steps[inside[-1]] / steps[-1]) if len(inside) else (0, 0)

    def street(self, line, kinds, start=0.0, end=1.0, gap=(1, 3), sides=(1, -1), setback=0.7, damage=0.0):
        """Huizen langs een weg, die de bocht volgen, met een pad, tuin en groen."""
        width = next(width for other, width, _ in self.roads if other is line)
        steps = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
        for side in sides:
            at, queue = steps[-1] * start + self.rng.uniform(0, 2), []
            while at < steps[-1] * end:
                n = min(int(np.searchsorted(steps, at)), len(line) - 2)
                tangent = line[n + 1] - line[n]
                tangent = tangent / max(np.linalg.norm(tangent), 1e-6)
                normal = np.array([-tangent[1], tangent[0]]) * side
                queue = queue or self.rng.sample(kinds, len(kinds))
                kind = queue[0]
                turned = abs(tangent[1]) > abs(tangent[0])
                if turned and f"{kind}_y" in FOOTPRINTS:
                    kind = f"{kind}_y"
                if self.rng.random() < damage:
                    kind = {(3, 2): "stone_ruin_1", (2, 3): "stone_ruin_1_y"}.get(FOOTPRINTS[kind], self.rng.choice(("stone_ruin_2", "stone_ruin_2_y")))
                size = np.array(FOOTPRINTS[kind])
                depth = abs(normal[0]) * size[0] + abs(normal[1]) * size[1]
                middle = line[n] + normal * (width / 2 + setback + depth / 2)
                x, y = (np.round(middle - (size - 1) / 2)).astype(int)
                if not self.can_put(kind, x, y, margin=1):
                    at += 0.7
                    continue
                self.put(kind, x, y)
                queue.pop(0)
                self.paved.add((x, y))
                self.dress(middle, normal, tangent, depth, size)
                at += abs(tangent[0]) * size[0] + abs(tangent[1]) * size[1] + self.rng.randint(*gap)

    def dress(self, middle, normal, tangent, depth, size):
        """Achtertuin: moestuin, heg en een boom."""
        back = middle + normal * (depth / 2 + 1.7)
        if self.rng.random() < 0.55:
            kind = self.rng.choice(("garden_1", "garden_2"))
            x, y = np.round(back - 0.5).astype(int)
            if self.can_put(kind, x, y):
                self.put(kind, x, y)
        for _ in range(5):
            spot = back + normal * self.rng.uniform(-0.6, 2.0) + tangent * self.rng.uniform(-3, 3)
            x, y = np.round(spot).astype(int)
            kind = self.rng.choice(("bush_0", "bush_1", "bush_2", "tree_0", "tree_3", "tree_1"))
            if self.can_put(kind, x, y):
                self.put(kind, x, y)

    def farm(self, x, y, kinds, yard=5.0):
        """Hoeve: gebouwen los om een erf, met een heg en bomen eromheen."""
        self.patch(x, y, yard, yard * 0.8, angle=self.rng.uniform(0, 3))
        x, y = self.local([(x, y)])[0]
        self.yards.append((x, y, yard))
        for kind, dx, dy in kinds:
            if self.can_put(kind, x + dx, y + dy):
                self.put(kind, x + dx, y + dy)
        for i in range(34):
            t = 2 * math.pi * i / 34
            r = yard * 1.35 + math.sin(t * 3 + x) * 0.7
            if math.sin(t * 1.5 + y) > 0.55:
                continue
            i, j = round(x + r * math.cos(t)), round(y + r * 0.85 * math.sin(t))
            kind = self.rng.choice(("bush_0", "bush_1", "bush_3", "bush_0", "tree_0", "tree_3"))
            if self.can_put(kind, i, j):
                self.put(kind, i, j)

    def forest(self, x, y, rx, ry=None, density=0.4, pines=0.4):
        """Bos met een grillige rand en struiken aan de zoom."""
        x, y = self.local([(x, y)])[0]
        d = self.cells.ellipse(x, y, rx, ry or rx) + self.cells.noise(self.seed + 11, 3.0) * 1.1
        for j, i in zip(*np.nonzero(d < 0.8)):
            chance = density if d[j, i] < -0.6 else density * 0.55
            if self.rng.random() > chance:
                continue
            kind = self.rng.choice(("tree_2", "tree_4")) if self.rng.random() < pines else self.rng.choice(("tree_0", "tree_1", "tree_3"))
            if d[j, i] > -0.4 and self.rng.random() < 0.45:
                kind = f"bush_{self.rng.randrange(4)}"
            if self.can_put(kind, i, j, ("grass",)):
                self.put(kind, i, j)
                self.wood[j, i] = d[j, i] < -0.3

    def deep_forest(self, clearings, edge=0.75, reach=None):
        """Vult alles buiten de open plekken en paden met dicht bos. Reach is een lijn van
        boven naar beneden waar het bos aan de oostkant ophoudt."""
        c = self.cells
        d = np.full(c.x.shape, -14.0)
        if reach:
            xs, ys = zip(*self.local(reach))
            d = np.maximum(d, c.x - np.interp(c.y, ys, xs) + c.noise(self.seed + 14, 4.5) * 2.2)
        for x, y, rx, ry in clearings:
            x, y = self.local([(x, y)])[0]
            d = np.maximum(d, -(c.ellipse(x, y, rx, ry) + c.noise(self.seed + 11, 3.5) * 0.9))
        for line, width, _ in self.roads:
            d = np.maximum(d, width / 2 + edge + c.noise(self.seed + 12, 2.5) * 0.35 - c.line(line))
        pines = c.noise(self.seed + 13, 9.0)
        for j in range(self.h):
            for i in range(self.w):
                if d[j, i] >= 0:
                    # Losse struiken aan de zoom, zodat de rand niet recht oogt.
                    if d[j, i] < 0.9 and self.rng.random() < 0.05 and self.can_put("bush_0", i, j, ("grass",)):
                        self.put(f"bush_{self.rng.randrange(4)}", i, j)
                    continue
                kind = f"grove_{self.rng.choice((2, 2, 5) if pines[j, i] > 0.25 else (1, 3, 4, 3, 5))}"
                if (d[j:j + 2, i:i + 2] < 0).all() and self.can_put(kind, i, j, ("grass",)):
                    self.put(kind, i, j)
                    self.wood[j:j + 2, i:i + 2] = True
                elif self.can_put("tree_0", i, j, ("grass",)):
                    self.put(f"tree_{self.rng.choice((2, 4) if pines[j, i] > 0.25 else (0, 1, 3))}", i, j)
                    self.wood[j, i] = True

    def fill_pockets(self):
        """Zet bomen op open plekken waar geen voertuig kan komen."""
        labels, _ = label(~self.blocked())
        start = self.goals()[0]
        for j, i in zip(*np.nonzero((labels > 0) & (labels != labels[start[1], start[0]]))):
            if self.can_put("tree_0", i, j):
                self.put(f"tree_{self.rng.randrange(5)}", i, j)
                self.wood[j, i] = True

    def ambush(self, name, x, y, count):
        """Verborgen groep: de boscellen het dichtst bij een plek, om en om. De extra
        soldaten en bazooka's komen er op Gemiddeld en Moeilijk bij."""
        spots = sorted((math.hypot(i - x, j - y), i, j) for j, i in zip(*np.nonzero(self.wood)) if (i + j) % 2 == 0)
        self.data["enemy"][f"ambush_{name}"] = [[int(i), int(j)] for _, i, j in spots[:count]]
        for kind, start, size in (("extra", count + 2, 4), ("rockets", count, 2)):
            self.data["enemy"][f"ambush_{kind}_{name}"] = [[int(i), int(j)] for _, i, j in spots[start:start + size]]

    def riverside(self, chance=0.16):
        """Bomen en struiken langs het water."""
        for line, width in self.rivers:
            d = self.cells.line(line) - width / 2
            for j, i in zip(*np.nonzero((d > 0.9) & (d < 2.6))):
                if self.rng.random() < chance:
                    kind = self.rng.choice(("tree_1", "bush_2", "bush_0", "tree_0"))
                    if self.can_put(kind, i, j, ("grass",)):
                        self.put(kind, i, j)

    def roadside(self, chance=0.05):
        """Losse bomen, struiken en een wegwijzer langs de wegen."""
        for line, width, kind in self.roads:
            d = self.cells.line(line) - width / 2
            for j, i in zip(*np.nonzero((d > 0.9) & (d < 1.9))):
                if self.rng.random() < chance:
                    choice = self.rng.choice(("tree_0", "tree_3", "bush_0", "bush_1", "bush_3"))
                    if self.can_put(choice, i, j, ("grass",)):
                        self.put(choice, i, j)

    def lone_trees(self, count):
        for _ in range(count * 30):
            if count == 0:
                return
            i, j = self.rng.randrange(self.w), self.rng.randrange(self.h)
            kind = self.rng.choice(("tree_0", "tree_1", "tree_2", "tree_3", "tree_4", "bush_0", "bush_2"))
            if self.can_put(kind, i, j, ("grass",)):
                self.put(kind, i, j)
                count -= 1

    def supply(self, x, y, amount):
        self.patch(x + 0.5, y + 0.5, 3.4, 3.0)
        lx, ly = self.local([(x, y)])[0]
        self.data["supplies"].append([lx, ly, amount])
        self.reserve(x - 2, y - 2, 6, 6)

    def side(self, name, yard, **groups):
        """Beginopstelling van een partij; houdt de cellen vrij."""
        groups = {key: self.local(cells) for key, cells in groups.items()}
        self.data[name] = {k: [list(c) for c in v] for k, v in groups.items()}
        if yard:
            self.data[name] = {"yard": list(self.local([yard])[0]), **self.data[name]}
            self.reserve(yard[0] - 5, yard[1] - 5, 13, 13)
        for cells in groups.values():
            for x, y in cells:
                self.taken[y:y + 1, x:x + 1] = True
        for key, cells in groups.items():
            w, h = next((size for part, size in LARGE.items() if part in key), (1, 1))
            for x, y in cells:
                self.taken[y:y + h, x:x + w] = True

    def entries(self, **places):
        self.data["entries"] = {k: list(self.local([v])[0]) for k, v in places.items()}

    # --- Controle ----------------------------------------------------------

    def blocked(self):
        result = np.isin(self.ground, WET)
        for kind, x, y in self.data["obstacles"]:
            w, h = FOOTPRINTS[kind]
            assert not result[y:y + h, x:x + w].any(), f"{self.name}: {kind} op {x},{y} overlapt"
            result[y:y + h, x:x + w] = True
        return result

    def goals(self):
        """Alles wat te voet bereikbaar moet zijn; het begin van de speler staat vooraan."""
        player = self.data["player"]
        start = (player["yard"][0] + 4, player["yard"][1] + 4) if "yard" in player else tuple(next(iter(player.values()))[0])
        goals = [start] + [(x - 1, y) for x, y, _ in self.data["supplies"]]
        for name in ("player", "enemy"):
            for key, cells in self.data[name].items():
                if key.startswith("ambush"):
                    continue  # Die staan juist tussen de bomen.
                goals += [tuple(cells)] if key == "yard" else [tuple(cell) for cell in cells]
        return goals + [tuple(cell) for cell in self.data.get("entries", {}).values()] + [tuple(cell) for cell in self.data.get("landing", [])]

    def open_up(self):
        """Haalt struiken en bomen weg die een doel insluiten."""
        plants = {(x, y): [kind, x, y] for kind, x, y in self.data["obstacles"] if kind.startswith(("bush", "tree"))}
        blocked, goals = self.blocked(), self.goals()
        cost, queue, origin = {goals[0]: 0}, [(0, goals[0])], {}
        while queue:
            total, cell = heapq.heappop(queue)
            if total > cost[cell]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                near = (cell[0] + dx, cell[1] + dy)
                if not (0 <= near[0] < self.w and 0 <= near[1] < self.h) or (blocked[near[1], near[0]] and near not in plants):
                    continue
                price = total + (60 if near in plants else 1)
                if price < cost.get(near, 1e9):
                    cost[near], origin[near] = price, cell
                    heapq.heappush(queue, (price, near))
        for goal in goals:
            assert goal in cost, f"{self.name}: {goal} is onbereikbaar"
            while goal in origin:
                if goal in plants:
                    self.data["obstacles"].remove(plants.pop(goal))
                    self.greens[goal[1], goal[0]] = False
                goal = origin[goal]

    # --- Uitvoer -----------------------------------------------------------

    def paint(self):
        """Grondverf op zes pixels per cel. Zie terrain.gdshader voor de kanalen."""
        c, far = self.fine, np.full(self.fine.x.shape, 14.0)
        layers = {k: far.copy() for k in ("dirt", "road", "water", "cliff", "wheat", "plough", "sand", "cobble", "path", "slabs", "concrete")}
        lane, angle, nearest = far.copy(), np.zeros(far.shape), far.copy()
        for kind, distance in self.shapes:
            layers[kind] = np.minimum(layers[kind], distance(c))
        for line, width, kind in self.roads:
            d = c.line(line)
            layers[kind] = np.minimum(layers[kind], d - width / 2)
            if kind == "road":
                lane = np.minimum(lane, d)
        for line, width in self.rivers:
            layers["water"] = np.minimum(layers["water"], c.line(line) - width / 2)
        for ford in self.fords:
            # Een laagje water dat hier en daar droogvalt, precies rond de grens van de oever.
            shallow = 0.02 + c.noise(self.seed + 18, 1.1) * 0.09
            # Naar de randen toe wordt het geleidelijk dieper.
            layers["water"] = np.maximum(layers["water"], shallow - np.clip(ford(c) + 0.7, 0, None) * 0.55)
        for name, x, y in self.cliffs:
            layers["cliff"] = np.minimum(layers["cliff"], hills.distance(name, c.x - x + 0.5, c.y - y + 0.5)[0] + 0.2)
        for kind, distance, turn in self.fields:
            d = distance(c)
            layers[kind] = np.minimum(layers[kind], d)
            angle = np.where(d < nearest, turn % math.pi, angle)
            nearest = np.minimum(nearest, d)
        # Paadjes naar de deur en kale grond rond elk gebouw binden alles aan elkaar.
        self.paint_paths(layers)
        layers["dirt"] = np.minimum(layers["dirt"], c.mask(self.houses) - 0.42 + c.noise(9, 1.7) * 0.3)
        shade = np.clip(1 - c.mask(self.greens) / 1.7, 0, 1) * 0.85
        shade = np.maximum(shade, np.clip(1 - c.mask(self.houses) / 0.9, 0, 1) * 0.6)
        floor = cover(c.mask(self.wood) - 0.7 + c.noise(21, 2.2) * 0.5, 2.0)
        PAINT.mkdir(parents=True, exist_ok=True)
        save(PAINT / f"{self.name}_a.png", cover(layers["dirt"]), cover(layers["road"]), cover(layers["water"], 1.5), cover(layers["cliff"]))
        save(PAINT / f"{self.name}_b.png", cover(layers["wheat"]), cover(layers["plough"]), cover(layers["sand"], 1.5), cover(layers["cobble"]))
        save(PAINT / f"{self.name}_c.png", np.clip(lane / 4, 0, 1), angle / math.pi, shade, floor)
        path = cover(layers["path"], 0.5)
        channels = [path, cover(layers["slabs"]), self.surf(layers)]
        concrete = cover(layers["concrete"], 0.7)
        if concrete.any():
            # Op beton staat rood voor witte verf. Alfa is omgekeerd: kaarten zonder beton hebben er geen.
            marks = np.full(path.shape, 14.0)
            for x, y, w, h in self.marks:
                marks = np.minimum(marks, c.box(x, y, w, h))
            channels = [np.where(concrete > 0.5, cover(marks, 0.3), path), *channels[1:], 1 - concrete * 0.9]
        save(PAINT / f"{self.name}_d.png", *channels)

    def surf(self, layers):
        """Afstand tot de vloedlijn, van 6 cellen op het droge (0) tot 6 cellen in zee (1)."""
        water = layers["water"] < 0
        sand = (layers["sand"] < 0) & ~water
        if not sand.any() or not water.any():
            return np.zeros(water.shape)
        reach = np.where(water, distance_transform_edt(~sand), -distance_transform_edt(~water)) / self.fine.pixels
        return np.clip(gaussian_filter(reach, 1.5) / 12 + 0.5, 0, 1)

    def paint_paths(self, layers):
        """Van elk erf een karrenspoor en van elke voordeur een paadje naar de weg."""
        c = self.fine
        walls, plants = c.mask(self.houses), c.mask(self.greens)
        price = 1 + 40 * (walls < 0.12) + 6 * np.clip(0.5 - plants, 0, 0.5) + 3 * (np.minimum(layers["wheat"], layers["plough"]) < 0.3)
        price += 1000 * (np.minimum(layers["water"], layers["cliff"]) < 0.3)
        price += 1000 * (c.mask(self.ground == "rail") < 0.2)
        roads = np.minimum(layers["road"], layers["cobble"])
        for line, width, kind in self.roads:
            if kind == "dirt":
                roads = np.minimum(roads, c.line(line) - width / 2)
        finder = PathFinder(c, roads, price)
        for x, y, yard in self.yards:
            line = finder.find([((x, y), (x, y))], 26)
            if line is not None:
                self.tread(layers, finder, line, 1.3)
        # Een erf telt als weg; de aarde rond een voorraadpunt of basis niet.
        for x, y, yard in self.yards:
            finder.goal = np.minimum(finder.goal, c.ellipse(x, y, yard * 0.9, yard * 0.7)[::STEP, ::STEP])
        for kind, x, y in self.data["obstacles"]:
            starts = doors(kind, x, y, FOOTPRINTS[kind])
            # In een rij huizen heeft elke bewoner een eigen deur; anders telt de gunstigste.
            for choice in [[start] for start in starts] if kind.startswith("rowhouses") else [starts]:
                line = finder.find(choice, 14)
                if line is not None:
                    self.tread(layers, finder, line, 0.52, (x, y) in self.paved)

    def tread(self, layers, finder, line, width, is_paved=False):
        c = self.fine
        away = c.line(line)
        if width > 1:
            layers["dirt"] = np.minimum(layers["dirt"], away - width / 2 + c.noise(5, 2.0) * 0.12)
        else:
            # Tot aan de berm van de weg.
            edge = np.maximum(away - width / 2 + c.noise(5, 1.5) * 0.05, -layers["road"] - 0.1)
            layers["path"] = np.minimum(layers["path"], edge)
            if is_paved:
                layers["slabs"] = np.minimum(layers["slabs"], away - width)
        finder.goal = np.minimum(finder.goal, away[::STEP, ::STEP] - width / 2)

    def rows(self):
        """Terrein als zo min mogelijk rechthoeken."""
        result, open_runs = [], {}
        for j in range(self.h + 1):
            runs, i = {}, 0
            while j < self.h and i < self.w:
                k = i
                while k < self.w and self.ground[j, k] == self.ground[j, i]:
                    k += 1
                if self.ground[j, i] != "grass":
                    runs[(self.ground[j, i], i, k - i)] = open_runs.get((self.ground[j, i], i, k - i), j)
                i = k
            for (kind, x, w), top in open_runs.items():
                if (kind, x, w) not in runs:
                    result.append([kind, x, top, w, j - top])
            open_runs = runs
        return result

    def write(self):
        if self.problems:
            raise SystemExit(f"{self.name}: " + "; ".join(self.problems))
        self.data["terrain"] = self.rows()
        self.open_up()
        self.paint()
        if self.relief:
            self.shape_land()
        lines = []
        for key, value in self.data.items():
            if isinstance(value, list) and value and isinstance(value[0], list):
                rows = ",\n".join("    " + ", ".join(json.dumps(v) for v in value[i:i + 6]) for i in range(0, len(value), 6))
                lines.append(f'  "{key}": [\n{rows}\n  ]')
            else:
                lines.append(f'  "{key}": {json.dumps(value)}')
        (OUTPUT / f"{self.name}.json").write_text("{\n" + ",\n".join(lines) + "\n}\n")
        print(self.name, f"{self.w}x{self.h}", len(self.data["obstacles"]), "obstakels")

    def shape_land(self):
        """Maakt het land vlak onder wegen, gebouwen en water, en schrijft de hoogte weg."""
        relief = self.relief
        for line, width, _ in self.roads:
            relief.road(line, width)
        for kind, x, y in self.data["obstacles"]:
            w, h = FOOTPRINTS[kind]
            if max(w, h) > 1:
                relief.level(x, y, w, h)
        for x, y, _ in self.data["supplies"]:
            relief.level(x - 1, y - 1, 4, 4)
        for name in ("player", "enemy"):
            side = self.data[name]
            relief.level(side["yard"][0] - 5, side["yard"][1] - 5, 13, 13)
            for key in ("guns", "posts"):
                for x, y in side.get(key, []):
                    relief.level(x, y, 1, 1)
        for i, j in zip(*np.nonzero(self.ground.T == "water")):
            relief.level(i, j, 1, 1)
        relief.build()
        relief.write(PAINT, self.name)

    def preview(self, folder):
        from PIL import Image, ImageDraw
        c = 9
        colors = {"grass": (88, 104, 48), "dirt": (126, 100, 68), "road": (150, 130, 100), "water": (50, 90, 105), "cliff": (140, 135, 120),
                  "bridge": (120, 85, 55), "wheat": (205, 175, 85), "plough": (96, 68, 44), "sand": (214, 194, 148), "rail": (60, 56, 60)}
        image = Image.new("RGB", (self.w * c, self.h * c))
        draw = ImageDraw.Draw(image)
        for j in range(self.h):
            for i in range(self.w):
                draw.rectangle((i * c, j * c, i * c + c - 1, j * c + c - 1), fill=colors[self.ground[j, i]])
        for kind, x, y in self.data["obstacles"]:
            w, h = FOOTPRINTS[kind]
            color = (30, 60, 25) if kind[:4] in ("tree", "bush", "hedg", "grov") else (190, 60, 45) if w * h >= 4 and "garden" not in kind else (150, 60, 120)
            draw.rectangle((x * c, y * c, (x + w) * c - 2, (y + h) * c - 2), fill=color)
        for x, y, _ in self.data["supplies"]:
            draw.rectangle((x * c, y * c, (x + 2) * c, (y + 2) * c), fill=(255, 220, 60), outline=(0, 0, 0))
        for name, color in (("player", (90, 255, 90)), ("enemy", (255, 40, 30))):
            for key, cells in self.data[name].items():
                for x, y in ([cells] if key == "yard" else cells):
                    s = 3 if key == "yard" else 1
                    draw.rectangle((x * c, y * c, (x + s) * c, (y + s) * c), fill=color, outline=(0, 0, 0))
        image.save(Path(folder) / f"{self.name}.png")


NORMAN = ["stone_house_1", "stone_house_2", "stone_house_3", "half_timbered_1", "half_timbered_2", "stone_barn", "stone_farm_1", "stone_farm_2", "stone_house_1"]
NORMAN_FARM = {1: (("stone_farm_1", -2, -4), ("stone_barn_y", 4, -1), ("dovecote", -5, -2), ("hayrick", -4, 2), ("well", 0, 0), ("cart", 0, 2)),
               2: (("stone_farm_2", -1, -4), ("stone_barn", 1, 3), ("stone_house_2_y", 4, -2), ("hayrick", -5, 0), ("well", -1, 0), ("cart_y", -2, 2))}


def coast_x(y):
    """Kustlijn van Normandië: x waar het water ophoudt."""
    return 11 + 2 * np.sin(y * 0.13) + 0.7 * np.sin(y * 0.41 + 1)


def coast_region(m, bluffs=(("bluff_1", 0), ("bluff_2", 36), ("bluff_3", 57))):
    """Het gebied van missie 1: strand, doorgangen in de kliffen en Saint-Clair."""
    m.shape("sand", lambda c: np.maximum(coast_x(c.y) - 3 - c.x, c.x - 23.4 + c.noise(4, 4.0) * 0.8))
    m.patch(24, 30, 5.5, 6.5, "sand")
    m.patch(23.5, 54.5, 4.5, 3.6, "sand")
    m.shape("water", lambda c: c.x - coast_x(c.y) + 0.5, over=("grass", "sand"))
    for name, y in bluffs:
        m.hill(name, 20, y)
    m.patch(29, 30, 3.4)
    m.patch(50, 31, 7.5, 6)


def shore(m, y):
    """Eerste landcel vanaf zee."""
    return [next(x for x in range(m.w) if m.ground[y, x] != "water"), y]


def saint_clair(m, main, cross):
    m.place(("norman_church", 45, 26), ("signpost", 53, 33), ("cart", 47, 34), ("well", 48, 29))
    m.street(main, NORMAN, *m.span(main, 38, 62), gap=(1, 2))
    m.street(cross, NORMAN, *m.span(cross, 20, 41, axis=1), gap=(1, 3))


def beach_props(m):
    for y in range(4, m.h - 3, 5):
        if not 26 <= y <= 37:
            x = shore(m, y)[0]
            for dx, dy in ((1, 0), (4, 2)):
                if m.can_put("hedgehog", x + dx, y + dy, ("sand",)):
                    m.put("hedgehog", x + dx, y + dy)
    m.place(*(("barbed_wire_y", x, y) for x, y in ((20, 9), (19, 15), (20, 20), (20, 38), (19, 43), (20, 48))),
            ("beached_boat_y", 16, 61), ("beached_boat", 15, 68), allowed=("sand",))


def beach():
    """Missie 1: landing, opmars naar Saint-Clair en de commandopost verder naar het oosten."""
    m = Map("beach", (104, 91), 61)
    # Bluff_3 loopt door tot de zuidrand van de kaart.
    coast_region(m, (("bluff_1", 0), ("bluff_2", 36), ("bluff_2", 57), ("bluff_3", 74)))
    main = m.road([(24, 30.5), (32, 29.5), (41, 31.5), (50, 31), (58, 29.5), (66, 32), (75, 31), (84, 33), (92, 32), (108, 34)])
    cross = m.road([(53, -4), (49, 9), (52, 20), (50.5, 31), (53, 42), (50, 54), (52, 65), (49, 78), (51, 94)])
    # Noordelijke weg: om Saint-Clair heen, langs de mortieren naar de commandopost.
    m.road([(49.5, 12), (58, 13), (66, 11), (75, 14), (83, 18), (87, 25), (88, 32.5)], 1.8, "dirt")
    south = m.road([(52, 66), (61, 69), (71, 67), (80, 70), (88, 64), (91, 53), (89, 42), (90, 32.5)], 1.8, "dirt")
    m.road([(32, 29.5), (34, 23), (38, 16), (43, 13), (49.5, 12)], 1.6, "dirt")
    m.road([(25, 55), (33, 56), (41, 53), (50, 54)], 1.6, "dirt")
    m.patch(73, 9, 6, 4)
    m.patch(92, 31, 7.5, 6)
    m.hill("hill_2", 84, 6)
    m.hill("hill_1", 70, 45)
    m.hill("hill_5", 34, 78)
    m.data["landing"] = [shore(m, y) for y in (28, 31, 34)]
    m.data["reinforcement"] = shore(m, 37)
    m.entries(east=(102, 33), paratroopers=(83, 74))
    m.side("player", None, start=[(shore(m, 31)[0] + 2, 31)])
    m.side("enemy", None, beach=[(16, 12), (18, 14), (17, 17), (17, 46), (18, 49), (16, 51), (18, 54)],
           exit_bunkers=[(26, 26)], exit_posts=[(26, 34)], exit_soldiers=[(28, 28), (29, 33), (30, 30), (28, 35)],
           patrol=[(37, 30), (38, 31), (37, 32)], patrol_scouts=[(39, 30)],
           village_posts=[(43, 33), (54, 36)], village_guns=[(54, 28)],
           village_soldiers=[(46, 30), (47, 31), (49, 32), (52, 32), (55, 31), (50, 25), (46, 36), (57, 33)], village_scouts=[(54, 32)],
           farm_soldiers=[(38, 13), (41, 11), (43, 14), (59, 65), (61, 63), (58, 67)],
           counter=[(60, 30), (61, 31), (60, 32), (61, 29), (62, 30)], counter_scouts=[(63, 31)],
           mortars=[(72, 8), (74, 8), (76, 9)], mortar_posts=[(68, 13)], mortar_soldiers=[(70, 10), (73, 12), (77, 12), (71, 13)],
           siege_posts=[(78, 67)], siege_soldiers=[(76, 70), (77, 72), (78, 76), (88, 69), (89, 72), (82, 80)],
           east_bunkers=[(88, 29)], east_posts=[(87, 36), (90, 25)], east_guns=[(94, 28)],
           east_soldiers=[(85, 31), (85, 34), (89, 34), (91, 29), (93, 33), (87, 27)], east_scouts=[(94, 35)],
           hard=[(20, 31), (31, 32), (47, 29), (50, 34), (57, 31), (40, 14), (62, 65), (74, 11), (80, 66), (86, 32), (92, 35)])
    m.reserve(26, 24, 7, 14)
    m.reserve(80, 72, 7, 5)
    beach_props(m)
    m.farm(40, 11, NORMAN_FARM[1])
    m.farm(60, 64, NORMAN_FARM[2])
    # Hier zitten de parachutisten.
    m.farm(83, 73, (("stone_farm_1", -2, -4), ("stone_barn_y", 5, -1), ("dovecote", -6, -2), ("well", 4, 3)), 6.0)
    m.farm(44, 84, NORMAN_FARM[1])
    saint_clair(m, main, cross)
    m.street(main, NORMAN, *m.span(main, 72, 84), gap=(2, 4))
    m.street(south, NORMAN, *m.span(south, 40, 56, axis=1), gap=(3, 6))
    m.place(("tent", 95, 25), ("tent", 97, 28), ("tent_y", 97, 36), ("signpost", 86, 30))
    for x, y, w, h, kind, a in ((36, 21.5, 11, 6, "wheat", 0.15), (59, 7, 12, 8, "plough", -0.2), (60, 20, 11, 9, "wheat", 0.1), (38, 41, 13, 8, "wheat", -0.18),
                                (61, 41, 11, 9, "plough", 0.25), (60, 55, 14, 8, "wheat", -0.1), (39, 62, 13, 9, "plough", 0.2), (62, 77, 14, 9, "wheat", 0.08),
                                (76, 23, 11, 9, "wheat", -0.12), (80, 42, 11, 10, "wheat", 0.15), (99, 44, 10, 12, "plough", 0.1), (78, 57, 14, 9, "plough", -0.12),
                                (98, 62, 11, 13, "wheat", 0.1), (97, 14, 12, 9, "wheat", -0.15), (73, 85, 13, 8, "plough", 0.1), (97, 82, 11, 11, "plough", -0.1)):
        m.field(x, y, w, h, kind, a)
    for x, y, rx, ry in ((30, 5, 5, 4), (29, 19, 3, 4), (47, 3, 3, 3), (30, 46, 4, 5), (33, 68, 5, 5), (31, 87, 4, 4), (66, 26, 3, 3), (67, 37, 3, 3), (74, 3, 8, 3), (90, 3, 8, 3),
                         (101, 25, 4, 5), (100, 53, 4, 4), (57, 86, 5, 4), (86, 86, 5, 4), (100, 72, 4, 3), (69, 61, 4, 3), (43, 75, 4, 3)):
        m.forest(x, y, rx, ry)
    m.roadside()
    m.lone_trees(40)
    return m


def bridgehead():
    """Missie 2: eerste basis achter het strand, vijandelijke basis ver landinwaarts. Extra: de
    post bij de zuidelijke brug en een brandstofopslag in het zuidoosten."""
    m = Map("bridgehead", (150, 96), 62)
    coast_region(m, (("bluff_1", 0), ("bluff_2", 36), ("bluff_2", 57), ("bluff_3", 79)))
    m.patch(36, 63, 8, 6.5)
    m.patch(132, 14, 9, 7)
    m.patch(116, 76.5, 5.5, 3.6)
    main = m.road([(24, 30.5), (33, 29.5), (42, 31.5), (50, 31), (59, 33), (67, 30.5), (71, 30.5), (80, 30.5), (87, 28.5), (94, 32), (104, 30), (116, 33.5), (126, 31), (138, 33), (154, 30)])
    cross = m.road([(53, -4), (49, 9), (52, 20), (50.5, 31), (53, 42), (49, 51), (51, 58), (55, 67), (52, 80), (54, 100)])
    south = m.road([(42, 60), (46, 59), (51, 58), (60, 59.5), (65, 56.5), (68, 56.5), (77, 56.5), (84, 54), (92, 57), (102, 55), (114, 58), (125, 56), (138, 59), (154, 57)])
    east = m.road([(89, -4), (87, 9), (90, 21), (91, 31), (88, 43), (92, 57), (96, 68), (93, 81), (96, 100)])
    far = m.road([(118, -4), (120, 9), (123, 20), (122, 32), (125, 44), (122, 57), (125, 69), (122, 79), (125, 100)])
    low = m.road([(93, 81), (103, 78), (113, 81), (122, 79), (134, 82), (154, 79)], 1.8, "dirt")
    m.road([(122, 15), (129, 17)], 1.8, "dirt")
    m.road([(24, 84), (33, 82), (43, 84), (52, 81)], 1.6, "dirt")
    m.river([(77, -5), (73, 9), (76, 19), (75.5, 26), (75.5, 35), (78, 43), (72.5, 51), (72.5, 62), (77, 70), (75, 80), (79, 89), (77, 101)])
    m.bridge(74, 30)
    m.bridge(71, 56)
    for x, y, amount in ((28, 69, 25000), (67, 43, 20000), (142, 8, 25000), (104, 47, 20000), (68, 11, 20000), (138, 49, 20000)):
        m.supply(x, y, amount)
    for kind, x, y in (("hill_5", 80, 36), ("hill_3", 80, 11), ("hill_1", 97, 36), ("hill_5", 59, 70), ("hill_4", 104, 18), ("hill_2", 130, 38), ("hill_6", 110, 66), ("hill_1", 135, 63), ("hill_5", 34, 89)):
        m.hill(kind, x, y)
    m.side("player", (35, 62), riflemen=[(42, 61), (43, 61), (42, 62), (43, 62), (42, 63), (43, 63)], bazookas=[(42, 64), (43, 64)], greyhounds=[(45, 60)])
    m.side("enemy", (131, 12), posts=[(81, 28), (80, 54), (112, 76)], fuel_dumps=[(115, 75)],
           soldiers=[(82, 31), (81, 33), (82, 57), (81, 58), (83, 53), (66, 13), (69, 8), (102, 46), (106, 50), (128, 20), (130, 21), (136, 48), (141, 52)],
           fuel_soldiers=[(111, 79), (113, 79), (118, 79), (120, 77), (109, 77)], patrol=[(97, 14), (99, 16)], scouts=[(126, 22)])
    beach_props(m)
    saint_clair(m, main, cross)
    m.farm(40, 11, NORMAN_FARM[1])
    m.farm(85, 65, NORMAN_FARM[2])
    m.farm(103, 66, NORMAN_FARM[1])
    m.farm(98, 11, NORMAN_FARM[2])
    m.farm(62, 88, NORMAN_FARM[1])
    m.farm(134, 90, NORMAN_FARM[2])
    m.street(main, NORMAN, *m.span(main, 82, 102))
    m.street(main, NORMAN, *m.span(main, 112, 136), gap=(2, 5))
    m.street(south, NORMAN, *m.span(south, 83, 102), gap=(1, 4))
    m.street(south, NORMAN, *m.span(south, 116, 132), gap=(2, 4))
    m.street(east, NORMAN, *m.span(east, 24, 40, axis=1), gap=(2, 4))
    m.street(far, NORMAN, *m.span(far, 44, 66, axis=1), gap=(3, 6))
    for x, y, w, h, kind, a in ((36, 21.5, 11, 6, "wheat", 0.15), (59, 8, 11, 9, "plough", -0.2), (60, 20, 11, 9, "wheat", 0.1), (38, 41, 13, 8, "wheat", -0.18),
                                (61, 47, 10, 9, "plough", 0.25), (39, 51, 11, 7, "plough", 0.2), (63, 66, 9, 9, "wheat", -0.15), (83, 47, 9, 8, "wheat", 0.1),
                                (111, 45, 10, 9, "plough", -0.2), (81, 5, 8, 9, "plough", 0.1), (112, 24, 10, 9, "wheat", -0.15), (112, 9, 9, 10, "plough", 0.1),
                                (65, 79, 12, 8, "plough", 0.12), (42, 76, 11, 7, "wheat", -0.1), (84, 87, 10, 9, "wheat", 0.1), (106, 89, 14, 9, "wheat", -0.1),
                                (136, 26, 12, 7, "wheat", 0.1), (143, 41, 10, 9, "plough", 0.12), (133, 71, 11, 9, "wheat", -0.12), (147, 88, 10, 10, "plough", 0.1),
                                (115, 39, 9, 7, "wheat", 0.1), (147, 71, 8, 9, "wheat", 0.1), (84, 75, 9, 8, "plough", -0.1)):
        m.field(x, y, w, h, kind, a)
    for x, y, rx, ry in ((30, 5, 5, 4), (29, 19, 3, 4), (46, 4, 3, 4), (30, 45, 4, 4), (47, 70, 4, 3), (67, 36, 4, 3), (82, 23, 4, 4), (62, 2, 5, 3), (105, 4, 5, 4), (99, 23, 4, 4),
                         (117, 50, 3, 4), (131, 51, 3, 4), (146, 22, 4, 5), (147, 35, 4, 3), (99, 73, 3, 3), (116, 70, 4, 3), (107, 73, 3, 2), (120, 87, 3, 4), (74, 92, 4, 3), (44, 93, 5, 3), (31, 77, 4, 3), (142, 78, 3, 3), (146, 52, 4, 3), (95, 90, 3, 4)):
        m.forest(x, y, rx, ry)
    m.riverside()
    m.roadside()
    m.lone_trees(50)
    return m


def village_region(m, supplies):
    """Sainte-Marguerite: kronkelende wegen die op het plein samenkomen, een rivier in het oosten,
    een kruispunt met een gehucht in het noorden en hoeves aan de overkant van het water."""
    m.patch(34, 49, 8.5, 7)
    m.patch(15, 73, 9, 7.5)
    west = m.road([(-4, 47), (9, 43), (20, 46), (31, 43.5), (42, 45.5), (52, 43), (63, 45)])
    east = m.road([(63, 45), (73, 47), (81, 44.5), (86, 44.5), (96, 44.5), (103, 42), (112, 44), (122, 43.5), (134, 46), (150, 44)])
    north = m.road([(61, -36), (58, -24), (62, -13.5), (60, -3), (64, 9), (59, 20), (64, 31), (63, 45)])
    south = m.road([(63, 45), (60, 55), (64, 65), (61, 75), (64, 85), (60, 96)])
    low = m.road([(-4, 72), (8, 77), (24, 75), (36, 77), (49, 73), (61, 75), (73, 77), (82, 74.5), (87, 74.5), (97, 74.5), (109, 77.5), (121, 75), (134, 78), (150, 75)])
    high = m.road([(-6, -11), (9, -15), (21, -12), (36, -15), (50, -12), (62, -13.5), (74, -15), (81, -13.5), (91, -13.5), (103, -15), (113, -10), (119, -2)])
    m.road([(119, -2), (124, 9), (118, 21), (123, 33), (122, 43.5), (118, 58), (121, 75), (118, 98)], 1.8, "dirt")
    m.road([(21, -12), (24, 2), (21, 14), (18, 27), (21, 38), (20, 46)], 1.8, "dirt")
    m.road([(23, 75), (21, 66), (25, 56), (31, 49), (33, 44)], 1.8, "dirt")
    m.patch(63.5, 45, 7.5, 6, "cobble", 0.3)
    m.river([(82, -36), (87, -25), (85.5, -18), (85.5, -9), (89, 0), (92, 9), (88, 22), (91, 32), (91.5, 38), (91.5, 51), (88, 61), (91.5, 69), (91.5, 80), (94, 96)])
    if m.origin[1] < -20:
        m.bridge(84, -14)
    m.bridge(90, 44)
    m.bridge(90, 74)
    for kind, x, y in (("hill_1", 36, 21), ("hill_3", 43, 60), ("hill_2", 69, 80), ("hill_4", 76, 8), ("hill_5", 7, 33), ("hill_2", 34, -27), ("hill_1", 104, 28), ("hill_4", 131, 58), ("hill_3", 128, -20), ("hill_6", 104, 52)):
        m.hill(kind, x, y)
    for (x, y), amount in zip(((8, 80), (30, 55), (23, 27), (77, 65), (99, 13), (44, -21), (131, 32), (108, 66)), supplies):
        inside = 2 <= x - m.origin[0] < m.w - 4 and 2 <= y - m.origin[1] < m.h - 4
        if inside and amount:
            m.supply(x, y, amount)
    return west, east, north, south, low, high


def village_life(m, roads, damage=0.0):
    west, east, north, south, low, high = roads
    m.reserve(58, 41, 4, 9)
    m.reserve(62, 40, 7, 4)
    m.reserve(64, 46, 5, 5)
    m.place(("norman_church", 56, 36))
    m.place(("monument", 63, 44), ("signpost", 57, 47), allowed=("grass", "dirt", "road"))
    for road, a, b, axis in ((west, 44, 58, 0), (east, 69, 87, 0), (north, 20, 40, 1), (south, 50, 70, 1)):
        m.street(road, NORMAN, *m.span(road, a, b, axis), gap=(1, 2), damage=damage)
    m.street(low, NORMAN, *m.span(low, 40, 58), gap=(3, 6), damage=damage / 2)
    m.street(high, NORMAN, *m.span(high, 46, 78), gap=(2, 4))
    m.street(east, NORMAN, *m.span(east, 100, 116), gap=(2, 5), damage=damage / 2)
    m.street(low, NORMAN, *m.span(low, 104, 126), gap=(4, 7))
    m.farm(38, 66, NORMAN_FARM[1])
    m.farm(79, 27, NORMAN_FARM[2])
    m.farm(12, 17, NORMAN_FARM[2])
    m.farm(53, 82, NORMAN_FARM[1])
    # Hier wacht het verzet.
    m.farm(131, 13, NORMAN_FARM[1], 5.5)
    m.farm(10, -22, NORMAN_FARM[1])
    m.farm(134, 86, NORMAN_FARM[2])
    m.farm(110, 88, NORMAN_FARM[1])
    for x, y, w, h, kind, a in ((46, 33, 12, 10, "wheat", 0.15), (30, 35, 11, 10, "plough", -0.2), (45, 53, 10, 9, "wheat", 0.2), (53, 66, 9, 10, "plough", -0.1),
                                (77, 70, 11, 6, "wheat", 0.1), (80, 58, 12, 8, "plough", -0.15), (10, 57, 14, 9, "wheat", 0.12), (47, 12, 14, 10, "plough", 0.2),
                                (30, 13, 13, 12, "wheat", -0.12), (72, 13, 10, 10, "wheat", 0.1), (32, 84, 15, 10, "wheat", 0.1), (100, 31, 9, 14, "plough", 0.12),
                                (99, 60, 9, 14, "wheat", -0.1), (72, 87, 9, 8, "plough", 0), (17, 38, 10, 6, "plough", 0.1),
                                (8, -4, 12, 9, "wheat", 0.1), (34, -5, 13, 9, "wheat", -0.1), (48, -2, 10, 9, "plough", 0.15), (74, -4, 12, 9, "wheat", 0.12), (74, -23, 12, 8, "plough", -0.1), (22, -21, 9, 9, "plough", 0.1),
                                (102, -5, 13, 9, "wheat", 0.1), (100, -23, 13, 8, "wheat", -0.12), (116, -20, 11, 10, "plough", 0.1), (134, -4, 13, 11, "wheat", 0.1), (110, 14, 9, 10, "plough", 0.1), (133, 22, 11, 7, "wheat", 0.1),
                                (113, 35, 11, 7, "wheat", -0.1), (134, 38, 13, 8, "plough", 0.1), (111, 54, 10, 10, "plough", 0.12), (128, 67, 12, 8, "wheat", 0.1), (134, 53, 9, 7, "wheat", -0.1), (127, 85, 8, 8, "plough", 0.1)):
        m.field(x, y, w, h, kind, a)
    for x, y, rx, ry in ((4, 5, 5, 5), (18, 5, 5, 4), (38, 3, 4, 3), (54, 23, 4, 4), (71, 21, 4, 3), (84, 19, 4, 5), (102, 23, 3, 4), (4, 28, 5, 4), (28, 67, 4, 4),
                         (45, 88, 4, 4), (83, 87, 5, 5), (101, 86, 6, 5), (101, 4, 5, 4), (82, 3, 5, 3), (17, 89, 5, 3), (85, 36, 3, 4), (72, 33, 3, 3),
                         (3, -23, 4, 4), (30, -23, 4, 4), (46, -26, 6, 3), (68, -24, 4, 3), (94, -20, 4, 6), (110, -25, 6, 3), (140, -16, 4, 7), (124, -9, 3, 3), (96, 3, 4, 4), (112, 3, 4, 4), (141, 10, 4, 6),
                         (104, 36, 4, 3), (128, 27, 3, 3), (141, 30, 4, 4), (99, 53, 3, 4), (139, 62, 5, 5), (112, 68, 3, 2), (99, 67, 3, 3), (140, 72, 4, 3), (127, 48, 4, 2), (103, 85, 4, 4), (10, 6, 4, 3)):
        m.forest(x, y, rx, ry)
    m.riverside()
    m.roadside()
    m.lone_trees(m.w * m.h // 290)


def sainte_marguerite():
    """Missie 3: basis in het zuidwesten, zwaar verdedigd dorp. In het noorden het kruispunt waar
    verse troepen langskomen, in het oosten een hoeve met het verzet."""
    m = Map("sainte_marguerite", (144, 120), 63, (0, -28))
    roads = village_region(m, (45000, 40000, 35000, 35000, 40000, 35000, 35000, 0))
    m.entries(north=(59, -26), west=(1, 45), northwest=(22, -26), resistance=(130, 15))
    m.side("player", (14, 72), riflemen=[(21, 69), (22, 69), (23, 69), (21, 70), (22, 70), (23, 70)], bazookas=[(21, 71), (22, 71), (23, 71)],
           greyhounds=[(24, 76)], stuarts=[(26, 73), (26, 77)])
    m.side("enemy", None,
           west_bunkers=[(45, 41), (45, 48)], west_posts=[(43, 43)], west_guns=[(47, 42), (44, 50), (51, 46)], south_posts=[(60, 67)],
           south_bunkers=[(66, 62)], south_guns=[(65, 66), (62, 59)],
           bunkers=[(66, 41), (59, 49)], posts=[(65, 34), (58, 42), (72, 44), (65, 53)], guns=[(60, 41), (67, 48), (61, 35), (57, 45), (65, 39)],
           panzers=[(61, 47), (65, 45), (61, 57), (54, 43), (63, 42), (49, 44)], scouts=[(56, 44), (72, 47), (62, 33)],
           mortars=[(55, 45), (63, 56), (69, 46), (63, 38), (59, 43), (53, 45)],
           soldiers=[(44, 45), (46, 45), (47, 46), (43, 50), (50, 43), (52, 43), (62, 64), (63, 65), (64, 64), (60, 60), (59, 44), (60, 48), (64, 43),
                     (66, 47), (63, 50), (62, 40), (70, 46), (75, 46), (62, 29), (61, 27), (78, 46), (58, 55), (48, 45), (51, 44), (61, 61), (62, 58), (60, 46), (66, 43), (67, 45), (62, 52)],
           crossroads_posts=[(65, -17)], crossroads_soldiers=[(60, -17), (57, -11), (64, -10), (67, -12), (60, -9)], crossroads_scouts=[(56, -15)],
           farm_soldiers=[(125, 12), (126, 16), (129, 19), (121, 8)],
           supply_posts=[(33, 53)], supply_soldiers=[(28, 58), (32, 58), (29, 53), (26, 29), (22, 30), (27, 26)],
           hard=[(47, 44), (55, 43), (60, 54), (65, 47), (61, 43), (74, 47), (62, 62), (45, 52)])
    village_life(m, roads)
    # Rond de hoeve van het verzet; hier zit de vijand in (VillageScenario.GUARD_HOUSES).
    m.place(("stone_house_1", 122, 12), ("stone_house_3", 124, 19), ("stone_house_2", 131, 21))
    return m


def last_stand():
    """Missie 4: het midden van hetzelfde dorp, gehavend en van de speler. De vijand komt van alle kanten."""
    m = Map("last_stand", (112, 100), 63, (6, -6))
    roads = village_region(m, (0, 20000, 20000, 20000, 0, 0, 0, 20000))
    m.entries(north=(61, -4), east=(116, 44), southeast=(116, 76), south=(62, 92), northwest=(23, -4), west=(8, 44))
    m.side("player", (32, 47), power=[(38, 48), (38, 51)], depots=[(32, 51)], barracks=[(35, 51)], ammunition=[(28, 48)], posts=[(64, 35), (74, 44)], guns=[(73, 48)],
           riflemen=[(60, 42), (61, 42), (64, 42), (65, 42), (67, 44), (67, 45), (66, 47), (60, 47)], bazookas=[(64, 41), (68, 44), (68, 46)],
           mortars=[(60, 45), (61, 46)], shermans=[(65, 44), (61, 48)], greyhounds=[(58, 45)], trucks=[(34, 56)])
    # Zij wijzen de artillerie haar doelen aan.
    m.side("enemy", None, observer_posts=[(79, 6)], observers=[(82, 3), (81, 6), (74, 4)])
    village_life(m, roads, 0.45)
    return m


BRICK = ["cottage_1", "cottage_2", "cottage_3", "villa_1", "villa_2", "townhouse_1", "townhouse_2", "townhouse_3", "rowhouses_1", "rowhouses_2", "inn_1", "smithy"]
FARMS = {"long": (("long_farm_1", -3, -4), ("hay_barn_y", 4, -1), ("hayrick", -4, 2), ("well", 0, 0), ("cart", 1, 3)),
         "head": (("farmhouse", -2, -4), ("barn_y", 4, -1), ("hayrick", -5, 1), ("shed", 1, 2), ("cart_y", -1, 1)),
         "square": (("square_farm_1", -2, -4), ("barn", 2, 2), ("greenhouse", -5, 2), ("hayrick", 3, -2), ("well", 0, 1))}


def first_strike():
    """Missie: rivierdal met drie bruggen, dorpen en boerderijen."""
    m = Map("first_strike", (120, 104), 44)
    m.patch(17, 87, 10, 8)
    m.patch(88, 15, 10, 8)
    m.river([(56, -5), (50, 8), (55.5, 17), (55.5, 28), (49, 38), (55.5, 47), (55.5, 58), (47, 67), (55.5, 75), (55.5, 86), (60, 95), (56, 109)])
    north = m.road([(-4, 25), (9, 21), (22, 25), (35, 21), (46, 22.5), (51, 22.5), (60, 22.5), (70, 26), (82, 22), (94, 25), (107, 21), (124, 25)])
    middle = m.road([(-4, 49), (8, 53), (21, 50), (33, 53), (46, 52.5), (51, 52.5), (60, 52.5), (71, 54), (83, 50), (96, 54), (109, 50), (124, 53)])
    low = m.road([(-4, 78), (8, 82), (20, 79), (34, 82), (46, 80.5), (51, 80.5), (60, 80.5), (72, 78), (85, 82), (99, 79), (112, 83), (124, 80)])
    west = m.road([(22, 25), (18, 36), (23, 44), (21, 50), (24, 62), (19, 71), (20, 79)])
    east = m.road([(82, 22), (86, 33), (80, 42), (83, 50), (79, 62), (84, 71), (85, 82)])
    m.road([(109, 50), (113, 38), (108, 30), (107, 21)])
    for y in (22, 52, 80):
        m.bridge(54, y)
    for x, y, amount in ((7, 90, 25000), (32, 57, 20000), (10, 11, 20000), (97, 9, 16000), (95, 90, 25000), (90, 60, 20000), (30, 29, 15000), (112, 60, 15000)):
        m.supply(x, y, amount)
    for kind, x, y in (("hill_1", 27, 35), ("hill_3", 4, 38), ("hill_2", 63, 37), ("hill_5", 91, 41), ("hill_4", 69, 64), ("hill_3", 33, 87),
                       ("hill_6", 7, 28), ("hill_1", 65, 6), ("hill_2", 77, 93), ("hill_5", 34, 10), ("hill_4", 111, 7)):
        m.hill(kind, x, y)
    m.side("player", (18, 85), riflemen=[(x, 85) for x in range(24, 30)], bazookas=[(24, 84), (25, 84)])
    m.side("enemy", (86, 14), posts=[(60, 76), (60, 48)], scouts=[(90, 22)], guns=[(61, 78), (61, 83), (60, 20), (60, 25), (61, 50), (61, 55)],
           panzers=[(63, 80), (63, 23), (64, 52), (89, 21)],
           soldiers=[(62, 85), (63, 82), (62, 26), (63, 56), (12, 16), (15, 13), (33, 52), (37, 55), (39, 52),
                     (92, 87), (98, 86), (86, 20), (93, 19), (82, 58), (73, 57), (110, 58), (114, 64)])
    m.patch(35, 52, 5, 4, "cobble")
    m.place(("church", 33, 47), ("town_hall", 38, 48), ("windmill", 30, 33), ("windmill", 100, 71), ("dairy", 88, 76), ("water_tower", 26, 45), ("school", 26, 55))
    m.street(middle, BRICK, *m.span(middle, 23, 46), gap=(1, 2))
    m.street(middle, BRICK, *m.span(middle, 65, 86), gap=(1, 3))
    m.street(middle, BRICK, *m.span(middle, 98, 116), gap=(2, 4))
    m.street(low, BRICK, *m.span(low, 64, 78), gap=(3, 5))
    m.street(east, BRICK, *m.span(east, 26, 40, 1), gap=(3, 6))
    m.place(("ruin_y", 58, 61))
    for x, y, kind in ((11, 61, "long"), (31, 70, "head"), (11, 34, "square"), (96, 34, "head"), (69, 31, "long"), (70, 88, "square"), (106, 94, "head"), (38, 6, "long")):
        m.farm(x, y, FARMS[kind])
    for x, y, w, h, kind, a in ((10, 71, 13, 8, "wheat", 0.15), (42, 70, 9, 9, "plough", -0.2), (36, 76, 15, 5, "wheat", 0.1), (27, 32, 7, 9, "plough", 0.1), (75, 34, 8, 10, "wheat", -0.15),
                                (95, 28, 14, 6, "plough", 0.12), (92, 87, 11, 7, "wheat", 0), (66, 72, 9, 9, "wheat", 0.2), (76, 72, 8, 10, "plough", -0.1), (30, 62, 9, 6, "wheat", 0.1),
                                (92, 47, 12, 6, "wheat", 0.1), (41, 30, 10, 9, "wheat", 0.2), (101, 40, 10, 9, "plough", -0.15), (112, 73, 11, 9, "wheat", 0.1), (72, 14, 9, 8, "wheat", -0.1),
                                (110, 32, 10, 8, "wheat", 0.2), (44, 90, 10, 9, "plough", 0.1), (13, 44, 11, 7, "plough", -0.1)):
        m.field(x, y, w, h, kind, a)
    for x, y, rx, ry in ((4, 96, 5, 6), (44, 98, 8, 5), (28, 98, 6, 5), (66, 97, 7, 6), (103, 78, 5, 4), (102, 64, 5, 5), (56, 67, 4, 5), (44, 39, 5, 5), (62, 38, 5, 6), (74, 20, 5, 4),
                         (46, 5, 5, 5), (24, 6, 7, 5), (24, 17, 4, 3), (4, 17, 4, 4), (12, 48, 4, 3), (104, 14, 6, 6), (76, 60, 4, 4), (44, 60, 4, 4), (112, 99, 7, 5), (90, 68, 4, 4), (117, 42, 4, 6)):
        m.forest(x, y, rx, ry)
    m.riverside()
    m.roadside()
    m.lone_trees(45)
    return m


def farmland():
    """Vrij gevecht: compact, met een rivier van west naar oost en twee bruggen."""
    m = Map("farmland", (96, 90), 7)
    m.patch(18, 17, 10, 8)
    m.patch(78, 72, 10, 8)
    m.river([(-5, 47), (9, 51), (18, 47.5), (31, 47.5), (40, 42), (51, 47), (60, 42), (66, 41.5), (79, 41.5), (88, 37), (101, 41)])
    west = m.road([(26, -4), (23, 9), (27, 19), (24.5, 30), (24.5, 42), (24.5, 53), (28, 62), (23, 73), (26, 94)])
    east = m.road([(70, -4), (74, 10), (69, 21), (72.5, 32), (72.5, 37), (72.5, 47), (69, 56), (73, 66), (70, 76), (73, 94)])
    high = m.road([(-4, 31), (9, 28), (24.5, 31), (37, 27), (50, 30), (62, 26), (71, 28), (84, 25), (100, 29)])
    low = m.road([(-4, 66), (10, 69), (25, 65), (38, 69), (52, 65), (64, 69), (72, 65), (85, 68), (100, 64)])
    m.bridge(24, 46, "y")
    m.bridge(72, 40, "y")
    for x, y, amount in ((9, 10, 25000), (85, 80, 25000), (85, 10, 20000), (9, 78, 20000), (50, 22, 20000), (45, 73, 20000)):
        m.supply(x, y, amount)
    for kind, x, y in (("hill_1", 33, 33), ("hill_2", 52, 54), ("hill_3", 4, 32), ("hill_4", 86, 50), ("hill_2", 57, 5), ("hill_1", 31, 77), ("hill_5", 82, 17)):
        m.hill(kind, x, y)
    m.side("player", (17, 15), riflemen=[(x, 21) for x in range(17, 23)], bazookas=[(18, 22), (19, 22)], shermans=[(24, 20), (24, 23)])
    m.side("enemy", (77, 70), guns=[(27, 55), (70, 52)], posts=[(22, 55)], panzers=[(75, 68)],
           soldiers=[(21, 56), (76, 53), (84, 14), (82, 11), (9, 76), (13, 79), (45, 70), (49, 74), (73, 71), (76, 67)])
    m.patch(48, 29, 4.5, 3.8, "cobble")
    m.place(("church", 43, 23), ("windmill", 36, 13), ("windmill", 62, 80), ("dairy", 29, 58))
    m.street(high, BRICK, *m.span(high, 34, 66), gap=(1, 2))
    m.street(low, BRICK, *m.span(low, 32, 62), gap=(1, 3))
    m.street(west, BRICK, *m.span(west, 56, 70, 1), gap=(2, 5))
    m.street(east, BRICK, *m.span(east, 18, 34, 1), gap=(2, 5))
    for x, y, kind in ((82, 33, "square"), (36, 6, "head"), (12, 58, "long"), (57, 14, "long"), (43, 58, "square"), (59, 84, "head")):
        m.farm(x, y, FARMS[kind])
    for x, y, w, h, kind, a in ((47, 7, 12, 9, "wheat", 0.15), (46, 16, 9, 6, "plough", -0.1), (33, 21, 10, 7, "wheat", 0.2), (92, 32, 7, 10, "wheat", 0), (79, 17, 7, 8, "plough", 0.1),
                                (15, 38, 10, 9, "wheat", -0.15), (35, 32, 10, 5, "plough", 0.1), (34, 74, 9, 8, "wheat", 0.1), (52, 76, 11, 8, "plough", -0.15), (64, 76, 9, 7, "wheat", 0.1),
                                (15, 72, 9, 6, "plough", 0.2), (84, 57, 10, 8, "wheat", -0.1), (63, 61, 11, 6, "plough", 0.12), (54, 35, 11, 6, "wheat", -0.1), (17, 84, 11, 8, "wheat", 0.1)):
        m.field(x, y, w, h, kind, a)
    for x, y, rx, ry in ((4, 24, 4, 4), (36, 50, 6, 4), (44, 40, 4, 3), (89, 46, 5, 4), (64, 47, 4, 3), (63, 20, 4, 3), (92, 22, 4, 4), (79, 5, 5, 4), (7, 44, 5, 3), (15, 53, 4, 3),
                         (52, 50, 5, 4), (90, 86, 5, 4), (78, 85, 4, 4), (4, 88, 5, 4), (4, 60, 4, 4), (43, 86, 5, 4)):
        m.forest(x, y, rx, ry)
    m.riverside()
    m.roadside()
    m.lone_trees(34)
    return m


def heights():
    """Vrij gevecht: twee heuvelruggen met een dal ertussen. De weg gaat door de zadels, maar
    je kunt overal over de heuvels heen."""
    m = Map("heights", (128, 112), 91)
    land = m.relief = Relief(m.w, m.h, m.seed)
    # De lange rug dwars over de kaart, met een zadel in het midden en een in het zuiden.
    land.ridge([(16, 27, 1.8, 9), (29, 35, 4.3, 12), (41, 43, 3.8, 11), (52, 53, 1.1, 10), (63, 62, 4.8, 13), (77, 70, 3.9, 11.5), (90, 80, 0.9, 9), (103, 90, 4.2, 12), (121, 99, 3.1, 10)])
    # Uitlopers van de rug.
    land.ridge([(30, 36, 3.9, 11), (36, 26, 1.7, 8), (41, 18, 1.0, 6)])
    land.ridge([(66, 63, 3.9, 11), (60, 74, 1.9, 8.5), (62, 84, 1.0, 6)])
    # De rug aan de kant van de vijand, en die in het oosten.
    land.ridge([(48, 9, 1.7, 8), (60, 18, 4.2, 11.5), (69, 25, 1.4, 8)])
    land.ridge([(90, 45, 1.7, 8), (99, 53, 4.2, 11.5), (100, 65, 3.2, 10), (110, 73, 1.2, 8)])
    # Heuvels aan de kant van de speler.
    land.ridge([(34, 90, 1.3, 7), (45, 82, 3.6, 10.5), (52, 92, 1.4, 7.5)])
    land.ridge([(15, 58, 3.6, 10.5), (25, 60, 1.6, 8)])
    # Een heuvel met een vlakke top naast elke basis, groot genoeg om op te bouwen.
    land.ridge([(30, 78, 2.6, 12), (34, 74, 2.6, 12)], 5.0)
    land.ridge([(87, 13, 2.5, 10), (88, 17, 2.5, 10)], 3.2)
    m.patch(15, 91, 10, 8)
    m.patch(107, 14, 10, 8)
    middle = m.road([(-4, 82), (10, 80), (20, 73), (27, 67), (40, 63), (52, 53), (62, 44), (74, 40), (84, 33), (94, 28), (104, 24), (116, 27), (132, 24)])
    south = m.road([(20, 116), (24, 102), (38, 100), (56, 100), (72, 90), (90, 80), (106, 80), (118, 68), (117, 50), (112, 36), (112, 27)])
    north = m.road([(10, 80), (4, 66), (4, 48), (5, 30), (13, 14), (28, 7), (40, 1), (44, -4)])
    lane = m.road([(74, 40), (78, 50), (86, 58), (88, 68), (90, 80)], 1.4, "dirt")
    m.road([(24, 102), (22, 94), (25, 86), (20, 73)])
    m.shape("water", lambda c: c.ellipse(76, 58, 4.6, 2.7, 0.5) + c.noise(m.seed + 2, 3.0) * 0.5)
    m.data["calm_water"] = True
    m.data["relief"] = True
    for x, y, amount in ((5, 100, 25000), (30, 106, 20000), (119, 7, 25000), (97, 5, 20000), (68, 48, 20000), (62, 61, 15000), (22, 17, 20000), (111, 100, 15000), (14, 40, 15000), (84, 95, 20000)):
        m.supply(x, y, amount)
    m.side("player", (14, 89), riflemen=[(x, 98) for x in range(14, 20)], bazookas=[(15, 99), (16, 99)])
    m.side("enemy", (106, 13), posts=[(54, 47), (92, 75)], scouts=[(102, 21)], guns=[(58, 43), (50, 47), (88, 76), (63, 58)],
           panzers=[(62, 41), (91, 72), (100, 20)],
           soldiers=[(65, 60), (61, 64), (66, 63), (53, 50), (56, 46), (70, 46), (72, 49), (92, 77), (87, 78), (20, 20), (25, 16), (12, 44), (109, 97), (114, 98), (98, 53), (99, 56), (82, 92), (103, 20)])
    m.patch(75, 38, 4.5, 3.6, "cobble")
    m.place(("norman_church", 71, 33), ("windmill", 44, 81), ("windmill", 98, 60), ("well", 77, 37))
    m.street(middle, NORMAN, *m.span(middle, 63, 85), gap=(1, 2))
    m.street(lane, NORMAN, *m.span(lane, 42, 52, 1), gap=(1, 3))
    m.street(south, NORMAN, *m.span(south, 52, 66), gap=(2, 4))
    for x, y, kind in ((14, 7, 1), (101, 105, 2), (42, 70, 2), (118, 44, 1), (76, 6, 2)):
        m.farm(x, y, NORMAN_FARM[kind])
    for x, y, w, h, kind, a in ((36, 55, 9, 7, "wheat", 0.6), (50, 34, 11, 10, "wheat", 0.2), (47, 24, 9, 8, "plough", -0.1), (84, 42, 8, 7, "wheat", 0.1), (72, 14, 9, 8, "plough", 0.2),
                                (66, 7, 10, 6, "wheat", 0), (46, 107, 14, 6, "wheat", 0.05), (72, 103, 12, 8, "plough", 0.1), (28, 95, 8, 5, "wheat", -0.1), (122, 58, 6, 10, "wheat", 0),
                                (8, 20, 8, 8, "wheat", 0.2), (118, 80, 9, 7, "plough", 0.1), (72, 83, 10, 6, "wheat", -0.4), (30, 50, 9, 6, "plough", 0.5), (100, 38, 9, 7, "wheat", 0.1), (52, 69, 8, 7, "plough", 0.3)):
        m.field(x, y, w, h, kind, a)
    for x, y, rx, ry in ((38, 38, 6, 4), (22, 31, 5, 4), (74, 73, 6, 4), (70, 67, 3, 3), (105, 93, 6, 5), (59, 13, 5, 4), (102, 66, 4, 5), (94, 48, 4, 4), (16, 55, 5, 4), (48, 87, 4, 4), (122, 104, 5, 6),
                         (4, 108, 5, 4), (90, 106, 6, 4), (36, 14, 4, 4), (52, 4, 5, 3), (124, 34, 4, 5), (61, 78, 4, 4), (122, 84, 4, 4), (6, 4, 5, 4), (84, 23, 3, 3), (82, 64, 3, 4), (34, 28, 4, 3)):
        m.forest(x, y, rx, ry)
    m.roadside()
    m.lone_trees(70)
    return m


def moved(dx, dy, *cells):
    """Een groep cellen in zijn geheel verschoven."""
    return [(x + dx, y + dy) for x, y in cells]


def forest():
    """Missie 5: basis aan de bosrand, drie lange bospaden en vier houwitsers diep in het bos.
    In het noorden staat een uitkijktoren, op de open plek in het zuiden rust het konvooi."""
    m = Map("forest", (140, 120), 65)
    m.patch(15, 103, 9, 7)
    m.patch(119, 19, 12, 9)
    m.patch(64, 72, 6.5, 5)
    m.patch(72, 28, 5.5, 3.6)
    m.patch(78, 104, 6.5, 4)
    m.road([(20, 101), (28, 96), (39, 97), (49, 88), (57, 80), (65, 73), (75, 70), (85, 61), (94, 54), (104, 48), (114, 35), (119, 21), (129, 25), (144, 23)], 3.0)
    m.road([(17, 97), (13, 83), (22, 69), (17, 52), (26, 38), (40, 31), (54, 33), (65, 28), (77, 29), (88, 22), (100, 24), (108, 13), (118, 18)], 2.6, "dirt")
    m.road([(37, 97), (50, 107), (64, 109), (78, 104), (94, 106), (107, 99), (117, 93), (126, 80), (121, 66), (127, 54), (121, 40), (120, 26)], 2.6, "dirt")
    m.road([(65, 73), (56, 61), (60, 45), (65, 28)], 2.4, "dirt")
    m.road([(94, 54), (106, 63), (121, 66)], 2.4, "dirt")
    m.road([(-4, 50), (8, 54), (17, 52)], 2.4, "dirt")
    m.road([(86, 124), (85, 114), (78, 104)], 2.4, "dirt")
    m.patch(94, 38, 5.5, 4, "water", 0.4)
    m.patch(38, 80, 4, 3, "water", -0.3)
    m.patch(94, 91, 5, 3.4, "water", 0.2)
    m.data["calm_water"] = True
    for kind, x, y in (("hill_1", 69, 83), ("hill_3", 36, 45), ("hill_4", 131, 60), ("hill_2", 30, 12), ("hill_6", 104, 28), ("hill_5", 82, 5), ("hill_5", 99, 76),
                       ("hill_3", 45, 60), ("hill_6", 55, 12), ("hill_1", 4, 22), ("hill_4", 100, 109), ("hill_2", 74, 45)):
        m.hill(kind, x, y)
    for x, y, amount in ((6, 110, 40000), (27, 112, 30000), (68, 75, 35000), (27, 34, 30000), (119, 97, 35000), (81, 107, 40000)):
        m.supply(x, y, amount)
    m.entries(east=(138, 23), west=(1, 51), south=(85, 118))
    m.side("player", (13, 101), riflemen=[(21, 104), (22, 104), (23, 104), (21, 105), (22, 105), (23, 105)], bazookas=[(21, 106), (22, 106)], medics=[(23, 106)],
           halftracks=[(25, 102)], greyhounds=[(25, 99)])
    guns, mill, cross, east = (28, 0), (14, 12), (23, 6), (24, 16)
    m.side("enemy", None, howitzers=moved(*guns, (83, 11), (92, 9), (98, 15), (86, 22)), aid_posts=moved(*guns, (82, 17)), dumps=moved(*guns, (90, 14)),
           bunkers=moved(*cross, (69, 45)) + moved(*mill, (52, 55)) + moved(*guns, (88, 28), (80, 17), (95, 30), (86, 16), (93, 21)),
           posts=moved(*mill, (47, 57), (55, 59)) + moved(*cross, (69, 51), (73, 50)) + moved(*guns, (82, 13), (91, 29), (78, 12), (95, 28)) + moved(*east, (90, 76)) + [(67, 31), (75, 25), (74, 107)],
           guns=moved(*cross, (74, 45)) + moved(*guns, (84, 28), (94, 25), (76, 16), (92, 29), (81, 21), (98, 23)) + moved(*mill, (57, 62)),
           panzers=moved(*guns, (89, 25), (95, 20), (84, 21), (91, 24)) + moved(*cross, (72, 48), (70, 47)) + moved(*mill, (49, 60)), scouts=moved(*east, (93, 77)) + moved(*mill, (50, 63)) + [(76, 30)], mortars=moved(*guns, (91, 25), (84, 18), (96, 21)),
           soldiers=moved(*mill, (49, 58), (52, 58), (53, 60), (48, 61), (55, 62), (46, 60), (47, 62)) + moved(*cross, (68, 49), (71, 46), (73, 47), (70, 50), (74, 49), (68, 52), (67, 47))
           + moved(*guns, (86, 27), (90, 31), (92, 27), (87, 31), (91, 32), (77, 14), (78, 17), (79, 20), (83, 24), (90, 23), (97, 26), (100, 25), (96, 33), (98, 30), (85, 19), (88, 18), (91, 22), (97, 22), (94, 17), (99, 21), (82, 16))
           + moved(*east, (90, 78), (94, 79), (92, 80)) + moved(5, 9, (21, 29), (24, 27), (25, 30)) + [(69, 26), (73, 27), (70, 30), (74, 30), (77, 27), (68, 29), (72, 31)] + [(74, 102), (77, 107), (82, 103)],
           hard=moved(*guns, (87, 25), (93, 23), (89, 21), (80, 14)) + moved(*cross, (72, 45)) + moved(*mill, (51, 57)))
    m.place(("lookout_tower", 71, 24), ("stone_barn", 60, 67), ("log_pile", 63, 77), ("log_pile_y", 71, 70), ("log_pile", 59, 75), ("stone_house_1", 23, 38), ("well", 26, 41), ("cart", 67, 78),
            ("tent", 116, 12), ("tent", 123, 11), ("tent_y", 123, 13), ("tent", 109, 20), ("tent_y", 127, 27), ("log_pile", 110, 96), ("shed", 112, 90), ("hayrick", 27, 107),
            ("tent", 66, 24), ("log_pile", 74, 32), ("tent_y", 73, 99), ("log_pile", 78, 100), ("shed", 84, 101), allowed=("grass", "dirt"))
    m.field(33, 109, 9, 9, "wheat", 0.15)
    m.deep_forest([(16, 105, 18, 14), (31, 111, 11, 10), (26, 38, 7.5, 5.5), (64, 73, 9.5, 7.5), (115, 94, 8.5, 6.5), (119, 19, 15, 11.5), (94, 54, 5, 4), (71, 28, 8.5, 6), (78, 104, 9, 6.5)])
    m.lone_trees(14)
    m.fill_pockets()
    for name, x, y, count in (("north_1", 21, 78, 5), ("north_2", 23, 60, 5), ("north_3", 90, 26, 6), ("main_1", 46, 93, 5), ("main_2", 79, 65, 6), ("main_3", 107, 41, 6),
                              ("south_1", 57, 105, 5), ("south_2", 102, 105, 5), ("south_3", 126, 72, 6)):
        m.ambush(name, x, y, count)
    return m


def station():
    """Missie 6. Van west naar oost: de basis aan de rand van het bos uit missie 5, het bezette
    Valcourt, het seinhuis en het station."""
    m = Map("station", (176, 92), 66)
    m.patch(16, 68, 9, 7)
    m.patch(142, 32, 9.5, 3.6, "cobble")
    m.patch(59, 58, 5.5, 4.5, "cobble")
    m.patch(143, 41, 15, 2.6)
    m.patch(126, 38.5, 7, 3)
    m.patch(101, 44, 4.5, 3)
    main = m.road([(21, 67), (36, 64), (48, 59), (59, 58), (71, 57), (84, 53), (97, 49), (112, 51), (125, 48), (131, 44), (131, 37), (134, 33), (142, 32)], 3.0)
    bypass = m.road([(17, 63), (11, 52), (12, 35), (24, 25), (44, 23), (62, 27), (80, 25), (97, 28), (112, 28), (127, 30), (142, 32)], 2.6, "dirt")
    # Het bospad waarover we uit missie 5 komen.
    m.road([(-4, 55), (4, 58), (11, 61), (17, 64)], 2.6, "dirt")
    m.road([(97, 49), (97, 38), (97, 28)], 2.6)
    m.road([(36, 64), (46, 75), (63, 79), (84, 74), (100, 64), (112, 51)], 2.4, "dirt")
    south = m.road([(59, 58), (60, 68), (63, 79), (62, 98)], 2.6)
    lane = m.road([(59, 58), (57, 49), (58, 44)], 2.2, "dirt")
    street = m.road([(142, 32), (155, 29), (166, 26), (180, 24)], 2.6)
    north = m.road([(142, 32), (140, 21), (143, 10), (143, -4)], 2.6)
    m.road([(125, 48), (144, 57), (160, 62), (180, 63)], 2.4, "dirt")
    m.railway(40, 0, 176)
    m.railway(42, 122, 166)
    m.platform(39, 134, 3)
    for kind, x, y in (("hill_3", 25, 45), ("hill_2", 48, 9), ("hill_1", 152, 73), ("hill_5", 164, 9), ("hill_6", 110, 74), ("hill_4", 82, 30), ("hill_2", 104, 11)):
        m.hill(kind, x, y)
    m.put("station", 138, 36, ("cobble",))
    for kind, x, y in (("goods_shed", 123, 35), ("signal_box", 100, 42), ("semaphore", 105, 39), ("semaphore", 93, 39), ("semaphore", 120, 39), ("buffer_stop", 121, 42), ("buffer_stop", 166, 42),
                       ("coal_heap", 155, 37), ("water_tower", 158, 37), ("boxcar", 123, 42), ("boxcar", 126, 42), ("tank_car", 140, 42), ("flatcar", 143, 42), ("flatcar_shells", 156, 42), ("flatcar_shells", 159, 42), ("flatcar_shells", 162, 42)):
        m.put(kind, x, y)
    for x, y, amount in ((6, 78, 40000), (30, 78, 35000), (64, 62, 60000), (34, 31, 30000), (88, 66, 35000), (110, 57, 35000), (150, 14, 30000), (166, 50, 35000)):
        m.supply(x, y, amount)
    m.entries(east=(174, 25), north=(143, 1), southeast=(174, 63), south=(62, 89))
    m.side("player", (13, 66), riflemen=[(22, 69), (23, 69), (24, 69), (22, 70), (23, 70), (24, 70), (22, 71), (23, 71)], bazookas=[(24, 71), (25, 70), (25, 71)], medics=[(26, 70)],
           shermans=[(24, 66), (26, 67)], halftracks=[(25, 73)], greyhounds=[(27, 64)])
    m.side("enemy", None, bunkers=[(50, 54), (66, 53), (94, 45), (106, 44), (127, 45), (134, 45), (148, 33), (134, 28)],
           posts=[(46, 57), (47, 63), (57, 69), (54, 50), (71, 60), (91, 47), (101, 50), (100, 37), (109, 47), (93, 36), (121, 45), (130, 47), (140, 45), (147, 45), (153, 39), (127, 33), (138, 28), (76, 23), (64, 30)],
           guns=[(48, 61), (68, 60), (96, 51), (106, 48), (102, 35), (125, 50), (137, 47), (144, 45), (131, 28), (151, 38)],
           panzers=[(56, 59), (62, 56), (103, 48), (99, 46), (136, 34), (150, 31), (146, 31), (132, 49)], scouts=[(60, 60), (158, 31), (88, 62)], mortars=[(63, 54), (103, 37), (144, 34), (140, 34)],
           soldiers=[(45, 59), (45, 61), (49, 58), (49, 64), (52, 56), (53, 60), (56, 56), (60, 55), (62, 60), (56, 63), (61, 65), (58, 71), (69, 57), (71, 58), (56, 47), (60, 48),
                     (92, 45), (93, 48), (98, 44), (99, 41), (102, 41), (103, 44), (104, 46), (100, 47), (107, 50), (109, 45), (95, 37), (99, 35), (104, 36), (94, 34),
                     (75, 25), (78, 23), (63, 28), (65, 28), (87, 66), (90, 63), (109, 55), (113, 56),
                     (123, 46), (129, 48), (132, 47), (136, 44), (138, 44), (142, 44), (149, 44), (135, 39), (137, 39), (141, 39), (144, 39), (147, 39), (150, 39), (139, 31), (141, 33), (145, 33), (147, 32), (129, 34), (128, 32), (148, 13), (149, 17)],
           hard=[(47, 59), (70, 56), (102, 47), (94, 42), (131, 47), (139, 45), (148, 45), (153, 32), (133, 41), (146, 41)])
    m.place(("norman_church", 61, 50), ("half_timbered_1", 52, 52), ("stone_house_1", 48, 51), ("half_timbered_2_y", 53, 62), ("stone_house_3", 50, 66), ("stone_house_2_y", 63, 66), ("half_timbered_1_y", 64, 70),
            ("stone_farm_1", 71, 53), ("stone_house_1_y", 66, 48), ("stone_house_2", 53, 46), ("half_timbered_2", 45, 53), ("stone_house_3_y", 54, 67), ("stone_house_1", 72, 63), ("stone_barn", 41, 58), ("stone_house_2", 43, 65))
    m.street(main, NORMAN, 0.2, 0.47, gap=(0, 1))
    m.street(south, NORMAN, 0.08, 0.5, gap=(0, 2))
    m.street(lane, NORMAN, 0.25, 0.95, gap=(0, 2))
    m.street(street, BRICK, 0.2, 0.9, gap=(0, 2))
    m.street(north, BRICK + ["school"], 0.18, 0.75, gap=(0, 2))
    m.street(bypass, NORMAN, 0.42, 0.62, gap=(3, 7))
    m.place(("log_pile", 8, 56), ("log_pile_y", 22, 60), ("log_pile", 27, 80), ("shed", 6, 65))
    m.farm(134, 66, FARMS["long"])
    m.farm(38, 46, NORMAN_FARM[1])
    m.farm(166, 34, NORMAN_FARM[2])
    m.farm(84, 82, NORMAN_FARM[1])
    m.place(("windmill", 28, 14), ("hayrick", 42, 70), ("log_pile", 152, 45), ("cart", 134, 36), ("shed", 108, 36), ("log_pile", 117, 42), ("well", 57, 56), ("cart", 61, 53), ("hayrick", 78, 64), ("windmill", 118, 66))
    for x, y, w, h, kind, turn in ((30, 54, 11, 7, "wheat", 0.4), (22, 36, 9, 6, "plough", 0.1), (38, 84, 12, 7, "wheat", 0.1), (78, 34, 13, 6, "plough", 0.05), (74, 69, 9, 7, "wheat", 0.2), (112, 34, 9, 5, "wheat", 0.05),
                                   (22, 12, 12, 9, "plough", 0.2), (66, 14, 13, 9, "wheat", 0.1), (88, 15, 10, 8, "plough", 0.1), (122, 16, 13, 9, "wheat", 0.1), (158, 18, 10, 6, "wheat", 0.1), (84, 60, 7, 4, "wheat", -0.2),
                                   (118, 60, 10, 7, "plough", 0.2), (120, 78, 12, 9, "wheat", 0.1), (142, 72, 10, 8, "plough", -0.15), (164, 74, 13, 9, "wheat", 0.1), (164, 56, 10, 6, "wheat", 0.1), (46, 34, 9, 6, "plough", 0), (98, 80, 10, 8, "plough", 0.1)):
        m.field(x, y, w, h, kind, turn)
    for x, y, rx, ry in ((74, 87, 7, 4), (134, 87, 10, 4), (110, 5, 9, 4), (42, 15, 5, 4), (170, 42, 4, 3), (88, 5, 8, 4), (156, 84, 8, 4), (84, 40, 4, 1), (110, 66, 4, 3)):
        m.forest(x, y, rx, ry, 0.5)
    m.deep_forest([(18, 69, 15, 11.5), (30, 78, 7, 5.5), (6, 78, 6, 5)], reach=[(21, 0), (15, 10), (14, 22), (17, 34), (18, 46), (23, 56), (28, 66), (34, 78), (42, 92)])
    m.roadside(0.07)
    m.lone_trees(100)
    return m


def airfield():
    """Missie 7. In het westen het landstation en de basis, in het midden Varencourt, in het noorden de radarpost en in het oosten het vliegveld."""
    m = Map("airfield", (200, 124), 77)
    m.patch(25, 91, 10, 8)
    m.patch(36, 101, 8, 3)
    m.patch(84, 68, 5.5, 4.5, "cobble")
    m.patch(111, 17, 9, 6.5)
    m.patch(126, 58, 5, 6)
    m.patch(162, 85, 9, 4)
    m.patch(164, 70, 20, 5)
    main = m.road([(24, 93), (36, 89), (50, 82), (66, 74), (84, 68), (100, 66), (114, 61), (124, 58.5), (140, 58.5)], 3.0)
    north = m.road([(26, 86), (21, 68), (28, 46), (47, 30), (70, 23), (92, 22), (112, 23), (122, 32), (123, 46), (124, 58.5)], 2.6, "dirt")
    m.road([(36, 89), (52, 100), (80, 106), (110, 102), (138, 98), (156, 94), (161.5, 87), (161.5, 74), (161.5, 63)], 2.6)
    south = m.road([(84, 68), (87, 84), (81, 106), (80, 128)], 2.4)
    lane = m.road([(84, 68), (82, 52), (85, 38), (89, 22)], 2.4)
    m.road([(112, 23), (121, 11), (124, -4)], 2.6)
    m.road([(161.5, 87), (180, 92), (204, 92)], 2.6)
    m.road([(138, 98), (148, 111), (150, 128)], 2.4, "dirt")
    m.road([(25, 93), (27, 99), (30, 102)], 2.4)
    m.railway(104, 0, 44)
    m.platform(103, 30, 2)
    m.runway(134, 55, 60, 7)
    m.concrete(139, 45, 50, 7)
    for x in (141, 163, 184):
        m.concrete(x, 52, 4, 3)
    for kind, x, y in (("hill_3", 42, 60), ("hill_2", 62, 6), ("hill_1", 100, 42), ("hill_5", 170, 12), ("hill_6", 112, 74), ("hill_4", 40, 12), ("hill_2", 180, 108)):
        m.hill(kind, x, y)
    m.fence_in(132, 37, 64, 44, {(131, 57), (160, 81)})
    m.put("country_station", 34, 101)
    m.put("radar_station", 110, 13)
    for x in (142, 151, 160, 169, 178):
        m.put("hangar", x, 41, GREEN)
    for kind, x, y in (("control_tower", 165, 66), ("buffer_stop", 44, 104), ("semaphore", 27, 102), ("water_tower", 40, 100), ("coal_heap", 29, 105), ("gate_post", 129, 55), ("gate_post", 129, 62), ("gate_post", 158, 82), ("gate_post", 165, 82),
                       ("fuel_dump", 147, 70), ("fuel_dump", 180, 72), ("searchlight", 134, 53), ("searchlight", 134, 65), ("searchlight", 149, 39), ("searchlight", 193, 38), ("searchlight", 193, 66), ("searchlight", 156, 78), ("searchlight", 176, 78), ("searchlight", 107, 19),
                       ("tent", 138, 74), ("tent", 141, 74), ("tent", 138, 77), ("tent", 141, 77), ("tent", 186, 76), ("tent", 189, 76), ("log_pile", 152, 76), ("cart", 172, 74), ("shed", 170, 67)):
        m.put(kind, x, y)
    for x, y, amount in ((7, 92, 40000), (36, 76, 35000), (48, 110, 35000), (92, 72, 60000), (62, 46, 30000), (106, 88, 35000), (124, 108, 35000), (100, 8, 30000), (150, 22, 30000), (188, 100, 35000)):
        m.supply(x, y, amount)
    m.entries(north=(124, 2), southeast=(197, 92), south=(150, 121), village=(80, 121))
    m.side("player", (21, 87), riflemen=[(32, 91), (33, 91), (34, 91), (33, 92)], bazookas=[(34, 92), (35, 92)], greyhounds=[(34, 95)])
    m.side("enemy", None, bunkers=[(75, 70), (95, 63), (105, 18), (116, 19), (126, 54), (126, 61), (156, 84), (166, 84), (187, 64)],
           posts=[(71, 73), (74, 66), (87, 78), (80, 57), (98, 69), (102, 21), (108, 20), (118, 14), (106, 11), (122, 55), (121, 63), (128, 51), (153, 87), (169, 87), (159, 90), (135, 56), (136, 63), (146, 64), (157, 64), (174, 64), (191, 57), (158, 78), (166, 78)],
           guns=[(73, 77), (96, 60), (84, 48), (113, 21), (103, 15), (124, 64), (124, 51), (152, 84), (171, 85), (140, 65), (178, 67), (163, 77)],
           flaks=[(136, 69), (190, 70), (172, 70), (191, 42)],
           panzers=[(83, 71), (89, 66), (109, 21), (119, 58), (148, 59), (170, 58), (184, 57), (162, 73), (161, 92)], scouts=[(86, 68), (104, 24), (152, 57)], mortars=[(88, 70), (109, 11), (150, 62), (176, 62), (163, 79)],
           ju88=[(143, 46), (170, 46)], ju87=[(159, 46), (164, 46), (177, 46)], bf109=[(150, 47), (153, 47), (182, 47), (186, 47)],
           soldiers=[(70, 75), (72, 70), (77, 74), (79, 67), (81, 70), (83, 65), (86, 72), (88, 74), (90, 69), (92, 67), (97, 65), (85, 60), (82, 61), (89, 80), (83, 50), (86, 46),
                     (101, 19), (103, 23), (106, 21), (107, 23), (108, 17), (114, 18), (114, 23), (117, 22), (107, 13), (114, 12), (116, 15), (100, 23),
                     (120, 57), (121, 60), (123, 62), (125, 57), (127, 59), (128, 57), (120, 54), (118, 61),
                     (155, 88), (158, 87), (160, 85), (163, 87), (166, 88), (168, 85), (163, 91), (157, 91),
                     (134, 57), (134, 60), (138, 62), (142, 63), (145, 57), (150, 53), (155, 60), (160, 63), (164, 62), (166, 56), (171, 53), (174, 60), (179, 58), (182, 62), (188, 59), (168, 64), (160, 76), (164, 75), (168, 73), (154, 68), (182, 68), (145, 68)],
           hard=[(76, 72), (94, 66), (112, 19), (125, 60), (161, 87), (139, 57), (156, 57), (172, 62), (181, 55), (162, 70), (147, 66)])
    m.place(("norman_church", 85, 60), ("half_timbered_1", 77, 62), ("stone_house_1", 72, 68), ("half_timbered_2_y", 78, 72), ("stone_house_3", 76, 78), ("stone_house_2_y", 90, 76), ("half_timbered_1_y", 91, 80),
            ("stone_farm_1", 98, 72), ("stone_house_1_y", 92, 59), ("stone_house_2", 78, 55), ("stone_house_3_y", 80, 78), ("stone_barn", 65, 68), ("stone_house_2", 66, 79))
    m.street(main, NORMAN, 0.42, 0.66, gap=(0, 1))
    m.street(south, NORMAN, 0.06, 0.36, gap=(0, 2))
    m.street(lane, NORMAN, 0.12, 0.5, gap=(0, 2))
    m.street(north, NORMAN, 0.36, 0.56, gap=(4, 9))
    for x, y, kinds in ((52, 92, NORMAN_FARM[1]), (12, 56, NORMAN_FARM[2]), (112, 94, NORMAN_FARM[2]), (134, 112, FARMS["long"]), (62, 34, NORMAN_FARM[1]), (150, 30, NORMAN_FARM[2])):
        m.farm(x, y, kinds)
    m.place(("windmill", 58, 60), ("hayrick", 60, 84), ("windmill", 126, 88), ("well", 81, 66), ("cart", 88, 64), ("hayrick", 100, 98), ("log_pile", 96, 26), ("cart", 46, 99), ("shed", 118, 25))
    for x, y, w, h, kind, turn in ((48, 72, 11, 7, "wheat", -0.4), (66, 96, 12, 8, "wheat", 0.15), (68, 116, 14, 9, "plough", 0.05), (96, 112, 16, 8, "wheat", 0.05), (96, 92, 9, 8, "plough", 0.1), (124, 98, 12, 7, "wheat", -0.1),
                                   (138, 88, 12, 8, "plough", 0.05), (148, 102, 12, 7, "wheat", 0.1), (170, 100, 14, 8, "wheat", 0.1), (166, 114, 15, 9, "plough", 0.05), (32, 116, 16, 8, "wheat", 0.05), (10, 74, 10, 8, "plough", 0.1),
                                   (12, 38, 13, 10, "wheat", 0.2), (68, 56, 10, 7, "wheat", 0.1), (104, 54, 10, 7, "plough", -0.2), (72, 38, 11, 7, "plough", 0.1), (150, 12, 14, 9, "wheat", 0.1), (182, 26, 13, 9, "wheat", 0.1)):
        m.field(x, y, w, h, kind, turn)
    for x, y, rx, ry in ((54, 16, 10, 6), (78, 10, 10, 6), (74, 30, 7, 3), (98, 30, 7, 4), (100, 14, 3, 3), (126, 20, 7, 6), (134, 28, 7, 5), (112, 34, 6, 4), (36, 34, 5, 4), (32, 60, 5, 6), (6, 18, 6, 12), (28, 20, 7, 6),
                         (4, 112, 5, 6), (122, 74, 5, 4), (112, 118, 9, 4), (194, 116, 5, 6), (140, 5, 7, 4), (194, 8, 6, 7), (164, 28, 6, 4), (70, 62, 4, 2), (56, 118, 5, 4)):
        m.forest(x, y, rx, ry, 0.5)
    m.roadside(0.07)
    m.lone_trees(110)
    return m


def castle():
    """Missie 8, in de winter. In het westen het vliegveld uit missie 7 met de basis binnen de hekken, in het midden de rivier met Montreval en in het oosten het kasteel in zijn park."""
    m = Map("castle", (220, 124), 88)
    m.patch(34, 70, 20, 5)
    m.patch(61, 73, 13, 9)
    m.patch(38, 85, 9, 4)
    m.patch(121, 60, 6.5, 5.5, "cobble")
    m.patch(198, 60, 13, 8)
    m.patch(198, 57.5, 6, 3, "cobble")
    m.patch(159, 15, 8, 6)
    m.patch(172, 107, 9, 6)
    m.river([(148, -4), (141, 5), (137.5, 11), (137.5, 24), (134, 38), (137.5, 52), (137.5, 70), (142, 86), (147, 100), (149, 112), (145, 128)], 4.2)
    m.ford(147, 101, 5, 3.4)
    main = m.road([(16, 58.5), (72, 58.5), (90, 59.5), (107, 62), (121, 60), (134, 59.5), (142, 59.5), (156, 59.5), (171, 57.5), (186, 60), (198, 60)], 3.0)
    north = m.road([(92, 58), (92, 38), (100, 24), (118, 16), (134, 15.5), (142, 15.5), (159, 16), (172, 22), (182, 32), (186, 42), (190, 59)], 2.6, "dirt")
    south = m.road([(90, 60), (96, 78), (108, 92), (128, 100), (147, 101), (160, 100), (178, 96), (192, 90), (198, 82), (198, 62)], 2.6)
    street = m.road([(121, 60), (118, 74), (108, 92)], 2.4)
    lane = m.road([(121, 60), (120, 44), (118, 16)], 2.4)
    m.road([(172, 22), (192, 14), (222, 10)], 2.6)
    m.road([(160, 100), (170, 106), (180, 116), (182, 128)], 2.4, "dirt")
    m.road([(37.5, 60), (37.5, 86), (41, 95), (60, 100), (96, 78)], 2.4, "dirt")
    m.road([(198, 60), (210, 61.5), (226, 61.5)], 2.4, "dirt")
    m.bridge(136, 59)
    m.bridge(136, 15)
    m.runway(10, 55, 60, 7)
    m.concrete(15, 45, 50, 7)
    for x in (17, 39, 60):
        m.concrete(x, 52, 4, 3)
    for kind, x, y in (("hill_5", 40, 12), ("hill_3", 70, 14), ("hill_1", 104, 40), ("hill_6", 72, 106), ("hill_2", 152, 78), ("hill_4", 160, 34), ("hill_2", 202, 104)):
        m.hill(kind, x, y)
    m.fence_in(8, 37, 72, 48, {(7, 57), (80, 57), (36, 85)})
    m.fence_in(172, 36, 44, 48, {(171, 56), (184, 35), (196, 84), (216, 60)}, "castle_wall")
    for x, y in ((170, 34), (216, 34), (170, 84), (216, 84)):
        m.put("wall_tower", x, y)
    # Aan weerszijden van elke poort een toren, net buiten de muur.
    for x, y in ((169, 54), (169, 60), (182, 33), (188, 33), (194, 85), (200, 85), (217, 58), (217, 64)):
        m.put("gate_tower", x, y, (*GREEN, "road"))
    m.put("castle", 194, 50, (*GREEN, "road"))
    for x in (18, 27, 36, 45, 54):
        m.put("hangar", x, 41, GREEN)
    for kind, x, y in (("control_tower", 41, 66), ("radar_station", 20, 69), ("gate_post", 82, 55), ("gate_post", 82, 62), ("gate_post", 5, 55), ("fuel_dump", 23, 74), ("fuel_dump", 23, 79),
                       ("searchlight", 10, 53), ("searchlight", 25, 39), ("searchlight", 77, 38), ("searchlight", 77, 66), ("searchlight", 32, 82),
                       ("tent", 12, 76), ("tent", 15, 76), ("tent", 12, 79), ("tent", 15, 79), ("log_pile", 28, 80),
                       ("searchlight", 188, 57), ("searchlight", 208, 57), ("tent", 206, 72), ("tent", 209, 72), ("tent", 206, 75), ("log_pile", 178, 76), ("monument", 197, 68)):
        m.put(kind, x, y)
    for x, y, amount in ((48, 76, 45000), (30, 73, 40000), (100, 104, 35000), (114, 30, 35000), (127, 66, 60000), (148, 50, 40000), (148, 26, 35000), (162, 86, 35000), (178, 44, 40000), (26, 100, 30000)):
        m.supply(x, y, amount)
    m.entries(east=(218, 61), northeast=(217, 10), southeast=(181, 121), town=(123, 58), castle=(199, 64), clearing=(159, 14))
    m.side("player", (57, 68), power=[(67, 66)], barracks=[(67, 74)], depots=[(55, 77)], posts=[(85, 56), (85, 63)], p47s=[(18, 47), (28, 47), (38, 47)],
           riflemen=[(76, 58), (77, 58), (76, 59), (77, 59), (78, 59), (76, 60), (77, 60), (78, 60), (38, 80), (39, 80)], bazookas=[(75, 58), (75, 59), (75, 60)], medics=[(74, 59)], mortars=[(73, 58), (73, 60)],
           shermans=[(84, 59), (84, 61)], greyhounds=[(72, 63)], halftracks=[(74, 63)])
    m.side("enemy", None, bunkers=[(129, 56), (143, 62), (174, 53), (174, 62), (192, 80), (182, 40)],
           posts=[(110, 58), (109, 65), (116, 54), (115, 68), (126, 64), (144, 57), (132, 13), (143, 18), (144, 13), (151, 98), (152, 104), (176, 57), (177, 50), (177, 65), (188, 38), (180, 38), (194, 81), (202, 81), (190, 55), (204, 58), (202, 63), (212, 58), (213, 66), (193, 77), (184, 41), (174, 48), (174, 69), (167, 103), (176, 104)],
           guns=[(112, 56), (146, 61), (156, 99), (146, 14), (179, 54), (179, 62), (186, 40), (200, 79), (192, 63), (206, 62)],
           flaks=[(117, 51), (129, 69), (181, 48), (181, 70), (209, 57), (204, 72), (176, 110)],
           dumps=[(169, 105), (173, 108), (169, 110)], siege=[(209, 42)],
           panzers=[(119, 62), (122, 57), (146, 58), (146, 65), (182, 57), (184, 62), (189, 70), (196, 73), (208, 65), (162, 101)], scouts=[(114, 62), (141, 13), (186, 66)], mortars=[(124, 55), (188, 60), (202, 66), (191, 47), (154, 102)], medics=[(124, 62), (196, 65)],
           soldiers=[(111, 61), (112, 63), (114, 59), (115, 64), (117, 58), (118, 65), (120, 56), (122, 64), (124, 59), (126, 57), (128, 61), (130, 63), (119, 49), (117, 71), (113, 65), (116, 61), (118, 57), (120, 64), (122, 60), (125, 63), (127, 60), (123, 66), (145, 63), (146, 57), (147, 62), (148, 58), (150, 61),
                     (130, 14), (131, 17), (144, 15), (145, 18), (147, 16), (149, 14),
                     (152, 100), (153, 103), (155, 101), (156, 103), (154, 98), (166, 105), (167, 108), (172, 104), (175, 107), (177, 109), (172, 112),
                     (175, 56), (175, 60), (178, 58), (180, 60), (181, 55), (184, 58), (187, 63), (189, 65), (191, 59), (194, 60), (197, 63), (200, 61), (203, 60), (205, 65), (207, 60), (186, 43), (183, 43), (189, 43), (187, 46), (195, 78), (198, 77), (201, 77), (203, 78), (196, 70), (201, 70), (183, 72), (185, 70), (210, 52), (211, 56), (191, 68), (193, 70), (204, 67), (206, 69), (199, 72), (188, 52), (185, 54), (190, 75)],
           hard=[(113, 60), (123, 61), (148, 60), (145, 16), (154, 104), (180, 57), (190, 61), (197, 59), (199, 74), (186, 48), (204, 63)])
    m.place(("norman_church", 114, 51), ("town_hall", 125, 52), ("inn_1", 110, 69), ("half_timbered_1", 105, 57), ("stone_house_1", 112, 47), ("half_timbered_2_y", 131, 66), ("stone_house_3", 127, 47), ("stone_house_2", 103, 66), ("stone_farm_1", 148, 65), ("stone_house_1_y", 152, 54), ("half_timbered_1_y", 156, 63), ("stone_house_3_y", 154, 66),
            ("stone_barn", 105, 72), ("smithy", 124, 71), ("well", 119, 66), ("stone_ruin_1", 109, 53), ("stone_ruin_2", 132, 54))
    m.street(main, NORMAN, 0.55, 0.62, gap=(0, 1))
    m.street(main, NORMAN, 0.69, 0.75, gap=(1, 2))
    m.street(street, NORMAN, 0.12, 0.6, gap=(0, 2))
    m.street(lane, NORMAN, 0.1, 0.5, gap=(0, 2))
    m.street(south, NORMAN, 0.2, 0.32, gap=(4, 9))
    for x, y, kinds in ((14, 104, NORMAN_FARM[1]), (52, 92, NORMAN_FARM[2]), (166, 72, NORMAN_FARM[1]), (114, 110, NORMAN_FARM[2]), (88, 24, NORMAN_FARM[1]), (196, 24, NORMAN_FARM[2])):
        m.farm(x, y, kinds)
    m.place(("windmill", 102, 80), ("windmill", 156, 112), ("hayrick", 82, 90), ("hayrick", 101, 66), ("stone_ruin_1", 96, 53), ("cart", 93, 65), ("cart", 117, 57), ("cart", 153, 58), ("log_pile", 126, 20), ("hayrick", 58, 112), ("shed", 166, 112), ("barn", 210, 92))
    for x, y, w, h, turn in ((82, 100, 14, 8, 0.1), (97, 47, 9, 7, 0.1), (101, 72, 7, 6, -0.1), (106, 102, 9, 7, -0.1), (132, 88, 12, 8, 0.1), (130, 112, 14, 9, 0.05), (162, 48, 9, 9, 0.1), (208, 116, 14, 8, 0.0), (40, 112, 14, 9, 0.1), (176, 86, 9, 6, 0.0), (106, 6, 12, 7, 0.1), (204, 34 - 18, 10, 5, -0.1)):
        m.field(x, y, w, h, "plough", turn)
    for x, y, rx, ry in ((92, 8, 12, 7), (86, 44, 4, 4), (92, 100, 6, 4), (87, 80, 4, 3), (102, 28, 8, 5), (108, 20, 5, 4), (126, 6, 7, 5), (126, 26, 6, 6), (130, 36, 4, 6), (148, 6, 6, 4), (154, 24, 7, 3), (168, 12, 5, 6), (150, 38, 7, 6), (166, 38, 4, 5), (178, 12, 8, 4), (186, 24, 5, 4), (210, 24, 7, 6),
                         (80, 28, 6, 6), (58, 26, 9, 5), (24, 26, 12, 6), (6, 24, 5, 10), (3, 68, 3, 12), (24, 116, 8, 5), (70, 92, 7, 4), (92, 114, 8, 5), (118, 84, 6, 4), (140, 116, 5, 5), (162, 92, 4, 3), (192, 112, 6, 6), (210, 104, 6, 6), (154, 86, 4, 4),
                         (178, 68, 4, 4), (210, 42, 5, 4), (212, 78, 4, 5), (180, 80, 4, 3), (190, 40, 3, 3), (200, 42, 4, 3)):
        m.forest(x, y, rx, ry, 0.5, 0.62)
    m.riverside(0.12)
    m.roadside(0.07)
    m.lone_trees(120)
    return m


BUILDS = (farmland, first_strike, heights, beach, bridgehead, sainte_marguerite, last_stand, forest, station, airfield, castle)

if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    arguments = sys.argv[1:]
    folder = arguments[1] if arguments[:1] == ["--preview"] else None
    names = arguments[2:] if folder else arguments
    for build in BUILDS:
        if not names or build.__name__ in names:
            result = build()
            if folder:
                result.preview(folder)
            result.write()
