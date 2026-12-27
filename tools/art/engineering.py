"""Engineering Centre: werkplaats van de genie, met tekenkamer en portaalkraan (3x2).

Maten in cellen, oorsprong op de achterste hoek.
"""
import math

import buildings
from scenery import window
from studio import Kit, material


def ring(k, mat, center, radius, thick, plane="x", count=20):
    """Staande ring, voor tandwielen en handwielen."""
    x, y, z = center
    for i in range(count):
        a, b = 2 * math.pi * i / count, 2 * math.pi * (i + 1) / count
        if plane == "x":
            k.tube((x, y + radius * math.cos(a), z + radius * math.sin(a)), (x, y + radius * math.cos(b), z + radius * math.sin(b)), thick, thick, mat, 6)
        else:
            k.tube((x + radius * math.cos(a), y, z + radius * math.sin(a)), (x + radius * math.cos(b), y, z + radius * math.sin(b)), thick, thick, mat, 6)


def gear(k, mat, center, radius, depth, plane="x", teeth=14):
    """Tandwiel met naaf; plane is de richting van de as."""
    x, y, z = center
    along = (depth, 0, 0) if plane == "x" else (0, depth, 0)
    k.tube(center, (x + along[0], y + along[1], z), radius, radius, mat, 24, bevel=0.003)
    k.tube(center, (x + along[0] * 1.5, y + along[1] * 1.5, z), radius * 0.34, radius * 0.3, mat, 14)
    for i in range(teeth):
        t = 2 * math.pi * i / teeth
        a, b = radius * 1.08 * math.cos(t), radius * 1.08 * math.sin(t)
        s = radius * 0.11
        if plane == "x":
            k.box(x, x + depth, y + a - s, y + a + s, z + b - s, z + b + s, mat, bevel=0.002)
        else:
            k.box(x + a - s, x + a + s, y, y + depth, z + b - s, z + b + s, mat, bevel=0.002)


def barrel(k, m, x0, x1, y, z, radius, mat="olive2"):
    """Losse schietbuis langs x: dik bij het sluitstuk, dunner naar de monding."""
    long = x1 - x0
    k.tube((x0, y, z), (x0 + long * 0.12, y, z), radius * 1.35, radius * 1.35, m["steel"], 18, bevel=0.004)
    k.tube((x0 + long * 0.12, y, z), (x0 + long * 0.45, y, z), radius * 1.15, radius, m[mat], 18)
    k.tube((x0 + long * 0.45, y, z), (x1, y, z), radius * 0.8, radius * 0.62, m[mat], 18)
    k.tube((x1 - 0.03, y, z), (x1 + 0.012, y, z), radius * 0.78, radius * 0.78, m["steel"], 16, bevel=0.003)
    k.tube((x1 + 0.011, y, z), (x1 + 0.014, y, z), radius * 0.48, radius * 0.48, m["dark"], 14)


def gas_bottles(k, m, x, y, z):
    """Lasflessen op een karretje, met slang en brander."""
    for i, mat in enumerate(("rust", "drum")):
        cx = x + i * 0.075
        k.tube((cx, y, z), (cx, y, z + 0.24), 0.034, 0.034, m[mat], 12)
        k.ball((cx, y, z + 0.24), 0.034, m[mat], 0.8, 2)
        k.tube((cx, y, z + 0.26), (cx, y, z + 0.29), 0.01, 0.01, m["yellow"], 6)
    k.box(x - 0.045, x + 0.12, y - 0.05, y + 0.045, z - 0.004, z + 0.015, m["steel"], bevel=0.003)
    buildings.pipe(k, m, [(x + 0.03, y + 0.03, z + 0.27), (x + 0.02, y + 0.1, z + 0.12), (x + 0.1, y + 0.16, z + 0.012), (x + 0.2, y + 0.13, z + 0.012)], 0.006, "rust")


