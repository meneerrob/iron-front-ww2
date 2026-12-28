"""De testkaart Havenstad: een stad aan een kanaal, met haven, fabrieken en ruig land eromheen.

Het kanaal loopt van noord naar zuid door het midden. In het westen begint de speler, in het
oosten de vijand. Twee bruggen verbinden de oevers; in het noorden loopt een lange omweg om de
vijver heen. Alle maten zijn cellen.
"""
import math

import numpy as np

GREEN = ("grass", "dirt")
ANY = ("grass", "dirt", "road", "mud", "heath", "shallow", "sand")
# Het kanaal beslaat de kolommen 74 tot en met 77.
CANAL, CANAL_WIDTH = 74, 4
SEA = 106
BRIDGES = (44, 84)
TOWN = ["townhouse_1", "townhouse_2", "townhouse_3", "stone_house_1", "stone_house_2", "stone_house_3", "half_timbered_1", "half_timbered_2", "inn_2"]
COTTAGES = ["stone_house_1", "stone_house_2", "cottage_1", "half_timbered_1", "stone_house_3", "cottage_3"]


def sea_edge(x):
    """Rij waar de zee begint: recht langs de haven en de werf, verder een grillig strand."""
    coast = 109.5 + 1.3 * np.sin(x * 0.17) + 0.6 * np.sin(x * 0.47 + 1) + 4.5 * np.exp(-((x - 128) / 8) ** 2)
    straight = np.clip(np.minimum(x - 37.5, 91.5 - x) / 2.5, 0, 1)
    return coast * (1 - straight) + (SEA - 0.5) * straight


def water(m):
    m.shape("water", lambda c: c.box(CANAL + 1.5, 70, CANAL_WIDTH, 84))
    m.shape("water", lambda c: np.minimum(c.ellipse(75.5, 28, 8.5, 5), 9) + c.noise(m.seed + 1, 3.0) * 0.6)
    m.shape("water", lambda c: sea_edge(c.x) - c.y)
    m.shape("sand", lambda c: np.maximum(sea_edge(c.x) - 3.6 + c.noise(m.seed + 2, 4.0) * 0.8 - c.y, np.minimum(c.x - 36, 93 - c.x)))
    # Eerst de kades, daarna de bruggen: die liggen eroverheen.
    m.quay_side(CANAL, 38, 94)
    m.quay_side(CANAL, 100, 104)
    m.coping_side(CANAL + CANAL_WIDTH, 38, 94)
    m.coping_side(CANAL + CANAL_WIDTH, 100, 104)
    m.quay(38, 74, SEA)
    m.quay(78, 90, SEA)
    for y in BRIDGES:
        m.bridge(CANAL, y)
    m.data["scenery"].append(["lock", CANAL, 94])
    m.wall(CANAL - 2, 94, 2, 6)
    m.wall(CANAL + CANAL_WIDTH, 94, 2, 6)


def roads(m):
    """Brede wegen om de stad heen voor tanks, smalle straten in de kern voor infanterie."""
    upper = m.road([(16, 52), (26, 46), (34, 44.5), (44, 44.5), (60, 44.5), (74, 44.5), (78, 44.5), (90, 44.5), (104, 44.5), (116, 46), (126, 50), (138, 56)], 3.2)
    lower = m.road([(14, 62), (18, 72), (27, 82), (36, 84.5), (46, 84.5), (60, 84.5), (74, 84.5), (78, 84.5), (92, 84.5), (108, 84.5), (118, 80), (127, 72), (136, 62)], 3.2)
    m.road([(41, 44.5), (41, 60), (41, 74), (41, 84.5)], 3.0)
    m.road([(71, 44.5), (71, 60), (71, 74), (71, 84.5)], 3.0)
    m.road([(81.5, 44.5), (81.5, 60), (81.5, 74), (81.5, 84.5)], 3.0)
    m.road([(113, 45.5), (112, 58), (113, 70), (113, 83)], 3.0)
    detour = m.road([(20, 50), (22, 38), (27, 27), (38, 20), (52, 18.5), (66, 17.5), (76, 18), (90, 19.5), (106, 20.5), (118, 24), (126, 34), (130, 46), (135, 55)], 2.6)
    harbour = m.road([(41, 84.5), (41.5, 92), (44, 100)], 2.6)
    m.road([(71, 84.5), (71, 92), (69.5, 100)], 2.6)
    lane = m.road([(81.5, 84.5), (82, 92), (86, 98), (96, 98), (108, 97.5), (116, 99), (123, 103), (127, 105)], 1.8, "dirt")
    m.road([(28, 82.5), (24, 90), (22, 95)], 1.8, "dirt")
    m.road([(38, 20), (34, 15), (33, 12)], 1.6, "dirt")
    m.road([(118, 24), (120, 18), (118, 13)], 1.6, "dirt")
    m.road([(90, 19.5), (91, 14), (93, 11)], 1.8, "dirt")
    m.road([(113, 83), (118, 88), (120, 90)], 1.6, "dirt")
    return upper, lower, detour, harbour, lane


