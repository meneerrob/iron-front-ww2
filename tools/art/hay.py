"""Los hooi en riet: duizenden platte halmen over een gladde vorm. Maten in cellen."""
import math

import bpy

from studio import P, material


def straws():
    """Kleuren van losse halmen, van vers en licht tot oud en donker."""
    return {
        "hay": [material(f"hay_{i}", color, roughness=1, dirt=0.25, bump=0) for i, color in enumerate(
            ((214, 184, 108), (190, 158, 84), (166, 134, 68), (150, 142, 76)))],
        "reed": [material(f"reed_{i}", color, roughness=1, dirt=0.3, bump=0) for i, color in enumerate(
            ((176, 152, 104), (160, 136, 92), (142, 120, 80), (124, 112, 72)))],
    }


def halms(k, spots, mats, rng, length, width=0.0028, stray=0.28):
    """Platte halmen. Spots zijn (punt, richting, normaal), in cellen met z omhoog."""
    parts = [([], []) for _ in mats]
    for point, along, normal in spots:
        size = length * rng.uniform(0.5, 1.3)
        along = [a + rng.gauss(0, stray) for a in along]
        side = (along[1] * normal[2] - along[2] * normal[1], along[2] * normal[0] - along[0] * normal[2], along[0] * normal[1] - along[1] * normal[0])
        scale = width * rng.uniform(0.7, 1.4) / max(math.hypot(*side), 1e-6)
        side = [s * scale for s in side]
        lift = rng.uniform(0.004, 0.03)
        end = [p + a * size + n * lift for p, a, n in zip(point, along, normal)]
        points, faces = parts[min(rng.randrange(len(mats) + 1), len(mats) - 1)]
        n = len(points)
        points += [P(*(p - s for p, s in zip(point, side))), P(*(p + s for p, s in zip(point, side))),
                   P(*(e + s for e, s in zip(end, side))), P(*(e - s for e, s in zip(end, side)))]
        faces.append((n, n + 1, n + 2, n + 3))
    for (points, faces), mat in zip(parts, mats):
        mesh = bpy.data.meshes.new("halms")
        mesh.from_pydata(points, [], faces)
        k.add(mesh, mat)


def heap(k, mat, colors, rng, x, y, rx, ry, height, count=2200, z0=0.0):
    """Losse hoop hooi op de grond of op hoogte z0."""
    k.ball((x, y, z0), (rx, ry), mat, height / min(rx, ry), 4)
    spots = []
    for _ in range(count):
        t, f = rng.uniform(0, 6.3), math.sqrt(rng.random()) * 1.12
        z = z0 + height * math.sqrt(max(0, 1 - f * f)) + 0.004
        spots.append(((x + rx * f * math.cos(t), y + ry * f * math.sin(t), z), (math.cos(t) + rng.gauss(0, 0.7), math.sin(t) + rng.gauss(0, 0.7), -0.25 * f), (0, 0, 1)))
    halms(k, spots, colors["hay"], rng, 0.055)


def reed_slope(rng, place, area, courses):
    """Halmen op een dakvlak in lagen. Place(s, f) geeft bij breedte s en hoogte f
    (allebei 0 tot 1) het punt, de richting omlaag en de normaal. Onderaan elke laag
    steekt het riet iets uit."""
    spots = []
    for _ in range(int(area * 15000)):
        f, s = rng.random(), rng.random()
        point, down, normal = place(s, f)
        lift = 0.022 * (1 - f * courses % 1) ** 2 + 0.003
        spots.append((tuple(p + n * lift for p, n in zip(point, normal)), down, normal))
    for i in range(1, courses):  # rafelige rand van elke laag
        for _ in range(int(area * 4200 / courses)):
            point, down, normal = place(rng.random(), (i + rng.uniform(0, 0.12)) / courses)
            spots.append((tuple(p + n * 0.026 for p, n in zip(point, normal)), down, normal))
    return spots


def sheaf(k, colors, rng, foot, head, stalks=420, spread=0.062, tie=0.62):
    """Schoof graan: halmen van foot naar head, in het midden samengebonden, met aren bovenaan."""
    axis = [b - a for a, b in zip(foot, head)]
    size = math.sqrt(sum(v * v for v in axis))
    axis = [v / size for v in axis]
    u = (axis[1], -axis[0], 0) if math.hypot(axis[0], axis[1]) > 0.05 else (1, 0, 0)
    flat = math.hypot(*u)
    u = tuple(v / flat for v in u)
    v = (axis[1] * u[2] - axis[2] * u[1], axis[2] * u[0] - axis[0] * u[2], axis[0] * u[1] - axis[1] * u[0])
    at = lambda f, r, t: tuple(p + a * size * f + (x * math.cos(t) + y * math.sin(t)) * r for p, a, x, y in zip(foot, axis, u, v))
    parts = {}

    def strip(mat, a, b, w0, w1, t):
        points, faces = parts.setdefault(mat, ([], []))
        side = tuple(-x * math.sin(t) + y * math.cos(t) for x, y in zip(u, v))
        n = len(points)
        points += [P(*(p + d * s for p, d in zip(c, side))) for c, s in ((a, -w0), (a, w0), (b, w1), (b, -w1))]
        faces.append((n, n + 1, n + 2, n + 3))
    for _ in range(stalks):
        t, depth = rng.uniform(0, 6.3), math.sqrt(rng.uniform(0.35, 1))
        mat, turn = colors[rng.randrange(len(colors))], t + rng.gauss(0, 0.12)
        low = at(rng.uniform(0, 0.05), spread * depth * rng.uniform(0.85, 1.15), t)
        waist = at(tie, spread * 0.42 * depth, turn)
        top = rng.uniform(0.86, 1.06)
        high = at(top, spread * 0.95 * depth, turn)
        strip(mat, low, waist, 0.003, 0.0026, t)
        strip(mat, waist, high, 0.0026, 0.0022, turn)
        # De aar hangt iets naar buiten.
        strip(colors[rng.randrange(2)], high, at(top + 0.13, spread * (1.25 + rng.uniform(0, 0.5)) * depth, turn), 0.0062, 0.0025, turn)
    for mat, (points, faces) in parts.items():
        mesh = bpy.data.meshes.new("sheaf")
        mesh.from_pydata(points, [], faces)
        k.add(mesh, mat)
    cord = material("cord", (112, 88, 54), roughness=1, bump=0)
    k.tube(at(tie - 0.02, 0, 0), at(tie + 0.02, 0, 0), spread * 0.47, spread * 0.47, cord, 12)
    k.tube(at(0.04, 0, 0), at(tie, 0, 0), spread * 0.8, spread * 0.34, colors[2], 10)
    k.tube(at(tie, 0, 0), at(0.95, 0, 0), spread * 0.34, spread * 0.72, colors[2], 10)
