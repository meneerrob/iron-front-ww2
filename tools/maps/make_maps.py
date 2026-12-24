#!/usr/bin/env python3
"""Stelt de kaarten samen, controleert ze en schrijft data/maps/*.json.

Gebruik: make_maps.py [map voor voorbeeldplaatjes]
"""
import json
import math
import random
import sys
from collections import deque
from pathlib import Path

OUTPUT = Path(__file__).resolve().parents[2] / "data/maps"
FOOTPRINTS = {
    "farmhouse": (4, 2), "farmhouse_y": (2, 4), "barn": (3, 2), "barn_y": (2, 3), "townhouse_1": (2, 2), "townhouse_1_y": (2, 2),
    "townhouse_2": (2, 2), "townhouse_2_y": (2, 2), "townhouse_3": (2, 2), "townhouse_3_y": (2, 2), "church": (4, 2),
    "house": (3, 2), "house_y": (2, 3), "hayrick": (2, 2), "windmill": (2, 2), "ruin": (3, 2), "stooks": (1, 1),
    "stone_house_1": (2, 2), "stone_house_2": (2, 2), "stone_house_3": (2, 2), "stone_house_1_y": (2, 2), "stone_house_2_y": (2, 2), "stone_house_3_y": (2, 2),
    "stone_farm_1": (4, 2), "stone_farm_2": (4, 2), "stone_farm_1_y": (2, 4), "stone_farm_2_y": (2, 4), "half_timbered_1": (3, 2), "half_timbered_2": (3, 2),
    "half_timbered_1_y": (2, 3), "half_timbered_2_y": (2, 3), "stone_barn": (3, 2), "stone_barn_y": (2, 3), "dovecote": (2, 2), "norman_church": (4, 2),
    "stone_wall": (4, 1), "stone_wall_y": (1, 4), "hedgehog": (1, 1), "barbed_wire": (4, 1), "barbed_wire_y": (1, 4), "beached_boat": (3, 1), "beached_boat_y": (1, 3),
    "fence": (4, 1), "fence_y": (1, 4), "hedge_x": (5, 1), "hedge_y": (1, 5),
    "cliff_9x2": (9, 2), "cliff_11x2": (11, 2), "cliff_10x3": (10, 3), "cliff_3x8": (3, 8), "bridge": (6, 2), "bridge_y": (2, 6),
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
    **{f"tree_{i}": (1, 1) for i in range(5)},
}
RIVER_WIDTH = 4


