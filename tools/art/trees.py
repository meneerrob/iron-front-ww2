"""Boomsoorten. Elke soort heeft een eigen kroon, stam en bladkleur. Maten in cellen,
met de voet van de stam op de oorsprong."""
import math
import random

from studio import Kit, material

LEAVES = {
    "oak": ((82, 102, 42), (62, 84, 34), (104, 120, 52), (44, 62, 28)),
    "lime": ((98, 122, 50), (76, 102, 40), (122, 140, 62), (54, 76, 32)),
    "beech": ((70, 98, 46), (54, 80, 38), (92, 118, 56), (40, 60, 30)),
    "birch": ((124, 136, 58), (102, 118, 48), (148, 152, 72), (78, 94, 40)),
    "poplar": ((86, 112, 52), (68, 94, 42), (110, 132, 64), (50, 72, 34)),
    "apple": ((92, 116, 54), (74, 98, 44), (116, 134, 66), (52, 74, 34)),
    "spruce": ((50, 76, 48), (38, 60, 40), (66, 92, 56), (28, 44, 30)),
    "pine": ((70, 92, 56), (54, 76, 46), (90, 110, 64), (38, 54, 34)),
}


def leaf_mats(kind):
    return [material(f"leaf_{kind}{i}", color, roughness=0.7, dirt=0, bump=0) for i, color in enumerate(LEAVES[kind])]


def bark(kind="oak"):
    return {
        "oak": lambda: material("bark_oak", (104, 86, 64), (66, 54, 42), scale=14, contrast=0.9, bump=1.0, bump_scale=30, dirt=0.4),
        "birch": lambda: material("bark_birch", (214, 208, 192), (74, 68, 62), scale=17, contrast=0.92, bump=0.4, dirt=0.3),
        "pine": lambda: material("bark_pine", (152, 98, 62), (104, 70, 48), scale=14, contrast=0.9, bump=1.0, bump_scale=30, dirt=0.4),
    }[kind]()


def crown(k, kind, lumps, seed, count, size, inner=0.72):
    """Kroon van trossen: elke lob krijgt een schil van kleinere trossen met blad."""
    rng, mats, blobs = random.Random(seed), leaf_mats(kind), []
    for x, y, z, r in lumps:
        k.ball((x, y, z), r * inner, mats[3], detail=2)
        blobs.append((x, y, z, r * inner * 1.03))  # ook tussen de trossen zit blad
        n = max(6, int(r * 85))
        for i in range(n):  # gelijk verdeeld over de bol
            a, b = i * 2.4 + rng.uniform(-0.3, 0.3), math.asin(-0.8 + 1.8 * (i + 0.5) / n)
            s = rng.uniform(0.3, 0.46) * r
            d = r * rng.uniform(0.72, 0.96)
            blobs.append((x + d * math.cos(a) * math.cos(b), y + d * math.sin(a) * math.cos(b), z + d * math.sin(b) * 0.9, s))
    k.leaves(blobs, count, size, [mats[0], mats[0], mats[1], mats[2]], seed)
    return blobs


def trunk(k, mat, height, radius, rng, forks=4, reach=0.24, start=0.45):
    lean = rng.uniform(-0.03, 0.03)
    k.tube((0, 0, 0), (0, 0, 0.09), radius * 1.55, radius * 1.02, mat, 12)
    k.tube((0, 0, 0.08), (lean, -lean, height), radius, radius * 0.55, mat, 10)
    for i in range(forks):
        t = i * 6.283 / forks + rng.uniform(-0.4, 0.4)
        z = height * rng.uniform(start, 0.85)
        k.tube((lean * z, -lean * z, z), (reach * math.cos(t), reach * math.sin(t), z + rng.uniform(0.18, 0.32)), radius * 0.45, radius * 0.18, mat, 6)
    for i in range(5):
        t = i * 1.257 + rng.uniform(-0.2, 0.2)
        k.tube((0, 0, 0.05), (radius * 2.4 * math.cos(t), radius * 2.4 * math.sin(t), 0), radius * 0.6, radius * 0.2, mat, 6)


def ring(rng, count, radius, z, size):
    turn = rng.uniform(0, 6.3)
    return [(radius * rng.uniform(0.8, 1.15) * math.cos(turn + i * 6.283 / count), radius * rng.uniform(0.8, 1.15) * math.sin(turn + i * 6.283 / count),
             z + rng.uniform(-0.05, 0.05), size * rng.uniform(0.85, 1.2)) for i in range(count)]


def oak(seed):
    """Breed en knoestig."""
    k, rng = Kit("oak"), random.Random(seed)
    trunk(k, bark(), 0.72, 0.075, rng, 5, 0.3)
    crown(k, "oak", [(0, 0, 1.18, 0.29), *ring(rng, 6, 0.33, 0.92, 0.2), *ring(rng, 4, 0.2, 1.22, 0.19)], seed, 19000, 0.021)
    return k


def lime(seed):
    """Linde: hoge, ronde kroon met licht blad."""
    k, rng = Kit("lime"), random.Random(seed)
    trunk(k, bark(), 0.7, 0.06, rng, 4, 0.2)
    crown(k, "lime", [(0, 0, 1.42, 0.2), *ring(rng, 5, 0.22, 1.14, 0.2), *ring(rng, 6, 0.26, 0.86, 0.19)], seed, 19000, 0.02)
    return k


def beech(seed):
    k, rng = Kit("beech"), random.Random(seed)
    trunk(k, bark(), 0.8, 0.065, rng, 4, 0.24)
    crown(k, "beech", [(0.03, 0, 1.38, 0.22), *ring(rng, 5, 0.29, 1.08, 0.21), *ring(rng, 4, 0.3, 0.8, 0.16)], seed, 19000, 0.021)
    return k


