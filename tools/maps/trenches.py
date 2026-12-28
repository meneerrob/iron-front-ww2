"""Vormen van de loopgraven. Eén bron voor het beeld (tools/art/grounds.py) en de cellen
waar je dekking hebt (make_maps.py).

Een loopgraaf is een lijn van cel naar cel met alleen rechte hoeken, vanaf de achterste hoek
van de voetafdruk.
"""

# Naam: voetafdruk en hoekpunten.
TRENCHES = {
    "trench_1": ((16, 7), [(1, 2), (4, 2), (4, 4), (8, 4), (8, 2), (11, 2), (11, 5), (14, 5)]),
    "trench_2": ((11, 6), [(1, 1), (4, 1), (4, 4), (7, 4), (7, 2), (9, 2)]),
}


def footprint(name):
    """Voetafdruk; met _y erachter gedraaid."""
    w, h = TRENCHES[name.removesuffix("_y")][0]
    return (h, w) if name.endswith("_y") else (w, h)


def cells(name):
    """Cellen op de bodem van de loopgraaf."""
    line = TRENCHES[name.removesuffix("_y")][1]
    found = set()
    for (a, b), (c, d) in zip(line, line[1:]):
        found |= {(x, y) for x in range(min(a, c), max(a, c) + 1) for y in range(min(b, d), max(b, d) + 1)}
    return sorted((y, x) if name.endswith("_y") else (x, y) for x, y in found)
