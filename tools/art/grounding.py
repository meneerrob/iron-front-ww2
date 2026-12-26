"""Laat gebouwen uit de grond komen in plaats van op een plaat te staan.

Vlakke ondergrond in een model (beton, aarde, stoep) krijgt een grillige rand die uitdooft,
en tegen de voet van de muren komen opgewaaide aarde, stenen en gras. Alles blijft binnen
de voetafdruk, dus maten en ankers veranderen niet.
"""
import math
import random

from studio import material

# Materiaal van vlakke ondergrond, met hoe ver de rand naar binnen ligt en hoe zacht hij is.
GROUND = {"field_concrete": (0.17, 0.05), "concrete": (0.17, 0.05), "earth": (0.07, 0.17), "yard": (0.08, 0.08)}
FLAT = 0.05


def bounds(obj):
    """Grenzen in cellen: x0, x1, y0, y1, z0, z1. In Blender loopt y de andere kant op."""
    xs, ys, zs = zip(*(obj.matrix_basis @ v.co for v in obj.data.vertices))
    return min(xs), max(xs), -max(ys), -min(ys), min(zs), max(zs)


def name_of(obj):
    return obj.data.materials[0].name if obj.data.materials else ""


def is_round(obj, b):
    """Een molen of duiventil heeft geen hoek waar de camera naar kijkt."""
    corner = min(math.hypot(b[1] - (obj.matrix_basis @ v.co).x, b[3] + (obj.matrix_basis @ v.co).y) for v in obj.data.vertices)
    return corner > 0.12


def settle(kit, footprint):
    """Na het bouwen en vóór de sneeuw."""
    rng = random.Random(int(footprint[0] * 7 + footprint[1]))
    boxes = [(obj, name_of(obj), bounds(obj)) for obj in kit.objects if obj.type == "MESH" and len(obj.data.vertices)]
    grounds = [(obj, name, b) for obj, name, b in boxes if name in GROUND and b[5] <= FLAT and b[4] <= 0.01 and b[1] - b[0] > 0.4 and b[3] - b[2] > 0.08]
    walls = [(*b[:4], is_round(obj, b)) for obj, name, b in boxes if name not in GROUND and b[4] <= 0.02 and b[5] >= 0.06 and min(b[1] - b[0], b[3] - b[2]) > 0.7]
    if not grounds or max((b[1] - b[0]) * (b[3] - b[2]) for _, _, b in grounds) < 0.6 * footprint[0] * footprint[1]:
        footing(kit, walls, footprint, rng)
    for obj, name, b in grounds:
        obj["edge"] = [*b[:4], *GROUND[name]]
        # Een ronde plek heeft veel punten, een plaat maar acht.
        obj["is_round"] = len(obj.data.vertices) > 30
        # Beton ligt in een rand van aarde.
        if "concrete" in name and (b[1] - b[0]) * (b[3] - b[2]) > 2:
            earth = kit.box(0.02, footprint[0] - 0.02, 0.02, footprint[1] - 0.02, b[5] - 0.012, b[5] - 0.008, soil(), bevel=0)
            earth["edge"] = [0.02, footprint[0] - 0.02, 0.02, footprint[1] - 0.02, 0.05, 0.14]
            for other, kind, c in boxes:
                if kind in ("crack", "oil") and c[5] < 0.06:
                    other["edge"] = obj["edge"]


def soil():
    return material("settled_soil", (118, 100, 70), (90, 75, 50), scale=6, contrast=0.8, bump=0.9, bump_scale=18)


def footing(kit, walls, footprint, rng):
    """Aarde, stenen en gras langs de twee gevels die naar de camera wijzen."""
    w, h = footprint
    spots = []
    for x0, x1, y0, y1, round_wall in walls:
        if round_wall:
            rx, ry = (x1 - x0) / 2, (y1 - y0) / 2
            for i in range(18):
                turn = -0.9 + i * 0.2
                spots.append((x0 + rx + rx * math.cos(turn), y0 + ry + ry * math.sin(turn), int(turn < 0.78)))
            continue
        line = [(x0 + 0.13 * i, y1, 0) for i in range(int((x1 - x0) / 0.13) + 1)]
        line += [(x1, y0 + 0.13 * i, 1) for i in range(int((y1 - y0) / 0.13) + 1)]
        for x, y, side in line:
            inside = any(a + 0.03 < x + 0.04 * side < b - 0.03 and c + 0.03 < y + 0.04 * (1 - side) < d - 0.03 for a, b, c, d, _ in walls)
            if not inside:
                spots.append((x, y, side))
    blades = ([], [])
    for x, y, side in spots:
        size = rng.uniform(0.05, 0.1)
        px, py = min(w - 0.04, x + rng.uniform(-0.02, 0.03)), min(h - 0.04, y + rng.uniform(-0.02, 0.03))
        if rng.random() < 0.8:
            kit.ball((px, py, 0), (size * (0.8 if side else 1.5), size * (1.5 if side else 0.8)), soil(), rng.uniform(0.25, 0.45), 2)
        if rng.random() < 0.55:
            for _ in range(rng.randint(8, 18)):
                turn, lean = rng.uniform(0, 6.3), rng.uniform(0.01, 0.04)
                gx = min(w, px + abs(rng.gauss(0.04, 0.035)) * (1 if side else rng.choice((-1, 1))))
                gy = min(h, py + abs(rng.gauss(0.04, 0.035)) * (rng.choice((-1, 1)) if side else 1))
                add_blade(blades, gx, gy, turn, lean, rng.uniform(0.04, 0.11))
    if blades[0]:
        kit.poly(*blades, material("settled_grass", (92, 106, 46), (70, 86, 36), scale=20, dirt=0, bump=0), bevel=0)


