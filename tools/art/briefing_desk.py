#!/usr/bin/env python3
"""Rendert de kaartentafel van de briefing en het papier voor de opdracht.

Vereist: pip install bpy pillow numpy scipy. Gebruik: briefing_desk.py [breedte] [samples]
Kaart, papier en foto's legt BriefingPanel er in het spel op; hier ligt alleen wat
eromheen staat. Maten zijn in eenheden van 120 beeldpunten, met (0, 0) linksboven.
"""
import math
import random
import sys
import tempfile
from pathlib import Path

import bpy
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

import studio
from studio import P, material

OUTPUT = Path(__file__).resolve().parents[2] / "assets/sprites"
WIDTH = int(sys.argv[1]) if len(sys.argv) > 1 else 1920
SAMPLES = int(sys.argv[2]) if len(sys.argv) > 2 else 64
W, H = 16, 9


def planks():
    k, rng, y, i = studio.Kit("planks"), random.Random(4), -0.6, 0
    k.box(-2, W + 2, -2, H + 2, -0.4, -0.12, material("gap", (24, 16, 10), dirt=0, bump=0))
    while y < H + 0.6:
        wide = rng.uniform(1.0, 1.35)
        tone = rng.uniform(0.82, 1.12)
        mat = material(f"plank_{i}", tuple(c * tone for c in (112, 74, 44)), tuple(c * tone for c in (72, 45, 27)),
                       roughness=0.55, scale=1.3, contrast=0.6, dirt=0, bump=0.35, bump_scale=9)
        # Nerf: ruis die langs de plank is uitgerekt.
        nodes, links = mat.node_tree.nodes, mat.node_tree.links
        stretch = nodes.new("ShaderNodeMapping")
        stretch.inputs["Scale"].default_value = (0.09, 1.7, 1)
        stretch.inputs["Location"].default_value = (i * 3.7, i * 1.9, 0)
        links.new(nodes.new("ShaderNodeTexCoord").outputs["Object"], stretch.inputs["Vector"])
        for node in list(nodes):
            if node.bl_idname == "ShaderNodeTexNoise":
                links.new(stretch.outputs[0], node.inputs["Vector"])
                node.inputs["Detail"].default_value = 9
                node.inputs["Distortion"].default_value = 0.5
        k.box(-1, W + 1, y, y + wide - 0.03, -0.3, 0, mat, 0.02)
        y, i = y + wide, i + 1


def ring(k, mat, x, y, z, r, thick, sides=48):
    points = [(x + r * math.cos(i * 2 * math.pi / sides), y + r * math.sin(i * 2 * math.pi / sides), z) for i in range(sides + 1)]
    for a, b in zip(points, points[1:]):
        k.tube(a, b, thick, thick, mat, 10)


def mug(x, y):
    k = studio.Kit("mug")
    enamel = material("enamel", (206, 200, 184), (178, 170, 150), roughness=0.3, dirt=0.3, bump=0.05)
    rim = material("mug_rim", (44, 52, 70), roughness=0.3, dirt=0)
    coffee = material("coffee", (52, 28, 14), (40, 20, 10), roughness=0.08, dirt=0, bump=0)
    for i in range(48):
        a, b = i * math.tau / 48, (i + 1) * math.tau / 48
        for r0, r1 in ((0.55, 0.57), (0.5, 0.52)):
            k.poly([(x + r0 * math.cos(a), y + r0 * math.sin(a), 0), (x + r0 * math.cos(b), y + r0 * math.sin(b), 0),
                    (x + r1 * math.cos(b), y + r1 * math.sin(b), 1.0), (x + r1 * math.cos(a), y + r1 * math.sin(a), 1.0)], [(0, 1, 2, 3)], enamel)
    ring(k, rim, x, y, 1.0, 0.545, 0.035)
    k.tube((x, y, 0.74), (x, y, 0.76), 0.51, 0.51, coffee, 48)
    grip = [(x + 0.55 + 0.3 * math.sin(i * math.pi / 12), y + 0.12 + 0.02 * i / 12, 0.85 - 0.6 * i / 12) for i in range(13)]
    for a, b in zip(grip, grip[1:]):
        k.tube(a, b, 0.055, 0.055, enamel, 12)


