"""Extra bomen en struiken voor afwisseling: ze komen als variant in het spel, zie
ObstacleType.variants. Maten in cellen; bomen staan met de voet op de oorsprong,
struiken vullen de cel van (0, 0) tot (1, 1)."""
import math
import random

from studio import Kit, material
from trees import LEAVES, bark, crown, leaf_mats, ring, trunk

LEAVES |= {
    "rowan": ((104, 118, 56), (82, 100, 46), (130, 136, 68), (56, 74, 36)),
    "willow": ((128, 140, 88), (106, 122, 74), (154, 160, 108), (78, 92, 54)),
    "chestnut": ((66, 96, 42), (50, 78, 36), (90, 116, 50), (36, 56, 28)),
    "larch": ((116, 134, 66), (94, 114, 54), (140, 152, 82), (66, 84, 42)),
    "ivy": ((56, 80, 40), (44, 66, 34), (74, 98, 48), (34, 50, 26)),
    "gorse": ((74, 94, 46), (56, 76, 38), (96, 112, 54), (40, 56, 30)),
    "bramble": ((74, 98, 48), (92, 80, 48), (98, 116, 58), (46, 62, 34)),
    "elder": ((96, 124, 54), (76, 104, 44), (120, 142, 66), (50, 72, 32)),
    "rose": ((88, 112, 56), (70, 94, 46), (112, 130, 68), (48, 68, 34)),
    "hazel": ((116, 134, 58), (94, 114, 48), (142, 152, 74), (62, 82, 36)),
}


def dead_wood():
    return material("dead_wood", (152, 140, 122), (96, 86, 74), scale=12, contrast=0.9, bump=0.9, bump_scale=26, dirt=0.4)


def splinters(k, rng, x, y, z, radius, count=9, length=0.2):
    """Lange, bleke punten waar de stam is afgeknapt."""
    wood = material("fresh_wood", (204, 168, 116), (170, 130, 84), scale=14, dirt=0.2)
    for i in range(count):
        t = i * 6.283 / count + rng.uniform(-0.3, 0.3)
        r = radius * rng.uniform(0.35, 0.8)
        a = (x + r * math.cos(t), y + r * math.sin(t), z - 0.05)
        b = (a[0] + rng.uniform(-0.02, 0.02), a[1] + rng.uniform(-0.02, 0.02), z + length * rng.uniform(0.25, 1.0))
        k.tube(a, b, radius * 0.4, 0.004, wood, 5)


def branch(k, rng, mat, start, turn, slope, length, radius, depth):
    """Kale tak die zich steeds verder vertakt. Geeft de uiteinden terug."""
    x, y, z = start
    middle = (x + math.cos(turn) * math.cos(slope) * length * 0.5, y + math.sin(turn) * math.cos(slope) * length * 0.5, z + math.sin(slope) * length * 0.5)
    turn, slope = turn + rng.uniform(-0.35, 0.35), slope + rng.uniform(-0.1, 0.35)
    end = (middle[0] + math.cos(turn) * math.cos(slope) * length * 0.5, middle[1] + math.sin(turn) * math.cos(slope) * length * 0.5, middle[2] + math.sin(slope) * length * 0.5)
    k.tube(start, middle, radius, radius * 0.75, mat, 6)
    k.tube(middle, end, radius * 0.75, radius * 0.45, mat, 6)
    if depth == 0:
        return [end]
    ends = []
    for at, side in ((middle, -1), (end, 1), (end, -0.4)):
        ends += branch(k, rng, mat, at, turn + side * rng.uniform(0.4, 0.95), slope + rng.uniform(-0.3, 0.3), length * rng.uniform(0.5, 0.75), radius * 0.5, depth - 1)
    return ends


def sprays(rng, ends, size):
    """Losse plukjes blad rond een takpunt, in plaats van één ronde bol."""
    return [(x + rng.gauss(0, size), y + rng.gauss(0, size), max(0.03, z + rng.gauss(0, size * 0.6)), rng.uniform(0.35, 0.7) * size)
            for x, y, z in ends for _ in range(7)]