def add_blade(blades, x, y, turn, lean, height):
    points, faces = blades
    dx, dy, n = 0.007 * math.cos(turn), 0.007 * math.sin(turn), len(points)
    points += [(x - dx, y - dy, 0), (x + dx, y + dy, 0), (x + lean * math.cos(turn * 3), y + lean * math.sin(turn * 3), height)]
    faces.append((n, n + 1, n + 2))


def soften(kit):
    """Als laatste, ook na de sneeuw: maakt de rand van de ondergrond doorzichtig."""
    made = {}
    for obj in kit.objects:
        if "edge" not in obj:
            continue
        key = (obj.data.materials[0].name, *obj["edge"], bool(obj.get("is_round")))
        if key not in made:
            made[key] = obj.data.materials[0].copy()
            fade(made[key], *obj["edge"], key[-1])
        obj.data.materials[0] = made[key]


def fade(mat, x0, x1, y0, y1, inset, width, is_round=False):
    nodes, links = mat.node_tree.nodes, mat.node_tree.links

    def calc(operation, a, b):
        node = nodes.new("ShaderNodeMath")
        node.operation = operation
        for i, value in enumerate((a, b)):
            if isinstance(value, (int, float)):
                node.inputs[i].default_value = value
            else:
                links.new(value, node.inputs[i])
        return node.outputs[0]

    def noise(scale, detail):
        node = nodes.new("ShaderNodeTexNoise")
        node.inputs["Scale"].default_value = scale
        node.inputs["Detail"].default_value = detail
        links.new(coords, node.inputs["Vector"])
        return calc("SUBTRACT", node.outputs["Fac"], 0.5)

    coords = nodes.new("ShaderNodeTexCoord").outputs["Object"]
    split = nodes.new("ShaderNodeSeparateXYZ")
    links.new(coords, split.inputs[0])
    x, y = split.outputs["X"], calc("MULTIPLY", split.outputs["Y"], -1.0)
    edge = calc("MINIMUM", calc("MINIMUM", calc("SUBTRACT", x, x0), calc("SUBTRACT", x1, x)),
                calc("MINIMUM", calc("SUBTRACT", y, y0), calc("SUBTRACT", y1, y)))
    if is_round:
        rx, ry = (x1 - x0) / 2, (y1 - y0) / 2
        across, along = (calc("POWER", calc("DIVIDE", calc("SUBTRACT", v, c), r), 2.0) for v, c, r in ((x, x0 + rx, rx), (y, y0 + ry, ry)))
        edge = calc("MULTIPLY", calc("SUBTRACT", 1.0, calc("SQRT", calc("ADD", across, along), 0.0)), min(rx, ry))
    # Een smalle strook krijgt een fijnere rand dan een heel erf.
    size = min(1.0, min(x1 - x0, y1 - y0) / 1.2)
    ragged = calc("ADD", edge, calc("ADD", calc("MULTIPLY", noise(2.6, 3), 0.42 * size), calc("MULTIPLY", noise(13, 5), 0.24 * size)))
    ramp = nodes.new("ShaderNodeMapRange")
    ramp.interpolation_type = "SMOOTHSTEP"
    ramp.inputs["From Min"].default_value = inset * size
    ramp.inputs["From Max"].default_value = (inset + width) * size
    links.new(ragged, ramp.inputs["Value"])
    # Precies op de rand is altijd niets te zien.
    shown = calc("MULTIPLY", ramp.outputs["Result"], calc("MINIMUM", calc("MULTIPLY", edge, 25.0), 1.0))
    shown = calc("MAXIMUM", shown, 0.0)
    output = next(node for node in nodes if node.type == "OUTPUT_MATERIAL")
    surface = output.inputs["Surface"].links[0].from_socket
    clear, mix = nodes.new("ShaderNodeBsdfTransparent"), nodes.new("ShaderNodeMixShader")
    links.new(shown, mix.inputs[0])
    links.new(clear.outputs[0], mix.inputs[1])
    links.new(surface, mix.inputs[2])
    links.new(mix.outputs[0], output.inputs["Surface"])