def gantry(k, m, x0, x1, y0, y1, height):
    """Portaalkraan op rails, met een kettingtakel waaraan een schietbuis hangt."""
    for y in (y0, y1):
        k.box(x0 - 0.12, x1 + 0.12, y - 0.028, y + 0.028, 0.044, 0.056, m["wood"], bevel=0.003)
        k.box(x0 - 0.12, x1 + 0.12, y - 0.01, y + 0.01, 0.056, 0.076, m["steel"], bevel=0.002)
        for x in (x0, x1):
            k.tube((x, y - 0.02, 0.1), (x, y + 0.02, 0.1), 0.032, 0.032, m["steel"], 14)
        k.box(x0 - 0.05, x1 + 0.05, y - 0.022, y + 0.022, 0.12, 0.155, m["yellow"], bevel=0.005)
        mid = (x0 + x1) / 2
        for x in (x0, x1):
            k.tube((x, y, 0.14), (mid + (x - mid) * 0.35, y, height), 0.018, 0.016, m["yellow"], 8)
        k.tube((x0 + (mid - x0) * 0.42, y, height * 0.52), (x1 - (x1 - mid) * 0.42, y, height * 0.52), 0.01, 0.01, m["yellow"], 6)
        for x in (x0, x1):
            k.tube((mid + (x - mid) * 0.58, y, height * 0.52), (mid - (x - mid) * 0.35, y, height), 0.007, 0.007, m["yellow"], 5)
        k.box(mid - 0.1, mid + 0.1, y - 0.03, y + 0.03, height - 0.02, height + 0.03, m["yellow"], bevel=0.005)
    # Dwarsligger als I-balk, met waarschuwingsstrepen en een loopkat.
    k.box(mid - 0.034, mid + 0.034, y0 - 0.12, y1 + 0.12, height + 0.03, height + 0.042, m["yellow"], bevel=0.002)
    k.box(mid - 0.009, mid + 0.009, y0 - 0.12, y1 + 0.12, height + 0.04, height + 0.115, m["yellow"], bevel=0.002)
    k.box(mid - 0.034, mid + 0.034, y0 - 0.12, y1 + 0.12, height + 0.112, height + 0.125, m["yellow"], bevel=0.002)
    for i in range(5):
        k.box(mid + 0.034, mid + 0.037, y1 - 0.04 + i * 0.032, y1 - 0.024 + i * 0.032, height + 0.03, height + 0.125, m["dark"], bevel=0)
    ym = (y0 + y1) / 2 - 0.04
    k.box(mid - 0.05, mid + 0.05, ym - 0.06, ym + 0.06, height - 0.05, height + 0.03, m["olive2"], bevel=0.008)
    for s in (-0.045, 0.045):
        k.tube((mid + 0.05, ym + s, height + 0.05), (mid + 0.062, ym + s, height + 0.05), 0.022, 0.022, m["steel"], 10)
    k.tube((mid, ym, height - 0.04), (mid, ym, height - 0.2), 0.006, 0.006, m["steel"], 5)
    k.ball((mid, ym, height - 0.21), 0.028, m["steel"], 1.2, 2)
    # Hijsjuk en stroppen om de buis.
    k.box(mid - 0.24, mid + 0.24, ym - 0.012, ym + 0.012, height - 0.262, height - 0.235, m["steel"], bevel=0.003)
    z = height - 0.42
    for x in (mid - 0.22, mid + 0.22):
        for s in (-1, 1):
            k.tube((x, ym, height - 0.25), (x, ym + s * 0.05, z), 0.005, 0.005, m["rope"], 5)
    barrel(k, m, mid - 0.44, mid + 0.52, ym, z, 0.055)
    # Handketting.
    k.tube((mid + 0.02, ym + 0.055, height - 0.03), (mid + 0.02, ym + 0.055, 0.32), 0.0035, 0.0035, m["steel"], 4)


def engine(k, m, x, y, z):
    """Stermotor op een montagebok."""
    for dy in (-0.09, 0.09):
        k.tube((x - 0.07, y + dy, z), (x, y + dy * 0.4, z + 0.17), 0.009, 0.009, m["yellow"], 6)
        k.tube((x + 0.08, y + dy, z), (x, y + dy * 0.4, z + 0.17), 0.009, 0.009, m["yellow"], 6)
    k.tube((x - 0.03, y, z + 0.18), (x + 0.07, y, z + 0.18), 0.05, 0.045, m["steel"], 16, bevel=0.004)
    for i in range(9):
        t = 2 * math.pi * i / 9 + 0.2
        c, s = math.cos(t), math.sin(t)
        k.tube((x + 0.02, y + 0.045 * c, z + 0.18 + 0.045 * s), (x + 0.02, y + 0.105 * c, z + 0.18 + 0.105 * s), 0.021, 0.021, m["iron"], 9)
        k.tube((x + 0.02, y + 0.105 * c, z + 0.18 + 0.105 * s), (x + 0.02, y + 0.12 * c, z + 0.18 + 0.12 * s), 0.024, 0.02, m["steel"], 9)
    ring(k, m["rust"], (x + 0.055, y, z + 0.18), 0.075, 0.008)


