"""Pollen graan voor de akkers: vijf die rechtop staan en drie die zijn platgereden.

De volgorde van FRAMES hoort bij src/terrain/crop_field.gd.
"""
import math
import random

from studio import Kit, material

SIZE, ANCHOR = (72, 48), (36, 36)
PATCH = 0.19  # halve breedte van een pol, in cellen


def mats():
    def straw(name, color):
        return material(name, color, roughness=1, dirt=0, bump=0)
    return {
        "stalk": [straw("wheat_stalk_%d" % i, c) for i, c in enumerate(((186, 154, 82), (160, 128, 62), (138, 118, 58)))],
        "ear": [straw("wheat_ear_%d" % i, c) for i, c in enumerate(((226, 190, 108), (206, 166, 84), (182, 140, 66)))],
    }


def ribbon(rows, start, end, wide, side):
    """Plat strookje van start naar end."""
    n = len(rows[0])
    dx, dy = wide * math.cos(side), wide * math.sin(side)
    (xa, ya, za), (xb, yb, zb) = start, end
    rows[0].extend([(xa - dx, ya - dy, za), (xa + dx, ya + dy, za), (xb + dx * 0.7, yb + dy * 0.7, zb), (xb - dx * 0.7, yb - dy * 0.7, zb)])
    rows[1].append((n, n + 1, n + 2, n + 3))


def ear(rows, at, way, size, wide):
    """Aar: ruitvormig, van twee kanten zichtbaar."""
    x, y, z = at
    a, b, c = (w * size for w in way)
    for side in (0.8, 2.36):
        n = len(rows[0])
        dx, dy = wide * math.cos(side), wide * math.sin(side)
        rows[0].extend([(x, y, z), (x + a * 0.4 + dx, y + b * 0.4 + dy, z + c * 0.4), (x + a, y + b, z + c), (x + a * 0.4 - dx, y + b * 0.4 - dy, z + c * 0.4)])
        rows[1].append((n, n + 1, n + 2, n + 3))


def tuft(seed, is_flat=False):
    k, m, rng = Kit("wheat"), mats(), random.Random(seed)
    stalks, ears = [([], []) for _ in range(3)], [([], []) for _ in range(3)]
    lying = rng.uniform(0, 6.3)
    for _ in range(95):
        x, y = rng.uniform(-PATCH, PATCH), rng.uniform(-PATCH, PATCH)
        tone = min(2, int(rng.random() * 3))
        turn = lying + rng.gauss(0, 0.45) if is_flat else rng.uniform(0, 6.3)
        height = rng.uniform(0.012, 0.045) if is_flat else rng.uniform(0.17, 0.255)
        lean = rng.uniform(0.12, 0.20) if is_flat else rng.uniform(0.0, 0.05)
        top = (x + lean * math.cos(turn), y + lean * math.sin(turn), height)
        half = (x + lean * 0.4 * math.cos(turn), y + lean * 0.4 * math.sin(turn), height * 0.6)
        ribbon(stalks[tone], (x, y, 0), half, 0.0042, 0.8 + rng.uniform(-0.5, 0.5))
        ribbon(stalks[tone], half, top, 0.0036, 0.8 + rng.uniform(-0.5, 0.5))
        nod = 0.55 if not is_flat else 1.0
        way = (math.cos(turn) * nod, math.sin(turn) * nod, 0.75 if not is_flat else 0.05)
        ear(ears[min(2, int(rng.random() * 3))], top, way, rng.uniform(0.045, 0.07), 0.0095)
    for parts, group in ((stalks, "stalk"), (ears, "ear")):
        for (points, faces), mat in zip(parts, m[group]):
            if faces:
                k.poly(points, faces, mat)
    return k


FRAMES = [lambda i=i: tuft(i) for i in range(5)] + [lambda i=i: tuft(i, True) for i in range(5, 8)]