class Map:
    def __init__(self, name, size, river_axis, river, crossings, seed):
        self.name, self.size, self.axis, self.river, self.rng = name, size, river_axis, river, random.Random(seed)
        self.w, self.h = size if isinstance(size, tuple) else (size, size)
        self.crossings = crossings
        self.problems = []
        self.data = {"size": [self.w, self.h], "terrain": [], "scenery": [], "obstacles": [], "supplies": []}
        self.ground = [["grass"] * self.w for _ in range(self.h)]
        self.taken = [[False] * self.w for _ in range(self.h)]

    # --- Terrein -----------------------------------------------------------

    def fill(self, x, y, w, h, kind):
        self.data["terrain"].append([kind, x, y, w, h])
        for j in range(max(0, y), min(self.h, y + h)):
            for i in range(max(0, x), min(self.w, x + w)):
                self.ground[j][i] = kind

    def disc(self, x, y, r, kind="dirt"):
        for j in range(-r, r + 1):
            half = int(math.sqrt(r * r - j * j))
            self.fill(x - half, y + j, half * 2 + 1, 1, kind)

    def river_at(self, i):
        for c in self.crossings:
            if i == c + 1:
                i = c
        base, swing, speed, phase = self.river
        return base + round(swing * math.sin(i * speed + phase))

    def add_river(self):
        for i in range(self.h if self.axis == "y" else self.w):
            at = self.river_at(i)
            self.fill(*((at, i, RIVER_WIDTH, 1) if self.axis == "y" else (i, at, 1, RIVER_WIDTH)), "water")

    def add_bridges(self):
        for c in self.crossings:
            at = self.river_at(c)
            if self.axis == "y":
                self.fill(at, c, RIVER_WIDTH, 2, "bridge")
                self.data["scenery"].append(["bridge", at - 1, c])
            else:
                self.fill(c, at, 2, RIVER_WIDTH, "bridge")
                self.data["scenery"].append(["bridge_y", c, at - 1])

    def cliff(self, kind, x, y):
        w, h = FOOTPRINTS[kind]
        self.fill(x, y, w, h, "cliff")
        self.data["scenery"].append([kind, x, y])

    # --- Obstakels ---------------------------------------------------------

    def can_put(self, kind, x, y, allowed=("grass", "dirt")):
        w, h = FOOTPRINTS[kind]
        return all(0 <= i < self.w and 0 <= j < self.h and not self.taken[j][i] and self.ground[j][i] in allowed
                   for i in range(x, x + w) for j in range(y, y + h))

    def put(self, kind, x, y, allowed=("grass", "dirt")):
        if not self.can_put(kind, x, y, allowed):
            self.problems.append(f"geen plaats voor {kind} op {x},{y}")
            return
        w, h = FOOTPRINTS[kind]
        for j in range(y, y + h):
            for i in range(x, x + w):
                self.taken[j][i] = True
        self.data["obstacles"].append([kind, x, y])

    def reserve(self, x, y, w, h):
        for j in range(max(0, y), min(self.h, y + h)):
            for i in range(max(0, x), min(self.w, x + w)):
                self.taken[j][i] = True

    def farm(self, x, y, kind="farmhouse"):
        """Erf van 11 bij 9 cellen met een boerderij, bijgebouwen en hooi."""
        self.disc(x + 5, y + 4, 4)
        layouts = {
            "farmhouse": (("farmhouse", 3, 1), ("barn_y", 8, 4), ("hayrick", 1, 5), ("fence_y", 0, 0), ("well", 5, 5)),
            "farmhouse_y": (("farmhouse_y", 1, 2), ("barn", 5, 0), ("hayrick", 8, 5), ("fence", 4, 8), ("shed", 5, 5)),
            "long": (("hay_barn_y", 8, 4), ("hayrick", 1, 5), ("shed", 5, 6), ("well", 5, 4)),
            "square": (("barn", 7, 6), ("greenhouse", 1, 6), ("hayrick", 8, 1), ("fence_y", 0, 0), ("well", 6, 5)),
        }
        base, _, number = kind.partition("_") if kind[:4] in ("long", "squa") else (kind, "", "")
        if number:
            self.put(f"{base}_farm_{number}", x + (2 if base == "long" else 3), y + 1)
        for name, i, j in layouts[base]:
            self.put(name, x + i, y + j)
        for name, i, j in (("tree_0", 0, 7), ("tree_3", 10, 1), ("tree_1", 10, 8)):
            if self.can_put(name, x + i, y + j):
                self.put(name, x + i, y + j)

    def field(self, x, y, w, h, kind):
        """Akker; graan krijgt een paar schoven langs de rand."""
        self.fill(x, y, w, h, kind)
        if kind == "wheat":
            for i in range(x + 1, x + w - 1, 3):
                if self.can_put("stooks", i, y + h):
                    self.put("stooks", i, y + h)

    def forest(self, x, y, r, density=0.42):
        for j in range(y - r, y + r + 1):
            for i in range(x - r, x + r + 1):
                chance = density * (1.2 - math.hypot(i - x, j - y) / r)
                kind = self.rng.choice(("tree_0", "tree_1", "tree_2", "tree_2", "tree_3", "tree_4"))
                if self.rng.random() < chance and self.can_put(kind, i, j, ("grass",)):
                    self.put(kind, i, j)

    def lone_trees(self, count):
        while count > 0:
            i, j = self.rng.randrange(self.w), self.rng.randrange(self.h)
            kind = f"tree_{self.rng.randrange(5)}"
            if self.can_put(kind, i, j, ("grass",)):
                self.put(kind, i, j)
                count -= 1

    def supply(self, x, y, amount):
        self.data["supplies"].append([x, y, amount])
        self.reserve(x - 2, y - 2, 6, 6)

    def side(self, name, yard, **groups):
        """Beginopstelling van een partij; houdt de cellen vrij."""
        self.data[name] = {k: [list(c) for c in v] for k, v in groups.items()}
        if yard:
            self.data[name] = {"yard": list(yard), **self.data[name]}
            self.reserve(yard[0] - 5, yard[1] - 5, 13, 13)
        for cells in groups.values():
            for x, y in cells:
                self.reserve(x, y, 1, 1)

    # --- Controle ----------------------------------------------------------

    def check(self):
        blocked = [[self.ground[j][i] in ("water", "cliff") for i in range(self.w)] for j in range(self.h)]
        for kind, x, y in self.data["obstacles"]:
            w, h = FOOTPRINTS[kind]
            for j in range(y, y + h):
                for i in range(x, x + w):
                    assert not blocked[j][i], f"{self.name}: {kind} op {x},{y} overlapt"
                    blocked[j][i] = True
        for kind, x, y in self.data["scenery"]:
            w, h = FOOTPRINTS[kind]
            if kind.startswith("cliff"):
                assert all(self.ground[j][i] == "cliff" for i in range(x, x + w) for j in range(y, y + h)), (kind, x, y)
        player = self.data["player"]
        start = (player["yard"][0] + 4, player["yard"][1] + 4) if "yard" in player else tuple(next(iter(player.values()))[0])
        seen, queue = {start}, deque([start])
        while queue:
            i, j = queue.popleft()
            for a, b in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
                if 0 <= a < self.w and 0 <= b < self.h and not blocked[b][a] and (a, b) not in seen:
                    seen.add((a, b))
                    queue.append((a, b))
        goals = [(x - 1, y) for x, y, _ in self.data["supplies"]]
        for name in ("player", "enemy"):
            for key, cells in self.data[name].items():
                for x, y in ([cells] if key == "yard" else cells):
                    assert not blocked[y][x], f"{self.name}: {name} {key} {x},{y} staat niet vrij"
                    goals.append((x, y))
        goals += [tuple(cell) for cell in self.data.get("entries", {}).values()]
        for goal in goals:
            assert goal in seen, f"{self.name}: {goal} is onbereikbaar"

    def write(self):
        if self.problems:
            raise SystemExit(f"{self.name}: " + "; ".join(self.problems))
        self.check()
        lines = []
        for key, value in self.data.items():
            if isinstance(value, list) and value and isinstance(value[0], list):
                rows = ",\n".join("    " + ", ".join(json.dumps(v) for v in value[i:i + 6]) for i in range(0, len(value), 6))
                lines.append(f'  "{key}": [\n{rows}\n  ]')
            else:
                lines.append(f'  "{key}": {json.dumps(value)}')
        (OUTPUT / f"{self.name}.json").write_text("{\n" + ",\n".join(lines) + "\n}\n")
        print(self.name, len(self.data["obstacles"]), "obstakels")

    def preview(self, folder):
        from PIL import Image, ImageDraw
        c = 9
        colors = {"grass": (88, 104, 48), "dirt": (126, 100, 68), "road": (150, 130, 100), "water": (50, 90, 105), "cliff": (140, 135, 120),
                  "bridge": (120, 85, 55), "wheat": (205, 175, 85), "plough": (96, 68, 44), "sand": (214, 194, 148)}
        image = Image.new("RGB", (self.w * c, self.h * c))
        draw = ImageDraw.Draw(image)
        for j in range(self.h):
            for i in range(self.w):
                draw.rectangle((i * c, j * c, i * c + c - 1, j * c + c - 1), fill=colors[self.ground[j][i]])
        for kind, x, y in self.data["obstacles"]:
            w, h = FOOTPRINTS[kind]
            color = (30, 60, 25) if kind[:4] in ("tree", "hedg") else (190, 60, 45) if kind[:4] not in ("supp", "fenc") and w * h >= 4 else (150, 60, 120)
            draw.rectangle((x * c, y * c, (x + w) * c - 2, (y + h) * c - 2), fill=color)
        for x, y, _ in self.data["supplies"]:
            draw.rectangle((x * c, y * c, (x + 2) * c, (y + 2) * c), fill=(255, 220, 60), outline=(0, 0, 0))
        for name, color in (("player", (90, 255, 90)), ("enemy", (255, 40, 30))):
            for key, cells in self.data[name].items():
                for x, y in ([cells] if key == "yard" else cells):
                    s = 3 if key == "yard" else 1
                    draw.rectangle((x * c, y * c, (x + s) * c, (y + s) * c), fill=color, outline=(0, 0, 0))
        image.save(Path(folder) / f"{self.name}.png")


