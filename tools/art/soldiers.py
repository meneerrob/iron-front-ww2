"""Infanterie. Maten in meters, voorkant richting +x."""
import math
import random

from hay import halms
from studio import Kit, material

METERS = 0.33  # iets groter dan op schaal, voor de leesbaarheid


def limb(k, a, b, r0, r1, mat):
    k.tube(a, b, r0, r1, mat, 12)
    k.ball(a, r0, mat, 1, 2)
    k.ball(b, r1, mat, 1, 2)


def camouflage(k, side, head, hip, lean, helmet_z):
    """Lappen en gras van een scherpschutter, over helm, schouders en rug."""
    colors = ((104, 108, 58), (138, 126, 74), (76, 84, 44), (96, 78, 50)) if side == "us" else (
        (92, 104, 72), (122, 116, 84), (66, 78, 58), (92, 74, 56))
    mats = [material(f"{side}_strand_{i}", color, roughness=1, dirt=0.25, bump=0) for i, color in enumerate(colors)]
    rng = random.Random(1944)
    spots = []
    for _ in range(230):  # het net om de helm
        t, up = rng.uniform(0, 2 * math.pi), rng.uniform(0.0, 1.0)
        flat = math.sqrt(1 - up * up)
        if up < 0.45 and math.cos(t) > 0.5:
            continue  # het gezicht blijft vrij
        normal = (flat * math.cos(t), flat * math.sin(t), up + 0.1)
        point = (head[0] + 0.17 * normal[0], 0.16 * normal[1], helmet_z + 0.13 * up)
        spots.append((point, (normal[0] * 0.5, normal[1] * 0.5, -0.8), normal))
    for _ in range(520):  # een cape over schouders en rug
        t = rng.uniform(0.3 * math.pi, 1.7 * math.pi)
        f = rng.random()
        out = 0.14 + 0.12 * math.sqrt(f)
        normal = (math.cos(t), math.sin(t), 0.4)
        x = lean + (out + 0.1 * max(0, -math.cos(t))) * math.cos(t)
        spots.append(((x, (out + 0.03) * math.sin(t), hip + 0.56 - 0.42 * f), (0.3 * normal[0], 0.3 * normal[1], -1), normal))
    halms(k, spots, mats, rng, 0.13, 0.013)


def scoped_rifle(k, a, b, up, wood, steel, web, glass):
    """Lang geweer met richtkijker van a (kolf) naar b (monding); up wijst naar de kijker."""
    at = lambda f, h=0.0: tuple(p + (q - p) * f + u * h for p, q, u in zip(a, b, up))
    k.tube(at(0, -0.045), at(0.26), 0.05, 0.032, wood, 10)
    k.tube(at(0.24), at(0.66, 0.004), 0.034, 0.022, wood, 10)
    k.tube(at(0.55, 0.015), at(1.0, 0.015), 0.017, 0.014, steel, 8)
    k.tube(at(0.25, 0.03), at(0.42, 0.03), 0.026, 0.024, steel, 8)
    k.tube(at(0.22, 0.085), at(0.5, 0.085), 0.021, 0.021, steel, 10)
    k.tube(at(0.19, 0.085), at(0.24, 0.085), 0.034, 0.026, steel, 12)
    k.tube(at(0.47, 0.085), at(0.55, 0.085), 0.024, 0.038, steel, 12)
    k.tube(at(0.55, 0.085), at(0.555, 0.085), 0.031, 0.031, glass, 12)
    for f in (0.29, 0.42):
        k.tube(at(f, 0.02), at(f, 0.085), 0.015, 0.015, steel, 6)
    for f in (0.5, 0.58, 0.74):  # jute om de loop breekt de rechte lijn
        k.tube(at(f, 0.008), at(f + 0.05, 0.008), 0.032, 0.03, web, 8)
    k.tube(at(0.08, -0.06), at(0.6, -0.04), 0.012, 0.012, web, 5)


