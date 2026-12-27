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
    "oak": ((150, 104, 46), (116, 84, 40), (176, 132, 56), (84, 62, 34)),
    "lime": ((192, 156, 54), (150, 132, 50), (214, 182, 78), (106, 90, 40)),
    "beech": ((174, 98, 40), (138, 76, 36), (200, 132, 56), (92, 56, 32)),
    "birch": ((208, 170, 60), (170, 144, 52), (228, 196, 92), (120, 100, 44)),
    "poplar": ((198, 154, 52), (156, 134, 50), (218, 180, 76), (108, 88, 40)),
    "apple": ((150, 132, 56), (118, 114, 48), (184, 150, 66), (78, 76, 38)),
    "rowan": ((178, 78, 42), (142, 60, 38), (206, 116, 52), (94, 46, 32)),
    "willow": ((164, 154, 80), (136, 132, 68), (190, 176, 98), (96, 92, 52)),
    "chestnut": ((162, 100, 42), (126, 80, 38), (190, 134, 54), (88, 58, 32)),
    "larch": ((202, 154, 62), (168, 124, 52), (222, 180, 86), (116, 86, 42)),
    "bramble": ((120, 78, 46), (92, 84, 46), (150, 92, 50), (64, 50, 34)),
    "elder": ((156, 146, 62), (118, 118, 52), (182, 168, 78), (78, 78, 40)),
    "rose": ((148, 118, 54), (108, 98, 46), (178, 140, 64), (74, 64, 36)),
    "hazel": ((188, 154, 58), (150, 130, 50), (208, 176, 80), (100, 84, 40)),
}
BRACKEN = ((158, 104, 52), (124, 80, 44), (182, 132, 70), (92, 62, 38))
# Bloesem wordt bes: vlierbessen, rozenbottels en meidoorn; kastanjes verkleuren.
FRUIT = {"elder_white": (38, 30, 46), "rose": (196, 62, 34), "blossom": (168, 42, 34), "husk": (128, 84, 44)}
# Deel van het blad dat nog aan de boom zit.
KEPT = {"birch": 0.72, "lime": 0.78, "poplar": 0.75, "rowan": 0.8}


def dress():
    """Alles wat hierna gebouwd wordt, staat in herfstkleuren."""
    trees.LEAVES |= LEAVES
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