def coast(y):
    """Eerste cel zand van de kust van Normandië."""
    return 11 + round(2 * math.sin(y * 0.13))


def hedged_field(m, x, y, w, h, kind):
    """Akker met heggen eromheen, zoals het bocagelandschap; hier en daar een opening."""
    m.field(x, y, w, h, kind)
    for i in range(x, x + w - 4, 6):
        for at in (y - 1, y + h):
            if m.can_put("hedge_x", i, at):
                m.put("hedge_x", i, at)
    for j in range(y, y + h - 4, 6):
        for at in (x - 1, x + w):
            if m.can_put("hedge_y", at, j):
                m.put("hedge_y", at, j)


def norman_farm(m, x, y, style):
    """Hoeve rond een erf van 12 bij 9 cellen, met muurtjes."""
    m.disc(x + 5, y + 4, 4)
    for kind, i, j in ((f"stone_farm_{style}", 3, 0), ("stone_barn_y", 9, 3), ("dovecote", 0, 2), ("stone_wall", 3, 8), ("hayrick", 1, 5), ("well", 5, 4)):
        m.put(kind, x + i, y + j)


def coast_region(m):
    """Het gebied van missie 1: strand, twee doorgangen in de kliffen, gehucht Saint-Clair en twee hoeves."""
    for y in range(m.h):
        c = coast(y)
        m.fill(0, y, c, 1, "water")
        m.fill(c, y, 23 + (1 if y % 5 < 2 else 0) - c, 1, "sand")
    for y in (0, 8, 16, 36, 44, 58, 66):
        m.cliff("cliff_3x8", 22, y)
    m.fill(21, 24, 7, 12, "sand")
    m.fill(21, 52, 6, 6, "sand")
    m.disc(29, 30, 3)
    m.disc(50, 31, 7)
    m.fill(23, 30, m.w - 23, 2, "road")
    m.fill(50, 0, 2, m.h, "road")


