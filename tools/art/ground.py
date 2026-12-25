"""Kleine dingen op de grond: moestuinbedden, riet, bloemen en bosvondsten.

Alles is laag en puur versiering: troepen lopen eroverheen. De volgorde van FRAMES
hoort bij src/terrain/ground_props.gd.
"""
import math
import random

from scenery import leaf_mats
from studio import Kit, material

SIZE, ANCHOR = (104, 72), (52, 40)


def mats():
    return {
        "soil": material("bed_soil", (104, 80, 54), (80, 60, 40), scale=7, dirt=0, bump=0.9, bump_scale=16),
        "reed": material("reed", (128, 138, 66), (100, 114, 50), scale=6, dirt=0, bump=0),
        "reed2": material("reed_dry", (164, 148, 90), (138, 122, 70), scale=6, dirt=0, bump=0),
        "cattail": material("cattail", (92, 62, 38), dirt=0),
        "pad": material("lily_pad", (86, 118, 58), (66, 96, 46), scale=9, dirt=0, bump=0.2),
        "white": material("petal_white", (232, 226, 210), dirt=0, bump=0),
        "yellow": material("petal_yellow", (226, 190, 70), dirt=0, bump=0),
        "red": material("petal_red", (190, 58, 46), dirt=0, bump=0),
        "blue": material("petal_blue", (104, 112, 176), dirt=0, bump=0),
        "cabbage": material("cabbage", (142, 168, 112), (108, 138, 82), scale=14, dirt=0.3),
        "pumpkin": material("pumpkin", (208, 124, 48), (176, 98, 38), scale=9, dirt=0.3),
        "wood": material("ground_wood", (128, 100, 68), (92, 72, 50), scale=9, contrast=0.8, dirt=0.4, bump=0.6, bump_scale=20),
        "stone": material("ground_stone", (142, 134, 116), (104, 96, 82), scale=5, contrast=0.8, bump=0.9, bump_scale=14, dirt=0.6),
        "cap": material("mushroom", (186, 138, 92), (156, 108, 70), scale=20, dirt=0.2),
        "stem": material("mushroom_stem", (222, 210, 186), dirt=0.2),
        "earth": material("mole_earth", (112, 86, 58), (84, 64, 44), scale=14, contrast=0.9, dirt=0.3, bump=1.0, bump_scale=30),
    }


def blade(k, x, y, h, lean, turn, mat, wide=0.008):
    dx, dy = wide * math.cos(turn + 1.57), wide * math.sin(turn + 1.57)
    a, b = lean * math.cos(turn), lean * math.sin(turn)
    k.poly([(x - dx, y - dy, 0), (x + dx, y + dy, 0), (x + a * 0.35 + dx * 0.8, y + b * 0.35 + dy * 0.8, h * 0.6),
            (x + a * 0.35 - dx * 0.8, y + b * 0.35 - dy * 0.8, h * 0.6), (x + a, y + b, h)], [(0, 1, 2, 3), (3, 2, 4)], mat)


def reeds(seed, tails=5, count=46):
    k, m, rng = Kit("reeds"), mats(), random.Random(seed)
    for _ in range(count):
        t, r = rng.uniform(0, 6.3), abs(rng.gauss(0, 0.17))
        blade(k, r * math.cos(t), r * math.sin(t) * 0.8, rng.uniform(0.18, 0.4), rng.uniform(0.02, 0.12), rng.uniform(0, 6.3), m["reed" if rng.random() < 0.72 else "reed2"])
    for _ in range(tails):
        x, y, h = rng.gauss(0, 0.12), rng.gauss(0, 0.1), rng.uniform(0.32, 0.44)
        k.tube((x, y, 0), (x + 0.02, y, h), 0.005, 0.004, m["reed"], 5)
        k.tube((x + 0.016, y, h * 0.8), (x + 0.019, y, h * 0.97), 0.013, 0.012, m["cattail"], 8)
    return k


