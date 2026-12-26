#!/usr/bin/env python3
"""Rendert het achtergrondbeeld van het startmenu. Vereist: pip install bpy pillow numpy

Gebruik: menu_art.py [breedte] [samples] [bestand]
"""
import math
import random
import sys
import tempfile
from pathlib import Path

import bpy
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from mathutils import Vector, noise
from scipy import ndimage

import battle, buildings, hero_tank, scenery, soldiers, studio, vehicles
from studio import P

OUTPUT = Path(sys.argv[3]) if len(sys.argv) > 3 else Path(__file__).resolve().parents[2] / "assets/sprites/menu_background.jpg"
WIDTH = int(sys.argv[1]) if len(sys.argv) > 1 else 2560
SAMPLES = int(sys.argv[2]) if len(sys.argv) > 2 else 96


TURN = 52  # rijrichting van de voorste tank


def height(x, y):
    n = noise.noise(Vector((x * 0.35, y * 0.35, 0))) * 0.16 + noise.noise(Vector((x * 2.2, y * 2.2, 3))) * 0.03
    # Vlak rond de voertuigen, heuvels in de verte.
    far = max(0.0, (-x - 9) / 14)
    return n * min(1.0, 0.25 + max(0, abs(x) - 3) * 0.2) + far * far * 1.6


def rut(x, y):
    """Diepte van de rupssporen achter de voorste tank, met opgedrukte randen."""
    a = math.radians(TURN)
    along, across = x * math.cos(a) + (y + 0.45) * math.sin(a), -x * math.sin(a) + (y + 0.45) * math.cos(a)
    if along > 0.42:
        return 0.0
    d = abs(abs(across + 0.02 * math.sin(along * 1.7)) - hero_tank.TRACK_Y * vehicles.METERS) / 0.045
    tread = 0.004 * math.sin(along * 2 * math.pi / 0.026) if d < 0.8 else 0.0
    return (-0.020 * max(0.0, 1 - d * d) + 0.012 * math.exp(-((d - 1.35) / 0.35) ** 2) + tread) * min(1.0, (0.42 - along) * 6)


def mud():
    """Fijn uitgewerkte modder rond de voorste tank: kluiten, sporen en plassen."""
    n, x0, x1, y0, y1 = 620, -3.4, 1.75, -2.3, 2.1
    points = []
    for j in range(n + 1):
        for i in range(n + 1):
            x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * j / n
            edge = min(1.0, min(x - x0, x1 - x, y - y0, y1 - y) / 0.35)
            clods = noise.fractal(Vector((x * 7, y * 7, 1.0)), 1.0, 2.0, 5) * 0.010 + max(0.0, noise.noise(Vector((x * 24, y * 24, 5.0)))) * 0.007
            points.append((x, y, height(x, y) - 0.03 + edge * 0.014 + (clods + rut(x, y)) * edge))
    mesh = bpy.data.meshes.new("mud")
    mesh.from_pydata([P(*p) for p in points], [], [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(n) for i in range(n)])
    mesh.shade_smooth()
    obj = bpy.data.objects.new("mud", mesh)
    bpy.context.scene.collection.objects.link(obj)
    p = hero_tank.Paint("mud")
    wet = p.ramp(p.noise(1.1, 5), 0.46, 0.60)
    tone = p.mix(p.ramp(p.noise(5, 9), 0.35, 0.65), (112, 88, 58), (78, 60, 38))
    tone = p.mix(p.math("MULTIPLY", p.ramp(p.noise(0.8, 8), 0.50, 0.60), 0.6), tone, (84, 84, 42))
    tone = p.mix(p.math("MULTIPLY", wet, 0.65), tone, (44, 33, 22))
    mesh.materials.append(p.finish(tone, p.ramp(wet, 0, 1, 0.95, 0.42), [(p.noise(60, 6), 0.5, 0.03)]))
    # Regenwater dat in de laagste kuilen blijft staan.
    for x, y, r in ((-0.55, 0.62, 0.13), (-1.35, 0.15, 0.20)):
        ring = [(x + r * (1 + 0.3 * noise.noise(Vector((math.cos(t) * 2, math.sin(t) * 2, r * 40)))) * math.cos(t) * 1.7, y + r * math.sin(t) * 0.8) for t in (2 * math.pi * i / 40 for i in range(40))]
        pool = bpy.data.meshes.new("pool")
        level = height(x, y) - 0.0165
        pool.from_pydata([P(a, b, level) for a, b in ring], [], [tuple(range(40))])
        pool.materials.append(hero_tank.portraits.plain("water", (30, 26, 22), 0.03, coat=1.0))
        bpy.context.scene.collection.objects.link(bpy.data.objects.new("pool", pool))