def coast_obstacles(m):
    for y in range(4, m.h - 3, 5):
        if not 26 <= y <= 37:
            for dx in (1, 4):
                at = (coast(y) + dx, y + (dx > 1) * 2)
                if m.can_put("hedgehog", *at, ("sand",)):
                    m.put("hedgehog", *at, ("sand",))
    for y in (9, 15, 21, 38, 43, 48):
        m.put("barbed_wire_y", 20, y, ("sand",))
    m.put("beached_boat_y", 16, 61, ("sand",))
    m.put("beached_boat", 15, 67, ("sand",))
    # Saint-Clair
    for kind, x, y in (("norman_church", 45, 27), ("half_timbered_1", 53, 28), ("stone_house_1", 57, 28), ("stone_house_2_y", 41, 28),
                       ("stone_house_3", 44, 33), ("half_timbered_2", 47, 33), ("stone_house_1_y", 53, 33), ("stone_farm_2_y", 57, 33), ("well", 48, 29),
                       ("stone_house_2", 53, 24), ("ruin", 46, 23), ("stone_wall", 40, 33), ("shed", 56, 25)):
        m.put(kind, x, y)
    norman_farm(m, 34, 8, 1)
    norman_farm(m, 55, 60, 2)
    for x, y, w, h, kind in ((33, 20, 10, 6, "wheat"), (53, 5, 11, 7, "plough"), (53, 14, 11, 7, "wheat"), (35, 38, 11, 7, "wheat"),
                             (54, 40, 10, 7, "plough"), (54, 50, 10, 7, "wheat"), (38, 49, 10, 6, "plough")):
        hedged_field(m, x, y, w, h, kind)


def beach():
    """Missie 1: landing en opmars naar Saint-Clair."""
    m = Map("beach", (68, 74), "y", (0, 0, 0, 0), (), 61)
    coast_region(m)
    m.data["landing"] = [[coast(y), y] for y in (28, 31, 34)]
    m.data["reinforcement"] = [coast(37), 37]
    m.side("player", None, start=[(coast(31) + 2, 31)])
    m.side("enemy", None, beach=[(16, 12), (18, 14), (17, 17), (17, 46), (18, 49), (16, 51), (18, 54)],
           exit_bunkers=[(26, 26)], exit_posts=[(26, 34)], exit_soldiers=[(28, 28), (29, 33), (30, 30), (28, 35)],
           patrol=[(37, 30), (38, 31), (37, 32)], patrol_scouts=[(39, 30)],
           village_posts=[(43, 31), (52, 37)], village_guns=[(52, 29)],
           village_soldiers=[(46, 30), (47, 31), (49, 32), (52, 32), (55, 31), (49, 25), (45, 36), (56, 36)], village_scouts=[(54, 32)],
           farm_soldiers=[(38, 13), (41, 11), (43, 14), (59, 65), (61, 63), (58, 67)],
           counter=[(60, 30), (61, 31), (60, 32), (61, 29), (62, 30)], counter_scouts=[(63, 31)],
           hard=[(20, 31), (31, 32), (47, 29), (50, 34), (57, 31), (40, 14), (62, 65)])
    m.reserve(28, 24, 5, 14)
    coast_obstacles(m)
    for x, y, r in ((30, 4, 3), (30, 18, 3), (46, 5, 3), (30, 44, 4), (31, 52, 3), (32, 66, 5), (45, 66, 4), (65, 25, 3), (65, 36, 3)):
        m.forest(x, y, r)
    m.lone_trees(26)
    return m


def bridgehead():
    """Missie 2: eerste basis achter het strand, vijandelijke basis landinwaarts."""
    m = Map("bridgehead", (112, 74), "y", (74, 3, 0.09, 0.5), (30, 56), 62)
    coast_region(m)
    m.fill(33, 56, 79, 2, "road")
    m.fill(92, 0, 2, 74, "road")
    m.disc(36, 63, 7)
    m.disc(98, 14, 8)
    for x, y, r in ((29, 70, 3), (68, 44, 3), (103, 50, 3), (72, 12, 3), (105, 8, 3)):
        m.disc(x, y, r)
    m.add_river()
    m.add_bridges()
    for kind, x, y in (("cliff_9x2", 80, 38), ("cliff_3x8", 84, 14), ("cliff_10x3", 96, 38), ("cliff_9x2", 60, 70)):
        m.cliff(kind, x, y)
    m.side("player", (35, 62), riflemen=[(42, 60), (43, 60), (42, 61), (43, 61), (42, 62), (43, 62)], bazookas=[(42, 63), (43, 63)], greyhounds=[(45, 60)])
    m.side("enemy", (97, 12), posts=[(81, 29), (80, 55)], soldiers=[(82, 31), (81, 33), (82, 57), (81, 58), (72, 10), (74, 14), (102, 48), (105, 52), (94, 18), (96, 19)],
           scouts=[(93, 20)])
    for x, y, amount in ((28, 69, 25000), (68, 43, 20000), (105, 7, 25000), (103, 49, 20000), (71, 11, 20000)):
        m.supply(x, y, amount)
    coast_obstacles(m)
    norman_farm(m, 80, 60, 1)
    norman_farm(m, 95, 21, 2)
    for kind, x, y in (("half_timbered_2", 87, 27), ("stone_house_3", 84, 26), ("stone_house_1", 83, 33), ("stone_barn", 87, 33), ("stone_house_2", 95, 53), ("half_timbered_1", 98, 53),
                       ("stone_house_3_y", 95, 59), ("ruin", 67, 27), ("dovecote", 66, 33), ("stone_wall", 88, 53)):
        m.put(kind, x, y)
    for x, y, w, h, kind in ((67, 16, 6, 9, "wheat"), (56, 1, 10, 3, "wheat"), (80, 41, 10, 9, "wheat"), (97, 60, 12, 9, "wheat"), (97, 42, 10, 5, "plough"), (80, 2, 10, 9, "plough")):
        hedged_field(m, x, y, w, h, kind)
    for x, y, r in ((30, 4, 3), (30, 18, 3), (46, 5, 3), (30, 44, 4), (47, 70, 3), (67, 36, 3), (78, 20, 4), (108, 30, 4), (107, 20, 3), (87, 21, 3), (66, 66, 3), (90, 70, 3), (109, 72, 3)):
        m.forest(x, y, r)
    m.lone_trees(40)
    return m