def pencil(x, y, angle, size, color):
    k = studio.Kit("pencil")
    paint = material(f"pencil_{color[0]}", color, roughness=0.35, dirt=0.1, bump=0.03, chips=0.4, chip_size=0.02)
    wood, lead = material("pencil_wood", (206, 164, 112), dirt=0), material("lead", (44, 42, 44), roughness=0.4, dirt=0)
    metal, rubber = material("ferrule", (180, 160, 110), roughness=0.3, metallic=0.9, dirt=0.2), material("rubber", (172, 92, 82), dirt=0.2)
    at = lambda f: (x + math.cos(angle) * size * f, y + math.sin(angle) * size * f, 0.075)
    k.tube(at(0), at(0.05), 0.066, 0.066, rubber, 16)
    k.tube(at(0.05), at(0.11), 0.072, 0.072, metal, 16)
    k.tube(at(0.11), at(0.88), 0.07, 0.07, paint, 6)
    k.tube(at(0.88), at(0.975), 0.07, 0.016, wood, 16)
    k.tube(at(0.975), at(1), 0.016, 0.003, lead, 10)


def compass(x, y):
    k = studio.Kit("compass")
    brass = material("brass", (176, 136, 66), (138, 102, 46), roughness=0.32, metallic=0.95, scale=3, dirt=0.5, bump=0.06)
    face, ink = material("dial", (222, 212, 184), (204, 190, 156), roughness=0.5, scale=3, dirt=0.1, bump=0), material("ink", (34, 30, 28), dirt=0, bump=0)
    red = material("needle", (168, 34, 26), roughness=0.3, dirt=0, bump=0)
    k.tube((x, y, 0), (x, y, 0.16), 0.62, 0.62, brass, 64, bevel=0.03)
    k.tube((x, y, 0.15), (x, y, 0.17), 0.53, 0.53, face, 64)
    ring(k, brass, x, y, 0.19, 0.56, 0.045)
    ring(k, brass, x - 0.62, y - 0.42, 0.06, 0.17, 0.035, 28)
    for i in range(36):
        t, r = i * math.tau / 36, 0.42 if i % 9 == 0 else 0.46
        side = 0.012 if i % 9 == 0 else 0.006
        c, s = math.cos(t), math.sin(t)
        k.poly([(x + r * c - side * s, y + r * s + side * c, 0.175), (x + r * c + side * s, y + r * s - side * c, 0.175),
                (x + 0.5 * c + side * s, y + 0.5 * s - side * c, 0.175), (x + 0.5 * c - side * s, y + 0.5 * s + side * c, 0.175)], [(0, 1, 2, 3)], ink)
    for t, mat in ((-1.25, red), (-1.25 + math.pi, ink)):
        c, s = math.cos(t), math.sin(t)
        k.poly([(x - 0.05 * s, y + 0.05 * c, 0.2), (x + 0.4 * c, y + 0.4 * s, 0.2), (x + 0.05 * s, y - 0.05 * c, 0.2)], [(0, 1, 2)], mat)
    k.tube((x, y, 0.18), (x, y, 0.23), 0.045, 0.035, brass, 16)


def cartridge(k, x, y, angle):
    brass = material("shell", (190, 146, 70), (150, 110, 52), roughness=0.25, metallic=0.95, dirt=0.3, bump=0.03)
    copper = material("bullet", (170, 96, 60), roughness=0.3, metallic=0.9, dirt=0.2, bump=0)
    at = lambda f: (x + math.cos(angle) * f, y + math.sin(angle) * f, 0.075)
    k.tube(at(0), at(0.04), 0.075, 0.075, brass, 20)
    k.tube(at(0.05), at(0.62), 0.07, 0.064, brass, 20)
    k.tube(at(0.62), at(0.7), 0.064, 0.047, brass, 20)
    k.tube(at(0.7), at(0.8), 0.047, 0.047, brass, 20)
    k.tube(at(0.8), at(1.0), 0.044, 0.026, copper, 20)
    k.tube(at(1.0), at(1.09), 0.026, 0.004, copper, 20)


def ruler(x, y, angle, size):
    k = studio.Kit("ruler")
    wood, ink = material("ruler", (196, 158, 96), (172, 132, 74), scale=2, roughness=0.45, dirt=0.3, bump=0.08), material("ink", (34, 30, 28), dirt=0, bump=0)
    c, s = math.cos(angle), math.sin(angle)
    at = lambda u, v, z: (x + u * c - v * s, y + u * s + v * c, z)
    corners = [(0, 0), (size, 0), (size, 0.42), (0, 0.42)]
    k.poly([at(u, v, z) for z in (0, 0.05) for u, v in corners], [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], wood)
    for i in range(int(size / 0.07)):
        u, long = 0.06 + i * 0.07, 0.17 if i % 10 == 0 else 0.12 if i % 5 == 0 else 0.08
        k.poly([at(u, 0.01, 0.052), at(u + 0.012, 0.01, 0.052), at(u + 0.012, long, 0.052), at(u, long, 0.052)], [(0, 1, 2, 3)], ink)


