"""Vormen van de rotsheuvels. Eén bron voor het beeld (tools/art/scenery.py), de
geblokkeerde cellen (make_maps.py) en de diepte (data/obstacles/hill_*.tres).

Een heuvel is een kromme rug: punten (x, y, halve breedte, hoogte) in cellen vanaf
de achterste hoek van de voetafdruk.
"""
import functools
import math

import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.spatial import cKDTree

# Naam: voetafdruk, rug, aandeel kale rots (0 tot 1).
HILLS = {
    "hill_1": ((13, 7), [(1.6, 4.6, 1.0, 0.6), (4.0, 3.2, 1.9, 1.25), (6.6, 3.0, 1.7, 0.95), (9.2, 3.9, 1.9, 1.35), (11.4, 5.2, 1.0, 0.6)], 0.72),
    "hill_2": ((12, 6), [(1.4, 2.0, 0.9, 0.5), (3.6, 2.6, 1.6, 1.05), (6.2, 3.6, 1.7, 1.3), (8.4, 3.3, 1.3, 0.8), (10.6, 2.6, 0.9, 0.55)], 0.66),
    "hill_3": ((6, 11), [(3.6, 1.4, 0.9, 0.55), (2.8, 3.6, 1.7, 1.2), (2.6, 6.0, 1.5, 0.9), (3.4, 8.0, 1.6, 1.15), (4.0, 9.7, 0.9, 0.5)], 0.7),
    "hill_4": ((7, 10), [(2.0, 1.5, 0.9, 0.6), (2.6, 3.8, 1.6, 1.0), (3.9, 5.8, 1.9, 1.35), (4.8, 8.2, 1.2, 0.65)], 0.76),
    "hill_5": ((8, 6), [(1.9, 3.4, 1.2, 0.7), (4.0, 2.8, 2.1, 1.3), (6.2, 3.2, 1.2, 0.65)], 0.68),
    "hill_6": ((6, 6), [(2.2, 3.4, 1.5, 0.8), (3.6, 2.7, 1.7, 1.05)], 0.8),
    # Rotskust: loopt aan de open kant door tot de rand van de voetafdruk.
    "bluff_1": ((7, 25), [(3.4, -2.0, 1.7, 1.3), (3.2, 3.0, 1.9, 1.45), (4.0, 8.0, 1.6, 1.15), (3.2, 13.5, 2.0, 1.5), (3.8, 18.5, 1.7, 1.2), (3.4, 23.2, 1.2, 0.7)], 0.95),
    "bluff_2": ((7, 17), [(4.0, 1.6, 1.1, 0.7), (3.3, 5.0, 1.8, 1.35), (3.8, 9.0, 1.6, 1.1), (3.2, 12.6, 1.9, 1.4), (3.8, 15.4, 1.1, 0.7)], 0.95),
    "bluff_3": ((7, 17), [(3.8, 1.6, 1.1, 0.7), (3.2, 5.0, 1.9, 1.4), (3.9, 9.4, 1.6, 1.15), (3.4, 13.6, 1.9, 1.45), (3.6, 19.0, 1.7, 1.3)], 0.95),
    # Vaste maten van de testkaart; daar is de hele rechthoek geblokkeerd.
    "cliff_9x2": ((9, 2), [(0.9, 1.1, 0.8, 0.6), (3.0, 0.9, 0.95, 0.95), (6.2, 1.1, 0.95, 0.85), (8.1, 0.95, 0.8, 0.55)], 0.6),
    "cliff_11x2": ((11, 2), [(0.9, 0.9, 0.8, 0.55), (3.4, 1.1, 0.95, 0.9), (7.2, 0.9, 0.95, 0.95), (10.1, 1.1, 0.8, 0.55)], 0.6),
    "cliff_10x3": ((10, 3), [(1.2, 1.6, 1.1, 0.7), (4.0, 1.4, 1.4, 1.1), (7.0, 1.6, 1.4, 1.0), (8.8, 1.4, 1.1, 0.6)], 0.6),
    "cliff_3x8": ((3, 8), [(1.4, 1.2, 1.1, 0.6), (1.6, 3.2, 1.4, 1.1), (1.4, 5.4, 1.4, 1.0), (1.6, 6.8, 1.1, 0.6)], 0.6),
}


def is_full(name):
    return name.startswith("cliff_")


def seed_of(name):
    return sum(ord(c) * (i + 3) for i, c in enumerate(name)) % 97


def ripple(x, y, seed, size):
    """Zachte ruis tussen ongeveer -1 en 1, overal gelijk voor dezelfde plek."""
    rng, total = np.random.default_rng(seed), 0
    for _ in range(7):
        turn, phase, wave = rng.uniform(0, math.tau), rng.uniform(0, math.tau), rng.uniform(0.7, 1.5)
        total = total + np.sin((x * math.cos(turn) + y * math.sin(turn)) * wave * math.tau / size + phase)
    return total / 3.4


@functools.lru_cache
def spine(name):
    points = np.array(HILLS[name][1], float)
    steps = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(points[:, :2], axis=0).T))])
    return PchipInterpolator(steps, points)(np.linspace(0, steps[-1], 300))


def distance(name, x, y):
    """Getekende afstand tot de voet (binnen is negatief) en de hoogte van de rug daar."""
    line, seed = spine(name), seed_of(name)
    shape = np.shape(x)
    flat = np.stack([np.ravel(x), np.ravel(y)], -1)
    away, index = cKDTree(line[:, :2]).query(flat, k=24)
    best = np.argmin(away - line[index, 2], axis=1)
    rows = np.arange(len(flat))
    d = (away - line[index, 2])[rows, best].reshape(shape)
    top = line[index[rows, best], 3].reshape(shape)
    rough = 0.12 if is_full(name) else 0.3
    return d + rough * ripple(x, y, seed, 3.4) + rough * 0.4 * ripple(x, y, seed + 1, 1.3), top


@functools.lru_cache
def blocked(name):
    """Raster [y, x] met de cellen waar units niet kunnen komen."""
    (w, h), _, _ = HILLS[name]
    if is_full(name):
        return np.ones((h, w), bool)
    x, y = np.meshgrid(np.arange(w) + 0.5, np.arange(h) + 0.5)
    return distance(name, x, y)[0] < 0.12


def depths(name):
    """Hoogte op het scherm waarop elke strook sorteert. Zie DepthStrips."""
    (w, h), _, _ = HILLS[name]
    cells, result = blocked(name), []
    for strip in range(w + h):
        sums = [i + j for j in range(h) for i in range(w) if cells[j, i] and i - j in (strip - h, strip - h + 1)]
        result.append((min(sums) + max(sums) + 2) * 16.0 if sums else None)
    known = [i for i, v in enumerate(result) if v is not None]
    return [result[min(known, key=lambda k: abs(k - i))] if v is None else v for i, v in enumerate(result)]