def village_ground(m, supplies):
    """Grond van Sainte-Marguerite: kruispunt met plein, een riviertje in het oosten en kliffen."""
    for x, y, r in ((63, 45, 6), (34, 49, 7), (15, 73, 8), (31, 55, 3), (9, 80, 3), (24, 27, 3), (78, 64, 3), (100, 13, 3)):
        m.disc(x, y, r)
    m.add_river()
    for road in ((0, 44, m.w, 2), (0, 74, m.w, 2), (62, 0, 2, m.h), (22, 44, 2, 31)):
        m.fill(*road, "road")
    m.add_bridges()
    for kind, x, y in (("cliff_11x2", 38, 24), ("cliff_3x8", 44, 60), ("cliff_9x2", 72, 80), ("cliff_3x8", 78, 10), ("cliff_9x2", 6, 36)):
        m.cliff(kind, x, y)
    for (x, y), amount in zip(((8, 80), (30, 55), (23, 27), (77, 64), (99, 12)), supplies):
        m.supply(x, y, amount)


def village_obstacles(m, damaged=()):
    """Huizen, hoeves, akkers en bos. Van beschadigde huizen staat alleen nog een ruïne."""
    m.reserve(58, 40, 11, 11)
    for kind, x, y in (("norman_church", 57, 37), ("half_timbered_1", 65, 37), ("stone_house_1", 69, 37), ("stone_house_2", 57, 52), ("half_timbered_2", 53, 52),
                       ("stone_house_3", 65, 52), ("stone_farm_1", 68, 52), ("stone_house_1_y", 55, 40), ("half_timbered_1_y", 55, 47), ("half_timbered_2_y", 70, 40),
                       ("stone_house_2_y", 70, 47), ("stone_house_2", 50, 42), ("stone_house_3", 49, 47), ("half_timbered_2", 74, 41), ("stone_barn", 74, 47),
                       ("stone_house_1", 79, 41), ("stone_farm_2_y", 65, 30), ("stone_house_3_y", 59, 31), ("half_timbered_1_y", 59, 26), ("stone_house_2_y", 65, 25),
                       ("stone_house_1_y", 59, 57), ("stone_farm_1_y", 65, 57), ("half_timbered_2_y", 59, 62), ("dovecote", 53, 36), ("stone_barn_y", 74, 53),
                       ("stone_wall", 48, 40), ("stone_wall", 75, 38), ("stone_wall_y", 53, 47), ("stone_wall_y", 68, 60), ("shed", 72, 50), ("well", 61, 38)):
        x_size, y_size = FOOTPRINTS[kind]
        if (x, y) in damaged:
            kind = "ruin" if x_size == 3 else "ruin_y" if y_size == 3 else "hedgehog"
        m.put(kind, x, y)
    norman_farm(m, 31, 62, 1)
    norman_farm(m, 74, 24, 2)
    norman_farm(m, 6, 14, 2)
    norman_farm(m, 48, 78, 1)
    for x, y, w, h, kind in ((40, 29, 11, 9, "wheat"), (26, 31, 10, 9, "plough"), (42, 50, 7, 8, "wheat"), (48, 62, 9, 9, "plough"), (71, 67, 12, 6, "wheat"),
                             (74, 57, 12, 5, "plough"), (4, 52, 13, 9, "wheat"), (40, 8, 14, 9, "plough"), (24, 8, 12, 11, "wheat"), (66, 8, 10, 9, "wheat"),
                             (25, 78, 14, 10, "wheat"), (84, 28, 5, 10, "wheat"), (98, 24, 6, 14, "plough"), (98, 52, 6, 16, "wheat"), (66, 82, 5, 8, "plough")):
        hedged_field(m, x, y, w, h, kind)
    for x, y, r in ((4, 5, 4), (18, 6, 4), (38, 4, 3), (56, 6, 3), (54, 21, 4), (70, 20, 3), (86, 20, 4), (100, 40, 3), (4, 43, 3), (12, 32, 3), (28, 66, 3),
                    (52, 73, 3), (42, 88, 3), (58, 86, 4), (84, 86, 4), (100, 84, 5), (100, 4, 4), (84, 5, 4), (17, 87, 3), (45, 20, 3), (84, 70, 3)):
        m.forest(x, y, r)
    m.lone_trees(45)


