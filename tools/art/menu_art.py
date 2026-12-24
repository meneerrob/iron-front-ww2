#!/usr/bin/env python3
"""Rendert het achtergrondbeeld van het startmenu. Vereist: pip install bpy pillow numpy

Gebruik: menu_art.py [breedte] [samples]
"""
import math
import random
import sys
from pathlib import Path

import bpy
from PIL import Image
from mathutils import Vector, noise

import scenery, soldiers, studio, vehicles
from studio import P

OUTPUT = Path(__file__).resolve().parents[2] / "assets/sprites/menu_background.jpg"
WIDTH = int(sys.argv[1]) if len(sys.argv) > 1 else 1920
SAMPLES = int(sys.argv[2]) if len(sys.argv) > 2 else 96


def height(x, y):
    n = noise.noise(Vector((x * 0.35, y * 0.35, 0))) * 0.16 + noise.noise(Vector((x * 2.2, y * 2.2, 3))) * 0.03
    # Vlak rond de voertuigen, heuvels in de verte.
    far = max(0.0, (-x - 9) / 14)
    return n * min(1.0, 0.25 + max(0, abs(x) - 3) * 0.2) + far * far * 1.6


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
    tank(vehicles.sherman_hull, vehicles.sherman_turret, 0.0, -0.45, 52, 60)
    tank(vehicles.sherman_hull, vehicles.sherman_turret, -1.9, -1.75, 40, 30)
    tank(vehicles.stuart_hull, vehicles.stuart_turret, -3.8, -2.9, 34, 24)
    place(vehicles.truck(), -5.4, -0.6, 12)
    for x, y, step, gun in ((-2.1, 0.1, 0.1, "rifle"), (-2.6, 0.6, 0.55, "bazooka"), (-2.9, -0.2, 0.3, "rifle"),
                            (-3.6, 0.9, 0.8, "rifle"), (-3.9, 0.1, 0.45, "rifle")):
        place(soldiers.soldier("us", gun, step), x, y, 14)
    rng = random.Random(6)
    for i in range(15):
        x, y = -rng.uniform(8, 17), rng.uniform(-10, 11)
        place(scenery.pine(20 + i) if i % 3 else scenery.tree(20 + i), x, y)
    place(scenery.house(), -9.5, 3.6, 8)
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

    raw = Path("/tmp/menu_background.png")
    studio.render(raw)
    Image.open(raw).convert("RGB").save(OUTPUT, quality=90)


if __name__ == "__main__":
    main()