def ground():
    n, size = 220, 46
    points = [(size * (i / n - 0.5) - 8, size * (j / n - 0.5)) for j in range(n + 1) for i in range(n + 1)]
    mesh = bpy.data.meshes.new("land")
    mesh.from_pydata([P(x, y, height(x, y) - 0.02) for x, y in points], [],
                     [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(n) for i in range(n)])
    mesh.shade_smooth()
    land = bpy.data.objects.new("land", mesh)
    bpy.context.scene.collection.objects.link(land)
    mesh.materials.append(studio.material("land", (96, 88, 50), (74, 58, 38), scale=0.9, contrast=0.8, bump=1.0, bump_scale=16, dirt=0))


def place(kit, x, y, turn=0.0):
    kit.root.location = P(x, y, height(x, y))
    kit.root.rotation_euler.z = -math.radians(turn)


def tank(hull, turret, x, y, turn, aim):
    place(hull(), x, y, turn)
    place(turret(), x, y, aim)


def sky():
    world = bpy.context.scene.world
    nodes, links = world.node_tree.nodes, world.node_tree.links
    coords = nodes.new("ShaderNodeTexCoord")
    split = nodes.new("ShaderNodeSeparateXYZ")
    ramp = nodes.new("ShaderNodeValToRGB")
    links.new(coords.outputs["Generated"], split.inputs[0])
    links.new(split.outputs["Z"], ramp.inputs[0])
    stops = [(0.0, (236, 150, 82)), (0.06, (232, 140, 84)), (0.18, (146, 98, 92)), (0.42, (62, 62, 82)), (1.0, (28, 34, 52))]
    ramp.color_ramp.elements[0].color = studio.srgb(stops[0][1])
    ramp.color_ramp.elements[1].color = studio.srgb(stops[-1][1])
    for at, color in stops[1:-1]:
        ramp.color_ramp.elements.new(at).color = studio.srgb(color)
    background = nodes["Background"]
    links.new(ramp.outputs[0], background.inputs[0])
    background.inputs[1].default_value = 1.15