def sainte_marguerite():
    """Missie 3: basis in het zuidwesten, zwaar verdedigd dorp."""
    m = Map("sainte_marguerite", (106, 92), "y", (90, 2, 0.08, 0.9), (44, 74), 63)
    village_ground(m, (25000, 25000, 20000, 20000, 25000))
    m.data["entries"] = {"north": [62, 1], "west": [1, 44], "northwest": [22, 1]}
    m.side("player", (14, 72), riflemen=[(21, 70), (22, 70), (23, 70), (21, 71), (22, 71), (23, 71)], bazookas=[(21, 72), (22, 72), (23, 72)],
           greyhounds=[(24, 76)], shermans=[(26, 73), (26, 76)])
    m.side("enemy", None,
           west_bunkers=[(45, 41), (45, 47)], west_posts=[(43, 43)], west_guns=[(47, 43), (44, 49), (52, 46)], south_posts=[(60, 67)], south_bunkers=[(64, 63)], south_guns=[(64, 66), (61, 58)],
           bunkers=[(66, 41), (58, 49)], posts=[(64, 35), (57, 43), (72, 46), (64, 53)], guns=[(60, 41), (66, 49), (61, 34), (56, 46), (64, 39)],
           panzers=[(61, 47), (65, 45), (62, 56), (54, 45), (63, 42), (49, 45)], scouts=[(57, 46), (72, 45), (62, 33)], mortars=[(56, 45), (64, 56), (68, 46), (63, 38), (59, 42), (53, 46)],
           soldiers=[(44, 44), (46, 45), (47, 46), (44, 50), (50, 45), (53, 44), (61, 64), (62, 65), (63, 63), (61, 60), (59, 44), (60, 48), (64, 43),
                     (66, 47), (63, 50), (62, 40), (70, 45), (75, 45), (62, 30), (63, 28), (78, 46), (57, 55), (48, 44), (51, 45), (62, 60), (63, 58), (60, 46), (65, 43), (67, 45), (62, 51)],
           supply_posts=[(33, 53)], supply_soldiers=[(28, 58), (32, 58), (29, 53), (26, 29), (22, 30), (27, 26)],
           hard=[(48, 45), (55, 45), (62, 54), (64, 47), (60, 43), (73, 44), (63, 61), (45, 52)])
    village_obstacles(m)
    return m


def last_stand():
    """Missie 4: hetzelfde dorp, nu gehavend en van de speler. De vijand komt van de randen."""
    m = Map("last_stand", (106, 92), "y", (90, 2, 0.08, 0.9), (44, 74), 63)
    village_ground(m, (6000, 9000, 6000, 6000, 6000))
    m.data["entries"] = {"north": [62, 1], "east": [104, 44], "southeast": [104, 74], "south": [62, 90], "west": [1, 44]}
    m.side("player", (32, 47), power=[(38, 47), (38, 50)], depots=[(32, 51)], barracks=[(35, 51)], posts=[(64, 36), (74, 44)], guns=[(73, 46)],
           riflemen=[(60, 42), (61, 42), (64, 42), (65, 42), (67, 44), (67, 45), (66, 47), (60, 47)], bazookas=[(64, 41), (68, 44), (68, 46)],
           mortars=[(60, 45), (61, 46)], shermans=[(65, 44), (63, 48)], greyhounds=[(58, 45)], trucks=[(34, 56)])
    m.side("enemy", None)
    village_obstacles(m, {(69, 37), (70, 40), (74, 41), (65, 25), (59, 26), (59, 62), (53, 52), (74, 53), (70, 47)})
    return m


