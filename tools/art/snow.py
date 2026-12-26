"""Winter: legt sneeuw op alles wat naar boven wijst en haalt het blad van de bomen.

De modellen zelf blijven gelijk. Daardoor hebben de besneeuwde afbeeldingen dezelfde maat
en hetzelfde anker als de gewone, en kan het spel ze los verwisselen (zie Season).
"""
import math
import random

import bpy
from mathutils import Matrix, Vector

import trees
from studio import P, material, srgb

SNOW = (236, 241, 250)
SHADE = (196, 210, 234)
# Naaldbomen houden hun naalden; deze soorten verliezen hun blad.
EVERGREEN = ("spruce", "pine", "ivy", "gorse")
# Licht en gloeiend materiaal, zoals ruiten, blijft vrij van sneeuw.
WARM = ("lit", "pane", "glass", "fire", "ember")


# Bloesem en vruchten horen niet bij de winter; daar ligt een plukje sneeuw.
SUMMER = ("blossom", "apple_red", "husk")


def cover(amount=1.0):
    """Mengt sneeuw door elk materiaal in de scène, naar de stand van het vlak."""
    for mat in list(bpy.data.materials):
        if mat.use_nodes and not mat.name.startswith(WARM) and mat.name not in ("bodem", "sneeuw"):
            _cover(mat, amount)


def _cover(mat, amount):
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    output = next((node for node in nodes if node.type == "OUTPUT_MATERIAL"), None)
    if output is None or not output.inputs["Surface"].links:
        return
    below = output.inputs["Surface"].links[0].from_socket
    place = nodes.new("ShaderNodeNewGeometry")
    split = nodes.new("ShaderNodeSeparateXYZ")
    links.new(place.outputs["True Normal"], split.inputs[0])
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 7.0
    noise.inputs["Detail"].default_value = 6
    links.new(place.outputs["Position"], noise.inputs["Vector"])
    # Steile vlakken houden alleen hier en daar een veeg vast.
    ragged = nodes.new("ShaderNodeMath")
    ragged.operation = "MULTIPLY_ADD"
    ragged.inputs[1].default_value = 0.9
    links.new(noise.outputs["Fac"], ragged.inputs[0])
    links.new(split.outputs["Z"], ragged.inputs[2])
    edge = nodes.new("ShaderNodeMapRange")
    edge.inputs["From Min"].default_value = 0.98 - 0.12 * amount
    edge.inputs["From Max"].default_value = 1.12 - 0.12 * amount
    links.new(ragged.outputs[0], edge.inputs["Value"])
    # Onder een dak of in een open hangar valt geen sneeuw.
    open_sky = nodes.new("ShaderNodeAmbientOcclusion")
    open_sky.inputs["Distance"].default_value = 1.6
    open_sky.samples = 4
    shelter = nodes.new("ShaderNodeMapRange")
    shelter.inputs["From Min"].default_value = 0.3
    shelter.inputs["From Max"].default_value = 0.5
    links.new(open_sky.outputs["AO"], shelter.inputs["Value"])
    laid = nodes.new("ShaderNodeMath")
    laid.operation = "MULTIPLY"
    links.new(edge.outputs["Result"], laid.inputs[0])
    links.new(shelter.outputs["Result"], laid.inputs[1])
    if mat.name == "settled_soil":
        # Ligt onder de rand van een betonvloer, maar niet onder een dak.
        links.new(edge.outputs["Result"], laid.inputs[1])
    snow = nodes.new("ShaderNodeBsdfPrincipled")
    tint = nodes.new("ShaderNodeMix")
    tint.data_type = "RGBA"
    tint.inputs["A"].default_value = srgb(SHADE)
    tint.inputs["B"].default_value = srgb(SNOW)
    links.new(noise.outputs["Fac"], tint.inputs["Factor"])
    links.new(tint.outputs["Result"], snow.inputs["Base Color"])
    snow.inputs["Roughness"].default_value = 0.75
    relief = nodes.new("ShaderNodeBump")
    relief.inputs["Strength"].default_value = 0.35
    relief.inputs["Distance"].default_value = 0.03
    links.new(noise.outputs["Fac"], relief.inputs["Height"])
    links.new(relief.outputs["Normal"], snow.inputs["Normal"])
    mix = nodes.new("ShaderNodeMixShader")
    links.new(laid.outputs[0], mix.inputs[0])
    if mat.name.startswith(SUMMER):
        links.remove(mix.inputs[0].links[0])
        mix.inputs[0].default_value = 1.0
    links.new(below, mix.inputs[1])
    links.new(snow.outputs[0], mix.inputs[2])
    links.new(mix.outputs[0], output.inputs["Surface"])


def bare_trees():
    """Vervangt het blad van loofbomen en struiken door kale twijgen."""
    leafy = trees.crown

    def crown(k, kind, lumps, seed, count, size, inner=0.72):
        if kind in EVERGREEN:
            return leafy(k, kind, lumps, seed, count, size, inner)
        return twigs(k, lumps, seed, count)

    return crown


def twigs(k, lumps, seed, count):
    rng = random.Random(seed)
    mats = [material(f"twig_{i}", color, dirt=0, bump=0) for i, color in enumerate(((92, 76, 62), (70, 58, 50), (112, 94, 78)))]
    parts = [([], []) for _ in mats]
    blobs, total = [], sum(r * r for *_, r in lumps)
    weight = [r * r for *_, r in lumps]
    root = sum((P(x, y, z * 0.55) * w for (x, y, z, _), w in zip(lumps, weight)), Vector()) / total
    for x, y, z, r in lumps:
        middle = P(x, y, z)
        for i in range(14):
            d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0.2, 0.8))).normalized() * r * rng.uniform(0.4, 1)
            blobs.append((x + d.x, y - d.y, z + d.z, r * 0.3))
        for _ in range(int(count * 0.16 * r * r / total)):
            spot = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
            start = middle + spot * r * rng.uniform(0.0, 0.85)
            # Takken waaieren uit vanaf de stam en buigen omhoog.
            out = (start - root).normalized()
            if start.z < 0.02:
                continue
            along = (out + Vector((rng.gauss(0, 0.42), rng.gauss(0, 0.42), rng.uniform(-0.1, 0.5)))).normalized()
            end = start + along * r * rng.uniform(0.35, 1.0)
            side = along.orthogonal().normalized()
            side.rotate(Matrix.Rotation(rng.uniform(0, math.tau), 3, along))
            wide = side * rng.uniform(0.0025, 0.006)
            points, faces = parts[rng.randrange(len(mats))]
            n = len(points)
            points += [start - wide, start + wide, end + wide * 0.3, end - wide * 0.3]
            faces.append((n, n + 1, n + 2, n + 3))
    for (points, faces), mat in zip(parts, mats):
        mesh = bpy.data.meshes.new("twigs")
        mesh.from_pydata(points, [], faces)
        k.add(mesh, mat)
    return blobs