def birch(seed):
    """Slank, met witte bast en een ijle kroon."""
    k, rng = Kit("birch"), random.Random(seed)
    mat = bark("birch")
    trunk(k, mat, 1.35, 0.04, rng, 6, 0.2, 0.35)
    lumps = [(0, 0, 1.52, 0.13), *ring(rng, 4, 0.16, 1.3, 0.13), *ring(rng, 5, 0.22, 1.05, 0.13), *ring(rng, 4, 0.2, 0.8, 0.1)]
    crown(k, "birch", lumps, seed, 9500, 0.018, 0.42)
    return k


def poplar(seed):
    """Smalle populier, zoals langs Franse wegen."""
    k, rng = Kit("poplar"), random.Random(seed)
    trunk(k, bark(), 1.2, 0.05, rng, 3, 0.08)
    lumps = []
    for i in range(10):
        f = i / 9
        r = 0.17 * math.sin(math.pi * (0.16 + 0.8 * f)) + 0.03
        lumps.append((rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05), 0.4 + 1.32 * f, r))
    crown(k, "poplar", lumps, seed, 12000, 0.018)
    return k


def apple(seed):
    """Lage fruitboom met rijpe appels."""
    k, rng = Kit("apple"), random.Random(seed)
    trunk(k, bark(), 0.42, 0.05, rng, 5, 0.24)
    blobs = crown(k, "apple", [(0, 0, 0.82, 0.2), *ring(rng, 6, 0.25, 0.68, 0.16)], seed, 10500, 0.02)
    red = material("apple_red", (190, 52, 40), (206, 128, 60), scale=20, dirt=0, bump=0)
    for x, y, z, r in rng.sample(blobs, 26):
        t = rng.uniform(0, 6.3)
        k.ball((x + r * math.cos(t), y + r * math.sin(t), z - 0.02), 0.019, red, 1, 2)
    for _ in range(6):
        k.ball((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 0.012), 0.017, red, 1, 1)
    return k


def spruce(seed):
    """Fijnspar: lagen afhangende takken."""
    k, rng = Kit("spruce"), random.Random(seed)
    mats, height = leaf_mats("spruce"), rng.uniform(1.68, 1.8)
    k.tube((0, 0, 0), (0, 0, height), 0.05, 0.008, bark(), 8)
    blobs = []
    for level in range(13):
        f = level / 12
        z, r = 0.27 + (height - 0.31) * f, 0.36 * (1 - f) ** 0.85 + 0.02
        k.tube((0, 0, z - 0.05), (0, 0, z + 0.12), r * 0.62, 0.01, mats[3], 12)
        n = max(3, int(15 * (1 - f) ** 0.7))
        for i in range(n):
            t = 6.283 * i / n + level * 0.7 + rng.uniform(-0.1, 0.1)
            reach = r * rng.uniform(0.85, 1.02)
            for part in (0.45, 0.72, 1.0):
                blobs.append((reach * part * math.cos(t), reach * part * math.sin(t), z - 0.1 * part * part, 0.056 * (1.15 - 0.35 * part)))
    k.leaves(blobs, 16000, 0.017, [mats[0], mats[0], mats[1], mats[2]], seed)
    return k


def pine(seed):
    """Grove den: kale, rossige stam en platte plukken naalden bovenin."""
    k, rng = Kit("pine"), random.Random(seed)
    trunk(k, bark("pine"), 1.4, 0.05, rng, 7, 0.26, 0.5)
    lumps = [(0, 0, 1.58, 0.15), *ring(rng, 4, 0.2, 1.42, 0.14), *ring(rng, 5, 0.3, 1.18, 0.13), *ring(rng, 3, 0.26, 0.92, 0.1)]
    crown(k, "pine", [(x, y, z, r) for x, y, z, r in lumps], seed, 13000, 0.016, 0.55)
    return k


SPECIES = {"oak": oak, "lime": lime, "beech": beech, "birch": birch, "poplar": poplar, "apple": apple, "spruce": spruce, "pine": pine}


def bush(seed, kind="beech", blossom=None):
    """Struik van één cel. Vormt samen met de volgende een heg."""
    k, rng = Kit("bush"), random.Random(seed)
    lumps = [(0.5 + rng.uniform(-0.3, 0.3), 0.5 + rng.uniform(-0.3, 0.3), rng.uniform(0.1, 0.3), rng.uniform(0.13, 0.22)) for _ in range(9)]
    lumps.append((0.5, 0.5, 0.24, 0.24))
    blobs = crown(k, kind, lumps, seed, 15000, 0.02, 0.76)
    if blossom:
        mat = material(f"blossom{blossom}", blossom, dirt=0, bump=0)
        for x, y, z, r in rng.sample(blobs, min(70, len(blobs))):
            for _ in range(2):
                t = rng.uniform(0, 6.3)
                k.ball((x + r * math.cos(t), y + r * math.sin(t), z + r * rng.uniform(0.2, 0.9)), 0.012, mat, 0.8, 1)
    return k


def hedge(w, h, seed=5):
    """Lange, slordig geknipte heg."""
    k, rng = Kit("hedge"), random.Random(seed)
    lumps = [(rng.uniform(0.26, w - 0.26), rng.uniform(0.26, h - 0.26), rng.uniform(0.12, 0.32), rng.uniform(0.12, 0.2)) for _ in range(15 * max(w, h))]
    crown(k, "beech", lumps, seed, 9000 * max(w, h), 0.02, 0.8)
    return k