def lathe(k, m, x, y, z):
    """Draaibank met werkstuk en krullen."""
    k.box(x, x + 0.4, y, y + 0.1, z + 0.09, z + 0.13, m["olive2"], bevel=0.006)
    for dx in (0.03, 0.31):
        k.box(x + dx, x + dx + 0.07, y + 0.01, y + 0.09, z, z + 0.1, m["olive2"], bevel=0.006)
    k.box(x, x + 0.11, y, y + 0.1, z + 0.12, z + 0.23, m["olive2"], bevel=0.012)
    k.tube((x + 0.11, y + 0.05, z + 0.18), (x + 0.14, y + 0.05, z + 0.18), 0.036, 0.036, m["steel"], 14)
    k.tube((x + 0.14, y + 0.05, z + 0.18), (x + 0.34, y + 0.05, z + 0.18), 0.018, 0.018, m["steel"], 10)
    k.box(x + 0.33, x + 0.39, y + 0.015, y + 0.085, z + 0.12, z + 0.21, m["olive2"], bevel=0.008)
    k.box(x + 0.2, x + 0.26, y - 0.01, y + 0.12, z + 0.13, z + 0.155, m["steel"], bevel=0.004)
    ring(k, m["steel"], (x + 0.23, y + 0.13, z + 0.13), 0.026, 0.004, "y", 12)


