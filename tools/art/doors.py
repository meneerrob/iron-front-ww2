#!/usr/bin/env python3
"""Schrijft op waar de deuren van elk gebouw zitten, voor de paadjes op de kaart.

Gebruik: doors.py   (na het toevoegen of veranderen van een gebouw)
Uitvoer: tools/maps/doors.json met per gebouw [x, y, kant] vanaf de achterste hoek
van de voetafdruk, in cellen. De kant is x of y: de gevel waar de deur in zit.
"""
import json
from pathlib import Path

import render_all
import studio
import countryside, estate, harbour, industry, normandy, railway, scenery, town, village, waterside

OUTPUT = Path(__file__).resolve().parents[1] / "maps/doors.json"
# Openingen die geen gewone deur zijn.
OPEN = {"smithy": [[0.82, 1.6, "y"]]}
found = []
original = countryside.door


def noted(k, a0, a1, height, face, at, *rest, **options):
    middle = round((a0 + a1) / 2, 2)
    found.append([middle, round(at, 2), "y"] if face == "y" else [round(at, 2), middle, "x"])
    return original(k, a0, a1, height, face, at, *rest, **options)


def main():
    for module in (countryside, estate, harbour, industry, normandy, railway, scenery, town, village, waterside):
        if hasattr(module, "door"):
            module.door = noted
    builds = {name: job[0] for name, job in render_all.FARM.items()}
    builds |= {"house": scenery.house, "station": railway.station, "signal_box": railway.signal_box, "goods_shed": railway.goods_shed}
    doors = {}
    for name, build in builds.items():
        studio.reset(1)
        found.clear()
        build()
        spots = found + OPEN.get(name, [])
        if spots:
            doors[name] = spots
            doors[f"{name}_y"] = [[y, x, {"x": "y", "y": "x"}[face]] for x, y, face in spots]
        else:
            print("geen deur:", name)
    OUTPUT.write_text("{\n" + ",\n".join(f'  "{name}": {json.dumps(spots)}' for name, spots in sorted(doors.items())) + "\n}\n")


if __name__ == "__main__":
    main()