def row(m, y, x0, kinds, gap=1):
    """Huizen naast elkaar, met een steeg ertussen."""
    x = x0
    for kind in kinds:
        m.place((kind, x, y), allowed=ANY)
        x += m.sizes[kind][0] + gap


def town(m):
    m.cobbles(lambda c: np.maximum(c.box(55.5, 64.5, 28, 37), 41.5 - c.x) + c.noise(m.seed + 3, 3.0) * 0.3)
    # De kerk kijkt uit over het marktplein.
    m.put("grand_church", 46, 57, ANY)
    m.put("market_hall", 55, 62, ANY)
    m.put("fountain", 50, 65, ANY)
    m.put("monument", 63, 66, ANY)
    for i, (x, y) in enumerate(((54, 67), (57, 67), (60, 68), (54, 70), (57, 70), (47, 63), (47, 66))):
        m.put(f"market_stall_{i % 3 + 1}" + ("_y" if i > 4 else ""), x, y, ANY)
    # Met een plein ervoor, zodat de kerk niet voor de soldaten staat die het veroveren.
    m.put("hospital", 44, 47, ANY)
    m.put("hotel", 56, 56, ANY)
    m.put("cinema", 43, 72, ANY)
    m.put("town_hall", 43, 68, ANY)
    row(m, 48, 53, ["townhouse_1", "half_timbered_1", "townhouse_3"], 2)
    row(m, 52, 53, ["stone_house_2", "inn_1", "townhouse_2"], 1)
    row(m, 73, 48, ["townhouse_2", "half_timbered_2", "stone_house_1", "townhouse_1", "stone_house_3"], 1)
    row(m, 77, 43, ["school", "townhouse_3", "smithy", "stone_house_2", "half_timbered_1", "townhouse_1"], 1)
    row(m, 80, 46, ["stone_house_3", "townhouse_2", "inn_2", "stone_house_1", "townhouse_3"], 2)
    # Hoge huizen met de gevel naar het water.
    for i, y in enumerate((48, 52, 57, 61, 71, 75, 80)):
        m.put(f"quay_houses_{i % 2 + 1}_y", 67, y, ANY)
    m.place(("stone_house_2", 63, 57), ("townhouse_2", 63, 61), ("half_timbered_2", 62, 48), ("townhouse_3", 64, 52), ("townhouse_1", 43, 62), ("cart", 52, 69), ("cart_y", 62, 71), ("well", 49, 70), allowed=ANY)