def rowan(seed):
    """Lijsterbes: slanke stammen en trossen rode bessen."""
    k, rng = Kit("rowan"), random.Random(seed)
    for i in range(3):
        t = i * 2.1 + rng.uniform(-0.3, 0.3)
        k.tube((0.03 * math.cos(t), 0.03 * math.sin(t), 0), (0.16 * math.cos(t), 0.16 * math.sin(t), 0.85), 0.036, 0.016, bark(), 8)
    lumps = [(0, 0, 1.2, 0.17), *ring(rng, 5, 0.22, 1.0, 0.15), *ring(rng, 6, 0.26, 0.76, 0.13)]
    blobs = crown(k, "rowan", lumps, seed, 11500, 0.018, 0.5)
    red = material("rowan_red", (206, 62, 30), (226, 104, 40), scale=20, dirt=0, bump=0)
    for x, y, z, r in rng.sample(blobs, 34):
        t = rng.uniform(0, 6.3)
        for _ in range(8):
            k.ball((x + r * math.cos(t) + rng.uniform(-0.03, 0.03), y + r * math.sin(t) + rng.uniform(-0.03, 0.03), z + rng.uniform(-0.035, 0.02)), 0.0115, red, 1, 1)
    return k


def willow(seed):
    """Treurwilg: lange slierten die bijna tot de grond hangen."""
    k, rng = Kit("willow"), random.Random(seed)
    trunk(k, bark(), 0.8, 0.075, rng, 6, 0.26)
    crown(k, "willow", [(0, 0, 1.3, 0.2), *ring(rng, 6, 0.24, 1.16, 0.17)], seed, 7500, 0.017, 0.7)
    twig, blobs = material("willow_twig", (150, 138, 74), dirt=0.2), []
    for i in range(82):
        t, out = i * 2.4 + rng.uniform(-0.2, 0.2), rng.uniform(0.2, 0.4)
        top, low = rng.uniform(1.02, 1.32), rng.uniform(0.2, 0.62)
        steps, last = 13, None
        for j in range(steps):
            f = j / (steps - 1)
            r = out + 0.1 * math.sin(f * 1.8)
            at = (r * math.cos(t), r * math.sin(t), top + (low - top) * f ** 1.15)
            if last:
                k.tube(last, at, 0.004, 0.003, twig, 3)
            last = at
            blobs.append((*at, 0.03 * (1.15 - 0.6 * f)))
    k.leaves(blobs, 17000, 0.015, leaf_mats("willow")[:3], seed)
    return k


def chestnut(seed):
    """Kastanje: brede koepel met groot, donker blad en lichte bolsters."""
    k, rng = Kit("chestnut"), random.Random(seed)
    trunk(k, bark(), 0.6, 0.085, rng, 5, 0.3)
    lumps = [(0, 0, 1.3, 0.25), *ring(rng, 5, 0.25, 1.1, 0.21), *ring(rng, 7, 0.36, 0.78, 0.18)]
    blobs = crown(k, "chestnut", lumps, seed, 9500, 0.034, 0.8)
    husk = material("husk", (168, 176, 84), (138, 150, 66), scale=20, dirt=0, bump=0)
    for x, y, z, r in rng.sample(blobs, 46):
        t = rng.uniform(0, 6.3)
        k.ball((x + r * math.cos(t), y + r * math.sin(t), z + r * rng.uniform(-0.2, 0.7)), 0.02, husk, 1, 1)
    return k