def lilies(seed):
    k, m, rng = Kit("lilies"), mats(), random.Random(seed)
    for i in range(11):
        x, y, r = rng.uniform(-0.3, 0.3), rng.uniform(-0.24, 0.24), rng.uniform(0.035, 0.07)
        turn = rng.uniform(0, 6.3)
        rim = [(x + r * math.cos(turn + 0.25 + j * 5.8 / 12), y + r * math.sin(turn + 0.25 + j * 5.8 / 12), 0.006) for j in range(13)]
        k.poly([(x, y, 0.004), *rim], [(0, j + 1, j + 2) for j in range(12)], m["pad"])
        if i % 4 == 0:
            for j in range(6):
                k.ball((x + 0.016 * math.cos(j), y + 0.016 * math.sin(j), 0.018), 0.012, m["white"], 0.9, 1)
            k.ball((x, y, 0.026), 0.008, m["yellow"], 1, 1)
    return k


def bed(k, m, y):
    k.ball((0, y, -0.012), (0.42, 0.075), m["soil"], 0.5, 3)


def vegetables(kind, seed):
    """Drie rijen op een bed van bijna één cel."""
    k, m, rng, green = Kit("vegetables"), mats(), random.Random(seed), leaf_mats("birch")
    for i in range(4):
        y = -0.3 + i * 0.2
        bed(k, m, y)
        for j in range(7):
            x = -0.34 + j * 0.112 + rng.uniform(-0.012, 0.012)
            if rng.random() < 0.1:
                continue
            if kind == "cabbage" and i % 2 == 0:
                k.ball((x, y, 0.045), 0.034, m["cabbage"], 0.85, 2)
                k.leaves([(x, y, 0.035, 0.042)], 26, 0.026, [m["cabbage"], green[1]], seed + j)
            elif kind == "pumpkin":
                k.leaves([(x, y, 0.03, 0.05)], 34, 0.03, green, seed * 9 + i * 7 + j)
                if rng.random() < 0.3:
                    k.ball((x, y + 0.03, 0.05), 0.036, m["pumpkin"], 0.75, 2)
            elif kind == "beans":
                k.tube((x, y, 0), (x + rng.uniform(-0.01, 0.01), y, 0.3), 0.006, 0.005, m["wood"], 5)
                k.leaves([(x, y, z / 100, 0.035) for z in range(4, 27, 5)], 60, 0.02, green, seed * 9 + i * 7 + j)
            else:
                k.leaves([(x, y, 0.035, 0.04)], 40, 0.02, green, seed * 9 + i * 7 + j)
    return k


def flowers(colors, seed, count=70):
    k, m, rng = Kit("flowers"), mats(), random.Random(seed)
    green = leaf_mats("birch")
    k.leaves([(rng.gauss(0, 0.15), rng.gauss(0, 0.12), 0.015, 0.04) for _ in range(20)], 420, 0.014, green, seed)
    for _ in range(count):
        x, y, h = rng.gauss(0, 0.16), rng.gauss(0, 0.12), rng.uniform(0.04, 0.11)
        blade(k, x, y, h * 1.1, 0.02, rng.uniform(0, 6.3), green[rng.randrange(3)], 0.004)
        if rng.random() < 0.6:
            k.ball((x, y, h), 0.012, m[rng.choice(colors)], 0.7, 1)
    return k


def tall_grass(seed, dry=False):
    k, m, rng = Kit("tall_grass"), mats(), random.Random(seed)
    mix = [m["reed2"], m["reed2"], m["reed"]] if dry else [m["reed"], m["reed"], m["reed2"]]
    for _ in range(120):
        t, r = rng.uniform(0, 6.3), abs(rng.gauss(0, 0.2))
        blade(k, r * math.cos(t), r * math.sin(t) * 0.8, rng.uniform(0.07, 0.19), rng.uniform(0.02, 0.09), rng.uniform(0, 6.3), rng.choice(mix), 0.005)
    return k


