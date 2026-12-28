"""Herfst: kleurt het blad, laat een deel ervan vallen en maait het graan.

De modellen houden hun maat en anker, dus kan het spel de afbeeldingen los verwisselen
(zie Season). Wat hier geen eigen versie heeft, ziet er het hele jaar hetzelfde uit.
"""
import math
import random

import crops
import ground
import scenery
import trees
import wildwood
from studio import Kit, material

# Naaldbomen, klimop en gaspeldoorn blijven groen; de lariks niet.
LEAVES = {
    "oak": ((206, 112, 30), (172, 82, 26), (228, 146, 44), (122, 62, 26)),
    "lime": ((236, 178, 32), (204, 152, 32), (248, 204, 64), (146, 110, 30)),
    "beech": ((224, 96, 22), (190, 66, 22), (242, 136, 38), (134, 52, 22)),
    "birch": ((246, 196, 40), (218, 168, 36), (252, 216, 80), (158, 122, 34)),
    "poplar": ((240, 170, 26), (208, 144, 28), (250, 194, 56), (148, 100, 28)),
    "apple": ((196, 146, 40), (142, 130, 44), (226, 166, 48), (98, 86, 34)),
    "rowan": ((206, 36, 28), (166, 24, 30), (232, 74, 36), (112, 22, 26)),
    "willow": ((196, 176, 62), (162, 150, 56), (222, 198, 80), (114, 104, 42)),
    "chestnut": ((216, 66, 24), (178, 46, 26), (236, 106, 34), (124, 38, 24)),
    "larch": ((228, 160, 40), (194, 130, 36), (244, 188, 62), (134, 92, 34)),
    "bramble": ((156, 52, 40), (108, 78, 40), (186, 76, 42), (76, 42, 32)),
    "elder": ((192, 166, 50), (140, 134, 46), (214, 188, 66), (90, 86, 36)),
    "rose": ((186, 112, 42), (128, 104, 42), (212, 142, 50), (84, 62, 32)),
    "hazel": ((232, 170, 36), (196, 142, 36), (246, 194, 62), (136, 98, 32)),
}
# Vaal gras en verkleurde struiken op de rotsheuvels, passend bij de grond in terrain.gdshader.
GRASS = ((104, 98, 46), (124, 110, 54), (138, 116, 66), (84, 82, 38))
SCRUB = ((196, 118, 38), (124, 104, 40), (216, 156, 50), (128, 58, 32))
BRACKEN = ((184, 104, 40), (146, 78, 36), (208, 136, 56), (102, 62, 34))
# Bloesem wordt bes: vlierbessen, rozenbottels en meidoorn; kastanjes verkleuren.
FRUIT = {"elder_white": (38, 30, 46), "rose": (196, 62, 34), "blossom": (168, 42, 34), "husk": (128, 84, 44)}
# Deel van het blad dat nog aan de boom zit.
KEPT = {"birch": 0.72, "lime": 0.78, "poplar": 0.75, "rowan": 0.8}


def dress():
    """Alles wat hierna gebouwd wordt, staat in herfstkleuren."""
    trees.LEAVES |= LEAVES
    scenery.GRASS = GRASS
    scenery.leaf_mats = scrubby(scenery.leaf_mats)
    for module in (trees, wildwood):
        module.material = ripe(module.material)
    trees.crown = wildwood.crown = thinned(trees.crown)
    crops.FRAMES = [lambda i=i: stubble(i) for i in range(5)] + [lambda i=i: stubble(i, True) for i in range(5, 8)]
    frames = ground.FRAMES
    for i, build in ((8, lambda: heap(1, ("lime", "birch"))), (9, lambda: heap(2, ("beech", "oak"))), (10, lambda: heap(3, ("rowan", "lime", "oak"))),
                     (11, lambda: ground.tall_grass(4, True)), (13, lambda: litter(ground.branches(6), 13)), (14, lambda: litter(ground.mushrooms(7), 14))):
        frames[i] = build
    for i in (15, 19):
        frames[i] = browned(frames[i])


def ripe(plain):
    def pick(name, color, *rest, **options):
        for start, fruit in FRUIT.items():
            if name.startswith(start):
                return plain(name, fruit, **options)
        return plain(name, color, *rest, **options)

    return pick