def main():
    studio.reset(SAMPLES)
    scene = bpy.context.scene
    scene.render.film_transparent = False
    scene.render.resolution_x, scene.render.resolution_y = WIDTH, WIDTH * 9 // 16
    sky()
    ground()
    mud()
    paint = hero_tank.mats()
    tank(lambda: hero_tank.hull(paint), lambda: hero_tank.turret(paint), 0.0, -0.45, TURN, 60)
    tank(lambda: hero_tank.hull(paint), lambda: hero_tank.turret(paint), -3.1, 0.55, 22, 8)
    place(vehicles.truck(), -5.4, -0.6, 12)
    # De infanterie loopt verderop achter de tweede tank aan.
    for i, (x, y) in enumerate(((-5.2, 1.0), (-5.7, 1.55), (-6.1, 0.7), (-6.6, 1.3), (-7.0, 0.35), (-7.4, 1.0), (-5.9, -1.5), (-6.7, -1.2))):
        place(soldiers.soldier("us", "bazooka" if i == 3 else "rifle", (i * 0.37) % 1), x, y, 14)
    rng = random.Random(6)
    for i in range(15):
        x, y = -rng.uniform(8, 17), rng.uniform(-10, 11)
        place(scenery.pine(20 + i), x, y)
    place(battle.stone_ruin(3, 2, 3), -10.5, -6.2, 20)
    place(battle.stone_ruin(2, 2, 8), -9.0, 4.4, -12)
    place(battle.stone_ruin(3, 2, 5), -12.5, 0.6, 35)
    # Wat er langs de weg achterbleef: kisten, vaten, zandzakken en een put.
    mats = buildings.mats()
    camp = studio.Kit("camp")
    for x, y, z, s in ((0.0, 0.0, 0.0, 0.26), (0.3, 0.05, 0.0, 0.24), (0.12, 0.02, 0.22, 0.22)):
        buildings.crate(camp, mats, x, y, z, s)
    for x, y in ((0.7, 0.1), (0.72, 0.32), (0.5, 0.36)):
        buildings.drum(camp, mats, x, y, 0.0)
    buildings.sandbags(camp, mats, [(-0.5 + i * 0.14, 0.55, 0.0) for i in range(12)], 3)
    place(camp, -1.15, -1.75, -28)
    for i in range(70):
        x, y = rng.uniform(-5, 1.6), rng.uniform(-3.5, 3.5)
        place(scenery.tuft(i, rng.random() < 0.5) if i % 5 else scenery.pebbles(i), x, y)

    camera = scene.camera
    camera.data.type = "PERSP"
    camera.data.lens = 38
    camera.data.dof.use_dof = True
    camera.data.dof.focus_distance = 1.9
    camera.data.dof.aperture_fstop = 2.8
    eye, target = P(1.75, 0.8, 0.26), P(-0.5, -0.22, 0.38)
    camera.location = eye
    camera.rotation_euler = (target - eye).to_track_quat("-Z", "Y").to_euler()
    sun = bpy.data.objects["sun"]
    sun.data.energy, sun.data.color, sun.data.angle = 6.0, (1.0, 0.66, 0.4), math.radians(4)
    sun.rotation_euler = P(-0.35, 1.0, 0.36).to_track_quat("Z", "Y").to_euler()
    fill = bpy.data.lights.new("fill", "SUN")
    fill.energy, fill.color = 1.1, (0.62, 0.72, 1.0)
    lamp = bpy.data.objects.new("fill", fill)
    lamp.rotation_euler = P(1, 0.3, 0.8).to_track_quat("Z", "Y").to_euler()
    scene.collection.objects.link(lamp)

    # Het landschap en de lucht apart, zodat rook en vliegtuigen ertussen passen.
    folder = Path(tempfile.mkdtemp())
    scene.render.film_transparent = True
    studio.render(folder / "land.png")
    land = Image.open(folder / "land.png").convert("RGBA")
    for obj in scene.objects:
        obj.hide_render = obj.type in ("MESH", "EMPTY")
    scene.render.film_transparent = False
    scene.cycles.samples = 4
    studio.render(folder / "sky.png")
    picture = Image.open(folder / "sky.png").convert("RGB")
    picture = airplanes(smoke(picture)).convert("RGBA")
    picture.alpha_composite(land)
    finish(picture.convert("RGB")).save(OUTPUT, quality=90)


