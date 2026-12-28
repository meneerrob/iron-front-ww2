#!/usr/bin/env python3
"""Rendert alle sprites naar assets/sprites. Vereist: pip install bpy pillow numpy

Gebruik: render_all.py [naam ...]   zonder namen wordt alles gerenderd.
Met --snow [naam ...] komen besneeuwde versies in assets/sprites/snow, zie snow.py; met
--autumn [naam ...] herfstversies in assets/sprites/autumn, zie autumn.py.
Alles wordt op dubbele grootte gerenderd (zie Art.SCALE in de game). Maten en
ankers hieronder zijn in pixels op enkele grootte en staan ook in data/.
"""
import math
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops

import studio
import aircraft, airfield, artillery, autumn, base_camp, battle, buildings, castle, countryside, crops, engineering, forest, generator, ground, grounding, grounds, harbour, hayrick, industry, luftwaffe, normandy, portraits, railway, ruins, sails, damage, estate, scenery, shore, snow, soldiers, support, town, trees, vehicles, village, waterside, wildwood, wrecks, yard

OUTPUT = Path(__file__).resolve().parents[2] / "assets/sprites"
SCALE = 2
COLUMNS = 8
CONTACT = 0.6
# Landschap en treinen houden het gewone licht; de rest is een gebouw of staat als een gebouw op de grond.
LANDSCAPE = (
    "tree", "bush", "grove", "hedge_", "garden", "fallen", "rubble", "hill", "bluff", "cliff", "bridge",
    "rails", "platform", "boxcar", "flatcar", "tank_car", "locomotive", "coal_heap",
)
# Deze staan al in de grond, of zijn te klein voor aarde langs de voet.
SETTLED = (
    "gun_", "flak_pit", "howitzer_pit", "castle", "wall_tower", "gate_tower", "stone_wall", "fence", "airfield_fence", "monument", "bunker", "ruin", "stone_ruin", "tent",
    "cart", "signpost", "log_pile", "lookout_tower", "semaphore", "buffer_stop", "gate_post", "searchlight", "bf109", "ju87", "ju88", "p47",
    "hedgehog", "barbed_wire", "beached_boat", "hayrick", "stooks", "well", "fuel_dump_wreck", "quay", "coping", "fishing_boat", "harbour_crane", "lock", "market_stall", "fountain", "parterre", "graves", "fort", "trench", "quarry", "stone_blocks", "derrick",
)
# Alleen begroeiing krijgt met sneeuw een eigen schaduw: die is haar blad kwijt.
BARE = ("tree", "bush", "grove", "hedge_")
TEMP = Path(tempfile.mkdtemp())
is_winter = False
# Zonder namen is dit wat in de herfst een eigen beeld heeft.
AUTUMN = ("tree_", "bush_", "hill_", "crops", "ground_props")
# Naaldbomen, de dode eik en gaspeldoorn veranderen niet.
EVERGREEN = ("tree_2", "tree_4", "tree_12", "bush_gorse")
is_autumn = False


def shot(size, anchor, scale=SCALE):
    path = TEMP / "frame.png"
    studio.frame(size, anchor, scale)
    studio.render(path)
    return Image.open(path).convert("RGBA").copy()


def soft_edge(size, width=16):
    """Masker dat naar de rand toe uitdooft, zodat een schaduw nergens recht ophoudt."""
    x, y = np.meshgrid(np.arange(size[0]), np.arange(size[1]))
    edge = np.minimum.reduce([x, y, size[0] - 1 - x, size[1] - 1 - y])
    return Image.fromarray((np.clip(edge / width, 0, 1) * 255).astype(np.uint8))