def harbour(m):
    m.concrete(40, 98, 33, 8)
    for kind, x, y in (("warehouse_1", 45, 93), ("warehouse_2", 51, 93), ("warehouse_1", 57, 93), ("harbour_office", 64, 97),
                       ("harbour_crane_y", 47, 102), ("harbour_crane_y", 58, 102), ("shipyard", 82, 101)):
        m.put(kind, x, y, ANY)
    m.place(("log_pile", 52, 99), ("cart", 62, 101), ("cart_y", 43, 95), ("log_pile", 88, 99), ("shed", 90, 101), allowed=ANY)
    m.data["scenery"] += [["fishing_boat_1", 42, 107], ["fishing_boat_2", 51, 108], ["fishing_boat_1", 66, 107], ["fishing_boat_2_y", 75, 101], ["fishing_boat_1_y", 75, 62],
                          ["fishing_boat_2", 94, 112], ["fishing_boat_1", 104, 113], ["fishing_boat_2_y", 75, 74]]
    for kind, x, y in (("fisher_house_1", 94, 100), ("fisher_house_2", 98, 100), ("fisher_house_3", 102, 100), ("fisher_house_1_y", 106, 100), ("fisher_house_2_y", 111, 101),
                       ("fisher_house_3", 96, 94), ("fisher_house_1", 101, 94), ("beached_boat", 97, 106), ("beached_boat_y", 107, 105), ("beached_boat", 20, 107), ("lighthouse", 127, 107)):
        m.place((kind, x, y), allowed=ANY)
    m.put("lock_house", 71, 95, ANY)


def industry(m):
    m.wild(98, 64, 17, 19, "cinder")
    for kind, x, y in (("power_station", 86, 48), ("coal_heap", 94, 48), ("coal_heap", 94, 51), ("gasholder", 99, 49), ("water_tower", 106, 50),
                       ("brickworks", 86, 58), ("warehouse_2", 95, 58), ("shed", 101, 57), ("sawmill", 102, 62), ("log_pile", 103, 67), ("log_pile", 107, 67), ("log_pile", 105, 69),
                       ("goods_shed", 86, 67), ("coal_heap", 93, 66), ("coal_heap", 96, 65),
                       ("rowhouses_1", 86, 75), ("rowhouses_2", 92, 75), ("rowhouses_1", 98, 75), ("cottage_2", 104, 75), ("rowhouses_2", 89, 79), ("rowhouses_1", 95, 79), ("cottage_1", 101, 79)):
        m.place((kind, x, y), allowed=ANY)
    # De garage ligt voor de vijand net zo dichtbij als het hospitaal voor de speler.
    m.cobbles(lambda c: c.box(107, 89.5, 10, 6) + c.noise(m.seed + 4, 3.0) * 0.3)
    m.put("garage", 102, 88, ANY)
    m.put("petrol_pumps", 108, 90, ANY)


def countryside(m):
    # Klooster met boomgaard in het noordwesten.
    m.put("abbey", 28, 5, GREEN)
    orchard(m, 38, 4, 6, 4)
    # Oud fort op een kale kop in het noordoosten.
    m.put("fort", 113, 5, GREEN)
    # Landhuis met een park ervoor en een boomgaard ernaast.
    m.put("manor", 16, 91, GREEN)
    m.put("fountain", 18, 98, ANY)
    for x in (14, 21):
        m.put("parterre", x, 97, ANY)
    for x in range(12, 26, 4):
        m.place(("hedge_x", x, 102), allowed=GREEN)
    orchard(m, 29, 92, 3, 5)
    orchard(m, 4, 90, 3, 5)
    quarry(m)
    m.put("watermill", 63, 27, GREEN)
    cemetery(m)
    m.farm(16, 34, FARMS[0], 4.6)
    m.farm(140, 34, FARMS[1], 4.6)
    m.farm(60, 34, FARMS[1][:3], 4.2)


FARMS = ((("stone_farm_1", -2, -4), ("stone_barn_y", 4, -1), ("hayrick", -4, 2), ("well", 0, 0), ("cart", 0, 2)),
         (("stone_farm_2", -1, -4), ("stone_barn", 1, 3), ("hayrick", -5, 0), ("well", -1, 0), ("cart_y", -2, 2)))


def orchard(m, x0, y0, columns, rows):
    """Appelbomen in rechte rijen, met ruimte om ertussendoor te rijden."""
    for i in range(columns):
        for j in range(rows):
            x, y = x0 + i * 3, y0 + j * 3
            if m.can_put("apple_tree", x, y, ("grass",)):
                m.put("apple_tree", x, y)