def branches(seed):
    """Afgewaaide takken met dode bladeren."""
    k, m, rng = Kit("branches"), mats(), random.Random(seed)
    for _ in range(4):
        x, y, t, n = rng.gauss(0, 0.12), rng.gauss(0, 0.1), rng.uniform(0, 6.3), rng.uniform(0.15, 0.32)
        tip = (x + n * math.cos(t), y + n * math.sin(t), 0.03)
        k.tube((x, y, 0.015), tip, 0.014, 0.007, m["wood"], 6)
        for f in (0.4, 0.65):
            a = t + rng.choice((-0.7, 0.7))
            s = (x + n * f * math.cos(t), y + n * f * math.sin(t), 0.02)
            k.tube(s, (s[0] + 0.09 * math.cos(a), s[1] + 0.09 * math.sin(a), 0.05), 0.007, 0.003, m["wood"], 5)
    return k


def mushrooms(seed):
    k, m, rng = Kit("mushrooms"), mats(), random.Random(seed)
    for _ in range(9):
        x, y, h = rng.gauss(0, 0.09), rng.gauss(0, 0.07), rng.uniform(0.03, 0.06)
        k.tube((x, y, 0), (x, y, h), 0.008, 0.007, m["stem"], 7)
        k.ball((x, y, h), 0.021, m["cap"], 0.6, 2)
    k.leaves([(rng.gauss(0, 0.1), rng.gauss(0, 0.08), 0.01, 0.03) for _ in range(6)], 90, 0.014, leaf_mats("tree"), seed)
    return k


def fern(seed):
    k, rng, green = Kit("fern"), random.Random(seed), leaf_mats("birch")
    for i in range(9):
        t, n = i * 0.7 + rng.uniform(-0.2, 0.2), rng.uniform(0.16, 0.26)
        for j in range(9):
            f = (j + 1) / 10
            r, z = n * f, 0.12 * math.sin(math.pi * f * 0.8)
            s = 0.045 * (1 - f) + 0.008
            x, y = r * math.cos(t), r * math.sin(t)
            for side in (-1, 1):
                a = t + side * 1.2
                k.poly([(x, y, z), (x + s * math.cos(a), y + s * math.sin(a), z - 0.008), (x + 0.014 * math.cos(t), y + 0.014 * math.sin(t), z)], [(0, 1, 2)], green[(i + j) % 3])
    return k


def molehills(seed):
    k, m, rng = Kit("molehills"), mats(), random.Random(seed)
    for _ in range(4):
        x, y, r = rng.gauss(0, 0.17), rng.gauss(0, 0.13), rng.uniform(0.04, 0.065)
        k.ball((x, y, 0), r, m["earth"], 0.65, 3)
        for _ in range(7):
            t = rng.uniform(0, 6.3)
            k.ball((x + r * 1.1 * math.cos(t), y + r * 1.1 * math.sin(t), 0.004), 0.009, m["earth"], 0.8, 1)
    return k


def stones(seed):
    """Keien met gras ertussen, voor de oever."""
    k, m, rng = Kit("stones"), mats(), random.Random(seed)
    for _ in range(8):
        r = rng.uniform(0.03, 0.08)
        k.ball((rng.gauss(0, 0.17), rng.gauss(0, 0.12), r * 0.15), (r, r * rng.uniform(0.7, 1.0)), m["stone"], 0.6, 2)
    for _ in range(26):
        blade(k, rng.gauss(0, 0.18), rng.gauss(0, 0.13), rng.uniform(0.05, 0.12), 0.03, rng.uniform(0, 6.3), m["reed"], 0.005)
    return k


FRAMES = [
    lambda: reeds(1), lambda: reeds(2, 3, 34), lambda: reeds(3, 8, 60), lambda: lilies(4),
    lambda: vegetables("cabbage", 1), lambda: vegetables("beans", 2), lambda: vegetables("pumpkin", 3), lambda: vegetables("leek", 4),
    lambda: flowers(("red", "red", "white"), 1), lambda: flowers(("yellow", "white"), 2), lambda: flowers(("blue", "white", "red"), 3), lambda: tall_grass(4),
    lambda: tall_grass(5, True), lambda: branches(6), lambda: mushrooms(7), lambda: fern(8),
    lambda: molehills(9), lambda: stones(10), lambda: stones(11), lambda: fern(12),
]