def wrench(k, a, b, steel, flat=(0, 1, 0)):
    """Grote steeksleutel van a (hand) naar b (bek); flat is de kant waarheen de bek breed is."""
    at = lambda f, w=0.0: tuple(p + (q - p) * f + u * w for p, q, u in zip(a, b, flat))
    k.tube(at(-0.12), at(0.8), 0.026, 0.023, steel, 8)
    k.ball(at(-0.14), 0.045, steel, 1, 2)
    k.ball(at(0.84), 0.058, steel, 1, 2)
    for w in (-1, 1):
        k.tube(at(0.82, 0.03 * w), at(1.1, 0.075 * w), 0.036, 0.028, steel, 8)


def toolbox(k, x, y, z, red, steel, wood, is_open):
    """Rode gereedschapskist van plaatstaal; open liggen er sleutels en een hamer in."""
    k.box(x - 0.25, x + 0.25, y - 0.1, y + 0.1, z, z + 0.19, red, bevel=0.012)
    for f in (-0.16, 0.16):
        k.box(x + f - 0.018, x + f + 0.018, y - 0.108, y + 0.108, z + 0.01, z + 0.18, steel, bevel=0.004)
    if not is_open:
        k.box(x - 0.255, x + 0.255, y - 0.105, y + 0.105, z + 0.175, z + 0.21, red, bevel=0.012)
        for f in (-0.12, 0.12):
            k.tube((x + f, y, z + 0.2), (x + f, y, z + 0.28), 0.014, 0.014, steel, 6)
        k.tube((x - 0.13, y, z + 0.28), (x + 0.13, y, z + 0.28), 0.02, 0.02, wood, 8)
        return
    k.box(x - 0.25, x + 0.25, y - 0.13, y - 0.105, z + 0.17, z + 0.38, red, bevel=0.008)
    for f, up in ((-0.17, 0.06), (-0.06, 0.1), (0.05, 0.07)):
        k.tube((x + f, y - 0.05, z + 0.18), (x + f + 0.09, y + 0.05, z + 0.18 + up), 0.018, 0.022, steel, 6)
    k.tube((x + 0.1, y + 0.03, z + 0.2), (x + 0.3, y + 0.05, z + 0.28), 0.018, 0.018, wood, 6)
    k.box(x + 0.28, x + 0.33, y - 0.02, y + 0.12, z + 0.25, z + 0.31, steel, bevel=0.008)


