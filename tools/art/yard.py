"""Grond van het erf naast een gebouw: aangestampte aarde met grind, karrensporen en een rand.

Eén frame per breedte, in de volgorde van FLOOR_WIDTHS in src/buildings/base_dressing.gd. Het
midden van de eerste cel ligt op de oorsprong; het erf loopt vandaar langs x."""
import math
import random

from base_camp import mats, patch
from studio import Kit, material

SIZE, ANCHOR = (300, 170), (86, 50)


def floor(width):
    k, m, rng = Kit("yard"), mats(), random.Random(width)
    earth = material("yard_earth", (124, 101, 70), (96, 76, 50), scale=6, contrast=0.9, dirt=0.4, bump=0.8, bump_scale=22)
    x0, x1, y0, y1 = -0.49, width - 0.51, -0.5, 0.48
    # De buitenrand is licht rafelig, zodat het geen strakke tegel is.
    rim = []
    for (ax, ay), (bx, by) in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))):
        steps = int(16 * math.hypot(bx - ax, by - ay))
        for i in range(steps):
            f, inward = i / steps, rng.uniform(0, 0.03)
            x, y = ax + (bx - ax) * f, ay + (by - ay) * f
            rim.append((x + (inward if x < x0 + 0.01 else -inward if x > x1 - 0.01 else 0), y - (inward if y > y1 - 0.01 else 0), 0.003))
    ground = k.poly(rim, [tuple(range(len(rim)))], earth)
    # Drie kanten doven grillig uit, zie grounding.py; aan de vierde staat het gebouw.
    ground["edge"] = [x0, x1, y0 - 0.6, y1, 0.07, 0.16]
    for _ in range(width * 2):
        patch(k, m["mud"], rng, rng.uniform(0.12, 0.26), rng.uniform(0.08, 0.16), 0.005, rng.uniform(x0 + 0.28, x1 - 0.28), rng.uniform(-0.25, 0.28), 0.4)
    for y in (-0.06, 0.2):  # kruiwagen- en karrensporen
        for i in range(width * 14):
            if rng.random() < 0.8:
                x = x0 + 0.04 + i / 14
                if x < x1 - 0.1:
                    k.box(x, x + 0.075, y - 0.018 + 0.02 * math.sin(i * 0.4), y + 0.018 + 0.02 * math.sin(i * 0.4), 0, 0.0065, m["wet"], bevel=0.002)
    for _ in range(width * 90):
        k.ball((rng.uniform(x0 + 0.03, x1 - 0.03), rng.uniform(y0 + 0.03, y1 - 0.03), 0.003), rng.uniform(0.005, 0.014), m["iron" if rng.random() < 0.25 else "sandheap"], 0.6, 1)
    return k


FRAMES = [lambda: floor(2), lambda: floor(3)]
