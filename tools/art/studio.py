"""Blender-studio: camera, licht, materialen en bouwstenen voor alle sprites.

Maten in de modellen zijn in cellen, tenzij anders vermeld. Spelas x wijst op het
scherm naar rechtsonder, y naar linksonder. Blender is rechtshandig, dus daar is
y omgekeerd; de functie P() regelt dat.
"""
import math
import random

import bpy  # moet vóór bmesh en mathutils geladen worden
import bmesh
from mathutils import Matrix, Vector

PIXELS_PER_CELL = 64 * math.sqrt(2)  # schermbreedte van één celzijde
ELEVATION = math.radians(30)
RIGHT = Vector((1, 1, 0)).normalized()
BACK = Vector((math.cos(ELEVATION), -math.cos(ELEVATION), 0)) / math.sqrt(2)
TO_CAMERA = BACK + Vector((0, 0, math.sin(ELEVATION)))
UP = TO_CAMERA.cross(RIGHT).normalized()


def P(x, y, z=0.0) -> Vector:
    return Vector((x, -y, z))


# --- Scène -----------------------------------------------------------------


def reset(samples=48) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 4
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"

    world = bpy.data.worlds.new("world")
    scene.world = world
    world.use_nodes = True
    sky = world.node_tree.nodes["Background"]
    sky.inputs[0].default_value = (0.55, 0.68, 0.9, 1)
    sky.inputs[1].default_value = 0.5

    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 3.6
    sun.color = (1.0, 0.92, 0.78)
    sun.angle = math.radians(2.5)
    lamp = bpy.data.objects.new("sun", sun)
    source = -RIGHT * 0.85 + BACK * 0.42 + Vector((0, 0, 0.95))
    lamp.rotation_euler = source.to_track_quat("Z", "Y").to_euler()
    scene.collection.objects.link(lamp)

    camera = bpy.data.cameras.new("camera")
    camera.type = "ORTHO"
    camera.clip_end = 200
    rig = bpy.data.objects.new("camera", camera)
    scene.collection.objects.link(rig)
    scene.camera = rig


def frame(size, anchor, scale=2) -> None:
    """Anchor is de pixel waar de wereldoorsprong ligt, bij schaal 1."""
    scene = bpy.context.scene
    scene.render.resolution_x = size[0] * scale
    scene.render.resolution_y = size[1] * scale
    rig = scene.camera
    rig.data.ortho_scale = max(size) / PIXELS_PER_CELL
    dx = (size[0] / 2 - anchor[0]) / PIXELS_PER_CELL
    dy = (anchor[1] - size[1] / 2) / PIXELS_PER_CELL
    rig.matrix_world = Matrix.Translation(RIGHT * dx + UP * dy + TO_CAMERA * 40) @ Matrix(
        (RIGHT, UP, TO_CAMERA)
    ).transposed().to_4x4()


def render(path) -> None:
    bpy.context.scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def night(lit=("lit",), panes=("pane",)):
    """Alleen het eigen licht van een gebouw blijft over, om bij het beeld op te tellen."""
    scene = bpy.context.scene
    bpy.data.lights["sun"].energy = 0
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0
    for names, color, strength in ((lit, (1.0, 0.62, 0.24, 1), 7.0), (panes, (1.0, 0.66, 0.32, 1), 1.1)):
        for mat in (bpy.data.materials.get(name) for name in names):
            if mat is None:
                continue
            shader = mat.node_tree.nodes["Principled BSDF"]
            for socket in ("Base Color", "Emission Color"):
                for link in list(shader.inputs[socket].links):
                    mat.node_tree.links.remove(link)
                shader.inputs[socket].default_value = color
            shader.inputs["Emission Strength"].default_value = strength


def add_ground(is_catcher=True):
    mesh = bpy.data.meshes.new("ground")
    s = 30
    mesh.from_pydata([(-s, -s, 0), (s, -s, 0), (s, s, 0), (-s, s, 0)], [], [(0, 1, 2, 3)])
    ground = bpy.data.objects.new("ground", mesh)
    bpy.context.scene.collection.objects.link(ground)
    ground.is_shadow_catcher = is_catcher
    return ground