def scrubby(plain):
    def pick(kind):
        if kind != "hedge":
            return plain(kind)
        return [material(f"scrub{i}", color, roughness=0.75, dirt=0, bump=0) for i, color in enumerate(SCRUB)]

    return pick


def thinned(full):
    """Minder blad aan de takken, en wat er af is ligt eronder."""
    def crown(k, kind, lumps, seed, count, size, inner=0.72):
        if kind not in LEAVES:
            return full(k, kind, lumps, seed, count, size, inner)
        kept = KEPT.get(kind, 0.88)
        blobs = full(k, kind, lumps, seed, int(count * kept), size * 1.06, inner * (0.55 + 0.45 * kept))
        weight = sum(r for *_, r in lumps)
        x, y = (sum(lump[i] * lump[3] for lump in lumps) / weight for i in (0, 1))
        scatter(k, trees.leaf_mats(kind)[:3], seed, 130, x, y, 0.2)
        return blobs

    return crown


def scatter(k, mats, seed, count, x=0.0, y=0.0, spread=0.16, size=0.017):
    """Los blad, plat op de grond."""
    rng = random.Random(seed + 500)
    parts = [([], []) for _ in mats]
    for _ in range(count):
        a, b, turn = rng.gauss(0, spread), rng.gauss(0, spread), rng.uniform(0, 6.3)
        if math.hypot(a, b) > 0.46:
            continue
        points, faces = parts[rng.randrange(len(mats))]
        n, s = len(points), size * rng.uniform(0.7, 1.3)
        for i, reach in enumerate((1, 0.6, 1, 0.6)):
            angle = turn + i * math.pi / 2
            points.append((x + a + s * reach * math.cos(angle), y + b + s * reach * math.sin(angle), 0.011 + rng.uniform(0, 0.012)))
        faces.append((n, n + 1, n + 2, n + 3))
    for (points, faces), mat in zip(parts, mats):
        if faces:
            k.poly(points, faces, mat)


def heap(seed, kinds):
    """Bijeengewaaid blad."""
    k = Kit("heap")
    for i, kind in enumerate(kinds):
        scatter(k, trees.leaf_mats(kind)[:3], seed * 9 + i, 230, spread=0.15)
    return k


def litter(k, seed):
    scatter(k, trees.leaf_mats("beech")[:3], seed, 90)
    return k


def browned(build):
    """Varens zijn in de herfst roestbruin."""
    def bracken():
        ground.leaf_mats = lambda _kind: [material(f"bracken{i}", color, roughness=0.8, dirt=0, bump=0) for i, color in enumerate(BRACKEN)]
        kit = build()
        ground.leaf_mats = scenery.leaf_mats
        return kit

    return bracken


def stubble(seed, is_flat=False):
    """Wat er na de oogst van het graan over is: korte halmen en los stro."""
    k, m, rng = Kit("stubble"), crops.mats(), random.Random(seed)
    stalks = [([], []) for _ in range(3)]
    for _ in range(150):
        x, y, tone = rng.uniform(-crops.PATCH, crops.PATCH), rng.uniform(-crops.PATCH, crops.PATCH), rng.randrange(3)
        turn, lean = rng.uniform(0, 6.3), rng.uniform(0.03, 0.06) if is_flat else rng.uniform(0, 0.014)
        top = (x + lean * math.cos(turn), y + lean * math.sin(turn), rng.uniform(0.01, 0.02) if is_flat else rng.uniform(0.045, 0.085))
        crops.ribbon(stalks[tone], (x, y, 0), top, 0.0056, 0.8 + rng.uniform(-0.5, 0.5))
    for _ in range(16):
        x, y, turn, n = rng.uniform(-0.17, 0.17), rng.uniform(-0.17, 0.17), rng.uniform(0, 6.3), rng.uniform(0.04, 0.09)
        crops.ribbon(stalks[0], (x, y, 0.012), (x + n * math.cos(turn), y + n * math.sin(turn), 0.018), 0.004, turn + 1.57)
    for (points, faces), mat in zip(stalks, m["stalk"]):
        k.poly(points, faces, mat)
    return k