def quarry(m):
    m.wild(94, 11, 12, 5.5, "sand", 0.0, 0.7)
    for kind, x, y in (("quarry", 84, 4), ("quarry", 94, 4), ("derrick", 88, 10), ("stone_blocks", 92, 9), ("stone_blocks", 95, 8), ("stone_blocks_y", 98, 10),
                       ("stone_blocks", 100, 12), ("cart", 97, 13), ("shed", 103, 9)):
        m.place((kind, x, y), allowed=ANY)


def cemetery(m):
    """Ommuurd kerkhof met een kapel, ten noorden van de stad."""
    x0, y0 = 46, 32
    m.patch(x0 + 5, y0 + 4, 6, 4.4)
    for i in range(3):
        m.put("stone_wall", x0 + i * 4, y0 - 1, GREEN)
        if i != 1:
            m.put("stone_wall", x0 + i * 4, y0 + 8, GREEN)
    for j in range(2):
        m.put("stone_wall_y", x0 - 1, y0 + j * 4, GREEN)
        m.put("stone_wall_y", x0 + 12, y0 + j * 4, GREEN)
    m.put("crypt", x0 + 10, y0, GREEN)
    for i in range(4):
        for j in range(3):
            if (i, j) != (3, 0):
                m.put(f"graves_{(i + 2 * j) % 3 + 1}", x0 + i * 3, y0 + j * 3 - (j == 2), GREEN)


def wilds(m):
    """Heide, ondergelopen land, moeras en het slagveld van gisteren."""
    m.wild(64, 8, 15, 6.5, "heath", 0.06)
    m.patch(58, 9, 3.2, 1.6, "sand", 0.3)
    m.patch(70, 6, 2.6, 1.4, "sand", -0.2)
    m.wild(135, 88, 14, 10, "shallow", 0.15, 1.5)
    m.wild(126, 96, 6, 3, "mud")
    m.wild(142, 101, 7, 4, "shallow", 0.3, 1.4)
    m.wild(108, 33, 16, 8.5, "mud", 0.05, 1.3)
    m.wild(32, 35, 8, 6, "mud", 0.0, 1.2)
    m.wild(6, 78, 6, 6, "shallow", 0.0, 1.4)
    m.put("pumping_station", 119, 91, ANY)


def battlefields(m):
    m.trench("trench_1", 100, 30)
    m.trench("trench_2_y", 29, 30)
    for kind, x, y in (("barbed_wire", 100, 39), ("barbed_wire", 106, 39), ("barbed_wire", 112, 38), ("hedgehog", 98, 28), ("hedgehog", 118, 30), ("hedgehog", 117, 34), ("barbed_wire_y", 37, 32),
                       ("barbed_wire_y", 37, 37), ("hedgehog", 36, 29), ("stone_ruin_1", 112, 27), ("stone_ruin_2", 94, 34)):
        m.place((kind, x, y), allowed=ANY)
    # Van het bos staan alleen nog stammen overeind.
    scatter(m, 108, 32, 17, 10, 90, ["snag"], ("grass", "dirt", "mud"))
    scatter(m, 32, 35, 8, 7, 14, ["snag"], ("grass", "dirt", "mud"))


def scatter(m, x, y, rx, ry, count, kinds, allowed):
    """Losse begroeiing in een ovaal."""
    for _ in range(count):
        turn, reach = m.rng.uniform(0, 2 * math.pi), math.sqrt(m.rng.random())
        i, j = round(x + rx * reach * math.cos(turn)), round(y + ry * reach * math.sin(turn))
        kind = m.rng.choice(kinds)
        if m.can_put(kind, i, j, allowed):
            m.put(kind, i, j)