def ground_light():
    """Licht voor gebouwen: minder hemellicht en een onzichtbare bodem, zodat muren
    naar de grond toe en onder de dakrand vanzelf donkerder worden."""
    sky(0.35)
    bpy.data.lights["sun"].energy = 3.9
    ground = add_ground(False)
    ground.name = "bodem"
    ground.visible_camera = False
    # Iets lager en zonder eigen schaduw: wat net onder de grond steekt, zoals de
    # vloer van een kuil of de rand van een wal, wordt anders zwart.
    ground.location.z = -0.06
    ground.visible_shadow = False
    ground.data.materials.append(material("bodem", (84, 82, 50), dirt=0, bump=0))
    return ground


def remove(obj):
    bpy.data.objects.remove(obj)


def sky(strength):
    bpy.context.scene.world.node_tree.nodes["Background"].inputs[1].default_value = strength


def sky_only():
    bpy.data.lights["sun"].energy = 0


# --- Materialen --------------------------------------------------------------


def srgb(color):
    def convert(c):
        c /= 255
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    return (*(convert(c) for c in color), 1)


def material(
    name, color, second=None, roughness=0.8, metallic=0.0, scale=6.0, contrast=0.5,
    dirt=0.6, dirt_color=(74, 60, 42), wear=0.0, bump=0.15, bump_scale=30.0, emission=0.0,
    chips=0.0, chip_color=None, chip_size=0.006, streaks=0.0, streak_scale=5.0, dust=0.0, mud=None,
):
    """Verf met vlekken, vuil in hoeken, afgesleten randen en fijn reliëf.

    Voor militair materieel komt daar slijtage bij: chips zijn kale randen (chip_size
    in cellen), streaks verticale vuil- en roestsporen, dust stof op vlakke delen en
    mud (hoogte, sterkte) opgespatte modder tot die hoogte in het model.
    """
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    coords = nodes.new("ShaderNodeTexCoord").outputs["Object"]

    def noise(size, detail=5):
        node = nodes.new("ShaderNodeTexNoise")
        node.inputs["Scale"].default_value = size
        node.inputs["Detail"].default_value = detail
        links.new(coords, node.inputs["Vector"])
        return node.outputs["Fac"]

    def ramp(value, low, high):
        node = nodes.new("ShaderNodeMapRange")
        node.inputs["From Min"].default_value = low
        node.inputs["From Max"].default_value = high
        links.new(value, node.inputs["Value"])
        return node.outputs["Result"]

    def mix(factor, a, b, strength=1.0):
        node = nodes.new("ShaderNodeMix")
        node.data_type = "RGBA"
        if strength != 1.0:
            gain = nodes.new("ShaderNodeMath")
            gain.operation = "MULTIPLY"
            gain.inputs[1].default_value = strength
            links.new(factor, gain.inputs[0])
            factor = gain.outputs[0]
        links.new(factor, node.inputs["Factor"])
        for socket, value in ((node.inputs["A"], a), (node.inputs["B"], b)):
            if isinstance(value, tuple):
                socket.default_value = value
            else:
                links.new(value, socket)
        return node.outputs["Result"]

    def times(a, b):
        node = nodes.new("ShaderNodeMath")
        node.operation = "MULTIPLY"
        links.new(a, node.inputs[0])
        links.new(b, node.inputs[1])
        return node.outputs[0]

    base = srgb(color)
    other = srgb(second) if second else tuple(c * 0.62 for c in base[:3]) + (1,)
    half = 0.5 - 0.45 * contrast
    paint = mix(ramp(noise(scale), 0.5 - max(half, 0.02) * 0.5, 0.5 + max(half, 0.02) * 0.5),
                base, other, 1.0 if second else 0.45)
    if wear > 0:
        edge = nodes.new("ShaderNodeNewGeometry").outputs["Pointiness"]
        paint = mix(ramp(edge, 0.52, 0.6), paint, tuple(min(1, c * 2.4 + 0.05) for c in base[:3]) + (1,), wear)
    if dust > 0 or streaks > 0:
        normal = nodes.new("ShaderNodeSeparateXYZ")
        links.new(nodes.new("ShaderNodeNewGeometry").outputs["Normal"], normal.inputs[0])
        flat = ramp(normal.outputs["Z"], 0.35, 0.95)
    if streaks > 0:
        stretch = nodes.new("ShaderNodeMapping")
        stretch.inputs["Scale"].default_value = (streak_scale, streak_scale, streak_scale * 0.09)
        links.new(coords, stretch.inputs["Vector"])
        lines = nodes.new("ShaderNodeTexNoise")
        lines.inputs["Scale"].default_value = 1.6
        lines.inputs["Detail"].default_value = 4
        links.new(stretch.outputs[0], lines.inputs["Vector"])
        paint = mix(times(ramp(lines.outputs["Fac"], 0.52, 0.68), ramp(normal.outputs["Z"], 0.5, 0.1)),
                    paint, tuple(c * 0.34 for c in base[:3]) + (1,), streaks)
    if dust > 0:
        paint = mix(times(flat, ramp(noise(scale * 1.7), 0.3, 0.62)), paint, srgb((170, 152, 116)), dust)
    if chips > 0:
        # Kale randen: waar de afgeronde normaal afwijkt van de echte.
        soft, real = nodes.new("ShaderNodeBevel"), nodes.new("ShaderNodeNewGeometry")
        soft.samples = 4
        soft.inputs["Radius"].default_value = chip_size
        dot = nodes.new("ShaderNodeVectorMath")
        dot.operation = "DOT_PRODUCT"
        links.new(soft.outputs[0], dot.inputs[0])
        links.new(real.outputs["Normal"], dot.inputs[1])
        edge = ramp(dot.outputs["Value"], 0.985, 0.86)
        bare = srgb(chip_color) if chip_color else tuple(min(1, c * 2.6 + 0.06) for c in base[:3]) + (1,)
        paint = mix(times(edge, ramp(noise(scale * 5), 0.36, 0.56)), paint, bare, chips)
    if mud:
        height = nodes.new("ShaderNodeSeparateXYZ")
        links.new(coords, height.inputs[0])
        splash = nodes.new("ShaderNodeMath")
        splash.operation = "MULTIPLY_ADD"
        links.new(noise(scale * 3), splash.inputs[0])
        splash.inputs[1].default_value = mud[0] * 0.9
        links.new(height.outputs["Z"], splash.inputs[2])
        paint = mix(ramp(splash.outputs[0], mud[0] * 1.45, mud[0] * 0.95), paint, srgb((122, 98, 66)), mud[1])
    if dirt > 0:
        ao = nodes.new("ShaderNodeAmbientOcclusion")
        ao.inputs["Distance"].default_value = 0.12
        ao.samples = 6
        paint = mix(ramp(ao.outputs["AO"], 0.95, 0.35), paint, srgb(dirt_color), dirt)
    links.new(paint, shader.inputs["Base Color"])
    if emission:
        links.new(paint, shader.inputs["Emission Color"])
        shader.inputs["Emission Strength"].default_value = emission
    if bump:
        node = nodes.new("ShaderNodeBump")
        node.inputs["Strength"].default_value = bump
        node.inputs["Distance"].default_value = 0.02
        links.new(noise(bump_scale, 3), node.inputs["Height"])
        links.new(node.outputs["Normal"], shader.inputs["Normal"])
    return mat


