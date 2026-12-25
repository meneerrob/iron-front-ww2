"""Paadjes van de voordeur naar de weg.

Elk paadje zoekt vanaf de deur de kortste weg over open grond naar een weg, plein,
erf of ander paadje. Het is alleen verf: aan de cellen van de kaart verandert niets.
"""
import heapq
import json
import math
from pathlib import Path

import numpy as np
from scipy.ndimage import gaussian_filter1d

DOORS = json.loads((Path(__file__).parent / "doors.json").read_text())
# Rekenen gebeurt op elke tweede pixel van de grondverf.
STEP = 2
STEPS = [(dx, dy, math.hypot(dx, dy)) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy]


def doors(kind, x, y, footprint):
    """Per deur de drempel en een punt recht ervoor, net buiten de voetafdruk, in cellen."""
    w, h = footprint
    result = []
    for dx, dy, side in DOORS.get(kind, []):
        front = (w + 0.3, dy) if side == "x" else (dx, h + 0.3)
        result.append(((x + dx - 0.5, y + dy - 0.5), (x + front[0] - 0.5, y + front[1] - 0.5)))
    return result


class PathFinder:
    def __init__(self, canvas, goal, price):
        """Goal is de afstand tot wat al begaanbaar is; price wat een cel lopen kost."""
        self.pixels = canvas.pixels
        self.goal, self.price = goal[::STEP, ::STEP].copy(), price[::STEP, ::STEP]
        self.x, self.y = canvas.x[::STEP, ::STEP], canvas.y[::STEP, ::STEP]

    def node(self, point):
        i, j = ((v + 0.5) * self.pixels / STEP for v in point)
        return int(np.clip(j, 0, self.goal.shape[0] - 1)), int(np.clip(i, 0, self.goal.shape[1] - 1))

    def find(self, starts, limit):
        """Lijn vanaf de gunstigste deur, of None als er binnen de limiet niets ligt."""
        cost, origin, queue = {}, {}, []
        for index, (_, front) in enumerate(starts):
            node = self.node(front)
            cost[node], origin[node] = 0.0, index
            queue.append((0.0, node))
        heapq.heapify(queue)
        while queue:
            total, node = heapq.heappop(queue)
            if total > cost[node]:
                continue
            if self.goal[node] < -0.25:
                return self.trace(node, origin, starts)
            for dx, dy, length in STEPS:
                near = (node[0] + dy, node[1] + dx)
                if not (0 <= near[0] < self.goal.shape[0] and 0 <= near[1] < self.goal.shape[1]):
                    continue
                price = total + length * STEP / self.pixels * self.price[near]
                if price < min(cost.get(near, 1e9), limit):
                    cost[near], origin[near] = price, node
                    heapq.heappush(queue, (price, near))
        return None

    def trace(self, node, origin, starts):
        points = []
        while isinstance(node, tuple):
            points.append((self.x[node], self.y[node]))
            node = origin[node]
        door, front = starts[node]
        points = [door] + list(zip(np.linspace(door[0], front[0], 4)[1:], np.linspace(door[1], front[1], 4)[1:])) + points[::-1][1:]
        line = np.array(points, float)
        # Rond de hoeken af; begin en eind blijven liggen.
        smooth = gaussian_filter1d(line, 1.7, axis=0, mode="nearest")
        smooth[:3] = line[:3]
        near = np.linspace(0, len(smooth) - 1, len(smooth) * 3)
        return np.stack([np.interp(near, np.arange(len(smooth)), smooth[:, k]) for k in (0, 1)], -1)
