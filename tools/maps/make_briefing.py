#!/usr/bin/env python3
"""Tekent de kaartjes bij de briefings, op basis van de kaarten in data/maps.

Vereist: pip install pillow fonttools brotli
"""
import io
import json
import math
import random
from pathlib import Path

import numpy as np
from fontTools.ttLib import TTFont
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
WIDTH, HEIGHT = 1240, 700
PIXELS = 6  # Van de grondverf, per cel.
DRAW = 2  # Op dubbele grootte tekenen geeft gladde randen.
PAPER = (222, 206, 168)
INK = (58, 46, 34)
RED = (168, 42, 30)
BLUE = (38, 66, 104)
COLORS = {"grass": (190, 188, 138), "dirt": (204, 184, 140), "road": (236, 224, 190), "water": (138, 164, 164), "cliff": (150, 134, 108),
          "bridge": (120, 96, 66), "wheat": (214, 190, 118), "plough": (182, 158, 118), "sand": (232, 216, 172)}
# Huizen en grote gebouwen van Havenstad.
HARBOUR = {"warehouse": (4, 3), "harbour_office": (3, 2), "shipyard": (6, 4), "quay_houses": (4, 2), "fisher_house": (2, 2), "lighthouse": (3, 2), "brickworks": (6, 4), "gasholder": (4, 4),
           "power_station": (6, 4), "sawmill": (5, 3), "garage": (4, 3), "hospital": (6, 3), "cinema": (3, 3), "hotel": (4, 3), "grand_church": (8, 4), "market_hall": (5, 3), "pumping_station": (4, 3),
           "watermill": (4, 3), "abbey": (6, 6), "manor": (6, 3), "fort": (7, 7)}


def font(size):
    data = TTFont(ROOT / "assets/fonts/barlow_semi_condensed_semibold.woff2")
    data.flavor = None
    buffer = io.BytesIO()
    data.save(buffer)
    buffer.seek(0)
    return ImageFont.truetype(buffer, size * DRAW)