# --- Bouwstenen ----------------------------------------------------------------


class Kit:
    """Verzamelt onderdelen onder één draaipunt, met een eigen schaal."""

    def __init__(self, name="kit", scale=1.0):
        self.root = bpy.data.objects.new(name, None)
        bpy.context.scene.collection.objects.link(self.root)
        self.root.scale = (scale, scale, scale)
        self.objects = []

    def add(self, mesh, mat, bevel=0.0, smooth=False, subdivide=0):
        obj = bpy.data.objects.new(mesh.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = self.root
        mesh.materials.append(mat)
        if smooth:
            mesh.shade_smooth()
        if bevel:
            mod = obj.modifiers.new("bevel", "BEVEL")
            mod.width, mod.segments, mod.limit_method = bevel, 2, "ANGLE"
        if subdivide:
            mod = obj.modifiers.new("subdivide", "SUBSURF")
            mod.levels = mod.render_levels = subdivide
        self.objects.append(obj)
        return obj

    def poly(self, points, faces, mat, **options):
        mesh = bpy.data.meshes.new("poly")
        mesh.from_pydata([P(*p) for p in points], [], faces)
        work = bmesh.new()
        work.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(work, faces=work.faces)
        work.to_mesh(mesh)
        work.free()
        return self.add(mesh, mat, **options)

    def loft(self, rings, mat, **options):
        """Verbindt ringen met evenveel punten en sluit de uiteinden."""
        n = len(rings[0])
        points = [p for ring in rings for p in ring]
        faces = [tuple(range(n)), tuple(range(len(points) - n, len(points)))]
        for r in range(len(rings) - 1):
            for i in range(n):
                j = (i + 1) % n
                faces.append((r * n + i, r * n + j, r * n + n + j, r * n + n + i))
        return self.poly(points, faces, mat, **options)

    def box(self, x0, x1, y0, y1, z0, z1, mat, bevel=0.01, **options):
        ring = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
        return self.loft([[(x, y, z) for x, y in ring] for z in (z0, z1)], mat, bevel=bevel, **options)

    def profile(self, outline, y0, y1, mat, **options):
        """Zijaanzicht (x, z), uitgerekt van y0 tot y1."""
        return self.loft([[(x, y, z) for x, z in outline] for y in (y0, y1)], mat, **options)

    def tube(self, start, end, r0, r1, mat, sides=20, bevel=0.0, smooth=True):
        a, b = Vector(start), Vector(end)
        axis = (b - a).normalized()
        u = axis.cross(Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((1, 0, 0))).normalized()
        v = axis.cross(u)
        rings = [
            [tuple(c + (u * math.cos(t) + v * math.sin(t)) * r)
             for t in (2 * math.pi * i / sides for i in range(sides))]
            for c, r in ((a, r0), (b, r1))
        ]
        obj = self.loft(rings, mat, bevel=bevel)
        if smooth:
            for face in obj.data.polygons:
                face.use_smooth = len(face.vertices) == 4
        return obj

    def ball(self, center, radius, mat, squash=1.0, detail=3):
        mesh = bpy.data.meshes.new("ball")
        work = bmesh.new()
        bmesh.ops.create_icosphere(work, subdivisions=detail, radius=1)
        rx, ry = radius if isinstance(radius, tuple) else (radius, radius)
        matrix = Matrix.Translation(P(*center)) @ Matrix.Diagonal((rx, ry, min(rx, ry) * squash, 1))
        bmesh.ops.transform(work, matrix=matrix, verts=work.verts)
        work.to_mesh(mesh)
        work.free()
        return self.add(mesh, mat, smooth=True)

    def leaves(self, blobs, count, size, mats, seed=1, flat=0.0):
        """Losse blaadjes op het oppervlak van bollen (x, y, z, straal)."""
        rng = random.Random(seed)
        total = sum(b[3] ** 2 for b in blobs)
        parts = [([], []) for _ in mats]
        for x, y, z, r in blobs:
            for _ in range(int(count * r * r / total)):
                d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1) + 0.25)).normalized()
                c = P(x, y, z) + d * r * rng.uniform(0.8, 1.06)
                if c.z < 0.01:
                    continue
                n = (d + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.4, 1))) * 0.75).normalized()
                u = n.orthogonal().normalized()
                u.rotate(Matrix.Rotation(rng.uniform(0, 6.3), 3, n))
                v = n.cross(u)
                s = size * rng.uniform(0.6, 1.3)
                points, faces = parts[rng.randrange(len(mats))]
                k = len(points)
                points += [c - u * s, c - v * s * 0.6, c + u * s, c + v * s * 0.6]
                faces.append((k, k + 1, k + 2, k + 3))
        for (points, faces), mat in zip(parts, mats):
            mesh = bpy.data.meshes.new("leaves")
            mesh.from_pydata(points, [], faces)
            self.add(mesh, mat)