def smoke(picture):
    """Rookpluimen van branden achter de heuvels, van onderen oranje verlicht."""
    w, h = picture.size
    y, x = np.mgrid[0:h, 0:w].astype(np.float32) / h
    result = np.asarray(picture, np.float32) / 255
    rng = np.random.default_rng(12)
    small = h // 4
    for foot, base, lean, width, density in ((0.62, 0.42, -0.42, 0.05, 0.8), (1.02, 0.41, -0.36, 0.035, 0.65), (1.63, 0.5, -0.5, 0.06, 0.85)):
        field = sum(ndimage.gaussian_filter(rng.standard_normal((small, small * 16 // 9 + 1)), small * r) * small * r * k for r, k in ((0.05, 1.0), (0.022, 0.6), (0.009, 0.35)))
        field = np.asarray(Image.fromarray((field / field.std()).astype(np.float32)).resize((w, h), Image.Resampling.BICUBIC))
        rise = np.clip(base + 0.06 - y, 0, None)
        center = foot + lean * rise ** 1.35 + 0.02 * np.sin(rise * 22 + foot * 9) * rise
        spread = width * (0.45 + 3.6 * rise)
        body = 1 - np.abs(x - center) / spread + 0.42 * field
        cover = np.clip(body * 1.3, 0, 1) * density * np.clip(1.25 - rise * 2.4, 0, 1) * (rise > 0)
        light = np.clip(0.5 + 0.22 * field - (x - center) / spread * 0.35, 0, 1)[..., None]
        glow = np.exp(-rise * 11)[..., None]
        color = np.array((0.13, 0.1, 0.11)) + light * np.array((0.3, 0.2, 0.17)) + glow * np.array((0.75, 0.3, 0.06))
        result = result * (1 - cover[..., None]) + color * cover[..., None]
        fire = np.exp(-(((x - foot) / (width * 2.2)) ** 2 + ((y - base) / 0.05) ** 2))[..., None]
        result += fire * np.array((0.55, 0.22, 0.05))
    # Lange avondwolken.
    streaks = ndimage.gaussian_filter(rng.standard_normal((small, small * 16 // 9)), (5, 40))
    streaks = np.asarray(Image.fromarray((streaks / streaks.std()).astype(np.float32)).resize((w, h), Image.Resampling.BICUBIC))
    veil = np.clip(streaks * 0.3 - 0.05, 0, 0.36) * np.clip(1.3 - y * 2.2, 0, 1)
    result = result * (1 - veil[..., None]) + np.array((0.84, 0.52, 0.42)) * veil[..., None]
    return Image.fromarray((np.clip(result, 0, 1) * 255).astype(np.uint8))


def airplanes(picture):
    """Drie jagers in formatie, als silhouet in de verte."""
    w, h = picture.size
    layer = Image.new("RGBA", (w * 2, h * 2), (46, 32, 36, 0))
    pen = ImageDraw.Draw(layer)
    outline = [(0, -1.0), (0.1, -0.75), (0.12, -0.2), (1.25, 0.02), (1.25, 0.2), (0.12, 0.22), (0.07, 0.8), (0.42, 0.95), (0.42, 1.06), (0, 1.02)]
    outline += [(-px, py) for px, py in reversed(outline)]
    for cx, cy, size in ((1.02, 0.13, 0.03), (1.125, 0.105, 0.024), (1.1, 0.185, 0.026)):
        c, s = math.cos(math.radians(-62)), math.sin(math.radians(-62))
        points = [((cx + (px * c - py * s) * size) * h * 2, (cy + (px * s + py * c) * size * 0.45) * h * 2) for px, py in outline]
        pen.polygon(points, fill=(46, 32, 36, 235))
    layer = layer.resize((w, h), Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(h / 1400))
    result = picture.convert("RGBA")
    result.alpha_composite(layer)
    return result


def finish(picture):
    """Gloed rond lichte delen, iets meer contrast en donkere hoeken."""
    w, h = picture.size
    color = np.asarray(picture, np.float32) / 255
    quarter = np.asarray(picture.resize((w // 4, h // 4), Image.Resampling.BOX), np.float32) / 255
    bright = ndimage.gaussian_filter(np.clip(quarter - 0.62, 0, 1), (h / 90, h / 90, 0))
    bloom = np.asarray(Image.fromarray((np.clip(bright, 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.Resampling.BICUBIC), np.float32) / 255
    color = color + bloom * 0.8
    color = color * (1.06 + 0.1 * (color - 0.4))
    y, x = np.mgrid[-1:1:h * 1j, -1:1:w * 1j].astype(np.float32)
    color *= (1 - 0.3 * np.clip(x * x * 0.6 + y * y * 0.7 - 0.35, 0, 1))[..., None]
    return Image.fromarray((np.clip(color, 0, 1) * 255).astype(np.uint8))


if __name__ == "__main__":
    main()
