"""Portretten voor de radioberichten: eigen, verzonnen personages."""
import math

import bpy
from mathutils import Matrix, Vector

import studio
from studio import Kit, material


def ring(cx, cy, z, rx, ry, n=28):
    return [(cx + rx * math.cos(2 * math.pi * i / n), cy + ry * math.sin(2 * math.pi * i / n), z) for i in range(n)]


def bust(who):
    """Hoofd en schouders, kijkend langs x. Ongeveer 1 eenheid hoog."""
    k = Kit("bust")
    skin = material("p_skin", (204, 152, 118) if who == "captain" else (190, 134, 100), (188, 134, 102), scale=5, contrast=0.8, dirt=0.35, bump=0.12, bump_scale=60, roughness=0.6)
    lips = material("p_lips", (164, 104, 88), dirt=0.2, bump=0)
    dark = material("p_dark", (36, 30, 28), dirt=0, bump=0, roughness=0.3)
    white = material("p_white", (226, 222, 212), dirt=0, bump=0, roughness=0.3)
    hair = material("p_hair", (112, 104, 96) if who == "captain" else (70, 48, 34), scale=30, bump=1.0, bump_scale=60, dirt=0.3)
    cloth = material("p_cloth", (112, 104, 74) if who == "captain" else (128, 116, 80), (92, 86, 60), scale=8, roughness=0.95, dirt=0.6, bump=0.5, bump_scale=90)
    shirt = material("p_shirt", (168, 154, 114), scale=9, roughness=0.95, dirt=0.4, bump=0.4, bump_scale=90)
    metal = material("p_metal", (206, 200, 180), metallic=0.8, roughness=0.3, dirt=0.3)
    # Schouders, jas en nek.
    k.loft([ring(-0.03, 0, z, rx, ry) for z, rx, ry in ((-0.72, 0.27, 0.6), (-0.4, 0.27, 0.6), (-0.27, 0.23, 0.5), (-0.17, 0.15, 0.24), (-0.13, 0.13, 0.17))], cloth, smooth=True)
    k.tube((-0.02, 0, -0.25), (0.02, 0, 0.12), 0.135, 0.125, skin, 24)
    for s in (-1, 1):
        k.loft([[(0.12, s * 0.02, -0.34), (0.05, s * 0.2, -0.1), (-0.06, s * 0.21, -0.08)],
                [(0.27, s * 0.02, -0.4), (0.19, s * 0.24, -0.2), (0.0, s * 0.27, -0.13)]], cloth)
        k.loft([[(0.2, s * 0.01, -0.4), (0.13, s * 0.13, -0.13)], [(0.24, s * 0.01, -0.42), (0.2, s * 0.17, -0.2)]], shirt)
    for part in k.objects:
        part.location.z += 0.1
    # Hoofd.
    k.loft([ring(cx, 0, z, rx, ry) for z, cx, rx, ry in (
        (0.02, 0.09, 0.06, 0.07), (0.05, 0.075, 0.125, 0.115), (0.13, 0.05, 0.175, 0.155), (0.24, 0.03, 0.195, 0.178), (0.36, 0.015, 0.205, 0.186),
        (0.47, 0.0, 0.2, 0.182), (0.56, -0.02, 0.16, 0.15), (0.62, -0.03, 0.06, 0.06))], skin, smooth=True)
    k.loft([ring(0.225, 0, 0.36, 0.022, 0.024, 12), ring(0.25, 0, 0.27, 0.036, 0.034, 12), ring(0.232, 0, 0.225, 0.034, 0.042, 12), ring(0.2, 0, 0.21, 0.02, 0.03, 12)], skin, smooth=True)
    for s in (-1, 1):
        k.ball((0.0, s * 0.19, 0.29), (0.045, 0.022), skin, 1.6, 3)
        k.ball((0.186, s * 0.077, 0.335), (0.022, 0.034), white, 0.62, 3)
        k.ball((0.2, s * 0.075, 0.334), (0.012, 0.013), dark, 1.0, 2)
        k.loft([[(0.2, s * 0.035, 0.352), (0.19, s * 0.12, 0.35)], [(0.217, s * 0.035, 0.362), (0.203, s * 0.12, 0.36)], [(0.2, s * 0.035, 0.372), (0.19, s * 0.12, 0.368)]], skin)
        k.tube((0.222, s * 0.035, 0.388), (0.196, s * 0.125, 0.4), 0.014, 0.01, hair, 8)
        k.loft([ring(-0.045, s * 0.165, z, 0.085, 0.03, 12) for z in (0.28, 0.4)], hair)
    k.tube((0.212, -0.058, 0.145), (0.212, 0.058, 0.145), 0.013, 0.013, lips, 8)
    if who == "captain":
        # Snor en officierspet.
        for s in (-1, 1):
            k.tube((0.234, 0, 0.187), (0.205, s * 0.085, 0.165), 0.02, 0.011, hair, 8)
        k.loft([ring(-0.02, 0, z, rx, ry) for z, rx, ry in ((0.42, 0.226, 0.206), (0.51, 0.232, 0.212))], material("p_band", (84, 76, 52), dirt=0.4), smooth=False)
        k.loft([ring(cx, 0, z, rx, ry) for z, cx, rx, ry in ((0.5, -0.02, 0.23, 0.21), (0.57, -0.02, 0.31, 0.3), (0.62, -0.03, 0.3, 0.29), (0.65, -0.05, 0.12, 0.12))], cloth, smooth=True)
        visor = material("p_visor", (58, 38, 28), roughness=0.25, dirt=0.2, bump=0)
        n = 14
        inner = [(-0.02 + 0.228 * math.cos(t), 0.208 * math.sin(t), 0.43) for t in (math.radians(-62 + 124 * i / (n - 1)) for i in range(n))]
        outer = [(-0.02 + 0.35 * math.cos(t), 0.235 * math.sin(t), 0.385) for t in (math.radians(-62 + 124 * i / (n - 1)) for i in range(n))]
        k.poly(inner + outer, [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], visor)
        k.tube((0.2, 0, 0.55), (0.29, 0, 0.555), 0.038, 0.034, metal, 14)
        for s in (-1, 1):
            k.box(-0.05, 0.03, s * 0.36 - 0.045, s * 0.36 + 0.045, -0.24, -0.222, metal, bevel=0.004)
    else:
        # Helm met net, kinband en stoppels.
        helmet = material("p_helmet", (92, 96, 58), (74, 78, 46), scale=22, contrast=0.2, dirt=0.6, bump=1.0, bump_scale=70)
        k.loft([ring(cx, 0, z, rx, ry) for z, cx, rx, ry in ((0.405, 0.015, 0.315, 0.272), (0.43, 0.005, 0.292, 0.258), (0.54, -0.01, 0.27, 0.24), (0.64, -0.02, 0.2, 0.18), (0.685, -0.03, 0.08, 0.08))], helmet, smooth=True)
        strap = material("p_strap", (112, 98, 64), dirt=0.4)
        for s in (-1, 1):
            k.tube((0.05, s * 0.2, 0.42), (0.1, s * 0.145, 0.08), 0.011, 0.011, strap, 6)
            k.tube((0.1, s * 0.145, 0.08), (0.14, 0, 0.015), 0.011, 0.011, strap, 6)
        k.loft([ring(0.078, 0, z, rx, ry) for z, rx, ry in ((0.045, 0.118, 0.11), (0.1, 0.158, 0.143), (0.135, 0.158, 0.15))], material("p_stubble", (150, 108, 84), (130, 92, 72), scale=60, contrast=0.1, dirt=0.4), smooth=True)
    return k


def draw(who, path, size=256):
    studio.reset(96)
    bust(who)
    scene = bpy.context.scene
    scene.render.film_transparent = False
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.06, 0.035, 1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = 1.4
    for lamp in [o for o in scene.objects if o.type == "LIGHT"]:
        lamp.rotation_euler = Vector((0.75, 0.75, 0.55)).to_track_quat("Z", "Y").to_euler()
        lamp.data.energy = 3.2
    camera = scene.camera
    camera.data.type = "PERSP"
    camera.data.lens = 75
    turn = math.radians(24 if who == "captain" else -20)
    at = Vector((0.02, 0, 0.24))
    direction = Vector((math.cos(turn), math.sin(turn), 0.06)).normalized()
    right = Vector((0, 0, 1)).cross(direction).normalized()
    up = direction.cross(right)
    camera.matrix_world = Matrix.Translation(at + direction * 2.35) @ Matrix((right, up, direction)).transposed().to_4x4()
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.render.image_settings.color_mode = "RGB"
    studio.render(path)
