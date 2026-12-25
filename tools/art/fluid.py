"""Kleine gassimulatie voor vuur, rook en stof, met een belichte weergave.

Assen: x is links-rechts in beeld, y de diepte (0 is vooraan) en z omhoog.
"""
import numpy as np
from scipy import fft, ndimage

FLAME = [(0.0, (0, 0, 0)), (0.18, (40, 8, 2)), (0.36, (196, 52, 8)), (0.55, (255, 122, 16)), (0.76, (255, 188, 58)), (1.0, (255, 238, 172))]


class Gas:
    def __init__(self, shape, seed):
        self.shape, self.rng = shape, np.random.default_rng(seed)
        self.speed = np.zeros((3, *shape), np.float32)
        self.smoke = np.zeros(shape, np.float32)
        self.heat = np.zeros(shape, np.float32)
        self.grid = np.stack(np.meshgrid(*[np.arange(n, dtype=np.float32) for n in shape], indexing="ij"))
        k = np.meshgrid(fft.fftfreq(shape[0]), fft.fftfreq(shape[1]), fft.rfftfreq(shape[2]), indexing="ij", sparse=True)
        self.k = [a.astype(np.float32) for a in k]
        self.k2 = sum(a * a for a in self.k)
        self.k2[0, 0, 0] = 1

    def noise(self, falloff=1.7, low=0.02):
        """Wolkige ruis, gemiddeld 0 en spreiding 1."""
        raw = fft.rfftn(self.rng.normal(size=self.shape).astype(np.float32), workers=4)
        r = np.sqrt(self.k2)
        out = fft.irfftn(raw * np.where(r < low, 0, r ** -(falloff + 0.5)), s=self.shape, workers=4)
        return (out / out.std()).astype(np.float32)

    def ball(self, center, radius, rough=0.3, noise=None):
        """Grillige bol, 1 in het midden en 0 aan de rand."""
        d = np.sqrt(sum(((self.grid[i] - center[i]) / radius[i]) ** 2 for i in range(3)))
        return np.clip((1 - d + rough * (self.noise() if noise is None else noise)) * 3, 0, 1)

    def step(self, dt, lift, cooling, fading, swirl, drag=0.0, weight=0.0, swell=None):
        """Swell is hoe hard het gas per plek uitzet, zoals bij een ontploffing."""
        v = self.speed
        v[2] += dt * (lift * self.heat - weight * self.smoke)
        # Wervels aanzetten die door het grove rooster verdwijnen.
        gx, gy, gz = ([np.gradient(v[c], axis=a) for a in range(3)] for c in range(3))
        curl = np.stack([gz[1] - gy[2], gx[2] - gz[0], gy[0] - gx[1]])
        size = np.sqrt((curl ** 2).sum(0))
        push = np.stack(np.gradient(size))
        push /= np.sqrt((push ** 2).sum(0)) + 1e-4
        v += dt * swirl * np.stack([push[1] * curl[2] - push[2] * curl[1], push[2] * curl[0] - push[0] * curl[2], push[0] * curl[1] - push[1] * curl[0]])
        v *= 1 - drag * dt
        # Lucht kan niet door de grond en laat zich niet samendrukken.
        v[2, :, :, :3] = np.maximum(v[2, :, :, :3], 0)
        f = [fft.rfftn(c, workers=4) for c in v]
        p = sum(k * c for k, c in zip(self.k, f)) / self.k2
        if swell is not None:
            p = p + 1j * fft.rfftn(swell.astype(np.float32), workers=4) / (2 * np.pi * self.k2)
        for i in range(3):
            v[i] = fft.irfftn(f[i] - self.k[i] * p, s=self.shape, workers=4)
        back = self.grid - dt * v
        move = lambda field: ndimage.map_coordinates(field, back, order=1, mode="constant", cval=0, prefilter=False)
        self.smoke = move(self.smoke) * (1 - fading * dt)
        self.heat = np.maximum(move(self.heat) - dt * cooling * (0.25 + self.heat), 0)
        self.speed = np.stack([move(c) for c in v])


def picture(gas, color, thickness, glow=1.0, scale=1.0, heat_gain=1.0):
    """Kijkt langs y door het gas. Geeft RGB (0-255) en dekking (0-1), z omlaag in beeld."""
    # Iets verzachten tegen ringen van het rooster, en onderaan oplossen in plaats van afkappen.
    soft = lambda field: ndimage.gaussian_filter(field, 0.85)
    foot = np.clip((np.arange(gas.shape[2]) - 2 + 1.2 * np.sin(np.arange(gas.shape[0])[:, None] * 0.45)) / 6, 0, 1)[:, None, :]
    smoke = soft(gas.smoke) * thickness * foot
    # Licht van linksboven: per laag van boven naar beneden, steeds een cel opgeschoven.
    dark = np.zeros_like(smoke)
    for z in range(smoke.shape[2] - 2, -1, -1):
        dark[1:, :, z] = dark[:-1, :, z + 1] + smoke[:-1, :, z + 1]
    dark = ndimage.gaussian_filter(dark, (0.6, 0.6, 0.6))
    lit = 0.30 + 0.95 * np.exp(-0.55 * dark)
    heat = np.clip(soft(gas.heat) * heat_gain, 0, 1) * foot ** 0.5
    burn = np.stack([np.interp(heat, [s[0] for s in FLAME], [s[1][c] for s in FLAME]) for c in range(3)], -1)
    through = np.ones((smoke.shape[0], smoke.shape[2]), np.float32)
    total = np.zeros((*through.shape, 3), np.float32)
    base = np.array(color, np.float32)
    for y in range(smoke.shape[1]):
        flame = np.clip(heat[:, y] - 0.16, 0, 1) * 0.7 * glow
        part = 1 - np.exp(-(smoke[:, y] + flame))
        share = (flame / (flame + smoke[:, y] + 1e-5))[..., None]
        shade = base * lit[:, y][..., None] * (1 - share) + burn[:, y] * share
        total += through[..., None] * part[..., None] * shade
        through *= 1 - part
    alpha = 1 - through
    rgb = total / np.maximum(alpha, 1e-4)[..., None]
    out = np.dstack([np.clip(rgb, 0, 255), alpha * 255]).transpose(1, 0, 2)[::-1]
    # Vergroten met voorvermenigvuldigde dekking, anders krijgt de rand een donkere zoom.
    a = out[..., 3:] / 255
    big = ndimage.zoom(np.dstack([out[..., :3] * a, out[..., 3:]]), (scale, scale, 1), order=3 if scale > 1 else 1)
    cover = np.clip(big[..., 3:], 0, 255)
    return np.dstack([np.clip(big[..., :3] / np.maximum(cover / 255, 1e-3), 0, 255), cover / 255]).astype(np.float32)