def larch(seed):
    """Lariks: ijle, lichte naaldboom waar je de stam doorheen ziet."""
    k, rng = Kit("larch"), random.Random(seed)
    height, blobs, mat = rng.uniform(1.66, 1.74), [], bark("pine")
    k.tube((0, 0, 0), (0, 0, height), 0.045, 0.007, mat, 8)
    for level in range(12):
        f = level / 11
        z, reach = 0.4 + (height - 0.44) * f, 0.38 * (1 - f) ** 0.8 + 0.03
        for i in range(max(3, int(8 * (1 - f * 0.6)))):
            t, r = i * 6.283 / max(3, int(8 * (1 - f * 0.6))) + level * 0.9 + rng.uniform(-0.25, 0.25), reach * rng.uniform(0.65, 1.08)
            tip = (r * math.cos(t), r * math.sin(t), z - 0.06 + r * 0.12)
            k.tube((0, 0, z), tip, 0.009, 0.003, mat, 4)
            for part in (0.4, 0.6, 0.8, 1.0):
                blobs.append((tip[0] * part, tip[1] * part, z + (tip[2] - z) * part - 0.02, 0.042))
    k.leaves(blobs, 10500, 0.014, leaf_mats("larch"), seed)
    return k


def dead(seed):
    """Dode eik: grijs en kaal, met klimop om de stam."""
    k, rng, mat = Kit("dead"), random.Random(seed), dead_wood()
    trunk(k, mat, 0.72, 0.075, rng, 0)
    for i in range(9):
        branch(k, rng, mat, (0, 0, 0.34 + i * 0.045), i * 2.4 + rng.uniform(-0.2, 0.2), 0.15 + i * 0.09, rng.uniform(0.3, 0.42), 0.03, 2)
    splinters(k, rng, 0, 0, 0.72, 0.045, 8, 0.16)
    climb = [(0.06 * math.cos(i * 0.9), 0.06 * math.sin(i * 0.9), 0.02 + i * 0.021, 0.05) for i in range(26)]
    k.leaves(climb, 2100, 0.019, leaf_mats("ivy"), seed)
    return k


def shattered(seed):
    """Stukgeschoten boom: de stam is gespleten en één tak leeft nog."""
    k, rng, mat = Kit("shattered"), random.Random(seed), bark()
    trunk(k, mat, 0.6, 0.082, rng, 0)
    splinters(k, rng, 0, 0, 0.6, 0.075, 13, 0.36)
    scorch = material("tree_char", (42, 36, 32), (26, 23, 21), scale=10, dirt=0, bump=0.8, bump_scale=24)
    k.tube((0.02, 0.012, 0.3), (0.022, 0.012, 0.56), 0.078, 0.066, scorch, 9)
    ends = branch(k, rng, mat, (0, 0, 0.42), 2.7, 0.75, 0.52, 0.036, 2)
    ends += branch(k, rng, mat, (0, 0, 0.5), 5.6, 0.5, 0.26, 0.026, 1)[:1]
    k.leaves(sprays(rng, ends, 0.075), 3000, 0.022, leaf_mats("oak"), seed)
    # De kruin hangt geknakt naar beneden en ligt met de punt op de grond.
    k.tube((0.04, -0.02, 0.58), (0.36, 0.2, 0.08), 0.052, 0.026, mat, 9)
    tips = []
    for f, turn in ((0.45, 1.6), (0.6, -0.5), (0.75, 1.1), (0.9, 0.1), (0.95, 0.9)):
        at = (0.04 + 0.32 * f, -0.02 + 0.22 * f, 0.58 - 0.5 * f)
        tips += branch(k, rng, mat, at, turn, 0.15, 0.2, 0.017, 1)
    k.leaves(sprays(rng, tips, 0.06), 3600, 0.021, leaf_mats("oak"), seed + 1)
    for _ in range(12):
        t, r, n = rng.uniform(0, 6.3), rng.uniform(0.14, 0.42), rng.uniform(0.02, 0.06)
        x, y, a = r * math.cos(t), r * math.sin(t), rng.uniform(0, 3.1)
        k.tube((x, y, 0.012), (x + n * math.cos(a), y + n * math.sin(a), 0.02), 0.009, 0.003, material("fresh_wood", (204, 168, 116), (170, 130, 84), scale=14, dirt=0.2), 4)
    return k


