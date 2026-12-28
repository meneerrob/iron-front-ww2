#!/usr/bin/env python3
"""Maakt de platen, knoppen en pictogrammen van de interface in assets/ui.

Vereist: pip install pillow numpy scipy; voor de titel ook bpy, fonttools en brotli.
Gebruik: interface.py          platen en pictogrammen
         interface.py title    ook de titel van het hoofdmenu (Blender)

De platen zijn 9-delig: hoeken met klinknagels blijven gelijk, randen en midden
worden herhaald. De slijtage loopt daarom rond binnen het midden van de plaat.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "assets/ui"
FINE = 3  # alles wordt groter gerekend en daarna verkleind


def wrapped_noise(size, margin, blur, seed, stretch=1.0):
    """Ruis van 0 tot 1 die zich buiten de marges herhaalt."""
    w, h = (max(8, (s - 2 * m) * FINE) for s, m in zip(size, margin))
    rng = np.random.default_rng(seed)
    field = ndimage.gaussian_filter(rng.standard_normal((h, w)), (blur * FINE, blur * stretch * FINE), mode="wrap")
    field = np.clip(field / (field.std() * 4) + 0.5, 0, 1)
    ys = (np.arange(size[1] * FINE) - margin[1] * FINE) % h
    xs = (np.arange(size[0] * FINE) - margin[0] * FINE) % w
    return field[np.ix_(ys, xs)]


def smooth(value, low, high):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def chamfered(size, corner):
    """Afstand tot de rand van een rechthoek met schuine hoeken, binnen positief."""
    w, h = size
    y, x = np.mgrid[0:h * FINE, 0:w * FINE].astype(np.float32) / FINE + 0.5 / FINE
    dx, dy = np.minimum(x, w - x), np.minimum(y, h - y)
    return np.minimum(np.minimum(dx, dy), (dx + dy - corner) / math.sqrt(2)), x, y


def plate(size, margin, color, corner=7, bevel=3.0, sunken=False, groove=None, rivets=0.0, rivet_inset=11,
          worn=0.7, seed=1, glow=None, stripe=None, alpha=1.0, light=1.0):
    """Geverfde staalplaat met schuine rand, slijtage en eventueel klinknagels."""
    w, h = size
    d, x, y = chamfered(size, corner)
    ramp = np.clip(d / bevel, 0, 1)
    height = (1 - ramp if sunken else ramp) * bevel
    if groove:
        height -= 1.3 * np.exp(-((d - groove) / 0.9) ** 2)
    fine = wrapped_noise(size, margin, 0.55, seed)
    brushed = wrapped_noise(size, margin, 0.5, seed + 1, 14)
    cloud = wrapped_noise(size, margin, 11, seed + 2)
    height += (fine - 0.5) * 0.1 + (brushed - 0.5) * 0.09
    bolt = np.zeros_like(d)
    if rivets:
        spots = [(a, b) for a in (rivet_inset, w - rivet_inset) for b in (rivet_inset, h - rivet_inset)]
        if h < rivet_inset * 3.2:
            spots = [(rivet_inset, h / 2), (w - rivet_inset, h / 2)]
        for a, b in spots:
            r = np.hypot(x - a, y - b) / rivets
            height += np.sqrt(np.clip(1 - r * r, 0, 1)) * rivets * 0.85 - 0.8 * np.exp(-((r - 1.25) / 0.2) ** 2)
            bolt = np.maximum(bolt, smooth(r, 1.05, 0.9))
    gy, gx = np.gradient(height, 1 / FINE)
    n = np.stack((-gx, -gy, np.full_like(gx, 1.15)))
    n /= np.sqrt((n ** 2).sum(0))
    sun = np.array((-0.45, -0.72, 0.62))
    sun /= np.linalg.norm(sun)
    shade = np.clip(np.tensordot(sun, n, 1), 0, 1)
    half = sun + (0, 0, 1)
    half /= np.linalg.norm(half)
    gloss = np.clip(np.tensordot(half, n, 1), 0, 1) ** 26

    paint = np.array(color, np.float32)[:, None, None] * (0.82 + 0.36 * cloud) * (0.94 + 0.12 * brushed)
    # Kale randen en krassen laten het staal zien.
    edge = smooth(d, bevel + 2.2, 0.6) if not sunken else smooth(np.abs(d - bevel), 1.8, 0.2)
    bare = np.maximum(edge * smooth(fine * 0.6 + cloud * 0.4, 0.44, 0.56), bolt * 0.55) * worn
    bare = np.maximum(bare, smooth(brushed, 0.88, 0.98) * 0.16 * worn)
    steel = np.array((168, 162, 142), np.float32)[:, None, None] * (0.75 + 0.4 * fine)
    paint = paint * (1 - bare) + steel * bare
    # Vuil in de hoeken en langs de groef.
    grime = 0.34 * smooth(d, 26, 3) * smooth(cloud, 0.35, 0.7)
    paint *= 1 - grime
    if stripe:
        band = smooth(x, stripe[1] + 0.6, stripe[1]) * smooth(x, 2.4, 3.2) * smooth(d, bevel - 0.8, bevel + 0.4)
        band = band * (1 - 0.5 * smooth(fine, 0.58, 0.68))
        paint = paint * (1 - band) + np.array(stripe[0], np.float32)[:, None, None] * band
    tall = (y / h)[None]
    body = paint * (0.42 + 0.86 * shade) * (1.1 - 0.22 * tall) * light + gloss * 46 * (0.6 if sunken else 1.0)
    if glow:
        rim = np.exp(-((d - bevel * 0.9) / 1.5) ** 2) + 0.32 * np.exp(-np.clip(d - bevel, 0, None) / 7)
        body = body * (1 - 0.6 * np.clip(rim, 0, 1)) + np.array(glow, np.float32)[:, None, None] * np.clip(rim, 0, 1) * 0.9
    cover = smooth(d, -0.4, 0.4) * alpha
    # Donkere buitenlijn, zodat de plaat loskomt van de achtergrond.
    body *= 0.25 + 0.75 * smooth(d, 0.3, 1.5)
    image = np.concatenate((np.clip(body, 0, 255), cover[None] * 255)).transpose(1, 2, 0).astype(np.uint8)
    return Image.fromarray(image, "RGBA").resize(size, Image.Resampling.BOX)


def save(image, name):
    image.save(OUTPUT / f"{name}.png")


GOLD, STEEL = (236, 184, 82), (74, 80, 54)


def plates():
    save(plate((192, 192), (28, 28), (50, 55, 38), 12, 3.4, groove=8, rivets=3.4, rivet_inset=17, seed=3, alpha=0.97), "panel")
    save(plate((128, 128), (24, 24), (27, 29, 22), 5, 2.2, sunken=True, worn=0.4, seed=9), "inset")
    wide = dict(size=(256, 60), margin=(36, 16), corner=8, bevel=3.0, rivets=2.6, rivet_inset=12)
    states = {
        "normal": dict(color=(76, 83, 54)),
        "hover": dict(color=(106, 108, 62), glow=GOLD, light=1.08),
        "pressed": dict(color=(56, 61, 41), sunken=True),
        "disabled": dict(color=(45, 47, 40), worn=0.25, light=0.8),
    }
    for state, look in states.items():
        save(plate(**wide, seed=21, **look), f"button_{state}")
        accent = {"hover": GOLD, "disabled": (70, 68, 58)}.get(state, (168, 60, 40))
        save(plate(size=(320, 64), margin=(80, 18), corner=10, bevel=3.4, rivets=3.0, rivet_inset=14, groove=7,
                   stripe=(accent, 7.5), seed=33, **look), f"menu_button_{state}")
    slot = dict(size=(94, 106), margin=(12, 12), corner=7, bevel=2.6, seed=41)
    save(plate(color=(72, 78, 52), **slot), "slot_normal")
    save(plate(color=(102, 104, 62), glow=GOLD, **slot), "slot_hover")
    save(plate(color=(84, 108, 54), glow=(140, 226, 98), **slot), "slot_ready")
    save(plate(color=(44, 46, 38), worn=0.25, light=0.8, **slot), "slot_locked")
    save(plate((96, 22), (14, 6), (92, 97, 62), 5, 2.0, seed=51), "header")
    save(plate((20, 30), (4, 4), (150, 124, 66), 4, 2.6, groove=6, seed=57), "knob")


def backdrops():
    """Achtergrond achter een plaatje op een knop: ondergaande zon boven het veld."""
    looks = {"building": ((150, 162, 160), (92, 100, 66)), "infantry": ((168, 172, 160), (92, 100, 66)), "vehicle": ((164, 156, 134), (104, 90, 64))}
    w, h = 172, 116
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    for i, (name, (sky, land)) in enumerate(looks.items()):
        rng = np.random.default_rng(60 + i)
        cloud = ndimage.gaussian_filter(rng.standard_normal((h, w)), (5, 16))
        grain = ndimage.gaussian_filter(rng.standard_normal((h, w)), (0.8, 2.2))
        line = h * 0.5 + 5 * np.sin(x / 23 + i) + 3 * np.sin(x / 9 + i * 2)
        ground = smooth(y, line - 1, line + 1)
        up = np.array(sky, np.float32) * (0.62 + 0.5 * y / h + 0.35 * cloud / cloud.std() * 0.12)[..., None]
        down = np.array(land, np.float32) * (1.12 - 0.45 * (y - line) / h + 0.07 * grain / grain.std())[..., None]
        picture = up * (1 - ground[..., None]) + down * ground[..., None]
        edge = np.hypot((x - w / 2) / (w * 0.62), (y - h * 0.5) / (h * 0.68))
        picture *= (1.12 - 0.62 * np.clip(edge, 0, 1.2) ** 2.2)[..., None]
        save(Image.fromarray(np.clip(picture, 0, 255).astype(np.uint8), "RGB"), f"backdrop_{name}")


# --- Pictogrammen, getekend op een raster van 100 bij 100 ------------------------


def glyph(name, draw, size=64):
    """Witte vorm; de game geeft hem kleur."""
    big = 8 * size
    mask = Image.new("L", (big, big), 0)
    pen = ImageDraw.Draw(mask)
    s = big / 100

    def at(points):
        return [(px * s, py * s) for px, py in points]

    class Pen:
        def shape(self, points, fill=255):
            pen.polygon(at(points), fill=fill)

        def line(self, points, width, fill=255):
            pen.line(at(points), fill=fill, width=round(width * s), joint="curve")
            for px, py in points:
                self.disc(px, py, width / 2, fill)

        def disc(self, px, py, r, fill=255):
            pen.ellipse([(px - r) * s, (py - r) * s, (px + r) * s, (py + r) * s], fill=fill)

        def box(self, x0, y0, x1, y1, r=0, fill=255):
            pen.rounded_rectangle([x0 * s, y0 * s, x1 * s, y1 * s], r * s, fill=fill)
    draw(Pen())
    mask = mask.resize((size, size), Image.Resampling.LANCZOS)
    image = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    image.putalpha(mask)
    save(image, f"icon_{name}")


def star_points(cx, cy, r, inner=0.4):
    return [(cx + (r if i % 2 == 0 else r * inner) * math.sin(math.pi * i / 5), cy - (r if i % 2 == 0 else r * inner) * math.cos(math.pi * i / 5)) for i in range(10)]


def turned(points, angle, cx=50, cy=50):
    c, s = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    return [(cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c) for x, y in points]


def glyphs():
    def campaign(p):  # gevouwen kaart met een route
        for i, (a, b) in enumerate(((22, 12), (12, 22), (22, 12))):
            x = 8 + i * 28.5
            p.shape([(x, a), (x + 26, b), (x + 26, b + 66), (x, a + 66)])
        p.line([(18, 66), (34, 50), (48, 56), (62, 38)], 6, 0)
        p.line([(68, 26), (82, 40)], 6, 0)
        p.line([(82, 26), (68, 40)], 6, 0)

    def strike(p):  # vizier
        p.disc(50, 50, 38)
        p.disc(50, 50, 28, 0)
        for a in range(4):
            p.shape(turned([(45, 4), (55, 4), (55, 34), (45, 34)], a * 90))
        p.disc(50, 50, 6)

    def skirmish(p):  # gekruiste geweren met helm
        for a in (-45, 45):
            for part in ([(46, 2), (54, 2), (54, 66), (46, 66)], [(42, 40), (58, 40), (58, 70), (62, 98), (42, 98)]):
                p.shape(turned(part, a))
            p.line(turned([(50, 0), (50, 30)], a), 4)

    def load(p):  # map met pijl
        p.shape([(8, 20), (38, 20), (46, 30), (92, 30), (92, 84), (8, 84)])
        p.shape([(42, 40), (58, 40), (58, 56), (70, 56), (50, 76), (30, 56), (42, 56)], 0)

    def settings(p):
        for i in range(8):
            p.shape(turned([(41, 6), (59, 6), (63, 28), (37, 28)], i * 45))
        p.disc(50, 50, 32)
        p.disc(50, 50, 13, 0)

    def leave(p):  # deur met pijl naar buiten
        p.shape([(12, 10), (56, 10), (56, 26), (46, 26), (46, 20), (22, 20), (22, 80), (46, 80), (46, 74), (56, 74), (56, 90), (12, 90)])
        p.shape([(36, 43), (66, 43), (66, 28), (92, 50), (66, 72), (66, 57), (36, 57)])

    def advance(p):  # dubbele pijl
        for x in (6, 44):
            p.shape([(x, 14), (x + 18, 14), (x + 48, 50), (x + 18, 86), (x, 86), (x + 28, 50)])

    def unload(p):  # man stapt uit een voertuig
        p.box(8, 18, 58, 66, 6)
        p.box(16, 26, 38, 44, 2, 0)
        for x in (20, 46):
            p.disc(x, 72, 12)
            p.disc(x, 72, 5, 0)
        p.shape([(62, 40), (76, 40), (76, 26), (96, 50), (76, 74), (76, 60), (62, 60)])

    def repair(p):  # moersleutel
        p.shape(turned([(42, 30), (58, 30), (58, 92), (42, 92)], 45))
        c = turned([(50, 22)], 45)[0]
        p.disc(*c, 21)
        p.shape(turned([(42, -6), (58, -6), (58, 24), (42, 24)], 45), 0)

    def credits(p):  # muntstuk met ster
        p.disc(50, 50, 44)
        p.disc(50, 50, 36, 0)
        p.disc(50, 50, 32)
        p.shape(star_points(50, 52, 25), 0)

    def power(p):
        p.shape([(58, 4), (18, 56), (46, 56), (38, 96), (82, 40), (54, 40)])

    def air(p):  # vliegtuig van boven
        p.shape([(45, 12), (50, 4), (55, 12), (57, 34), (96, 46), (96, 58), (57, 58), (54, 80), (68, 88), (68, 95), (32, 95), (32, 88), (46, 80), (43, 58), (4, 58), (4, 46), (43, 34)])

    def artillery(p):  # houwitser van opzij, met een granaat in de lucht
        p.shape([(30, 58), (84, 20), (91, 30), (38, 70)])
        p.shape([(80, 15), (90, 9), (99, 22), (90, 30)])
        p.shape([(4, 88), (30, 60), (42, 66), (12, 95), (4, 95)])
        p.shape([(34, 44), (48, 36), (56, 62), (42, 70)])
        p.disc(47, 74, 20)
        p.disc(47, 74, 13, 0)
        p.disc(47, 74, 6)
        p.shape([(22, 8), (32, 14), (36, 32), (26, 36), (16, 24)])

    def star(p):
        p.shape(star_points(50, 54, 48))

    def medal(p):  # lint met een schijf, waar een ster in uitgespaard is
        p.shape([(26, 2), (44, 2), (54, 36), (40, 42)])
        p.shape([(74, 2), (56, 2), (46, 36), (60, 42)])
        p.disc(50, 65, 32)
        p.disc(50, 65, 27, 0)
        p.disc(50, 65, 24)
        p.shape(star_points(50, 66, 17), 0)

    def lock(p):
        p.disc(50, 38, 24)
        p.disc(50, 38, 14, 0)
        p.box(20, 42, 80, 90, 6)
        p.disc(50, 62, 7, 0)
        p.box(46, 62, 54, 78, 2, 0)

    def building(p):
        p.shape([(8, 90), (8, 44), (32, 28), (32, 44), (56, 28), (56, 44), (66, 38), (66, 10), (80, 10), (80, 38), (92, 38), (92, 90)])
        for x in (20, 40, 60):
            p.box(x, 58, x + 11, 70, 0, 0)

    def infantry(p):  # helm
        p.shape([(12, 58), (16, 36), (32, 18), (50, 13), (68, 18), (84, 36), (88, 58), (97, 66), (97, 72), (3, 72), (3, 66)])
        p.line([(24, 78), (38, 92), (62, 92), (76, 78)], 5)

    def vehicle(p):  # tank van opzij
        p.shape([(28, 44), (34, 26), (60, 26), (66, 44)])
        p.shape([(60, 29), (98, 25), (98, 31), (62, 38)])
        p.shape([(6, 46), (90, 46), (96, 58), (86, 80), (16, 80), (3, 60)])
        for x in (20, 36, 52, 68, 82):
            p.disc(x, 67, 7, 0)
            p.disc(x, 67, 4)
    for name, draw in {
        "campaign": campaign, "strike": strike, "skirmish": skirmish, "load": load, "settings": settings, "quit": leave,
        "advance": advance, "unload": unload, "repair": repair, "sell": credits, "credits": credits, "power": power, "air": air, "artillery": artillery,
        "star": star, "medal": medal, "lock": lock, "building": building, "infantry": infantry, "vehicle": vehicle,
    }.items():
        glyph(name, draw)


def advance_cursor(size=40):
    """Muispijl met de dubbele pijl van oprukken ernaast; de punt linksboven wijst aan."""
    big = 8 * size
    image = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    pen = ImageDraw.Draw(image)
    s = big / 100
    pointer = [(5, 5), (5, 55), (16, 45), (24, 63), (34, 58), (26, 41), (41, 40)]
    chevrons = [[(x, 52), (x + 10, 52), (x + 27, 73), (x + 10, 94), (x, 94), (x + 16, 73)] for x in (44, 68)]
    # Eerst een donkere rand om alles, zodat de cursor op sneeuw en in het bos opvalt.
    for width, colors in ((9, [(18, 16, 12)] * 3), (0, [(255, 250, 235), GOLD, GOLD])):
        for shape, color in zip([pointer] + chevrons, colors):
            points = [(x * s, y * s) for x, y in shape]
            pen.polygon(points, fill=(*color, 255))
            if width:
                pen.line(points + points[:2], fill=(*color, 255), width=round(width * s), joint="curve")
    save(image.resize((size, size), Image.Resampling.LANCZOS), "cursor_advance")


# --- Titel --------------------------------------------------------------------


def title():
    """IRON FRONT in gehavende stalen letters op een balk met klinknagels."""
    import tempfile

    import bpy
    from fontTools.ttLib import TTFont
    from mathutils import Vector

    import studio

    font_file = Path(tempfile.mkdtemp()) / "title.ttf"
    source = TTFont(ROOT / "assets/fonts/black_ops_one.woff2")
    source.flavor = None
    source.save(font_file)
    studio.reset(96)
    scene = bpy.context.scene
    gold = studio.material("title_gold", (226, 168, 74), (188, 122, 48), scale=1.6, contrast=0.6, metallic=0.6, roughness=0.42, bump=0.08, bump_scale=9, streaks=0.35, streak_scale=3,
                           dirt=0.8, dirt_color=(58, 34, 20), chips=0.9, chip_color=(250, 226, 170), chip_size=0.02)
    side = studio.material("title_side", (78, 52, 34), (52, 36, 26), scale=2, metallic=0.5, roughness=0.5, dirt=0.6)
    plate_paint = studio.material("title_plate", (74, 80, 50), (54, 58, 38), scale=1.4, contrast=0.8, bump=0.5, bump_scale=22, dirt=0.8, chips=0.9, chip_color=(176, 170, 148), chip_size=0.02)
    white = studio.material("title_white", (230, 222, 196), (184, 172, 142), scale=3, contrast=0.8, dirt=0.5, chips=0.5, chip_size=0.01)
    font = bpy.data.fonts.load(str(font_file))

    def text(body, size, at, depth, mats, spacing=1.0):
        curve = bpy.data.curves.new(body, "FONT")
        curve.body, curve.font, curve.size = body, font, size
        curve.align_x, curve.align_y = "CENTER", "CENTER"
        curve.extrude, curve.bevel_depth, curve.bevel_resolution = depth, 0.022 * size, 2
        curve.space_character = spacing
        obj = bpy.data.objects.new(body, curve)
        scene.collection.objects.link(obj)
        # Als mesh, zodat voorkant en zijkant een eigen materiaal krijgen.
        mesh = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        bpy.data.objects.remove(obj)
        mesh.materials.clear()
        for mat in mats:
            mesh.materials.append(mat)
        for face in mesh.polygons:
            face.material_index = 0 if face.normal.z > 0.35 else 1
        obj = bpy.data.objects.new(body, mesh)
        obj.location = at
        scene.collection.objects.link(obj)

    k = studio.Kit("title")
    # Kit rekent met omgekeerde y; hier maakt dat niet uit omdat alles symmetrisch is.
    text("IRON FRONT", 1.92, (0, 0.33, 0.2), 0.15, (gold, side))
    k.box(-4.35, 4.35, 0.56, 1.04, -0.1, 0.06, plate_paint, bevel=0.03)
    for x in (-4.18, 4.18):
        for y in (0.68, 0.92):
            k.ball((x, y, 0.07), 0.045, white, 0.7, 2)
    text("WORLD WAR II", 0.42, (0, -0.8, 0.08), 0.03, (white, side), 1.35)
    for s in (-1, 1):
        points = [(s * 2.75 + r * math.sin(math.pi * i / 5), 0.8 - r * math.cos(math.pi * i / 5), 0.075) for i in range(10) for r in ((0.17,) if i % 2 == 0 else (0.068,))]
        k.poly(points + [(s * 2.75, 0.8, 0.12)], [(i, (i + 1) % 10, 10) for i in range(10)], white)
        k.box(s * 3.5 - 0.5, s * 3.5 + 0.5, 0.78, 0.82, 0.06, 0.08, white, bevel=0.005)

    camera = scene.camera
    camera.data.ortho_scale = 9.1
    camera.location = (0, -2.6, 12)
    camera.rotation_euler = (Vector((0, 0.0, 0)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.resolution_x, scene.render.resolution_y = 1240, 380
    sun = bpy.data.objects["sun"]
    sun.data.energy, sun.data.color, sun.data.angle = 4.2, (1.0, 0.82, 0.6), math.radians(6)
    sun.rotation_euler = Vector((0.55, 0.75, 0.9)).to_track_quat("Z", "Y").to_euler()
    rim = bpy.data.lights.new("rim", "SUN")
    rim.energy, rim.color = 1.5, (1.0, 0.55, 0.28)
    lamp = bpy.data.objects.new("rim", rim)
    lamp.rotation_euler = Vector((-0.9, 0.2, 0.35)).to_track_quat("Z", "Y").to_euler()
    scene.collection.objects.link(lamp)
    path = Path(tempfile.mkdtemp()) / "title.png"
    studio.render(path)
    image = Image.open(path).convert("RGBA")
    # Zachte slagschaduw, zodat de letters loskomen van het beeld erachter.
    shadow = Image.new("L", image.size, 0)
    shadow.paste(image.getchannel("A"), (8, 12))
    shadow = Image.fromarray((ndimage.gaussian_filter(np.asarray(shadow, np.float32), 9) * 0.8).astype(np.uint8))
    result = Image.new("RGBA", image.size, (8, 6, 4, 0))
    result.putalpha(shadow)
    result.alpha_composite(image)
    save(result.crop(result.getbbox()), "title")


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    plates()
    backdrops()
    glyphs()
    advance_cursor()
    if "title" in sys.argv[1:]:
        title()
