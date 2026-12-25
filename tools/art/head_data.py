"""Haalt het hoofd en de gebruikte vervormingen uit MakeHuman en bewaart ze klein.

MakeHuman geeft zijn basismodel en vervormingen vrij onder CC0. Alleen nodig als er een
vervorming bij komt:
    git clone --depth 1 https://github.com/makehumancommunity/makehuman
    python3 tools/art/head_data.py <map>/makehuman/data
"""
import sys
from pathlib import Path

import numpy as np

from faces import FACES

OUT = Path(__file__).parent / "data" / "head.npz"
LOWEST = 5.0  # alles onder de schouders valt weg (decimeters)


def read_obj(path):
    points, groups, group = [], {}, ""
    for line in path.read_text().splitlines():
        parts = line.split()
        if not parts:
            continue
        if parts[0] == "v":
            points.append([float(p) for p in parts[1:4]])
        elif parts[0] == "g":
            group = parts[1]
        elif parts[0] == "f":
            groups.setdefault(group, []).append([int(p.split("/")[0]) - 1 for p in parts[1:]])
    return np.array(points, np.float32), groups


def main(data):
    points, groups = read_obj(data / "3dobjs" / "base.obj")
    faces = np.array([f if len(f) == 4 else f + [f[-1]] for f in groups["body"]])
    faces = faces[(points[faces][:, :, 1] > LOWEST).all(1)]
    eyes = {side: np.unique(np.concatenate(groups["helper-%s-eye" % side])) for side in "lr"}
    keep = np.unique(np.concatenate([faces.ravel(), *eyes.values()]))
    place = np.full(len(points), -1)
    place[keep] = np.arange(len(keep))
    out = {"points": points[keep], "faces": place[faces].astype(np.int32)}
    out.update({"eye_" + s: place[e].astype(np.int32) for s, e in eyes.items()})
    for name in sorted({n for face in FACES.values() for n in face["shape"]}):
        rows = [r.split() for r in (data / "targets" / (name + ".target")).read_text().splitlines() if r and r[0] != "#"]
        index = place[np.array([int(r[0]) for r in rows], int)]
        moves = np.array([[float(v) for v in r[1:4]] for r in rows], np.float32).reshape(-1, 3)
        out["i:" + name], out["d:" + name] = index[index >= 0].astype(np.int32), moves[index >= 0].astype(np.float16)
    OUT.parent.mkdir(exist_ok=True)
    np.savez_compressed(OUT, **out)
    print(OUT, len(keep), "punten", OUT.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