class Sheet:
    def __init__(self, name):
        self.name = name
        self.data = json.loads((ROOT / f"data/maps/{name}.json").read_text())
        self.w, self.h = self.data["size"]
        self.image = Image.new("RGB", (WIDTH * DRAW, HEIGHT * DRAW), PAPER)
        self.draw = ImageDraw.Draw(self.image)
        self.scale = min((WIDTH - 90) / (self.w + self.h), (HEIGHT - 60) * 2 / (self.w + self.h)) * DRAW
        self.font = font(42)

    def at(self, x, y):
        """Beeldpunt van een hoekpunt in cellen, met hetzelfde aanzicht als het spel."""
        top = HEIGHT * DRAW / 2 - (self.w + self.h) * self.scale / 4
        left = WIDTH * DRAW / 2 + (self.h - self.w) * self.scale / 2
        return left + (x - y) * self.scale, top + (x + y) * self.scale / 2

    def area(self, x, y, w, h, color):
        self.draw.polygon([self.at(x, y), self.at(x + w, y), self.at(x + w, y + h), self.at(x, y + h)], fill=color)

    def paint(self):
        """Kleurt het papier met de vloeiende grondverf van de kaart."""
        layers = [np.asarray(Image.open(ROOT / f"assets/maps/{self.name}_{layer}.png"), float) / 255 for layer in "ab"]
        y, x = np.mgrid[0:HEIGHT * DRAW, 0:WIDTH * DRAW].astype(float)
        left, top = self.at(0, 0)
        across, down = (x - left) / self.scale, (y - top) * 2 / self.scale
        u, v = (across + down) / 2, (down - across) / 2
        inside = (u >= 0) & (v >= 0) & (u < self.w) & (v < self.h)
        i, j = (u[inside] * PIXELS).astype(int), (v[inside] * PIXELS).astype(int)
        color = np.full((len(i), 3), COLORS["grass"], float)
        order = ((0, 0, "dirt"), (1, 0, "wheat"), (1, 1, "plough"), (1, 2, "sand"), (0, 1, "road"), (1, 3, "cliff"), (0, 3, "cliff"), (0, 2, "water"))
        for layer, channel, kind in order:
            part = np.clip((layers[layer][j, i, channel] - 0.44) / 0.12, 0, 1)[:, None]
            color = color * (1 - part) + np.array(COLORS[kind]) * part
        wilds = ROOT / f"assets/maps/{self.name}_e.png"
        if wilds.exists():
            layer = np.asarray(Image.open(wilds), float) / 255
            for channel, tint in enumerate(((150, 172, 158), (188, 156, 150), (158, 134, 104))):
                part = np.clip((layer[j, i, channel] - 0.44) / 0.12, 0, 1)[:, None]
                color = color * (1 - part) + np.array(tint) * part
        data = np.asarray(self.image).copy()
        data[inside] = color.astype(np.uint8)
        self.image.paste(Image.fromarray(data))
        for kind, x, y, w, h in self.data["terrain"]:
            if kind == "bridge":
                self.area(x, y, w, h, COLORS[kind])

    def ground(self):
        self.paint()
        for kind, x, y in self.data["obstacles"]:
            cx, cy = self.at(x + 0.5, y + 0.5)
            r = self.scale * 0.55
            if kind.startswith(("tree", "bush", "grove")):
                self.draw.ellipse([cx - r, cy - r, cx + r, cy + r * 0.7], fill=(142, 146, 98))
        sizes = {"norman_church": (4, 2), "stone_farm": (4, 2), "half_timbered": (3, 2), "stone_barn": (3, 2), "stone_house": (2, 2), "dovecote": (2, 2), "stone_ruin_1": (3, 2), "stone_ruin_2": (2, 2), **HARBOUR}
        for kind, x, y in self.data["obstacles"]:
            for start, (w, h) in sizes.items():
                if kind.startswith(start):
                    self.area(x, y, *((h, w) if kind.endswith("_y") else (w, h)), (92, 64, 48))
        corners = [self.at(0, 0), self.at(self.w, 0), self.at(self.w, self.h), self.at(0, self.h)]
        self.draw.line(corners + corners[:2], fill=INK, width=3 * DRAW, joint="curve")

    def label(self, text, x, y, color=INK):
        px, py = self.at(x, y)
        self.draw.text((px, py), text, font=self.font, fill=color, anchor="mm", stroke_width=3 * DRAW, stroke_fill=PAPER)

    def arrow(self, points, color=BLUE):
        """Pijl met een verlopende dikte, zoals op een stafkaart."""
        line = [self.at(*p) for p in points]
        for i, (a, b) in enumerate(zip(line, line[1:])):
            self.draw.line([a, b], fill=color, width=7 * DRAW)
            self.draw.ellipse([b[0] - 3.5 * DRAW, b[1] - 3.5 * DRAW, b[0] + 3.5 * DRAW, b[1] + 3.5 * DRAW], fill=color)
        angle = math.atan2(line[-1][1] - line[-2][1], line[-1][0] - line[-2][0])
        tip, size = line[-1], 24 * DRAW
        tip = (tip[0] + math.cos(angle) * size * 0.6, tip[1] + math.sin(angle) * size * 0.6)
        self.draw.polygon([tip] + [(tip[0] - size * math.cos(angle + d), tip[1] - size * math.sin(angle + d)) for d in (0.5, -0.5)], fill=color)

    def cross(self, x, y, color=RED):
        px, py = self.at(x, y)
        r = 11 * DRAW
        for d in (1, -1):
            self.draw.line([px - r, py - r * d * 0.8, px + r, py + r * d * 0.8], fill=color, width=5 * DRAW)

    def ring(self, x, y, r, color):
        px, py = self.at(x, y)
        r *= self.scale
        self.draw.ellipse([px - r, py - r / 2, px + r, py + r / 2], outline=color, width=5 * DRAW)

    def save(self, name):
        image = self.image.resize((WIDTH, HEIGHT), Image.LANCZOS)
        rng = random.Random(1944)
        # Vlekken, vouwen en een donkere rand maken er papier van.
        stains = Image.new("L", (31, 22))
        stains.putdata([rng.randrange(234, 256) for _ in range(31 * 22)])
        paper = stains.resize((WIDTH, HEIGHT), Image.BICUBIC)
        folds = ImageDraw.Draw(paper)
        for x in (WIDTH // 3, WIDTH * 2 // 3):
            folds.line([x, 0, x, HEIGHT], fill=196, width=2)
        folds.line([0, HEIGHT // 2, WIDTH, HEIGHT // 2], fill=196, width=2)
        edge = Image.new("L", (WIDTH, HEIGHT), 170)
        ImageDraw.Draw(edge).rectangle([34, 34, WIDTH - 34, HEIGHT - 34], fill=255)
        paper = ImageChops.multiply(paper.filter(ImageFilter.GaussianBlur(1)), edge.filter(ImageFilter.GaussianBlur(30)))
        ImageChops.multiply(image, Image.merge("RGB", (paper,) * 3)).save(ROOT / f"assets/sprites/briefing_{name}.png")


def beach():
    sheet = Sheet("beach")
    sheet.ground()
    for y in (28, 31, 34):
        sheet.arrow([(1, y), (11, y)])
    sheet.arrow([(18, 31), (39, 31)])
    sheet.arrow([(60, 31), (80, 32.5)])
    for x, y in ((27, 27), (26.5, 34.5), (43, 31.5), (88.5, 29.5)):
        sheet.cross(x, y)
    for x, y in ((50, 31), (73, 10), (90, 31)):
        sheet.ring(x, y, 9, RED)
    sheet.ring(83, 73, 9, BLUE)
    sheet.label("Fox Company", 6, 43, BLUE)
    sheet.label("Bunker", 29, 18, RED)
    sheet.label("Saint-Clair", 53, 45)
    sheet.label("Mortieren", 71, 0, RED)
    sheet.label("Commandopost", 88, 17, RED)
    sheet.label("Parachutisten", 80, 87, BLUE)
    sheet.save("beach")


def bridgehead():
    sheet = Sheet("bridgehead")
    sheet.ground()
    sheet.ring(36, 63, 9, BLUE)
    sheet.arrow([(46, 58), (66, 57), (77, 56)])
    sheet.arrow([(46, 53), (50, 32), (76, 31)])
    sheet.ring(132, 14, 10, RED)
    sheet.ring(116, 76.5, 7, RED)
    for x, y in ((82, 29), (81, 55)):
        sheet.cross(x, y)
    for x, y in ((29, 70), (68, 44), (69, 12), (105, 48), (139, 50)):
        px, py = sheet.at(x, y)
        sheet.draw.rectangle([px - 14, py - 12, px + 14, py + 12], fill=(206, 150, 42), outline=INK, width=4)
    sheet.label("Jouw basis", 30, 50, BLUE)
    sheet.label("Vijandelijke basis", 118, 6, RED)
    sheet.label("Zuidelijke brug", 88, 66, RED)
    sheet.label("Brandstof", 122, 88, RED)
    sheet.label("Saint-Clair", 46, 21)
    sheet.label("Voorraad", 145, 57)
    sheet.save("bridgehead")


def village_sheet(name):
    sheet = Sheet(name)
    sheet.ground()
    return sheet


def sainte_marguerite():
    sheet = village_sheet("sainte_marguerite")
    sheet.ring(15, 101, 9, BLUE)
    sheet.arrow([(24, 98), (22, 76), (39, 73)])
    sheet.arrow([(28, 103), (60, 103), (62, 98)])
    sheet.arrow([(20, 88), (20, 60), (24, 30), (30, 16), (48, 15)])
    for x, y in ((46, 72), (61, 94), (62, 63)):
        sheet.cross(x, y)
    sheet.ring(63, 73, 10, RED)
    sheet.ring(62, 14, 8, RED)
    sheet.ring(131, 41, 8, BLUE)
    sheet.label("Jouw basis", 9, 86, BLUE)
    sheet.label("Sainte-Marguerite", 84, 62, RED)
    sheet.label("Kruispunt", 66, 0, RED)
    sheet.label("Verzet", 134, 28, BLUE)
    sheet.save("sainte_marguerite")


def last_stand():
    sheet = village_sheet("last_stand")
    for line in ([(55, 3), (58, 20), (56, 38)], [(110, 50), (92, 50), (70, 51)], [(110, 82), (88, 81), (61, 64)], [(56, 96), (56, 74)], [(17, 3), (15, 26), (28, 40)]):
        sheet.arrow(line, RED)
    sheet.ring(57, 51, 7, BLUE)
    sheet.ring(28, 55, 7, BLUE)
    sheet.ring(74, 11, 6, RED)
    sheet.cross(86, 51, BLUE)
    sheet.label("Het plein", 47, 42, BLUE)
    sheet.label("Jouw basis", 18, 45, BLUE)
    sheet.label("Brug", 92, 43, BLUE)
    sheet.label("Waarnemers", 74, -4, RED)
    sheet.save("last_stand")


def forest():
    sheet = village_sheet("forest")
    sheet.ring(16, 104, 9, BLUE)
    sheet.arrow([(30, 97), (46, 91), (58, 80)])
    sheet.arrow([(72, 72), (88, 59), (108, 44)])
    sheet.arrow([(14, 88), (21, 66), (19, 47), (40, 32), (60, 31)], BLUE)
    sheet.arrow([(37, 99), (52, 108), (68, 107)], BLUE)
    sheet.arrow([(90, 106), (108, 98), (122, 84)], RED)
    sheet.ring(119, 17, 11, RED)
    sheet.ring(71, 27, 8, RED)
    sheet.ring(78, 104, 8, RED)
    for x, y in ((94, 53), (114, 33), (107, 14)):
        sheet.cross(x, y)
    sheet.label("Jouw basis", 9, 90, BLUE)
    sheet.label("Houtzagerij", 62, 83)
    sheet.label("Uitkijktoren", 62, 11, RED)
    sheet.label("Konvooi", 74, 90, RED)
    sheet.label("Houwitsers", 108, 2, RED)
    sheet.save("forest")


def station():
    sheet = village_sheet("station")
    sheet.ring(16, 67, 9, BLUE)
    sheet.arrow([(30, 65), (40, 63), (47, 60)])
    sheet.arrow([(74, 56), (84, 53), (92, 50)])
    sheet.arrow([(108, 50), (118, 50), (127, 47)])
    sheet.arrow([(174, 40), (164, 40), (154, 40)], RED)
    sheet.ring(59, 58, 9, RED)
    sheet.ring(101, 43, 6, RED)
    sheet.ring(142, 37, 9, RED)
    for x, y in ((51, 55), (107, 45), (128, 46)):
        sheet.cross(x, y)
    sheet.label("Jouw basis", 9, 55, BLUE)
    sheet.label("Valcourt", 57, 42, RED)
    sheet.label("Seinhuis", 104, 54, RED)
    sheet.label("Station Saint-Vaast", 143, 22, RED)
    sheet.label("Treinen", 181, 34, RED)
    sheet.ring(160, 42.5, 5, RED)
    sheet.label("Munitie", 155, 54, RED)
    sheet.save("station")


def airfield():
    sheet = village_sheet("airfield")
    corners = [sheet.at(*p) for p in ((132, 37), (196, 37), (196, 81), (132, 81))]
    sheet.draw.line(corners + corners[:2], fill=RED, width=4 * DRAW, joint="curve")
    sheet.area(134, 55, 60, 7, (178, 172, 156))
    sheet.area(139, 45, 50, 7, (178, 172, 156))
    for x in (142, 151, 160, 169, 178):
        sheet.area(x, 41, 6, 4, (92, 64, 48))
    sheet.ring(26, 90, 10, BLUE)
    sheet.arrow([(42, 87), (56, 79), (70, 73)])
    sheet.arrow([(22, 74), (24, 54), (40, 34), (66, 24), (94, 22)])
    sheet.arrow([(44, 95), (60, 103), (90, 105), (126, 100), (150, 95)])
    sheet.arrow([(186, 52), (120, 52), (60, 52)], RED)
    sheet.ring(84, 68, 9, RED)
    sheet.ring(111, 15, 8, RED)
    for x, y in ((126, 58), (161, 85)):
        sheet.cross(x, y)
    sheet.label("Jouw basis", 12, 104, BLUE)
    sheet.label("Varencourt", 95, 79, RED)
    sheet.label("Radarpost", 116, 2, RED)
    sheet.label("Vliegveld", 164, 30, RED)
    sheet.label("Bommen", 95, 42, RED)
    sheet.save("airfield")


def castle():
    sheet = village_sheet("castle")
    corners = [sheet.at(*p) for p in ((8, 37), (80, 37), (80, 85), (8, 85))]
    sheet.draw.line(corners + corners[:2], fill=BLUE, width=4 * DRAW, joint="curve")
    sheet.area(10, 55, 60, 7, (178, 172, 156))
    corners = [sheet.at(*p) for p in ((172, 36), (216, 36), (216, 84), (172, 84))]
    sheet.draw.line(corners + corners[:2], fill=RED, width=4 * DRAW, joint="curve")
    sheet.area(194, 50, 9, 6, (92, 64, 48))
    sheet.ring(60, 71, 9, BLUE)
    sheet.arrow([(86, 58), (98, 58), (110, 59)])
    sheet.arrow([(86, 50), (92, 30), (108, 18), (134, 13), (156, 13), (174, 24)])
    sheet.arrow([(88, 64), (102, 84), (120, 97), (146, 101), (172, 97), (190, 90)])
    sheet.arrow([(168, 52), (142, 53), (130, 54)], RED)
    sheet.arrow([(112, 90), (84, 94), (56, 100), (40, 97), (37, 85)], RED)
    sheet.ring(121, 60, 10, RED)
    sheet.ring(172, 108, 7, RED)
    for x, y in ((138, 61), (138, 16)):
        sheet.cross(x, y)
    sheet.ring(209, 42, 4, RED)
    sheet.label("Vliegveld", 20, 28, BLUE)
    sheet.label("Jouw basis", 30, 66, BLUE)
    sheet.label("Montreval", 114, 76, RED)
    sheet.label("Kasteel", 178, 70, RED)
    sheet.label("Zwaar kanon", 206, 30, RED)
    sheet.label("Doorwaadbaar", 136, 110)
    sheet.label("Brandstof", 180, 112, RED)
    sheet.save("castle")


def first_strike():
    sheet = Sheet("first_strike")
    sheet.ground()
    sheet.ring(21, 86, 10, BLUE)
    sheet.arrow([(33, 82), (48, 81), (66, 74)])
    sheet.arrow([(31, 74), (36, 56), (50, 53)])
    sheet.ring(88, 16, 12, RED)
    for x, y in ((55, 23), (55, 53), (55, 81)):
        sheet.cross(x, y)
    sheet.label("Jouw basis", 12, 71, BLUE)
    sheet.label("Vijandelijke basis", 76, 2, RED)
    sheet.label("Bruggen", 66, 60, RED)
    sheet.label("Dorp", 29, 44)
    sheet.label("Molen", 24, 26)
    sheet.save("first_strike")


def skirmish(name, source, home, enemy):
    """Voor het vrije gevecht: alleen de twee bases en de voorraden."""
    sheet = village_sheet(source)
    for x, y, _ in sheet.data["supplies"]:
        px, py = sheet.at(x + 1, y + 1)
        sheet.draw.rectangle([px - 14, py - 12, px + 14, py + 12], fill=(206, 150, 42), outline=INK, width=4)
    sheet.ring(*home, 9, BLUE)
    sheet.ring(*enemy, 9, RED)
    sheet.save(name)


if __name__ == "__main__":
    skirmish("skirmish", "farmland", (19, 17), (79, 72))
    skirmish("skirmish_river", "first_strike", (20, 87), (88, 16))
    skirmish("skirmish_coast", "bridgehead", (37, 64), (133, 14))
    skirmish("skirmish_harbour", "harbour_town", (15, 57), (136, 57))
    first_strike()
    beach()
    bridgehead()
    sainte_marguerite()
    last_stand()
    forest()
    station()
    airfield()
    castle()