def first_strike():
    """Missie: rivierdal met drie bruggen, dorpen en boerderijen."""
    m = Map("first_strike", 104, "y", (49, 7, 0.085, 0.4), (22, 52, 80), 44)
    m.disc(17, 87, 9)
    m.disc(88, 15, 9)
    for x, y, r in ((33, 52, 6), (72, 53, 5), (11, 12, 3), (93, 88, 4), (61, 81, 3), (61, 23, 3), (62, 52, 3), (84, 60, 3), (31, 28, 3)):
        m.disc(x, y, r)
    m.add_river()
    for kind, x, y in (("cliff_11x2", 26, 38), ("cliff_3x8", 5, 42), ("cliff_10x3", 64, 38), ("cliff_9x2", 90, 44), ("cliff_3x8", 72, 66),
                       ("cliff_3x8", 34, 88), ("cliff_9x2", 4, 28), ("cliff_11x2", 66, 8), ("cliff_10x3", 80, 94), ("cliff_9x2", 34, 12)):
        m.cliff(kind, x, y)
    for road in ((0, 22, 104, 2), (0, 52, 104, 2), (0, 80, 104, 2), (20, 22, 2, 61), (82, 22, 2, 60)):
        m.fill(*road, "road")
    m.add_bridges()
    m.side("player", (18, 85), riflemen=[(x, 85) for x in range(24, 30)], bazookas=[(24, 84), (25, 84)])
    m.side("enemy", (86, 14), posts=[(60, 76), (60, 48)], scouts=[(90, 21)], guns=[(61, 78), (61, 83), (60, 20), (60, 25), (61, 50), (61, 55)],
           panzers=[(63, 80), (63, 22), (64, 52), (89, 20)],
           soldiers=[(62, 85), (63, 82), (62, 26), (63, 56), (12, 16), (15, 13), (33, 51), (37, 54), (39, 51),
                     (90, 86), (96, 85), (86, 20), (93, 18), (82, 58), (73, 56)])
    for x, y, amount in ((7, 90, 25000), (33, 56, 20000), (10, 11, 20000), (95, 9, 16000), (93, 89, 25000), (86, 60, 20000), (31, 28, 15000)):
        m.supply(x, y, amount)
    # Dorp aan de middelste weg, met de kerk aan het plein.
    m.put("church", 34, 48)
    for kind, x, y in (("rowhouses_1", 22, 50), ("inn_1", 27, 50), ("town_hall", 30, 46), ("villa_1", 40, 49), ("school", 24, 46), ("cottage_1", 29, 43),
                       ("cottage_3", 39, 44), ("shed", 33, 45), ("well", 32, 50), ("cottage_2", 22, 54), ("villa_2_y", 25, 54), ("townhouse_1", 28, 54),
                       ("smithy", 37, 55), ("water_tower", 22, 42), ("hedge_x", 23, 49), ("greenhouse", 34, 44)):
        m.put(kind, x, y)
    # Gehucht aan de overkant.
    for kind, x, y in (("rowhouses_2", 68, 50), ("cottage_1_y", 73, 50), ("inn_2", 76, 50), ("ruin", 67, 55), ("townhouse_2", 71, 55), ("smithy_y", 77, 55),
                       ("ruin_y", 58, 60), ("villa_2", 79, 49), ("dairy", 85, 76), ("cottage_3_y", 84, 73), ("cottage_2_y", 23, 19), ("shed", 26, 20), ("cottage_1", 78, 24)):
        m.put(kind, x, y)
    m.put("windmill", 30, 32)
    m.put("windmill", 95, 70)
    m.farm(5, 57, "long_1")
    m.farm(27, 66, "farmhouse_y")
    m.farm(6, 33, "square_1")
    m.farm(87, 34, "farmhouse_y")
    m.farm(64, 28, "long_2")
    m.farm(66, 84, "square_2")
    for x, y, w, h, kind in ((5, 67, 10, 8, "wheat"), (39, 66, 7, 9, "plough"), (24, 77, 16, 3, "wheat"),
                             (23, 25, 6, 9, "plough"), (76, 27, 5, 9, "wheat"), (86, 26, 14, 7, "plough"), (78, 84, 11, 7, "wheat"),
                             (64, 68, 7, 10, "wheat"), (76, 68, 5, 9, "plough"), (22, 58, 7, 6, "wheat"), (86, 48, 12, 4, "wheat"), (36, 25, 8, 9, "wheat")):
        m.field(x, y, w, h, kind)
    for kind, x, y in (("hedge_x", 5, 76), ("hedge_x", 10, 76), ("hedge_x", 86, 33), ("hedge_x", 91, 33),
                       ("fence_y", 98, 48), ("hedge_y", 45, 26)):
        m.put(kind, x, y)
    for x, y, r in ((4, 82, 4), (44, 88, 6), (30, 97, 6), (62, 96, 7), (98, 78, 5), (97, 64, 5), (54, 66, 5), (43, 34, 5), (55, 38, 6), (72, 16, 6),
                    (52, 8, 6), (24, 8, 6), (24, 16, 4), (4, 20, 4), (12, 48, 4), (98, 28, 4), (76, 60, 4), (44, 60, 4), (100, 98, 5), (68, 74, 3), (90, 72, 4)):
        m.forest(x, y, r)
    m.lone_trees(50)
    return m