def engineering_centre():
    """Hal met dakramen, tekenkamer, portaalkraan met schietbuis en een werkterrein."""
    m, k = buildings.mats(), Kit("engineering")
    buildings.pad(k, m, 3, 2)
    buildings.worn_pad(k, m, 3, 2, 23, stains=((1.98, 1.0, 0.13), (1.5, 1.72, 0.1), (2.5, 1.72, 0.09)))
    x0, x1, y0, y1, wall, ridge = 0.2, 1.72, 0.18, 1.24, 0.64, 0.98
    mid = (y0 + y1) / 2
    # Muren: plint van baksteen, daarboven golfplaat tussen houten stijlen.
    k.box(x0, x1, y0, y1, 0.04, wall, m["wall"], bevel=0.008)
    k.box(x0 - 0.02, x1 + 0.02, y0 - 0.02, y1 + 0.02, 0.04, 0.2, m["brick"], bevel=0.008)
    for i in range(38):
        x = x0 + 0.01 + i * 0.04
        k.tube((x, y1 + 0.002, 0.2), (x, y1 + 0.002, wall), 0.013, 0.013, m["iron"], 6)
    for i in range(27):
        y = y0 + 0.01 + i * 0.04
        if abs(y - mid) > 0.33:
            k.tube((x1 + 0.002, y, 0.2), (x1 + 0.002, y, wall), 0.013, 0.013, m["iron"], 6)
    k.poly([(x1 + 0.004, y0, wall - 0.02), (x1 + 0.004, y1, wall - 0.02), (x1 + 0.004, mid, ridge)], [(0, 1, 2)], m["iron"])
    for i in range(1, 26):
        y = y0 + i * (y1 - y0) / 26
        top = wall + (ridge - wall) * (1 - abs(y - mid) / (mid - y0))
        k.tube((x1 + 0.006, y, wall - 0.02), (x1 + 0.006, y, top), 0.009, 0.009, m["iron"], 5)
    for x in (x0, 0.96, x1):
        k.box(x - 0.022, x + 0.022, y1 - 0.01, y1 + 0.03, 0.04, wall, m["wood"], bevel=0.005)
    # Zadeldak van golfplaat met een rij dakramen aan de zichtbare kant.
    over = 0.07
    for s, edge in ((-1, y0 - over), (1, y1 + over)):
        low = ridge - (ridge - wall) * abs(edge - mid) / (mid - y0)
        k.poly([(x0 - 0.06, mid, ridge + 0.02), (x1 + 0.07, mid, ridge + 0.02), (x1 + 0.07, edge, low + 0.02), (x0 - 0.06, edge, low + 0.02),
                (x0 - 0.06, mid, ridge - 0.01), (x1 + 0.07, mid, ridge - 0.01), (x1 + 0.07, edge, low - 0.01), (x0 - 0.06, edge, low - 0.01)],
               [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m["olive"])
        for i in range(42):
            x = x0 - 0.05 + i * 0.04
            k.tube((x, mid, ridge + 0.021), (x, edge, low + 0.021), 0.011, 0.011, m["olive"], 6)
    k.tube((x0 - 0.07, mid, ridge + 0.03), (x1 + 0.08, mid, ridge + 0.03), 0.024, 0.024, m["iron"], 10)

    def on_roof(x, t, lift=0.034):
        """Punt op het dakvlak aan de kant van de speler; t loopt van nok naar goot."""
        return (x, mid + t * (y1 + over - mid), ridge + 0.02 - t * (ridge - wall) * (y1 + over - mid) / (mid - y0) + lift)
    for i in range(3):
        a = 0.98 + i * 0.24
        k.poly([on_roof(a - 0.012, 0.18, 0.03), on_roof(a + 0.2, 0.18, 0.03), on_roof(a + 0.2, 0.62, 0.03), on_roof(a - 0.012, 0.62, 0.03),
                on_roof(a - 0.012, 0.18, 0), on_roof(a + 0.2, 0.18, 0), on_roof(a + 0.2, 0.62, 0), on_roof(a - 0.012, 0.62, 0)],
               [(0, 1, 2, 3), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m["frame"], bevel=0.003)
        k.poly([on_roof(a, 0.2), on_roof(a + 0.188, 0.2), on_roof(a + 0.188, 0.6), on_roof(a, 0.6)], [(0, 1, 2, 3)], m["pane"])
        for t in (0.33, 0.47):
            k.tube(on_roof(a, t, 0.036), on_roof(a + 0.188, t, 0.036), 0.004, 0.004, m["frame"], 4)
        k.tube(on_roof(a + 0.094, 0.2, 0.036), on_roof(a + 0.094, 0.6, 0.036), 0.004, 0.004, m["frame"], 4)
    # Herkenningsteken op een paneel dat plat op het dak ligt.
    slope = (on_roof(0, 1)[2] - on_roof(0, 0)[2]) / (on_roof(0, 1)[1] - on_roof(0, 0)[1])
    mark = Kit("mark")
    buildings.roof_mark(mark, m, 0, 0, 0, 0.17)
    mark.root.parent = k.root
    for obj in mark.objects:
        for vertex in obj.data.vertices:  # y wijst in Blender de andere kant op
            x, y, z = vertex.co
            at = on_roof(0.52, 0.45, 0.036)
            vertex.co = (at[0] + x, -at[1] + y, at[2] + z - y * slope)
    k.objects += mark.objects
    # Poort in de kopgevel: schuifdeuren open, met licht en een werkbank binnen.
    gate = 0.29
    k.box(x1 - 0.02, x1 + 0.012, mid - gate, mid + gate, 0.05, 0.6, m["dark"], bevel=0)
    k.box(x1 + 0.012, x1 + 0.016, mid - gate + 0.05, mid - 0.04, 0.33, 0.45, m["glass"], bevel=0)
    k.box(x1 + 0.012, x1 + 0.016, mid + 0.06, mid + gate - 0.06, 0.33, 0.45, m["glass"], bevel=0)
    k.box(x1 + 0.012, x1 + 0.03, mid - gate + 0.03, mid + gate - 0.03, 0.17, 0.2, m["wood"], bevel=0.003)
    gear(k, m["steel"], (x1 + 0.016, mid - 0.13, 0.25), 0.05, 0.015)
    k.box(x1 + 0.014, x1 + 0.03, mid + 0.07, mid + 0.17, 0.2, 0.27, m["olive2"], bevel=0.004)
    k.box(x1 + 0.01, x1 + 0.045, mid - gate * 2 + 0.02, mid + gate * 2 - 0.02, 0.61, 0.64, m["steel"], bevel=0.004)
    for s in (-1, 1):
        a, b = sorted((mid + s * gate, mid + s * (gate + 0.24)))
        k.box(x1 + 0.016, x1 + 0.036, a, b, 0.055, 0.61, m["olive2"], bevel=0.005)
        for z in (0.1, 0.33, 0.56):
            k.box(x1 + 0.034, x1 + 0.044, a + 0.01, b - 0.01, z - 0.014, z + 0.014, m["wood"], bevel=0.003)
        k.tube((x1 + 0.042, a + 0.02, 0.11), (x1 + 0.042, b - 0.02, 0.32), 0.009, 0.009, m["wood"], 5)
        buildings.wall_lamp(k, m, x1 + 0.02, mid + s * 0.2, 0.7, "x")
    # Tandwiel als embleem in de gevel.
    k.tube((x1 + 0.012, mid, 0.82), (x1 + 0.02, mid, 0.82), 0.085, 0.085, m["white"], 24)
    gear(k, m["dark"], (x1 + 0.02, mid, 0.82), 0.05, 0.008, teeth=10)
    k.tube((x1 + 0.03, mid, 0.82), (x1 + 0.036, mid, 0.82), 0.026, 0.026, m["white"], 14)
    # Tekenkamer: aanbouw met een schuin dak en hoge ramen.
    a0, a1, b1 = 0.3, 1.2, 1.54
    k.box(a0, a1, y1, b1, 0.04, 0.42, m["wall"], bevel=0.008)
    k.box(a0 - 0.015, a1 + 0.015, y1, b1 + 0.015, 0.04, 0.13, m["brick"], bevel=0.006)
    k.poly([(a0 - 0.05, y1 + 0.01, 0.56), (a1 + 0.05, y1 + 0.01, 0.56), (a1 + 0.05, b1 + 0.07, 0.41), (a0 - 0.05, b1 + 0.07, 0.41),
            (a0 - 0.05, y1 + 0.01, 0.53), (a1 + 0.05, y1 + 0.01, 0.53), (a1 + 0.05, b1 + 0.07, 0.38), (a0 - 0.05, b1 + 0.07, 0.38)],
           [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m["roof"], bevel=0.004)
    for i in range(6):
        x = a0 - 0.02 + i * 0.187
        k.tube((x, y1 + 0.02, 0.566), (x, b1 + 0.06, 0.417), 0.006, 0.006, m["wood"], 5)
    for x in (0.36, 0.62, 0.88):
        window(k, x, b1, 0.18, 0.18, 0.17, "y", m["frame"], m["glass"])
    k.box(a1, a1 + 0.018, y1 + 0.07, y1 + 0.22, 0.045, 0.36, m["wood"], bevel=0.004)
    k.ball((a1 + 0.022, y1 + 0.2, 0.2), 0.009, m["yellow"], 1, 1)
    k.box(a1, a1 + 0.12, y1 + 0.05, y1 + 0.25, 0.04, 0.062, m["pad"], bevel=0.004)
    buildings.sign(k, m, a1 + 0.014, y1 + 0.06, 0.38, 0.17, 0.07, "x")
    # Dakdetails: schoorsteen, kappen, antenne en ladder.
    k.tube((0.42, 0.34, 0.7), (0.42, 0.34, 1.24), 0.045, 0.04, m["rust"], 14)
    k.tube((0.42, 0.34, 1.22), (0.42, 0.34, 1.27), 0.052, 0.052, m["steel"], 14)
    for x in (0.86, 1.42):
        buildings.vent(k, m, x, mid - 0.02, ridge + 0.02, 0.09)
    buildings.antenna(k, m, 0.3, mid - 0.18, ridge - 0.12, 0.5)
    buildings.pipe(k, m, [(x1 - 0.02, y1 + 0.045, wall - 0.03), (x1 - 0.02, y1 + 0.045, 0.06)], 0.013)
    buildings.ladder(k, m, 1.34, y1 + 0.03, 0.05, 0.66)
    # Kraan over het werkterrein, met balken onder de buis.
    gantry(k, m, 2.12, 2.72, 0.26, 1.3, 1.02)
    for x in (2.1, 2.62):
        k.box(x, x + 0.1, 0.52, 0.96, 0.045, 0.13, m["wood"], bevel=0.005)
        k.box(x + 0.01, x + 0.09, 0.6, 0.88, 0.13, 0.2, m["wood"], bevel=0.005)
    # Rek met schietbuizen aan de voorkant.
    for x in (2.0, 2.62):
        for y in (1.5, 1.8):
            k.box(x - 0.025, x + 0.025, y - 0.02, y + 0.02, 0.044, 0.34, m["wood"], bevel=0.004)
        for z in (0.1, 0.25):
            k.box(x - 0.02, x + 0.02, 1.48, 1.82, z - 0.02, z, m["wood"], bevel=0.003)
    for y, z, r in ((1.57, 0.145, 0.04), (1.72, 0.145, 0.04), (1.57, 0.285, 0.032), (1.7, 0.285, 0.032)):
        barrel(k, m, 1.9, 2.78, y, z, r, "olive" if z > 0.2 else "olive2")
    # Werkplek: draaibank, motor op een bok, lasflessen, tandwielen en gereedschap.
    lathe(k, m, 1.3, 1.42, 0.045)
    engine(k, m, 1.62, 1.76, 0.045)
    gas_bottles(k, m, 1.92, 0.3, 0.05)
    for i, (y, r) in enumerate(((1.42, 0.075), (1.5, 0.055))):
        k.tube((2.86, y, 0.045 + i * 0.03), (2.86, y, 0.075 + i * 0.03), r, r, m["steel"], 18, bevel=0.004)
    # Tekentafel met blauwdrukken onder een net.
    blue = material("blueprint", (62, 92, 138), (48, 74, 116), scale=9, dirt=0.1, bump=0)
    k.poly([(0.42, 1.68, 0.27), (0.78, 1.68, 0.27), (0.78, 1.88, 0.2), (0.42, 1.88, 0.2)], [(0, 1, 2, 3)], m["wood"])
    k.box(0.42, 0.78, 1.68, 1.7, 0.24, 0.272, m["wood"], bevel=0.003)
    k.poly([(0.45, 1.695, 0.271), (0.75, 1.695, 0.271), (0.75, 1.865, 0.212), (0.45, 1.865, 0.212)], [(0, 1, 2, 3)], blue)
    for (xa, ta), (xb, tb) in (((0.48, 0.5), (0.72, 0.5)), ((0.52, 0.25), (0.52, 0.75)), ((0.52, 0.25), (0.62, 0.25)), ((0.52, 0.75), (0.62, 0.75)), ((0.62, 0.25), (0.62, 0.75)), ((0.62, 0.4), (0.72, 0.42)), ((0.62, 0.6), (0.72, 0.58))):
        k.tube((xa, 1.695 + 0.17 * ta, 0.274 - 0.059 * ta), (xb, 1.695 + 0.17 * tb, 0.274 - 0.059 * tb), 0.003, 0.003, m["white"], 4)
    for x in (0.45, 0.75):
        k.tube((x, 1.71, 0.044), (x, 1.71, 0.25), 0.008, 0.008, m["wood"], 5)
        k.tube((x, 1.86, 0.044), (x, 1.86, 0.2), 0.008, 0.008, m["wood"], 5)
    for i in range(3):
        k.tube((0.86 + i * 0.035, 1.72, 0.05), (0.87 + i * 0.035, 1.71, 0.22), 0.013, 0.013, m["white"] if i % 2 else blue, 8)
    buildings.camo_net(k, m, ((0.12, 1.62), (0.36, 1.94)), 0.36, 0.03, 9)
    buildings.crate(k, m, 1.02, 1.72, 0.045, 0.18)
    buildings.crate(k, m, 1.05, 1.74, 0.2, 0.13)
    k.box(1.27, 1.42, 1.78, 1.86, 0.045, 0.11, m["rust"], bevel=0.006)
    k.tube((1.28, 1.82, 0.13), (1.41, 1.82, 0.13), 0.006, 0.006, m["steel"], 5)
    buildings.drum(k, m, 0.2, 1.8, 0.045, "rust")
    buildings.drum(k, m, 2.86, 0.22, 0.045)
    buildings.drum(k, m, 2.86, 0.42, 0.045, "rust")
    for i in range(3):
        buildings.tyre(k, m, 2.86, 0.68, 0.045 + i * 0.045, 0.075)
    buildings.lamp_post(k, m, 1.86, 1.4, 0.62)
    return k