def snag(seed, height=0.66):
    """Kale, geblakerde stam zonder kruin, zoals in een bos waar dagen op geschoten is."""
    k, rng, mat = Kit("snag"), random.Random(seed), bark()
    char = material("tree_char", (42, 36, 32), (26, 23, 21), scale=10, dirt=0, bump=0.8, bump_scale=24)
    trunk(k, mat, height, 0.07, rng, 0)
    splinters(k, rng, 0, 0, height, 0.06, 12, 0.3)
    k.tube((0.012, 0.01, height * 0.45), (0.014, 0.01, height * 0.97), 0.064, 0.054, char, 9)
    for i in range(3 if height > 0.5 else 1):
        branch(k, rng, mat, (0, 0, height * (0.5 + i * 0.17)), seed + i * 2.2, rng.uniform(0.1, 0.5), rng.uniform(0.14, 0.24), 0.024, 1)
    # Een afgerukte tak en spaanders liggen eromheen.
    k.tube((0.16, -0.2, 0.02), (0.42, 0.04, 0.05), 0.024, 0.01, mat, 6)
    for _ in range(14):
        t, r, a = rng.uniform(0, 6.3), rng.uniform(0.12, 0.4), rng.uniform(0, 3.1)
        x, y, n = r * math.cos(t), r * math.sin(t), rng.uniform(0.02, 0.06)
        k.tube((x, y, 0.012), (x + n * math.cos(a), y + n * math.sin(a), 0.02), 0.009, 0.003, material("fresh_wood", (204, 168, 116), (170, 130, 84), scale=14, dirt=0.2), 4)
    return k


def stump(seed):
    return snag(seed, 0.26)


SPECIES = {"rowan": rowan, "willow": willow, "chestnut": chestnut, "larch": larch, "dead": dead, "shattered": shattered, "snag": snag, "stump": stump}


def flowers(k, rng, blobs, count, color, size, petals=1, name="flower"):
    """Bloemen op de buitenkant van de trossen, vooral bovenop."""
    mat = material(f"{name}{color}", color, dirt=0, bump=0)
    for i in range(count):
        x, y, z, r = blobs[rng.randrange(len(blobs))]
        t, up = rng.uniform(0, 6.3), rng.uniform(0.1, 1.2)
        x, y, z = x + r * math.cos(t) * math.cos(up), y + r * math.sin(t) * math.cos(up), z + r * math.sin(up)
        for _ in range(petals):
            spread = size * 1.3 if petals > 1 else 0
            k.ball((x + rng.uniform(-spread, spread), y + rng.uniform(-spread, spread), z), size, mat, 0.7, 1)


def gorse(seed):
    """Gaspeldoorn: stug, donker en vol gele bloemen."""
    k, rng = Kit("gorse"), random.Random(seed)
    lumps = [(0.5 + rng.uniform(-0.26, 0.26), 0.5 + rng.uniform(-0.26, 0.26), rng.uniform(0.12, 0.34), rng.uniform(0.11, 0.18)) for _ in range(12)]
    blobs = crown(k, "gorse", lumps, seed, 13500, 0.013, 0.8)
    spikes = leaf_mats("gorse")
    for x, y, z, r in blobs[::2]:
        t = rng.uniform(0, 6.3)
        k.tube((x, y, z), (x + r * 1.1 * math.cos(t), y + r * 1.1 * math.sin(t), z + r * 1.5), 0.008, 0.002, spikes[rng.randrange(3)], 4)
    flowers(k, rng, blobs, 520, (232, 186, 40), 0.0105, 1, "gorse")
    return k