def greenery(m, ways):
    upper, lower, detour, _, lane = ways
    scatter(m, 64, 8, 14, 6, 34, ["bush_1", "bush_3", "tree_4", "bush_0", "tree_1"], ("heath",))
    scatter(m, 135, 88, 14, 10, 16, ["bush_2", "tree_1", "snag"], ("shallow", "mud"))
    scatter(m, 142, 101, 7, 4, 6, ["bush_2", "tree_1"], ("shallow",))
    scatter(m, 6, 78, 6, 6, 6, ["bush_2", "tree_1"], ("shallow",))
    m.street(upper, COTTAGES, *m.span(upper, 26, 38), gap=(2, 4))
    m.street(lower, COTTAGES, *m.span(lower, 47, 66), gap=(2, 3), sides=(1,))
    m.street(upper, COTTAGES, *m.span(upper, 116, 126), gap=(2, 4))
    m.street(detour, COTTAGES, *m.span(detour, 44, 58), gap=(3, 6))
    for x, y, w, h, kind, turn in ((12, 21, 13, 10, "wheat", 0.12), (13, 8, 12, 9, "plough", -0.1), (28, 65, 11, 14, "wheat", 0.1), (31, 54, 10, 7, "plough", -0.1), (6, 41, 9, 9, "plough", 0.1),
                                   (133, 16, 13, 10, "wheat", -0.1), (145, 22, 9, 9, "plough", 0.1), (122, 63, 10, 11, "wheat", 0.1), (92, 91, 12, 7, "wheat", 0.05),
                                   (144, 74, 10, 8, "plough", -0.1), (57, 26, 9, 7, "wheat", 0.1), (92, 27, 9, 8, "wheat", -0.1), (90, 36, 10, 7, "plough", 0.1), (143, 46, 9, 9, "wheat", 0.1),
                                   (111, 92, 7, 5, "plough", 0.0), (122, 41, 9, 7, "wheat", -0.1)):
        m.field(x, y, w, h, kind, turn)
    for x, y, rx, ry in ((4, 4, 5, 5), (22, 3, 4, 3), (4, 30, 4, 5), (44, 26, 5, 4), (76, 10, 4, 4), (108, 5, 4, 5), (124, 5, 4, 5), (146, 6, 5, 6), (148, 70, 4, 4),
                         (3, 100, 4, 5), (86, 25, 4, 4), (84, 33, 3, 5), (128, 28, 4, 5), (143, 66, 4, 3), (120, 72, 3, 3), (115, 55, 2, 5), (3, 66, 3, 5), (22, 74, 4, 3),
                         (36, 74, 2, 6), (36, 48, 3, 2), (8, 86, 4, 2), (104, 104, 3, 1.5), (70, 38, 3, 3), (131, 100, 3, 2), (118, 103, 3, 2)):
        m.forest(x, y, rx, ry)
    m.roadside(0.07)
    m.lone_trees(60)


def build(m):
    from make_maps import FOOTPRINTS
    m.sizes = FOOTPRINTS
    m.patch(14, 57, 10, 8)
    m.patch(136, 57, 10, 8)
    water(m)
    ways = roads(m)
    wilds(m)
    for x, y, amount in ((5, 53, 35000), (16, 72, 30000), (144, 52, 35000), (134, 72, 30000), (38, 34, 25000), (118, 36, 25000), (35, 90, 25000), (113, 95, 25000), (77, 14, 30000)):
        m.supply(x, y, amount)
    m.side("player", (13, 55), riflemen=[(20 + i % 3, 53 + i // 3) for i in range(6)], bazookas=[(20, 56), (21, 56)])
    m.side("enemy", (134, 55), guns=[(80, 41), (80, 47), (80, 82), (80, 88), (112, 25)], posts=[(83, 42), (83, 87), (116, 22), (100, 46)],
           panzers=[(84, 46), (84, 83), (131, 61)], scouts=[(130, 52)],
           soldiers=[(82, 40), (83, 48), (82, 89), (84, 88), (104, 33), (107, 35), (110, 33), (112, 23), (92, 55), (100, 60), (98, 72), (108, 78), (131, 53), (131, 55), (86, 90), (120, 87),
                     (118, 12), (111, 12), (92, 13), (90, 12)])
    # Ruimte rond de voorraad naast de basis: vrachtwagens moeten er om een depot heen kunnen.
    m.reserve(139, 47, 13, 16)
    m.reserve(0, 48, 12, 14)
    town(m)
    harbour(m)
    industry(m)
    countryside(m)
    battlefields(m)
    greenery(m, ways)
    return m