def structure(name, build, footprint, top, shadow=(110, 40)):
    """Gebouw of obstakel, met de schaduw als los bestand. Zonder shadow alleen het beeld."""
    w, h = footprint
    size = ((w + h) * 64 + 48, (w + h) * 32 + top + 24)
    anchor = (h * 64 + 24, top)
    studio.reset(24)
    kit = build()
    if not name.startswith(LANDSCAPE + SETTLED):
        grounding.settle(kit, footprint)
    if is_winter:
        snow.cover()
        shadow = shadow if name.startswith(BARE) else None
    # Een dunnere kroon houdt gewoon zijn schaduw.
    shadow = None if is_autumn else shadow
    grounding.soften(kit)
    is_grounded = not name.startswith(LANDSCAPE)
    soil = studio.ground_light() if is_grounded else None
    shot(size, anchor).save(OUTPUT / f"{name}.png")
    if shadow is None:
        return
    # Schaduw: het object zelf is onzichtbaar maar blokkeert wel licht.
    if is_grounded:
        studio.remove(soil)
        studio.sky(0.5)
    studio.add_ground()
    for obj in kit.objects:
        obj.visible_camera = False
    size = (size[0] + shadow[0], size[1] + shadow[1])
    # Zachte schaduwen hebben genoeg aan enkele grootte.
    anchor = (anchor[0], anchor[1] + shadow[1] // 2)
    cast = shot(size, anchor, 1)
    if not is_grounded:
        cast.save(OUTPUT / f"{name}_shadow.png")
        return
    # Daarbij de schaduw van alleen de lucht: donker tegen de muur en snel lichter.
    studio.sky_only()
    contact = shot(size, anchor, 1).getchannel("A").point(lambda a: round(max(0, a - 14) * CONTACT))
    alpha = ImageChops.multiply(ImageChops.screen(cast.getchannel("A"), contact), soft_edge(size))
    Image.merge("RGBA", (*cast.convert("RGB").split(), alpha)).save(OUTPUT / f"{name}_shadow.png")


def sheet(name, frames):
    rows = math.ceil(len(frames) / COLUMNS)
    w, h = frames[0].size
    image = Image.new("RGBA", (w * COLUMNS, h * rows))
    for i, frame in enumerate(frames):
        image.paste(frame, (i % COLUMNS * w, i // COLUMNS * h))
    image.save(OUTPUT / f"{name}.png")


def turning(name, build, size, anchor, directions=32, ground=True, samples=16):
    studio.reset(samples)
    if ground:
        studio.add_ground()
    kit, frames = build(), []
    for i in range(directions):
        kit.root.rotation_euler.z = -2 * math.pi * i / directions
        frames.append(shot(size, anchor))
    sheet(name, frames)


WALK_FRAMES, INFANTRY_DIRECTIONS = 12, 16


def infantry(name, side, weapon):
    """Per houding alle richtingen: staan, twaalf looppassen, richten, vuren en drie keer vallen."""
    frames = []
    stand = [(0.0, False, False, 0)]
    walk = [((i + 0.5) / WALK_FRAMES, False, False, 0) for i in range(WALK_FRAMES)]
    poses = stand + walk + [(0.0, True, False, 0), (0.0, True, True, 0)] + [(0.25, False, False, tilt) for tilt in (28, 62, 90)]
    for step, aim, fire, tilt in poses:
        studio.reset(12)
        studio.add_ground()
        kit = soldiers.soldier(side, weapon, step, aim, fire)
        for i in range(INFANTRY_DIRECTIONS):
            angle = 2 * math.pi * i / INFANTRY_DIRECTIONS
            kit.root.rotation_euler.z = -angle
            if tilt:
                # Valt achterover, met het midden van het lichaam op de grondpositie.
                part = tilt / 90
                kit.root.rotation_euler.y = -math.radians(tilt)
                kit.root.location = studio.P(0.3 * part * math.cos(angle), 0.3 * part * math.sin(angle), 0.05 * part)
            frames.append(shot((96, 72), (32, 58)))
    sheet(name, frames)


def decal(name, builds, size, anchor, has_shadow=True):
    frames = []
    for build in builds:
        studio.reset(32)
        if has_shadow:
            studio.add_ground()
        kit = build()
        if is_winter:
            snow.cover()
        grounding.soften(kit)
        frames.append(shot(size, anchor))
    sheet(name, frames)


def icon(name, body, turret=None):
    """Icoon voor het bouwmenu, schuin naar linksvoor gericht."""
    studio.reset(40)
    for build, angle in ((body, 78), (turret, 62)):
        if build:
            build().root.rotation_euler.z = -math.radians(angle)
    image = shot((176, 144), (88, 92))
    image.crop(image.getbbox()).save(OUTPUT / f"{name}_icon.png")


def soldier_icon(name, side, weapon, angle, aim=False):
    """Icoon van een soldaat: dichterbij dan in het spel, zonder schaduw."""
    studio.reset(48)
    kit = soldiers.soldier(side, weapon, 0.0, aim)
    kit.root.rotation_euler.z = -math.radians(angle)
    image = shot((96, 72), (40, 58), 5)
    image = image.crop(image.getbbox())
    # Staand vult een soldaat het liggende vak niet; knieën en laarzen vallen eraf.
    if not aim:
        image = image.crop((0, 0, image.width, round(image.height * 0.66)))
    image.save(OUTPUT / f"{name}_icon.png")


SOLDIER_ICONS = {
    "rifle_infantry": ("us", "rifle", 70), "bazooka_infantry": ("us", "bazooka", 20), "medic": ("us", "medic", 62),
    "mortar_infantry": ("us", "mortar", 20, True), "german_infantry": ("de", "rifle", 70), "german_rocket": ("de", "bazooka", 20),
    "german_mortar": ("de", "mortar", 20, True), "german_medic": ("de", "medic", 62),
    "engineer": ("us", "engineer", 62), "german_engineer": ("de", "engineer", 62),
    "sniper": ("us", "sniper", 20, True), "german_sniper": ("de", "sniper", 20, True),
}
HULL, TURRET = ((136, 96), (56, 58)), ((156, 120), (78, 84))
HOWITZER = ((176, 136), (80, 86))
WRECK = ((184, 124), (80, 72))
# Standen van het zoeklicht bij luchtafweer, en hoe ver het hooguit opzij wijst.
LAMP_FRAMES, LAMP_LEAN = 24, 69
FARM = {
    "farmhouse": (countryside.farmhouse, (4, 2), 125), "barn": (countryside.barn, (3, 2), 115),
    "townhouse_1": (lambda: countryside.townhouse(0), (2, 2), 160), "townhouse_2": (lambda: countryside.townhouse(1), (2, 2), 160),
    "townhouse_3": (lambda: countryside.townhouse(2), (2, 2), 160), "church": (countryside.church, (4, 2), 265),
    "fence": (countryside.fence, (4, 1), 40),
}

VILLAGE = {
    **{f"cottage_{i + 1}": (lambda i=i: village.cottage(i), (2, 2), 115) for i in range(3)},
    **{f"villa_{i + 1}": (lambda i=i: village.villa(i), (2, 2), 150) for i in range(2)},
    **{f"rowhouses_{i + 1}": (lambda i=i: village.rowhouses(i), (4, 2), 155) for i in range(2)},
    **{f"inn_{i + 1}": (lambda i=i: village.inn(i), (3, 2), 150) for i in range(2)},
    "smithy": (village.smithy, (3, 2), 150), "school": (village.school, (4, 2), 165), "town_hall": (village.town_hall, (3, 2), 240),
    "dairy": (village.dairy, (4, 3), 170),
    **{f"square_farm_{i + 1}": (lambda i=i: village.square_farm(i), (3, 3), 130) for i in range(2)},
    **{f"long_farm_{i + 1}": (lambda i=i: village.long_farm(i), (5, 2), 140) for i in range(2)},
    "hay_barn": (village.hay_barn, (3, 2), 110), "greenhouse": (village.greenhouse, (3, 1), 60),
    "ruin": (lambda: battle.burnt_house(3, 2, 7, "brick"), (3, 2), 125),
    "water_tower": (village.water_tower, (2, 2), 235), "shed": (village.shed, (1, 1), 65), "well": (village.well, (1, 1), 65),
}
NORMANDY = {
    **{f"stone_house_{i + 1}": (lambda i=i: normandy.stone_house(i), (2, 2), 175) for i in range(3)},
    **{f"stone_farm_{i + 1}": (lambda i=i: normandy.stone_farm(i), (4, 2), 150) for i in range(2)},
    **{f"half_timbered_{i + 1}": (lambda i=i: normandy.half_timbered(i), (3, 2), 165) for i in range(2)},
    "stone_barn": (normandy.stone_barn, (3, 2), 125), "dovecote": (normandy.dovecote, (2, 2), 170),
    "norman_church": (normandy.norman_church, (4, 2), 270), "stone_wall": (normandy.stone_wall, (4, 1), 35),
    "hedgehog": (normandy.hedgehog, (1, 1), 45), "barbed_wire": (normandy.barbed_wire, (4, 1), 40),
    "beached_boat": (normandy.beached_boat, (3, 1), 100),
}
# Haven, nijverheid en stad.
DISTRICT = {
    "warehouse_1": (lambda: harbour.warehouse(0), (4, 3), 200), "warehouse_2": (lambda: harbour.warehouse(1), (4, 3), 200),
    "harbour_crane": (harbour.crane, (3, 2), 300), "lighthouse": (harbour.lighthouse, (3, 2), 390),
    **{f"fisher_house_{i + 1}": (lambda i=i: harbour.fisher_house(i), (2, 2), 125) for i in range(3)},
    "brickworks": (industry.brickworks, (6, 4), 330), "gasholder": (industry.gasholder, (4, 4), 200), "garage": (industry.garage, (4, 3), 120),
    "harbour_office": (waterside.harbour_office, (3, 2), 200),
    "sawmill": (industry.sawmill, (5, 3), 200), "power_station": (industry.power_station, (6, 4), 290),
    "shipyard": (waterside.shipyard, (6, 4), 200), "pumping_station": (waterside.pumping_station, (4, 3), 215), "watermill": (waterside.watermill, (4, 3), 185),
    **{f"quay_houses_{i + 1}": (lambda i=i: waterside.quay_houses(i), (4, 2), 220) for i in range(2)}, "lock_house": (waterside.lock_house, (2, 2), 120),
    "grand_church": (estate.grand_church, (8, 4), 160), "abbey": (estate.abbey, (6, 6), 195), "manor": (estate.manor, (6, 3), 200),
    "fort": (estate.fort, (7, 7), 135), "market_hall": (estate.market_hall, (5, 3), 225),
    "hospital": (town.hospital, (6, 3), 190), "cinema": (town.cinema, (3, 3), 160), "hotel": (town.hotel, (4, 3), 225),
}
# Kleine aankleding: markt, park en kerkhof.
GROUNDS = {
    **{f"market_stall_{i + 1}": (lambda i=i: estate.market_stall(i), (2, 1), 65, (50, 24)) for i in range(3)},
    "fountain": (estate.fountain, (2, 2), 80, (50, 24)), "parterre": (estate.parterre, (3, 3), 60, (30, 20)),
    **{f"graves_{i}": (lambda i=i: estate.graves(i), (2, 2), 45, (40, 20)) for i in (1, 2, 3)}, "crypt": (estate.crypt, (1, 2), 115, (70, 30)),
    "petrol_pumps": (industry.petrol_pumps, (2, 1), 110, (60, 30)), "quarry": (grounds.quarry, (10, 3), 150, (110, 40)),
    "stone_blocks": (grounds.stone_blocks, (2, 1), 50, (40, 24)), "derrick": (grounds.derrick, (2, 2), 180, (120, 40)),
    **{n: (lambda n=n: grounds.trench(n), a[0], 40, None) for n, a in grounds.trenches.TRENCHES.items()},
}
# Deze gebouwen zien er van beide kanten hetzelfde uit of komen maar één keer voor.
UNTURNED = ("church", "town_hall", "water_tower", "shed", "well", "dairy", "norman_church", "dovecote", "hedgehog",
           "lighthouse", "brickworks", "gasholder", "cinema", "power_station", "shipyard", "grand_church", "abbey", "fort", "watermill", "pumping_station", "lock_house")
FARM |= VILLAGE | NORMANDY | DISTRICT


def farm(name, turned):
    """Gebouwen van het platteland, langs x of (met _y) langs y."""
    build, (w, h), top = FARM[name]
    # Torens werpen een langere schaduw.
    shadow = (200, 40) if top >= 260 else (110, 40)
    if turned:
        structure(f"{name}_y", lambda: countryside.swapped(build()), (h, w), top, shadow)
    else:
        structure(name, build, (w, h), top, shadow)


# Wat kapot kan, heeft ook een beschadigde versie met dezelfde maat en hetzelfde anker.
STURDY = ("fort", "ruin", "stone_wall", "hedgehog", "barbed_wire", "beached_boat", "fence", "greenhouse", "shed", "well")
BASE = {"construction_yard": ((3, 3), 150), "power_plant": ((2, 2), 140), "supply_depot": ((3, 2), 60), "barracks": ((2, 2), 60), "war_factory": ((3, 3), 130)}


def damaged_job(name, build, footprint, top, turned=False, seed=None):
    """De seed hangt aan de naam, zodat elk gebouw zijn eigen schade houdt."""
    def broken():
        kit = damage.damaged(build(), footprint, sum(map(ord, seed or name)))
        if "power_plant" in name:
            generator.without_loose_exhaust(kit)
        return countryside.swapped(kit) if turned else kit
    size = footprint[::-1] if turned else footprint
    return lambda: structure(f"{name}_damaged", broken, size, top, None)


SUPPORT = {"first_aid_post": ((2, 2), 90), "command_post": ((2, 2), 190), "radar_post": ((2, 2), 110), "engineering_centre": ((3, 2), 115)}
# Vliegveld van missie 7: bouwfunctie, voetafdruk, hoogte en schaduw.
FIELD = {
    "hangar": (airfield.hangar, (6, 4), 180, (160, 60)), "control_tower": (airfield.control_tower, (3, 2), 270, (200, 60)),
    "airfield_fence": (airfield.airfield_fence, (4, 1), 55, (50, 24)), "gate_post": (airfield.gate_post, (1, 1), 130, (90, 40)),
    "radar_station": (airfield.radar_station, (3, 3), 170, (150, 50)), "searchlight": (airfield.searchlight, (1, 1), 60, (50, 24)),
    "castle": (castle.castle, castle.FOOTPRINT, 420, (260, 80)),
    "castle_wall": (castle.castle_wall, (4, 1), 115, (110, 40)), "wall_tower": (castle.wall_tower, (2, 2), 275, (170, 50)),
    "gate_tower": (castle.gate_tower, (2, 2), 150, (130, 40)),
    "fuel_dump": (airfield.fuel_dump, (3, 2), 80, (70, 40)), "country_station": (airfield.country_station, (4, 2), 165, (130, 50)),
}


def base_building(name):
    """De bouwfunctie van een militair gebouw."""
    if name == "radar_post":
        return airfield.radar_post
    if name == "power_plant":
        return generator.generator
    if name == "engineering_centre":
        return engineering.engineering_centre
    return getattr(support if name in SUPPORT else buildings if name in BASE else battle, name)


def lights(name):
    glow(name, base_building(name), *(BASE | SUPPORT)[name])


def field_lights(name):
    glow(name, *FIELD[name][:3])


def glow(name, build, footprint, top):
    """Licht achter de ramen en van de lampen, op zwart: het spel telt dit bij het beeld op."""
    w, h = footprint
    studio.reset(64)
    build()
    studio.night()
    image = shot(((w + h) * 64 + 48, (w + h) * 32 + top + 24), (h * 64 + 24, top), 1).convert("RGBA")
    black = Image.new("RGBA", image.size, (0, 0, 0, 255))
    black.alpha_composite(image)
    # De ruit zelf zou wit uitslaan; warm geel is het felst.
    limit = Image.new("RGB", image.size, (140, 90, 36))
    ImageChops.darker(black.convert("RGB"), limit).save(OUTPUT / f"{name}_lights.png")


# Bij dit startgetal is de motor door het gat in het dak te zien.
SEEDS = {"power_plant": "power_plant"}


def damaged_jobs():
    jobs = {}
    for name, (build, size, top) in {**FARM, "house": (scenery.house, (3, 2), 100), "goods_shed": (railway.goods_shed, (5, 3), 170)}.items():
        if name in STURDY:
            continue
        jobs[f"{name}_damaged"] = damaged_job(name, build, size, top)
        if name not in UNTURNED + ("goods_shed",):
            jobs[f"{name}_y_damaged"] = damaged_job(f"{name}_y", build, size, top, True)
    ammunition = {"ammunition_depot": ((3, 2), 60)}
    for name, (size, top) in (BASE | SUPPORT | ammunition).items():
        build = base_building(name)
        # Amerikaans en Duits krijgen dezelfde schade.
        jobs[f"{name}_damaged"] = damaged_job(name, build, size, top, seed=SEEDS.get(name, f"german_{name}"))
        jobs[f"german_{name}_damaged"] = lambda name=name, build=build, size=size, top=top: german_job(damaged_job(f"german_{name}", build, size, top, seed=SEEDS.get(name)))
    return jobs


RUBBLE = [(2, 2), (3, 2), (2, 3), (4, 2), (2, 4), (3, 3), (5, 2), (5, 3), (2, 5), (4, 3), (3, 4), (6, 3), (3, 6), (6, 4), (4, 4), (3, 5), (6, 6), (8, 4)]


def flag_sheet(name, owner):
    frames = []
    for i in range(16):
        studio.reset(24)
        battle.flag(i / 16, owner)
        frames.append(shot((72, 72), (52, 14)))
    sheet(name, frames)


def crane_sheet(name):
    """32 standen van 110 graden heen; de game speelt ze heen en terug af."""
    studio.reset(20)
    kit, frames = battle.crane(), []
    for i in range(32):
        kit.root.rotation_euler.z = math.radians(-30 + 110 * i / 31)
        frames.append(shot((400, 290), (200, 225)))
    sheet(name, frames)


def german_job(job):
    buildings.side = "de"
    job()
    buildings.side = "us"


# De eerste vijf staan in de kaarten; de rest zijn varianten, zie ObstacleType.variants.
TREES = ("oak", "birch", "spruce", "beech", "pine", "lime", "poplar", "apple", *wildwood.SPECIES)

# Varianten van ruïnes: bouwfunctie, maat zonder draaien, startgetal, stijl, gedraaid en hoogte.
RUINS = {
    "stone_ruin_1_stairs": (ruins.staircase, (3, 2), 3, "stone", False, 140),
    "stone_ruin_1_roof": (ruins.open_roof, (3, 2), 5, "stone", False, 140),
    "stone_ruin_1_barn": (ruins.burnt_barn, (3, 2), 4, "stone", False, 140),
    "stone_ruin_1_y_stairs": (ruins.staircase, (3, 2), 8, "stone", True, 140),
    "stone_ruin_1_y_roof": (ruins.open_roof, (3, 2), 6, "stone", True, 140),
    "stone_ruin_1_y_barn": (ruins.burnt_barn, (3, 2), 9, "stone", True, 140),
    "stone_ruin_2_chapel": (ruins.chapel, (2, 2), 3, "stone", False, 140),
    "stone_ruin_2_hearth": (ruins.hearth, (2, 2), 4, "stone", False, 140),
    "stone_ruin_2_y_roof": (ruins.open_roof, (2, 2), 7, "stone", True, 140),
    "stone_ruin_2_y_hearth": (ruins.hearth, (2, 2), 12, "stone", True, 140),
    "ruin_stairs": (ruins.staircase, (3, 2), 11, "brick", False, 125),
    "ruin_roof": (ruins.open_roof, (3, 2), 12, "brick", False, 125),
    "ruin_y_stairs": (ruins.staircase, (3, 2), 13, "brick", True, 125),
    "ruin_y_roof": (ruins.open_roof, (3, 2), 14, "brick", True, 125),
}


def ruin(name, build, size, seed, style, is_turned, top):
    w, h = size
    if is_turned:
        structure(name, lambda: countryside.swapped(build(w, h, seed, style)), (h, w), top)
    else:
        structure(name, lambda: build(w, h, seed, style), size, top)


JOBS = {
    **damaged_jobs(),
    **{f"{n}_lights": (lambda n=n: lights(n)) for n in BASE | SUPPORT if n != "supply_depot"},
    **{n: (lambda n=n, size=size, top=top: structure(n, base_building(n), size, top)) for n, (size, top) in SUPPORT.items()},
    "german_first_aid_post": lambda: german_job(lambda: structure("german_first_aid_post", support.first_aid_post, (2, 2), 90, None)),
    "german_command_post": lambda: german_job(lambda: structure("german_command_post", support.command_post, (2, 2), 190, None)),
    "german_engineering_centre": lambda: german("engineering_centre", (3, 2), 115),
    **{f"{n}_icon": (lambda n=n, a=a: soldier_icon(n, *a)) for n, a in SOLDIER_ICONS.items()},
    **{f"rubble_{w}x{h}_{s}": (lambda w=w, h=h, s=s: structure(f"rubble_{w}x{h}_{s}", lambda: battle.rubble(w, h, s), (w, h), 30, None))
       for w, h in RUBBLE for s in ("stone", "brick")},
    **{name: (lambda name=name, a=a: ruin(name, *a)) for name, a in RUINS.items()},
    "stone_ruin_1": lambda: structure("stone_ruin_1", lambda: battle.stone_ruin(3, 2, 3), (3, 2), 140),
    "stone_ruin_1_y": lambda: structure("stone_ruin_1_y", lambda: countryside.swapped(battle.stone_ruin(3, 2, 3)), (2, 3), 140),
    "stone_ruin_2": lambda: structure("stone_ruin_2", lambda: battle.stone_ruin(2, 2, 8), (2, 2), 140),
    "stone_ruin_2_y": lambda: structure("stone_ruin_2_y", lambda: countryside.swapped(battle.stone_ruin(2, 2, 11)), (2, 2), 140),
    "ammunition_depot": lambda: structure("ammunition_depot", battle.ammunition_depot, (3, 2), 60),
    "german_ammunition_depot": lambda: german_job(lambda: structure("german_ammunition_depot", battle.ammunition_depot, (3, 2), 60, None)),
    "crane": lambda: crane_sheet("crane"),
    "german_crane": lambda: german_job(lambda: crane_sheet("german_crane")),
    "flag_us": lambda: flag_sheet("flag_us", "us"),
    "flag_german": lambda: flag_sheet("flag_german", "de"),
    **{f"bush_{i}": (lambda i=i, a=a: structure(f"bush_{i}", lambda: trees.bush(i, *a), (1, 1), 50, (40, 24)))
       for i, a in enumerate((("beech",), ("oak", (226, 220, 204)), ("lime",), ("beech", (150, 40, 44))))},
    # Alleen varianten, zie ObstacleType.variants.
    **{f"bush_{n}": (lambda i=i, n=n: structure(f"bush_{n}", lambda: wildwood.BUSHES[n](i + 21), (1, 1), 50, (40, 24)))
       for i, n in enumerate(wildwood.BUSHES)},
    "garden_1": lambda: structure("garden_1", lambda: battle.garden(1), (2, 2), 24, (30, 20)),
    "garden_2": lambda: structure("garden_2", lambda: battle.garden(7), (2, 2), 24, (30, 20)),
    "monument": lambda: structure("monument", battle.monument, (2, 2), 140),
    "cart": lambda: structure("cart", battle.cart, (2, 1), 50, (60, 30)),
    "cart_y": lambda: structure("cart_y", lambda: countryside.swapped(battle.cart()), (1, 2), 50, (60, 30)),
    "signpost": lambda: structure("signpost", battle.signpost, (1, 1), 85, (60, 30)),
    "growth": lambda: (growth_sheet()),
    **{f"grove_{i}": (lambda i=i: structure(f"grove_{i}", lambda: forest.grove(i), (2, 2), 140, (110, 50))) for i in forest.SPOTS},
    **{f"fallen_{i}": (lambda i=i: structure(f"fallen_{i}", lambda: forest.fallen(i), (2, 2), 30, None)) for i in (1, 2)},
    "fallen_small": lambda: structure("fallen_small", lambda: forest.fallen(3, 1, 1), (1, 1), 30, None),
    "log_pile": lambda: structure("log_pile", forest.log_pile, (3, 1), 60, (60, 30)),
    "log_pile_y": lambda: structure("log_pile_y", lambda: countryside.swapped(forest.log_pile()), (1, 3), 60, (60, 30)),
    "tent": lambda: structure("tent", forest.tent, (2, 2), 70, (70, 40)),
    "tent_y": lambda: structure("tent_y", lambda: countryside.swapped(forest.tent()), (2, 2), 70, (70, 40)),
    "lookout_tower": lambda: structure("lookout_tower", forest.lookout_tower, (2, 2), 276, (190, 60)),
    "howitzer_pit": lambda: structure("howitzer_pit", forest.howitzer_pit, (3, 3), 50, (50, 30)),
    "flak_pit": lambda: structure("flak_pit", forest.flak_pit, (1, 1), 24, (30, 20)),
    "flak_gun": lambda: turning("flak_gun", forest.flak, *TURRET, ground=False),
    "flak_lamp": lambda: lamp_sheet("flak_lamp"),
    "howitzer_gun": lambda: turning("howitzer_gun", forest.howitzer, (240, 200), (120, 130), 32, ground=False),
    **{f"locomotive_{side}": (lambda side=side, turn=turn: structure(f"locomotive_{side}", lambda: railway.turned(railway.locomotive(side), 5) if turn else railway.locomotive(side), (5, 1), 80, (70, 40)))
       for side, turn in (("de", True), ("us", False))},
    **{n: (lambda n=n, b=b: structure(n, b, (3, 1), 70, (70, 40))) for n, b in {
        "boxcar": railway.boxcar, "flatcar": railway.flatcar, "flatcar_shells": lambda: railway.flatcar("shells"), "tank_car": railway.tank_car}.items()},
    "rails": lambda: structure("rails", railway.rails, (4, 1), 20, None),
    "platform": lambda: structure("platform", railway.platform, (6, 1), 20, None),
    "station": lambda: structure("station", railway.station, (8, 3), 220, (160, 60)),
    "signal_box": lambda: structure("signal_box", railway.signal_box, (2, 2), 180, (130, 50)),
    "goods_shed": lambda: structure("goods_shed", railway.goods_shed, (5, 3), 170, (130, 50)),
    "semaphore": lambda: structure("semaphore", railway.semaphore, (1, 1), 150, (110, 50)),
    "buffer_stop": lambda: structure("buffer_stop", railway.buffer_stop, (1, 1), 50, (40, 24)),
    "coal_heap": lambda: structure("coal_heap", railway.coal_heap, (2, 2), 60, (60, 30)),
    "engineer": lambda: infantry("engineer", "us", "engineer"),
    "german_engineer": lambda: infantry("german_engineer", "de", "engineer"),
    "medic": lambda: infantry("medic", "us", "medic"),
    "german_medic": lambda: infantry("german_medic", "de", "medic"),
    "sniper": lambda: infantry("sniper", "us", "sniper"),
    "german_sniper": lambda: infantry("german_sniper", "de", "sniper"),
    "m3_halftrack": lambda: tank("m3_halftrack", vehicles.halftrack_hull, vehicles.halftrack_turret),
    **{f"{n}_wreck": (lambda n=n, b=b: turning(f"{n}_wreck", b, *WRECK, 16)) for n, b in wrecks.WRECKS.items()},
    "p47": lambda: aircraft.draw(sheet, shot),
    **{n: (lambda n=n, a=a: structure(n, *a)) for n, a in FIELD.items()},
    **{f"{n}_lights": (lambda n=n: field_lights(n)) for n in ("hangar", "control_tower", "radar_station", "country_station", "gun_", "flak_pit", "howitzer_pit", "castle", "wall_tower", "gate_tower")},
    "castle_wall_y": lambda: structure("castle_wall_y", lambda: countryside.swapped(castle.castle_wall()), (1, 4), 115, (110, 40)),
    "castle_wall_rubble": lambda: structure("castle_wall_rubble", castle.wall_rubble, (4, 1), 40, None),
    "castle_wall_y_rubble": lambda: structure("castle_wall_y_rubble", lambda: countryside.swapped(castle.wall_rubble()), (1, 4), 40, None),
    "airfield_fence_y": lambda: structure("airfield_fence_y", lambda: countryside.swapped(airfield.airfield_fence()), (1, 4), 55, (50, 24)),
    "bofors": lambda: (turning("bofors", airfield.bofors, *TURRET, ground=False), pit_icon()),
    "radar_dish": lambda: turning("radar_dish", airfield.radar_dish, (120, 110), (60, 76), 32, ground=False),
    "fuel_dump_wreck": lambda: structure("fuel_dump_wreck", airfield.fuel_wreck, (3, 2), 80, None),
    "p47_ground": lambda: aircraft.draw_ground(sheet, shot),
    "p47_landing": lambda: aircraft.draw_landing(sheet, shot),
    **{f"{n}_parked": (lambda n=n, a=a: structure(f"{n}_parked", lambda: luftwaffe.parked(n), a[1], 110, (90, 40))) for n, a in luftwaffe.PARKING.items()},
    **{f"{n}_wreck": (lambda n=n, a=a: structure(f"{n}_wreck", lambda: airfield.plane_wreck(n), a[1], 60, None)) for n, a in luftwaffe.PARKING.items()},
    **{f"{n}_flying": (lambda n=n: luftwaffe.draw(f"{n}_flying", luftwaffe.PARKING[n][0], sheet, shot)) for n in ("ju87", "ju88")},

    **{n: (lambda n=n: farm(n, False)) for n in FARM},
    **{f"{n}_y": (lambda n=n: farm(n, True)) for n in FARM if n not in UNTURNED},
    "house_y": lambda: structure("house_y", lambda: countryside.swapped(scenery.house()), (2, 3), 100),
    "bridge_y": lambda: structure("bridge_y", lambda: countryside.swapped(scenery.bridge()), (2, 6), 20, (20, 20)),
    "hayrick": lambda: structure("hayrick", hayrick.hayrick, (2, 2), 135),
    "windmill": lambda: structure("windmill", countryside.windmill, (2, 2), 250),
    "windmill_sails": lambda: sails.draw(OUTPUT / "windmill_sails.png"),
    "stooks": lambda: structure("stooks", countryside.stooks, (1, 1), 40, (30, 20)),
    "construction_yard": lambda: structure("construction_yard", buildings.construction_yard, (3, 3), 150),
    "power_plant": lambda: structure("power_plant", generator.generator, (2, 2), 140),
    "supply_depot": lambda: structure("supply_depot", buildings.supply_depot, (3, 2), 60),
    "barracks": lambda: structure("barracks", buildings.barracks, (2, 2), 60),
    "war_factory": lambda: structure("war_factory", buildings.war_factory, (3, 3), 130),
    "gun_nest": lambda: structure("gun_nest", buildings.gun_nest, (1, 1), 24, (30, 20)),
    "bunker": lambda: structure("bunker", normandy.bunker, (2, 2), 100),
    "landing_craft": lambda: decal("landing_craft", [normandy.landing_craft, lambda: normandy.landing_craft(True)], (320, 220), (150, 120)),
    **{f"portrait_{who}": (lambda who=who: portraits.draw(who, OUTPUT / f"portrait_{who}.png")) for who in ("captain", "sergeant")},
    "gun_post": lambda: structure("gun_post", buildings.gun_post, (1, 1), 30, (30, 20)),
    "mg_us": lambda: (turning("mg_us", lambda: buildings.gun_crew("us"), *TURRET, ground=False), post_icon()),
    "mg_german": lambda: turning("mg_german", lambda: buildings.gun_crew("de"), *TURRET, ground=False),
    "foxhole": lambda: decal("foxhole", [buildings.foxhole, lambda: buildings.foxhole(True)], (72, 48), (36, 24)),
    "supply_point": lambda: structure("supply_point", buildings.supply_point, (2, 2), 30, (60, 30)),
    "house": lambda: structure("house", scenery.house, (3, 2), 100),
    "hedge_x": lambda: structure("hedge_x", lambda: trees.hedge(5, 1), (5, 1), 40, (60, 30)),
    "hedge_y": lambda: structure("hedge_y", lambda: trees.hedge(1, 5, 6), (1, 5), 40, (60, 30)),
    **{n: (lambda n=n: structure(n, lambda: scenery.hill(n), scenery.hills.HILLS[n][0], 170, (150, 60))) for n in scenery.hills.HILLS},
    "quay": lambda: structure("quay", harbour.quay, (4, 1), 20, None),
    "coping": lambda: structure("coping", harbour.coping, (4, 1), 20, None),
    "coping_y": lambda: structure("coping_y", lambda: countryside.swapped(harbour.coping()), (1, 4), 20, None),
    "quay_y": lambda: structure("quay_y", lambda: countryside.swapped(harbour.quay()), (1, 4), 20, None),
    **{f"fishing_boat_{i + 1}": (lambda i=i: structure(f"fishing_boat_{i + 1}", lambda: harbour.boat(i), (3, 1), 115, (50, 24))) for i in range(2)},
    **{f"fishing_boat_{i + 1}_y": (lambda i=i: structure(f"fishing_boat_{i + 1}_y", lambda: countryside.swapped(harbour.boat(i)), (1, 3), 115, (50, 24))) for i in range(2)},
    "lock": lambda: structure("lock", waterside.lock, (4, 6), 45, None),
    **{n: (lambda n=n, a=a: structure(n, *a)) for n, a in GROUNDS.items()},
    **{f"{n}_y": (lambda n=n, a=a: structure(f"{n}_y", lambda: countryside.swapped(a[0]()), a[1][::-1], *a[2:])) for n, a in GROUNDS.items() if a[1][0] != a[1][1]},
    "bridge": lambda: structure("bridge", scenery.bridge, (6, 2), 20, (20, 20)),
    # Bomen staan midden op hun cel; het model wordt daarom een halve cel verschoven.
    **{f"tree_{i}": (lambda i=i, n=n: structure(f"tree_{i}", lambda: shifted((trees.SPECIES | wildwood.SPECIES)[n](i + 3)), (1, 1), 150, (110, 40)))
       for i, n in enumerate(TREES)},
    "m4_sherman": lambda: tank("m4_sherman", vehicles.sherman_hull, vehicles.sherman_turret),
    "m5_stuart": lambda: tank("m5_stuart", vehicles.stuart_hull, vehicles.stuart_turret),
    "m8_greyhound": lambda: tank("m8_greyhound", vehicles.greyhound_hull, vehicles.greyhound_turret),
    "sdkfz_222": lambda: tank("sdkfz_222", vehicles.scout_hull, vehicles.scout_turret),
    "panzer_iv": lambda: tank("panzer_iv", vehicles.panzer_hull, vehicles.panzer_turret),
    "panzer_ii_luchs": lambda: tank("panzer_ii_luchs", vehicles.luchs_hull, vehicles.luchs_turret),
    "sdkfz_251": lambda: tank("sdkfz_251", vehicles.sdkfz_251_hull, vehicles.sdkfz_251_turret),
    "m12_gmc": lambda: howitzer("m12_gmc", artillery.m12),
    "hummel": lambda: howitzer("hummel", artillery.hummel),
    "supply_truck": lambda: (turning("supply_truck", vehicles.truck, *HULL), icon("supply_truck", vehicles.truck)),
    "german_construction_yard": lambda: german("construction_yard", (3, 3), 150),
    "german_power_plant": lambda: german("power_plant", (2, 2), 140),
    "german_supply_depot": lambda: german("supply_depot", (3, 2), 60),
    "german_barracks": lambda: german("barracks", (2, 2), 60),
    "german_war_factory": lambda: german("war_factory", (3, 3), 130),
    "german_truck": lambda: turning("german_truck", lambda: vehicles.truck("de"), *HULL),
    "gun_us": lambda: (turning("gun_us", lambda: buildings.field_gun("us"), *TURRET, ground=False), nest_icon()),
    "gun_german": lambda: turning("gun_german", lambda: buildings.field_gun("de"), *TURRET, ground=False),
    "rifle_infantry": lambda: infantry("rifle_infantry", "us", "rifle"),
    "bazooka_infantry": lambda: infantry("bazooka_infantry", "us", "bazooka"),
    "german_infantry": lambda: infantry("german_infantry", "de", "rifle"),
    "german_rocket": lambda: infantry("german_rocket", "de", "bazooka"),
    "mortar_infantry": lambda: infantry("mortar_infantry", "us", "mortar"),
    "german_mortar": lambda: infantry("german_mortar", "de", "mortar"),
    "crops": lambda: decal("crops", crops.FRAMES, crops.SIZE, crops.ANCHOR, False),
    "base_camp": lambda: decal("base_camp", base_camp.FRAMES, base_camp.SIZE, base_camp.ANCHOR),
    "house_bags": lambda: decal("house_bags", base_camp.HOUSE_BAGS, (120, 76), (56, 46)),
    "yard": lambda: decal("yard", yard.FRAMES, yard.SIZE, yard.ANCHOR),
    "ground_props": lambda: decal("ground_props", ground.FRAMES + shore.FRAMES, ground.SIZE, ground.ANCHOR),
    "details": lambda: decal("details", [
        lambda: scenery.tuft(1), lambda: scenery.tuft(2), lambda: scenery.tuft(3, True),
        lambda: scenery.tuft(4, False, (226, 214, 120)), lambda: scenery.tuft(5, False, (190, 70, 58)),
        lambda: scenery.pebbles(1), lambda: scenery.pebbles(4), lambda: scenery.shrub(2)], (48, 36), (20, 24)),
}


def growth_sheet():
    """Begroeiing langs muren: vier varianten langs x en vier langs y."""
    frames = []
    for turned in (False, True):
        for seed in range(4):
            studio.reset(24)
            kit = battle.base_growth(seed)
            if turned:
                countryside.swapped(kit)
            frames.append(shot((104, 72), (52, 40)))
    sheet("growth", frames)


def tank(name, hull, turret):
    turning(f"{name}_hull", hull, *HULL)
    turning(f"{name}_turret", turret, *TURRET, ground=False)
    icon(name, hull, turret)


def howitzer(name, build):
    """Houwitser op rupsbanden: per houding uit artillery.POSES alle richtingen."""
    frames = []
    for pose in range(len(artillery.POSES)):
        studio.reset(16)
        studio.add_ground()
        kit = build(pose)
        for i in range(32):
            kit.root.rotation_euler.z = -2 * math.pi * i / 32
            frames.append(shot(*HOWITZER))
    sheet(name, frames)
    icon(name, lambda: build(1))


def nest_icon():
    studio.reset(40)
    buildings.gun_nest()
    gun = buildings.field_gun("us")
    gun.root.location = studio.P(0.5, 0.5)
    gun.root.rotation_euler.z = -math.radians(62)
    image = shot((176, 144), (88, 60))
    image.crop(image.getbbox()).save(OUTPUT / "gun_turret_icon.png")


def lamp_sheet(name):
    """Zoeklicht van links naar rechts, zie FlakLamp in het spel."""
    frames = []
    for i in range(LAMP_FRAMES):
        studio.reset(32)
        forest.flak_lamp(LAMP_LEAN * (2 * i / (LAMP_FRAMES - 1) - 1))
        frames.append(shot((40, 40), (20, 20)))
    sheet(name, frames)


def pit_icon():
    """Luchtafweer in zijn stelling, voor het bouwmenu."""
    studio.reset(40)
    forest.flak_pit()
    gun = airfield.bofors()
    gun.root.location = studio.P(0.5, 0.5, 0.12)
    gun.root.rotation_euler.z = -math.radians(-20)
    forest.flak_lamp(-20).root.location = studio.P(*forest.LAMP)
    image = shot((176, 160), (88, 76))
    image.crop(image.getbbox()).save(OUTPUT / "anti_air_icon.png")


def post_icon():
    studio.reset(40)
    buildings.gun_post()
    gun = buildings.gun_crew("us")
    gun.root.location = studio.P(0.46, 0.46, 0.05)
    gun.root.rotation_euler.z = -math.radians(62)
    image = shot((176, 144), (88, 60))
    image.crop(image.getbbox()).save(OUTPUT / "gun_post_icon.png")


def german(name, footprint, top):
    """Duitse variant; de schaduw is die van het Amerikaanse gebouw."""
    buildings.side = "de"
    structure(f"german_{name}", base_building(name), footprint, top, None)
    buildings.side = "us"


def shifted(kit):
    kit.root.location = studio.P(0.5, 0.5)
    return kit


def winter():
    """Alles wat hierna gerenderd wordt, ligt onder de sneeuw."""
    global OUTPUT, is_winter
    OUTPUT, is_winter = OUTPUT / "snow", True
    trees.crown = wildwood.crown = snow.bare_trees()


def fall():
    """Alles wat hierna gerenderd wordt, staat in herfstkleuren."""
    global OUTPUT, is_autumn
    OUTPUT, is_autumn = OUTPUT / "autumn", True
    autumn.dress()


def main():
    names = sys.argv[1:]
    if names[:1] == ["--autumn"]:
        names = names[1:] or [name for name in JOBS if name.startswith(AUTUMN) and name not in EVERGREEN]
        fall()
    if names[:1] == ["--snow"]:
        names = names[1:]
        winter()
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for name in names or JOBS:
        JOBS[name]()
        print("KLAAR", name, flush=True)


if __name__ == "__main__":
    main()