def desk():
    studio.reset(SAMPLES)
    scene = bpy.context.scene
    scene.render.film_transparent = False
    scene.render.resolution_x, scene.render.resolution_y = WIDTH, WIDTH * 9 // 16
    planks()
    mug(9.05, 7.75)
    compass(7.6, 7.35)
    pencil(6.35, 5.95, 0.14, 2.6, (156, 40, 30))
    pencil(8.3, 6.1, -0.33, 2.1, (48, 74, 112))
    ruler(0.15, 5.86, 0.03, 4.6)
    shells = studio.Kit("shells")
    for x, y, angle in ((8.15, 8.45, 0.35), (6.45, 8.55, -0.5), (6.75, 8.2, 2.7)):
        cartridge(shells, x, y, angle)
    rig = scene.camera
    rig.data.ortho_scale = W
    rig.location, rig.rotation_euler = P(W / 2, H / 2, 20), (0, 0, 0)
    # Een lamp hangt links boven de tafel; de hoeken vallen weg in het donker.
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.5, 0.58, 0.8, 1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0.22
    sun = bpy.data.objects["sun"]
    sun.data.energy = 0.0
    lamp = bpy.data.lights.new("lamp", "SPOT")
    lamp.energy, lamp.color, lamp.shadow_soft_size = 5200, (1.0, 0.8, 0.54), 0.5
    lamp.spot_size, lamp.spot_blend = math.radians(100), 0.9
    rig = bpy.data.objects.new("lamp", lamp)
    rig.location = P(4.6, 1.2, 8.5)
    rig.rotation_euler = (P(8.0, 4.8, 0) - rig.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(rig)
    raw = Path(tempfile.mkdtemp()) / "desk.png"
    studio.render(raw)
    Image.open(raw).convert("RGB").save(OUTPUT / "briefing_desk.jpg", quality=90)


def grain(h, w, sigma, seed):
    field = ndimage.gaussian_filter(np.random.default_rng(seed).standard_normal((h, w)), sigma)
    return field / field.std()


def paper(width=1320, height=1880):
    """Vergeeld getypt vel, met vezels, vouwen, een koffiekring en een rafelige rand."""
    tone = 1 + 0.018 * grain(height, width, 90, 1) + 0.012 * grain(height, width, 14, 2) + 0.012 * grain(height, width, 1.1, 3)
    y, x = np.mgrid[0:height, 0:width].astype(float)
    for fold in (height / 3, height * 2 / 3):
        d = y - fold
        tone += 0.05 * np.exp(-((d - 2) / 2.5) ** 2) - 0.07 * np.exp(-((d + 2) / 3) ** 2) - 0.02 * np.exp(-(d / 40) ** 2)
    border = np.minimum(np.minimum(x, width - x), np.minimum(y, height - y))
    tone -= 0.13 * np.exp(-border / 34)
    color = np.array([232, 218, 184]) * tone[..., None]
    ring_at = np.hypot(x - width * 0.83, y - height * 0.9)
    stain = (np.exp(-((ring_at - 118) / 5) ** 2) * 0.4 + 0.06 * (ring_at < 118)) * np.clip(0.75 + 0.3 * grain(height, width, 26, 5), 0, 1)
    color = color * (1 - stain[..., None]) + np.array([120, 78, 42]) * stain[..., None]
    cover = np.clip(border - 5 + 1.6 * grain(height, width, 5, 7), 0, 1)
    Image.fromarray(np.dstack([color, cover * 255]).clip(0, 255).astype(np.uint8)).resize((width // 2, height // 2), Image.LANCZOS).save(OUTPUT / "briefing_paper.png")


def clip(width=60, height=150):
    """Paperclip."""
    big = 4
    image = Image.new("RGBA", (width * big, height * big))
    pen = ImageDraw.Draw(image)
    for shift, tone in ((3, (30, 24, 20, 110)), (0, (150, 150, 146, 255)), (-1, (214, 214, 208, 255))):
        s, wide = shift * big, (5 if shift >= 0 else 2) * big
        for box in ((8, 8, 48, 140), (17, 30, 40, 128)):
            pen.rounded_rectangle([box[0] * big + s, box[1] * big + s, box[2] * big + s, box[3] * big + s], radius=(box[2] - box[0]) * big // 2, outline=tone, width=wide)
    image.resize((width, height), Image.LANCZOS).save(OUTPUT / "briefing_clip.png")


if __name__ == "__main__":
    paper()
    clip()
    desk()