def soldier(side="us", weapon="rifle", step=0.0, aim=False, fire=False):
    """Step loopt van 0 tot 1 over één volledige looppas; aim heft het wapen."""
    k = Kit("soldier", METERS)
    # Jas en broek verschillen duidelijk van kleur; plooien komen van grof reliëf.
    folds = dict(roughness=0.95, dirt=0.85, bump=0.9, bump_scale=8, contrast=0.8)
    if side == "us":
        cloth = material("us_cloth", (146, 134, 88), (112, 104, 66), scale=6, dust=0.25, **folds)
        legs = material("us_legs", (112, 100, 70), (86, 78, 54), scale=6, mud=(0.3, 0.8), **folds)
        helmet = material("us_helmet", (98, 104, 58), (66, 72, 40), scale=9, contrast=0.9, dirt=0.4, dust=0.35)
        pack = material("us_pack", (186, 170, 124), (142, 126, 86), scale=7, dirt=0.9, bump=0.7, bump_scale=10)
    else:
        cloth = material("de_cloth", (116, 128, 122), (84, 96, 92), scale=6, dust=0.25, **folds)
        legs = material("de_legs", (92, 98, 106), (68, 74, 82), scale=6, mud=(0.3, 0.8), **folds)
        helmet = material("de_helmet", (88, 98, 100), (58, 66, 68), scale=9, contrast=0.9, dirt=0.4, dust=0.35)
        pack = material("de_pack", (112, 94, 64), (78, 64, 44), scale=7, dirt=0.9, bump=0.7, bump_scale=10)
    if weapon == "sniper":
        # Een wijde jas met camouflagevlekken over het uniform.
        spots = ((128, 122, 70), (78, 82, 44)) if side == "us" else ((126, 122, 92), (74, 88, 62))
        cloth = material(f"{side}_smock", *spots, scale=9, **{**folds, "contrast": 0.95})
    if weapon == "engineer":
        # Werkkleding in één kleur, met olievlekken.
        denim = ((94, 112, 122), (62, 76, 84)) if side == "us" else ((164, 160, 142), (118, 114, 100))
        cloth = material(f"{side}_overall", *denim, scale=6, dust=0.2, **folds)
        legs = material(f"{side}_overall_legs", *denim, scale=6, mud=(0.3, 0.8), **folds)
    lining = material(f"{side}_lining", (62, 58, 42) if side == "us" else (48, 58, 52), scale=8, dirt=0.4)
    buckle = material("buckle", (206, 190, 140), metallic=0.4, roughness=0.4, dirt=0.2)
    web = material(f"{side}_web", *(((196, 182, 138), (166, 150, 110)) if side == "us" else ((58, 48, 38), (42, 36, 30))), scale=9, dirt=0.4)
    skin = material("skin", (212, 160, 124), (176, 122, 92), scale=9, dirt=0.5, bump=0)
    boot = material("boot", (58, 44, 34), dirt=0.6)
    glove = material("glove", (150, 104, 58), (112, 76, 42), scale=9, dirt=0.5) if weapon == "engineer" else skin
    wood = material("stock", (118, 78, 46), (90, 58, 34), scale=9)
    steel = material("steel", (62, 62, 62), metallic=0.7, roughness=0.42, dirt=0.3, wear=0.5)
    swing = math.sin(2 * math.pi * step) if step else 0.0
    lift = max(0.0, math.cos(2 * math.pi * step)) if step else 0.0
    bob = 0.03 * abs(math.cos(2 * math.pi * step)) if step else 0.0
    lean = 0.09 if step else 0.02
    # De mortierschutter knielt naast zijn wapen, de monteur bij zijn kist, de scherpschutter om rustig te richten.
    kneels = weapon in ("mortar", "mg", "medic", "sniper", "engineer") and aim
    hip = 0.5 if kneels else 0.92 + bob
    for s in (-1, 1):
        phase = s * swing
        raised = 0.16 * (lift if s * math.cos(2 * math.pi * step) > 0 else 0) if step else 0
        foot = (0.36 * phase + (0 if step else s * 0.1), s * 0.11, 0.09 + raised)
        knee = (foot[0] * 0.5 + 0.1 + raised * 0.6, s * 0.115, 0.5 + raised * 0.4)
        if kneels:
            foot = (-0.4, -0.12, 0.09) if s < 0 else (0.3, 0.14, 0.09)
            knee = (0.06, -0.12, 0.09) if s < 0 else (0.34, 0.14, 0.5)
        limb(k, (0, s * 0.1, hip), knee, 0.105, 0.08, legs)
        limb(k, knee, foot, 0.082, 0.066, legs)
        if side == "us":
            shin = tuple(foot[i] + (knee[i] - foot[i]) * 0.55 for i in range(3))
            k.tube(foot, shin, 0.078, 0.088, web, 12)
        else:
            shin = tuple(foot[i] + (knee[i] - foot[i]) * 0.75 for i in range(3))
            k.tube(foot, shin, 0.076, 0.092, boot, 12)
        k.ball((knee[0] + 0.02, knee[1], knee[2]), 0.092, legs, 1.1, 2)
        k.box(foot[0] - 0.09, foot[0] + 0.17, foot[1] - 0.055, foot[1] + 0.055, foot[2] - 0.09, foot[2] + 0.03, boot, bevel=0.03)
    chest = (lean + 0.02, 0, hip + 0.48)
    rings = []
    for z, rx, ry in ((-0.04, 0.13, 0.17), (0.08, 0.135, 0.175), (0.12, 0.15, 0.185), (0.32, 0.16, 0.21), (0.48, 0.14, 0.21), (0.56, 0.08, 0.1)):
        x = lean * (z + 0.04) * 1.8
        rings.append([(x + rx * math.cos(2 * math.pi * i / 16), ry * math.sin(2 * math.pi * i / 16), hip + z) for i in range(16)])
    k.loft(rings, cloth, smooth=True)
    # Jaspand onder de koppel, knopenrij, borstzakken en kraag.
    skirt = [(0.05, 0.158, 0.192), (-0.06, 0.168, 0.205), (-0.17 if side == "de" else -0.12, 0.178, 0.215)]
    k.loft([[(rx * math.cos(2 * math.pi * i / 16), ry * math.sin(2 * math.pi * i / 16), hip + z) for i in range(16)]
            for z, rx, ry in skirt], cloth, smooth=True)
    k.tube((lean * 0.3 + 0.145, 0, hip + 0.12), (lean + 0.13, 0, hip + 0.5), 0.014, 0.014, lining, 6)
    for s in (-1, 1):
        k.box(lean + 0.11, lean + 0.17, s * 0.1 - 0.045, s * 0.1 + 0.045, hip + 0.29, hip + 0.4, cloth, bevel=0.012)
        k.box(lean + 0.12, lean + 0.18, s * 0.1 - 0.048, s * 0.1 + 0.048, hip + 0.385, hip + 0.41, lining, bevel=0.006)
        k.ball((lean - 0.01, s * 0.2, hip + 0.49), (0.075, 0.05), lining if side == "de" else cloth, 0.5, 2)
    k.tube((lean + 0.0, 0, hip + 0.52), (lean + 0.02, 0, hip + 0.585), 0.1, 0.085, lining, 14)
    k.box(lean * 0.2 + 0.175, lean * 0.2 + 0.2, -0.03, 0.03, hip + 0.06, hip + 0.11, buckle, bevel=0.004)
    # Draagriemen, veldfles en schep.
    for s in (-1, 1):
        k.tube((lean + 0.12, s * 0.09, hip + 0.12), (lean + 0.13, s * 0.115, hip + 0.5), 0.02, 0.02, web, 7)
        k.tube((lean + 0.13, s * 0.115, hip + 0.5), (lean - 0.1, s * 0.11, hip + 0.53), 0.02, 0.02, web, 7)
    k.tube((-0.06, 0.2, hip - 0.12), (-0.06, 0.2, hip + 0.06), 0.06, 0.055, web, 12, bevel=0.01)
    k.box(-0.33 + lean, -0.29 + lean, -0.05, 0.05, hip + 0.02, hip + 0.4, wood, bevel=0.01)
    k.tube((lean * 0.2, 0, hip + 0.06), (lean * 0.2, 0, hip + 0.11), 0.185, 0.185, pack, 18)
    for y in (-0.13, 0.0, 0.13):
        k.box(0.12, 0.2, y - 0.05, y + 0.05, hip + 0.02, hip + 0.13, pack, bevel=0.015)
    k.box(-0.3 + lean, -0.12 + lean, -0.16, 0.16, hip + 0.16, hip + 0.5, pack, bevel=0.04)
    k.tube((-0.21 + lean, -0.2, hip + 0.54), (-0.21 + lean, 0.2, hip + 0.54), 0.07, 0.07, cloth, 14, bevel=0.02)
    k.ball((-0.12, -0.19, hip + 0.02), 0.075, pack, 1.2, 2)
    # Riemen en gesp van de ransel, en een bajonet op de heup.
    for s in (-1, 1):
        k.box(-0.312 + lean, -0.298 + lean, s * 0.09 - 0.018, s * 0.09 + 0.018, hip + 0.16, hip + 0.5, lining, bevel=0)
        k.tube((-0.21 + lean, s * 0.1, hip + 0.54), (-0.21 + lean, s * 0.12, hip + 0.54), 0.076, 0.076, lining, 14)
    k.box(-0.325 + lean, -0.31 + lean, -0.07, 0.07, hip + 0.18, hip + 0.32, web, bevel=0.01)
    k.tube((0.02, 0.215, hip + 0.06), (-0.03, 0.225, hip - 0.24), 0.022, 0.016, steel, 8)
    if side == "de":
        k.tube((-0.17, 0.1, hip - 0.0), (-0.17, -0.12, hip - 0.0), 0.065, 0.065, steel, 12, bevel=0.01)
    head = (lean + 0.06, 0, hip + 0.72)
    k.tube((lean + 0.03, 0, hip + 0.52), head, 0.06, 0.06, skin, 10)
    k.ball(head, 0.115, skin, 1.15, 3)
    if side == "us":
        k.ball((head[0] - 0.01, 0, head[2] + 0.05), (0.165, 0.15), helmet, 0.9, 3)
        k.tube((head[0] - 0.005, 0, head[2] + 0.02), (head[0] - 0.005, 0, head[2] + 0.045), 0.178, 0.165, helmet, 20)
    else:
        k.ball((head[0] - 0.01, 0, head[2] + 0.055), (0.16, 0.148), helmet, 0.92, 3)
        k.tube((head[0] - 0.025, 0, head[2] - 0.03), (head[0] - 0.015, 0, head[2] + 0.05), 0.185, 0.158, helmet, 20)
    # Gezicht en oren, zodat de kijkrichting te zien is.
    k.ball((head[0] + 0.115, 0, head[2] - 0.005), 0.022, skin, 1.3, 1)
    k.box(head[0] + 0.085, head[0] + 0.108, -0.055, 0.055, head[2] + 0.012, head[2] + 0.028, lining, bevel=0.004)
    # Kinband en een net of band om de helm.
    k.tube((head[0] + 0.02, -0.118, head[2] + 0.03), (head[0] + 0.05, 0.0, head[2] - 0.115), 0.011, 0.011, web, 6)
    k.tube((head[0] + 0.02, 0.118, head[2] + 0.03), (head[0] + 0.05, 0.0, head[2] - 0.115), 0.011, 0.011, web, 6)
    k.tube((head[0] - 0.008, 0, head[2] + 0.075), (head[0] - 0.008, 0, head[2] + 0.092), 0.163, 0.158, pack, 20)
    for i in range(5):
        t = i * 2.5 + 0.6
        k.ball((head[0] + 0.12 * math.cos(t), 0.11 * math.sin(t), head[2] + 0.13), 0.028, lining, 0.5, 1)
    shoulder = hip + 0.45
    recoil = 0.05 if fire else 0.0
    if weapon == "bazooka":
        tube = material(f"{side}_tube", (84, 88, 54) if side == "us" else (104, 102, 76), scale=5)
        z = shoulder + 0.13
        k.tube((-0.65, -0.21, z), (0.85, -0.21, z + 0.02), 0.052, 0.052, tube, 14)
        k.tube((-0.7, -0.21, z), (-0.62, -0.21, z), 0.075, 0.06, tube, 14)
        k.box(0.12, 0.17, -0.235, -0.185, z - 0.17, z, wood)
        hands = ((0.14, -0.21, z - 0.13), (0.42, -0.16, z - 0.05))
    elif weapon == "mortar":
        tube = material(f"{side}_mortar", *(((84, 88, 54), (66, 70, 44)) if side == "us" else ((88, 96, 100), (68, 76, 80))), scale=5, wear=0.4)
        if aim:
            k.tube((0.6, -0.16, 0.0), (0.6, -0.16, 0.04), 0.2, 0.2, tube, 16, bevel=0.01)
            k.tube((0.6, -0.16, 0.05), (0.98, -0.16, 0.95), 0.06, 0.055, tube, 14)
            k.tube((0.97, -0.16, 0.92), (0.99, -0.16, 0.97), 0.068, 0.068, steel, 14)
            for y in (-0.42, 0.1):
                k.tube((0.88, -0.16, 0.7), (1.16, y, 0.0), 0.022, 0.018, steel, 8)
            hands = ((0.68, -0.2, 0.46), (0.74, -0.08, 0.56))
        else:
            z = shoulder + 0.16
            k.tube((-0.42, -0.21, z), (0.52, -0.21, z + 0.05), 0.06, 0.055, tube, 14)
            k.tube((-0.45, -0.21, z), (-0.38, -0.21, z), 0.075, 0.075, steel, 14)
            k.tube((-0.4, 0, hip + 0.36), (-0.35, 0, hip + 0.36), 0.2, 0.2, tube, 16, bevel=0.01)
            hands = ((0.2, -0.21, z - 0.07), (0.32, 0.12, hip + 0.28))
    elif weapon == "mg":
        # Browning M1917A1 met waterkoeling, of een MG 42 met lange koelmantel.
        z = shoulder + 0.02
        jacket, length = (0.075, 0.62) if side == "us" else (0.042, 0.72)
        k.box(0.5, 0.86, -0.13, -0.03, z - 0.07, z + 0.07, steel, bevel=0.012)
        k.tube((0.86, -0.08, z + 0.01), (0.86 + length, -0.08, z + 0.02), jacket, jacket, helmet if side == "us" else steel, 16, bevel=0.006)
        k.tube((0.84 + length, -0.08, z + 0.02), (1.02 + length, -0.08, z + 0.02), 0.026, 0.034, steel, 10)
        k.box(0.6, 0.8, 0.0, 0.2, z - 0.16, z + 0.02, helmet, bevel=0.015)
        top = (0.8, -0.08, z - 0.09)
        for foot in ((1.0, -0.3, 0.3), (1.0, 0.14, 0.3), (0.5, -0.08, 0.2)):
            k.tube(top, foot, 0.028, 0.022, steel, 8)
        if side == "de":
            k.tube((0.5, -0.08, z), (0.28, -0.08, z - 0.03), 0.04, 0.055, wood, 10)
        hands = ((0.46, -0.14, z - 0.05), (0.52, 0.0, z - 0.02))
    elif weapon == "medic":
        # Zonder geweer: twee verbandtassen met een rood kruis, armen vrij.
        white = material("medic_white", (232, 228, 214), dirt=0.25)
        red = material("medic_red", (178, 34, 30), dirt=0.1)
        for s in (-1, 1):
            k.box(-0.14, 0.12, s * 0.27 - 0.07, s * 0.27 + 0.07, hip - 0.12, hip + 0.14, pack, bevel=0.03)
            y = s * 0.345
            k.box(-0.11, 0.09, y - 0.002, y + 0.002, hip - 0.09, hip + 0.11, white, bevel=0)
            for w, h in ((0.075, 0.026), (0.026, 0.075)):
                k.box(-0.01 - w, -0.01 + w, y - 0.004, y + 0.004, hip + 0.01 - h, hip + 0.01 + h, red, bevel=0)
        for turn in (0, math.pi / 2, math.pi, -math.pi / 2):  # kruis rondom op de helm
            c, d = math.cos(turn), math.sin(turn)
            for w, h, out, mat in ((0.05, 0.05, 0.146, white), (0.04, 0.014, 0.15, red), (0.014, 0.04, 0.15, red)):
                points = [(head[0] + c * out - d * a * w, d * out + c * a * w, head[2] + 0.1 + b * h) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                k.poly(points, [(0, 1, 2, 3)], mat)
        k.box(-0.335 + lean, -0.3 + lean, -0.1, 0.1, hip + 0.23, hip + 0.43, white, bevel=0.01)
        for w, h in ((0.075, 0.025), (0.025, 0.075)):
            k.box(-0.345 + lean, -0.33 + lean, -w, w, hip + 0.33 - h, hip + 0.33 + h, red, bevel=0)
        if aim:
            hands = ((0.42, -0.1, 0.42 if kneels else hip + 0.2), (0.46, 0.1, 0.4 if kneels else hip + 0.22))
        elif step:
            hands = ((0.2 + 0.18 * swing, -0.25, hip + 0.2), (0.2 - 0.18 * swing, 0.25, hip + 0.2))
        else:
            hands = ((0.12, -0.27, hip + 0.02), (0.14, 0.26, hip + 0.04))
    elif weapon == "engineer":
        red = material("toolbox", (176, 42, 32), (134, 30, 24), scale=7, dirt=0.4, wear=0.6)
        tool = material("tool_steel", (176, 180, 184), metallic=0.6, roughness=0.35, dirt=0.25, wear=0.4)
        glass = material("goggles", (74, 104, 116), roughness=0.15, dirt=0, bump=0)
        cable = material("cable", (112, 108, 98), (74, 70, 62), scale=12, roughness=0.6, dirt=0.5)
        # Leren schort, stofbril op de helm en een rol staalkabel op de rug.
        apron = material("apron", (126, 84, 48), (92, 60, 34), scale=7, dirt=0.7, bump=0.5)
        k.box(lean + 0.155, lean + 0.185, -0.12, 0.12, hip + 0.1, hip + 0.42, apron, bevel=0.01)
        if not kneels:
            k.box(0.165, 0.2, -0.16, 0.16, hip - 0.3, hip + 0.1, apron, bevel=0.012)
        k.tube((head[0] - 0.006, 0, head[2] + 0.085), (head[0] - 0.006, 0, head[2] + 0.11), 0.17, 0.165, boot, 20)
        for s in (-1, 1):
            k.tube((head[0] + 0.12, s * 0.055, head[2] + 0.11), (head[0] + 0.185, s * 0.06, head[2] + 0.125), 0.042, 0.042, boot, 12)
            k.tube((head[0] + 0.18, s * 0.06, head[2] + 0.124), (head[0] + 0.192, s * 0.06, head[2] + 0.126), 0.03, 0.03, glass, 12)
        points = [(-0.36 + lean, 0.15 * math.cos(2 * math.pi * i / 14), hip + 0.32 + 0.15 * math.sin(2 * math.pi * i / 14)) for i in range(15)]
        for shift in (0.0, 0.035):
            for a, b in zip(points, points[1:]):
                k.tube((a[0] - shift, a[1], a[2]), (b[0] - shift, b[1], b[2]), 0.021, 0.021, cable, 6)
        if aim:
            # De sleutel gaat op en neer; het spel wisselt deze twee houdingen af.
            tip = (0.98, -0.02, 0.62)
            grip = (0.5, -0.12, 0.42) if fire else (0.5, -0.12, 0.78)
            wrench(k, grip, tip, tool, (0, 0.35, 0.94))
            toolbox(k, 0.2, 0.5, 0.0, red, tool, wood, True)
            hands = (grip, tuple(p + (q - p) * 0.3 for p, q in zip(grip, tip)))
        else:
            pull = 0.1 * swing
            grip = (0.02 + pull, -0.32, hip - 0.02)
            toolbox(k, grip[0], grip[1], grip[2] - 0.28, red, tool, wood, False)
            wrench(k, (0.2, 0.25, hip + 0.22), (-0.12, 0.3, hip + 0.86), tool, (0.9, 0, 0.44))
            hands = (grip, (0.2, 0.25, hip + 0.22))
    elif weapon == "sniper":
        glass = material("scope_glass", (150, 190, 214), roughness=0.15, dirt=0, bump=0)
        if aim:
            z = shoulder + 0.12
            a, b = (-0.06, -0.14, z - 0.02), (1.05, -0.09, z + 0.03)
            scoped_rifle(k, a, b, (0, 0, 1), wood, steel, web, glass)
            hands = ((0.17, -0.14, z - 0.05), (0.52, -0.11, z - 0.02))
        else:
            a, b = (0.12, -0.28, hip + 0.02), (0.36, 0.3, hip + 0.7)
            scoped_rifle(k, a, b, (0.94, 0, -0.33), wood, steel, web, glass)
            hands = (tuple(a[i] + (b[i] - a[i]) * 0.24 for i in range(3)), tuple(a[i] + (b[i] - a[i]) * 0.6 for i in range(3)))
        camouflage(k, side, head, hip, lean, head[2] + 0.05)
    elif aim:
        z = shoulder + 0.12
        k.tube((-0.02, -0.14, z - 0.04), (0.35, -0.12, z), 0.04, 0.032, wood, 10)
        k.tube((0.3, -0.12, z), (0.78, -0.1, z + 0.015), 0.03, 0.02, wood, 10)
        k.tube((0.6, -0.105, z + 0.02), (1.02, -0.09, z + 0.03), 0.014, 0.012, steel, 8)
        k.box(0.2, 0.42, -0.135, -0.1, z + 0.005, z + 0.05, steel, bevel=0.006)
        k.tube((0.05, -0.13, z - 0.06), (0.62, -0.1, z - 0.08), 0.012, 0.012, web, 5)
        hands = ((0.16, -0.14, z - 0.05), (0.52, -0.1, z - 0.02))
    else:
        a, b = (0.12, -0.26, hip + 0.1), (0.34, 0.3, hip + 0.56)
        c = tuple(a[i] + (b[i] - a[i]) * 0.72 for i in range(3))
        k.tube(a, c, 0.042, 0.028, wood, 10)
        k.tube(c, b, 0.018, 0.015, steel, 8)
        k.tube(tuple(a[i] + (b[i] - a[i]) * 0.3 + (0.02, 0, 0.02)[i] for i in range(3)), tuple(a[i] + (b[i] - a[i]) * 0.52 + (0.02, 0, 0.02)[i] for i in range(3)), 0.03, 0.026, steel, 8)
        k.tube(tuple(p + o for p, o in zip(a, (0.03, 0, -0.03))), tuple(p + o for p, o in zip(c, (0.03, 0, -0.04))), 0.012, 0.012, web, 5)
        hands = (tuple(a[i] + (b[i] - a[i]) * 0.25 for i in range(3)), tuple(a[i] + (b[i] - a[i]) * 0.6 for i in range(3)))
    if fire and weapon != "engineer":
        k.root.rotation_euler.y = 0.0
        hands = tuple((h[0] - recoil, h[1], h[2] + 0.015) for h in hands)
    for s, hand in zip((-1, 1), hands):
        start = (lean, s * 0.23, shoulder)
        elbow = ((start[0] + hand[0]) / 2 - 0.03, (start[1] + hand[1]) / 2 + s * 0.09, (start[2] + hand[2]) / 2 - 0.1)
        limb(k, start, elbow, 0.075, 0.06, cloth)
        limb(k, elbow, hand, 0.06, 0.045, cloth)
        k.ball(elbow, 0.074, cloth, 1, 2)
        cuff = tuple(hand[i] + (elbow[i] - hand[i]) * 0.22 for i in range(3))
        k.tube(cuff, tuple(hand[i] + (elbow[i] - hand[i]) * 0.36 for i in range(3)), 0.058, 0.064, lining if side == "de" else cloth, 10)
        k.ball(hand, 0.058 if weapon == "engineer" else 0.05, glove, 1, 2)
    return k
