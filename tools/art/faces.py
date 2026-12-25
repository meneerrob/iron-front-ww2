"""Wat kapitein Walker en sergeant Riley van elkaar onderscheidt."""


def _man(old, muscle, weight=0.0):
    """Volwassen man: mengsel van jong en oud, gespierd en zwaar."""
    shape = {}
    for age, a in (("young", 1 - old), ("old", old)):
        shape["macrodetails/caucasian-male-" + age] = a
        shape["macrodetails/universal-male-%s-averagemuscle-averageweight" % age] = a * (1 - muscle - weight)
        shape["macrodetails/universal-male-%s-maxmuscle-averageweight" % age] = a * muscle
        shape["macrodetails/universal-male-%s-averagemuscle-maxweight" % age] = a * weight
    return shape


def _both(name, amount):
    folder, part = name.split("/")
    return {"%s/%s-%s" % (folder, side, part): amount for side in "lr"}


FACES = {
    "captain": {
        "shape": {**_man(0.58, 0.10), "head/head-rectangular": 0.35, "eyebrows/eyebrows-angle-down": 0.6, "mouth/mouth-angles-up": 0.35, "nose/nose-hump-incr": 0.35, "nose/nose-scale-vert-incr": 0.2,
                  "chin/chin-width-decr": 0.5, "chin/chin-height-decr": 0.35, "chin/chin-prominent-decr": 0.2, "head/head-fat-decr": 0.35,
                  **_both("eyes/eye-height2-incr", 0.45), **_both("eyes/eye-bag-incr", 0.4), **_both("cheek/cheek-bones-incr", 0.4)},
        "skin": (202, 150, 122), "hair": (128, 120, 112), "beard": 0.10, "age": 1.0, "mouth": 0.170, "iris": (92, 112, 122)},
    "sergeant": {
        "shape": {**_man(0.10, 0.45), "head/head-square": 0.25, "eyebrows/eyebrows-angle-down": 0.4, "mouth/mouth-angles-up": 0.25, "nose/nose-width2-incr": 0.3, "nose/nose-hump-incr": 0.2,
                  "chin/chin-height-decr": 0.4, "chin/chin-width-decr": 0.3, "chin/chin-prominent-decr": 0.25, "head/head-fat-decr": 0.25,
                  **_both("eyes/eye-height2-incr", 0.4), **_both("cheek/cheek-volume-decr", 0.2)},
        "skin": (190, 134, 102), "hair": (58, 40, 28), "beard": 0.42, "age": 0.3, "mouth": 0.182, "iris": (96, 72, 42)},
}
