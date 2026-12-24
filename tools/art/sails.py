"""Molenwieken als plat vooraanzicht. De game draait ze en legt ze in perspectief."""
import math

from PIL import Image, ImageDraw

SIZE, OVERSAMPLE = 512, 4
REACH = 1.12  # halve breedte van het beeld, in cellen


def draw(path):
    n = SIZE * OVERSAMPLE
    image = Image.new("RGBA", (n, n), (96, 74, 50, 0))
    pen = ImageDraw.Draw(image)
    unit = n / 2 / REACH

    def at(angle, r, side):
        c, s = math.cos(angle), math.sin(angle)
        return (n / 2 + (c * r - s * side) * unit, n / 2 - (s * r + c * side) * unit)

    def bar(angle, r0, s0, r1, s1, width, color):
        a, b = at(angle, r0, s0), at(angle, r1, s1)
        pen.line((a, b), fill=color, width=max(1, round(width * unit)))

    wood, dark, lattice, cloth = (112, 86, 56, 255), (70, 52, 36, 255), (206, 198, 176, 255), (196, 180, 146, 255)
    for i in range(4):
        t = math.radians(24 + 90 * i)
        # Zeil over het binnenste deel van het hekwerk.
        pen.polygon([at(t, 0.3, 0.02), at(t, 0.3, 0.17), at(t, 0.8, 0.15), at(t, 0.8, 0.02)], fill=cloth)
        for j in range(13):
            r = 0.24 + 0.07 * j
            bar(t, r, -0.03, r, 0.2, 0.014, lattice)
        for side in (0.1, 0.2):
            bar(t, 0.24, side, 1.08, side, 0.014, lattice)
        bar(t, 0.0, 0.0, 1.08, 0.0, 0.05, dark)
        bar(t, 0.0, 0.006, 1.08, 0.006, 0.03, wood)
    r = 0.07 * unit
    pen.ellipse((n / 2 - r, n / 2 - r, n / 2 + r, n / 2 + r), fill=dark)
    image.resize((SIZE, SIZE), Image.LANCZOS).save(path)