def bramble(seed):
    """Braamstruik: lange bogen met doornig blad en bramen."""
    k, rng, blobs = Kit("bramble"), random.Random(seed), []
    cane = material("cane", (128, 78, 58), (92, 60, 44), scale=14, dirt=0.3)
    for i in range(30):
        t, reach, top = i * 2.4, rng.uniform(0.2, 0.46), rng.uniform(0.2, 0.5)
        x0, y0, last = 0.5 + rng.uniform(-0.14, 0.14), 0.5 + rng.uniform(-0.14, 0.14), None
        for j in range(9):
            f = j / 8
            at = (x0 + reach * f * math.cos(t), y0 + reach * f * math.sin(t), 0.02 + top * math.sin(math.pi * min(1, f * 0.95 + 0.05)))
            if last:
                k.tube(last, at, 0.008, 0.006, cane, 5)
                blobs.append((at[0], at[1], at[2], 0.052))
            last = at
    k.leaves(blobs, 9500, 0.021, leaf_mats("bramble"), seed)
    flowers(k, rng, blobs, 60, (44, 26, 44), 0.013, 2, "berry")
    flowers(k, rng, blobs, 26, (158, 44, 44), 0.012, 2, "berry")
    return k


def elder(seed):
    """Vlier: hoge struik met platte, witte schermen."""
    k, rng = Kit("elder"), random.Random(seed)
    for i in range(7):
        t = i * 0.9
        k.tube((0.5, 0.5, 0), (0.5 + 0.24 * math.cos(t), 0.5 + 0.24 * math.sin(t), 0.42), 0.022, 0.012, bark(), 6)
    lumps = [(0.5 + rng.uniform(-0.24, 0.24), 0.5 + rng.uniform(-0.24, 0.24), rng.uniform(0.26, 0.52), rng.uniform(0.12, 0.18)) for _ in range(10)]
    blobs = crown(k, "elder", lumps, seed, 8500, 0.026, 0.62)
    white = material("elder_white", (232, 226, 202), dirt=0, bump=0)
    for x, y, z, r in rng.sample(blobs, 44):
        t = rng.uniform(0, 6.3)
        x, y, z = x + r * 0.7 * math.cos(t), y + r * 0.7 * math.sin(t), z + r * 0.9
        for _ in range(17):
            a, d = rng.uniform(0, 6.3), 0.044 * math.sqrt(rng.random())
            k.ball((x + d * math.cos(a), y + d * math.sin(a), z + rng.uniform(-0.004, 0.006)), 0.0085, white, 0.6, 1)
    return k


def rose(seed):
    """Hondsroos: losse takken met roze bloemen."""
    k, rng, blobs = Kit("rose"), random.Random(seed), []
    for i in range(15):
        t = i * 2.4
        for x, y, z in branch(k, rng, bark(), (0.5 + 0.08 * math.cos(t), 0.5 + 0.08 * math.sin(t), 0), t, rng.uniform(0.5, 1.1), rng.uniform(0.2, 0.3), 0.012, 1):
            blobs += [(x, y, max(z, 0.08), 0.09), ((x + 0.5) / 2, (y + 0.5) / 2, max(z * 0.6, 0.08), 0.1)]
    k.leaves(blobs, 11000, 0.018, leaf_mats("rose"), seed)
    flowers(k, rng, blobs, 95, (224, 142, 156), 0.015, 3, "rose")
    return k


def hazel(seed):
    """Hazelaar: een waaier van rechte stammetjes met licht blad."""
    k, rng, blobs = Kit("hazel"), random.Random(seed), []
    for i in range(17):
        t, lean, top = i * 2.4, rng.uniform(0.08, 0.34), rng.uniform(0.42, 0.66)
        x, y = 0.5 + 0.07 * math.cos(t), 0.5 + 0.07 * math.sin(t)
        k.tube((x, y, 0), (x + lean * math.cos(t), y + lean * math.sin(t), top), 0.014, 0.005, bark(), 6)
        for f in (0.45, 0.65, 0.85, 1.0):
            blobs.append((x + lean * f * math.cos(t), y + lean * f * math.sin(t), top * f, rng.uniform(0.06, 0.1)))
    k.leaves(blobs, 9000, 0.026, leaf_mats("hazel"), seed)
    return k


BUSHES = {"gorse": gorse, "bramble": bramble, "elder": elder, "rose": rose, "hazel": hazel}