def farmland():
    """Vrij gevecht: de rivier loopt van west naar oost, met twee bruggen."""
    m = Map("farmland", 100, "x", (48, 6, 0.09, 1.1), (24, 72), 7)
    m.disc(18, 17, 9)
    m.disc(80, 80, 9)
    for x, y, r in ((50, 26, 6), (48, 74, 6), (87, 13, 3), (11, 86, 3), (25, 59, 3), (73, 39, 3), (50, 40, 3), (50, 62, 3)):
        m.disc(x, y, r)
    m.add_river()
    for kind, x, y in (("cliff_11x2", 34, 38), ("cliff_11x2", 54, 60), ("cliff_3x8", 6, 32), ("cliff_3x8", 91, 60), ("cliff_10x3", 62, 8), ("cliff_10x3", 28, 88),
                       ("cliff_9x2", 87, 20), ("cliff_9x2", 10, 70)):
        m.cliff(kind, x, y)
    for road in ((24, 0, 2, 100), (72, 0, 2, 100), (0, 28, 100, 2), (0, 72, 100, 2)):
        m.fill(*road, "road")
    m.add_bridges()
    m.side("player", (17, 15), riflemen=[(x, 21) for x in range(17, 23)], bazookas=[(18, 22), (19, 22)], shermans=[(24, 20), (24, 23)])
    m.side("enemy", (79, 78), guns=[(27, 57), (70, 59)], posts=[(22, 58)], panzers=[(76, 76)],
           soldiers=[(21, 59), (76, 61), (86, 16), (84, 12), (10, 84), (14, 87), (47, 71), (51, 76), (75, 80), (78, 75)])
    for x, y, amount in ((9, 11, 25000), (87, 87, 25000), (87, 12, 20000), (10, 86, 20000), (50, 24, 20000), (47, 75, 20000)):
        m.supply(x, y, amount)
    # Dorp in het noorden, gehucht in het zuiden.
    m.put("church", 44, 25)
    for kind, x, y in (("town_hall", 40, 25), ("rowhouses_2", 55, 26), ("villa_1", 60, 26), ("cottage_1", 63, 26), ("inn_1", 38, 31), ("cottage_2_y", 42, 31),
                       ("smithy", 45, 31), ("school", 49, 31), ("villa_2_y", 54, 31), ("cottage_3", 57, 31), ("ruin", 60, 31), ("well", 49, 30), ("shed", 57, 34),
                       ("greenhouse", 53, 34), ("water_tower", 67, 30)):
        m.put(kind, x, y)
    for kind, x, y in (("rowhouses_1", 38, 70), ("cottage_1_y", 43, 70), ("inn_2", 52, 70), ("townhouse_2", 56, 70), ("villa_1_y", 41, 75), ("ruin_y", 53, 75),
                       ("cottage_3_y", 57, 75), ("shed", 60, 75), ("dairy", 27, 68), ("cottage_2", 67, 75), ("cottage_1", 13, 25), ("cottage_3_y", 16, 25), ("shed", 19, 26)):
        m.put(kind, x, y)
    m.put("windmill", 36, 14)
    m.put("windmill", 63, 87)
    m.farm(76, 31, "square_1")
    m.farm(30, 4, "farmhouse_y")
    m.farm(9, 60, "long_1")
    m.farm(58, 37)
    m.farm(36, 59, "square_2")
    m.farm(61, 89, "long_2")
    for x, y, w, h, kind in ((42, 4, 14, 9, "wheat"), (42, 15, 12, 6, "plough"), (57, 13, 12, 8, "wheat"), (28, 19, 10, 7, "wheat"), (89, 31, 8, 9, "wheat"),
                             (76, 17, 9, 8, "plough"), (12, 34, 10, 8, "wheat"), (28, 32, 11, 5, "plough"), (30, 76, 10, 8, "wheat"), (42, 80, 14, 8, "plough"),
                             (57, 79, 12, 6, "wheat"), (12, 74, 9, 7, "plough"), (77, 62, 11, 7, "wheat"), (58, 64, 11, 6, "plough"), (43, 90, 14, 7, "wheat")):
        m.field(x, y, w, h, kind)
    for kind, x, y in (("hedge_x", 42, 14), ("hedge_x", 47, 14), ("hedge_y", 56, 5), ("hedge_x", 76, 26), ("hedge_x", 78, 61), ("hedge_x", 83, 61),
                       ("hedge_x", 43, 89), ("hedge_x", 48, 89), ("fence_y", 41, 80), ("fence", 13, 43), ("fence", 28, 18)):
        m.put(kind, x, y)
    for x, y, r in ((4, 24, 4), (30, 45, 5), (44, 38, 4), (92, 48, 5), (82, 46, 5), (62, 22, 3), (94, 24, 4), (80, 6, 6), (58, 4, 4), (7, 50, 5), (16, 50, 4),
                    (50, 56, 5), (36, 54, 4), (66, 68, 3), (92, 72, 4), (96, 94, 4), (78, 96, 4), (20, 94, 5), (4, 66, 4), (35, 95, 4), (58, 56, 3), (70, 34, 3)):
        m.forest(x, y, r)
    m.lone_trees(50)
    return m


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for build in (farmland, first_strike, beach, bridgehead, sainte_marguerite, last_stand):
        result = build()
        if len(sys.argv) > 1:
            result.preview(sys.argv[1])
        result.write()
