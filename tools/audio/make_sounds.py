#!/usr/bin/env python3
"""Maakt alle geluiden uit ruis en trillingen. Vereist: pip install numpy

Alles is dus eigen werk. Een geluid vervangen kan door een wav-bestand met
dezelfde naam in assets/audio te zetten.
"""
import wave
from pathlib import Path

import numpy as np

RATE = 32000
OUTPUT = Path(__file__).resolve().parents[2] / "assets/audio"
rng = np.random.default_rng(1944)


def time(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def noise(seconds):
    return rng.normal(0, 1, int(seconds * RATE))


def band(x, low, high, soft=0.35):
    """Laat alleen frequenties tussen low en high door, met zachte flanken."""
    padded = np.concatenate([x, np.zeros(RATE // 4)])
    spectrum = np.fft.rfft(padded)
    f = np.maximum(np.fft.rfftfreq(len(padded), 1 / RATE), 1)
    gain = 1 / (1 + (low / f) ** (2 / soft)) / (1 + (f / high) ** (2 / soft))
    return np.fft.irfft(spectrum * gain, len(padded))[: len(x)]


def decay(t, seconds, attack=0.001):
    return np.minimum(t / attack, 1) * np.exp(-t / seconds)


def sweep(t, start, end, seconds):
    f = end + (start - end) * np.exp(-t / seconds)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE)


def tone(t, f, harmonics=(1,)):
    return sum(a * np.sin(2 * np.pi * f * (i + 1) * t) for i, a in enumerate(harmonics))


def unit(x):
    return x / max(1e-9, np.abs(x).max())


def echo(x, delays, tail=0.4):
    """Dof nagalm, als van een open veld."""
    out = np.concatenate([x, np.zeros(int(tail * RATE))])
    soft = band(np.concatenate([x, np.zeros(int(tail * RATE))]), 60, 1100)
    n = int(0.012 * RATE)
    soft[:n] *= np.linspace(0, 1, n) ** 2  # anders klikt de echo
    for seconds, gain in delays:
        n = int(seconds * RATE)
        out[n:] += soft[:-n] * gain
    return out


def save(name, x, level=0.9, drive=1.0, fade=0.01):
    x = np.tanh(unit(x) * drive) / np.tanh(drive) if drive > 1 else unit(x)
    if fade:
        n = int(fade * RATE)
        x[-n:] *= np.linspace(1, 0, n)
    data = (x * level * 32767).astype("<i2")
    with wave.open(str(OUTPUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data.tobytes())


def rifle(pitch):
    t = time(0.32)
    crack = band(noise(0.32), 900 * pitch, 7000) * decay(t, 0.014)
    body = band(noise(0.32), 180, 1400 * pitch) * decay(t, 0.045)
    thump = sweep(t, 260 * pitch, 70, 0.02) * decay(t, 0.05)
    return echo(unit(crack) + unit(body) * 0.8 + thump * 0.6, ((0.07, 0.25), (0.15, 0.16)), 0.3)


def sniper(pitch):
    """Zwaarder en scherper dan een gewoon geweer, met een lange echo over het veld."""
    t = time(0.6)
    crack = band(noise(0.6), 1300 * pitch, 9000) * decay(t, 0.018)
    body = band(noise(0.6), 120, 1100 * pitch) * decay(t, 0.09)
    thump = sweep(t, 230 * pitch, 48, 0.03) * decay(t, 0.11)
    return echo(unit(crack) * 1.1 + unit(body) * 0.9 + thump * 0.9, ((0.12, 0.34), (0.27, 0.26), (0.46, 0.18), (0.7, 0.1)), 0.9)


def machine_gun(pitch):
    """Eén schot; de game speelt er een paar per seconde achter elkaar."""
    t = time(0.2)
    crack = band(noise(0.2), 700 * pitch, 6000) * decay(t, 0.009)
    body = band(noise(0.2), 140, 1100 * pitch) * decay(t, 0.03)
    thump = sweep(t, 210 * pitch, 60, 0.015) * decay(t, 0.04)
    return echo(unit(crack) * 0.8 + unit(body) + thump * 0.9, ((0.08, 0.16),), 0.12)


def cannon(size):
    t = time(0.9)
    crack = band(noise(0.9), 500, 6000) * decay(t, 0.02)
    body = band(noise(0.9), 60, 700 / size) * decay(t, 0.16 * size)
    boom = sweep(t, 150 / size, 38, 0.05) * decay(t, 0.22 * size, 0.003)
    return echo(unit(crack) * 0.7 + unit(body) + boom * 1.3, ((0.11, 0.3), (0.24, 0.2), (0.39, 0.1)), 0.5)


def howitzer():
    """Zware houwitser: een harde klap met een lange, lage dreun die over het land rolt."""
    t = time(2.2)
    crack = band(noise(2.2), 300, 3200) * decay(t, 0.03)
    body = band(noise(2.2), 45, 520) * decay(t, 0.26)
    boom = sweep(t, 105, 27, 0.08) * decay(t, 0.4, 0.004)
    roll = band(noise(2.2), 30, 210) * decay(t, 0.75, 0.12)
    dry = unit(crack) * 0.55 + unit(body) + boom * 1.5 + unit(roll) * 0.35
    return echo(dry, ((0.17, 0.3), (0.37, 0.2), (0.61, 0.12)), 0.6)


def explosion(size):
    seconds = 0.9 + 1.1 * size
    t = time(seconds)
    burst = band(noise(seconds), 150, 5000 / size) * decay(t, 0.06 * size)
    rumble = band(noise(seconds), 28, 380 / size) * decay(t, 0.38 * size, 0.006)
    boom = sweep(t, 110 / size, 30, 0.09) * decay(t, 0.3 * size, 0.004)
    crackle = band(noise(seconds) * (rng.random(len(t)) < 0.004), 700, 6000) * decay(t, 0.4 * size, 0.08)
    return echo(unit(burst) * 0.8 + unit(rumble) * 1.2 + boom * 1.2 + unit(crackle) * 0.22, ((0.13, 0.25), (0.31, 0.15)), 0.5)


def rocket():
    t = time(0.75)
    whoosh = band(noise(0.75), 350, 3500) * np.minimum(t / 0.02, 1) * np.exp(-t / 0.22)
    return unit(whoosh) + sweep(t, 180, 60, 0.03) * decay(t, 0.06) * 0.8


def mortar():
    t = time(0.6)
    thump = sweep(t, 210, 62, 0.035) * decay(t, 0.12, 0.002)
    ring = tone(t, 410, (1, 0.5, 0.3)) * decay(t, 0.05)
    air = band(noise(0.6), 200, 1800) * decay(t, 0.05)
    return echo(thump * 1.4 + ring * 0.25 + unit(air) * 0.5, ((0.1, 0.2), (0.22, 0.12)), 0.3)


def collapse():
    t = time(2.4)
    x = band(noise(2.4), 30, 420) * decay(t, 0.8, 0.03)
    for at in np.sort(rng.uniform(0.05, 1.7, 26)):
        n = int(at * RATE)
        part = band(noise(0.25), 180, rng.uniform(900, 3200)) * decay(time(0.25), rng.uniform(0.02, 0.07))
        x[n:n + len(part)] += unit(part)[: len(x) - n] * np.abs(x).max() * rng.uniform(0.3, 1.0) * (1 - at / 2.6)
    return x


def seamless(x, overlap=0.5):
    """Laat het eind in het begin overvloeien, zodat het een lus wordt."""
    n = int(overlap * RATE)
    w = np.linspace(0, 1, n)
    out = x[:-n].copy()
    out[:n] = out[:n] * np.sqrt(w) + x[-n:] * np.sqrt(1 - w)
    return out


def engine():
    seconds = 3.0
    t = time(seconds)
    wobble = 1 + 0.02 * np.sin(2 * np.pi * 0.4 * t)
    phase = 2 * np.pi * np.cumsum(27 * wobble) / RATE
    motor = sum(np.sin(phase * k + k) / k ** 0.8 for k in (1, 2, 3, 4, 6, 8))
    chug = (0.6 + 0.4 * np.sin(phase / 2)) * unit(band(noise(seconds), 90, 900))
    clank = unit(band(noise(seconds), 1200, 4200)) * np.clip(np.sin(2 * np.pi * 8 * t), 0, 1) ** 8
    return seamless(unit(motor) + chug * 0.7 + clank * 0.16)


def radio(notes, seconds=0.09, gap=0.02):
    parts = []
    for f in notes:
        t = time(seconds)
        parts += [tone(t, f, (1, 0.35, 0.2)) * np.minimum(1, np.minimum(t, seconds - t) / 0.006), np.zeros(int(gap * RATE))]
    x = np.concatenate(parts)
    return band(x, 350, 3200) + unit(band(noise(len(x) / RATE), 800, 3000)[: len(x)]) * 0.03


def whistle():
    """Artilleriegranaat die steeds lager fluitend aankomt."""
    t = time(2.1)
    f = 1500 - 830 * (t / 2.1) ** 1.6 + 9 * np.sin(2 * np.pi * 23 * t)
    tone_part = np.sin(2 * np.pi * np.cumsum(f) / RATE)
    air = unit(band(noise(2.1), 500, 2600))
    return (tone_part * 0.55 + air * 0.4) * (t / 2.1) ** 1.7 * np.minimum(1, (2.1 - t) / 0.03)


def plane():
    """Jachtbommenwerper die laag overkomt en wegvliegt."""
    seconds = 6.4
    t = time(seconds)
    near = np.exp(-(((t - 3.2) / 0.95) ** 2)) + 0.18 * np.exp(-(((t - 3.4) / 2.0) ** 2))
    # De toon zakt zodra het vliegtuig voorbij is.
    pitch = 1.16 - 0.34 / (1 + np.exp(-(t - 3.2) * 4.5))
    turn = 2 * np.pi * np.cumsum(92 * pitch) / RATE
    engine = sum(np.sin(turn * n + n) / n ** 0.8 for n in (1, 2, 3, 4, 6, 8))
    air = unit(band(noise(seconds), 300, 2600)) * near
    return (unit(engine) * 0.8 + air * 0.5) * near


def air_raid_siren():
    """Handsirene in de verte: de toon draait twee keer op en weer uit."""
    seconds = 6.5
    t = time(seconds)
    speed = np.clip(0.5 - 0.5 * np.cos(2 * np.pi * np.minimum(t, 5.6) / 2.8), 0, 1) ** 0.7
    turn = 2 * np.pi * np.cumsum(210 + 270 * speed) / RATE
    # Twee rotors met een verschil van een kleine terts.
    horn = sum(np.sin(turn * step * n) / n ** 1.1 for step in (1.0, 1.2) for n in (1, 2, 3, 4, 5))
    air = unit(band(noise(seconds), 400, 1800)) * 0.12
    sound = band(np.tanh(unit(horn) * 1.6), 180, 2400) * (0.25 + 0.75 * speed) + air * speed
    late = np.concatenate([np.zeros(int(0.23 * RATE)), sound])[:len(sound)]
    fade = np.minimum(1, np.minimum(t / 0.3, (seconds - t) / 0.9))
    return (sound + 0.35 * late) * fade


def tree_fall():
    """Krakende stam, daarna de klap van de kruin."""
    seconds = 1.9
    t = time(seconds)
    cracks = band(noise(seconds) * (rng.random(len(t)) < 0.006), 400, 4200) * np.exp(-(((t - 0.4) / 0.4) ** 2))
    leaves = band(noise(seconds), 900, 6000) * np.exp(-(((t - 1.0) / 0.3) ** 2))
    late = np.maximum(t - 0.95, 0)
    thud = np.where(t > 0.95, sweep(late, 95, 40, 0.05) * np.exp(-late / 0.16), 0)
    return unit(cracks) * 0.9 + unit(leaves) * 0.4 + thud


def train_whistle():
    """Stoomfluit: een paar tonen tegelijk met veel lucht, eerst lang en dan kort."""
    seconds = 2.6
    t = time(seconds)
    gate = np.clip(np.minimum(t / 0.09, (1.45 - t) / 0.16), 0, 1) + np.clip(np.minimum((t - 1.7) / 0.07, (2.4 - t) / 0.22), 0, 1)
    slide = 1 - 0.05 * np.exp(-t / 0.12) + 0.004 * np.sin(2 * np.pi * 5.5 * t)
    chord = sum(np.sin(2 * np.pi * np.cumsum(f * slide) / RATE) * a for f, a in ((392, 1), (494, 0.8), (587, 0.7), (784, 0.3), (988, 0.18)))
    air = unit(band(noise(seconds), 600, 4200))
    return echo((unit(chord) + air * 0.3) * gate, ((0.18, 0.3), (0.41, 0.18)), 0.6)


def train_arrival():
    """Stoomtrein die steeds langzamer puffend binnenrijdt en piepend stopt."""
    seconds = 11.0
    t = time(seconds)
    x = unit(band(noise(seconds), 40, 260)) * 0.22 * np.clip((10.4 - t) / 3, 0, 1) * np.clip(t / 2, 0, 1)
    at, gap = 0.1, 0.15
    while at < 9.8:
        n = int(at * RATE)
        p = time(0.26)
        puff = unit(band(noise(0.26), 130, 1500)) * decay(p, 0.06, 0.012)
        x[n:n + len(puff)] += puff[: len(x) - n] * min(1, 0.3 + at / 4) * (0.8 if int(at / gap) % 2 else 1)
        gap = 0.15 + 0.5 * max(0, (at - 4) / 6) ** 1.6
        at += gap
    squeal = np.sin(2 * np.pi * np.cumsum(2350 + 60 * np.sin(2 * np.pi * 7 * t)) / RATE) + 0.5 * np.sin(2 * np.pi * 3120 * t)
    return x + squeal * 0.05 * np.clip(np.minimum((t - 7.6) / 1.2, (10.3 - t) / 0.5), 0, 1)


def train_steam():
    t = time(2.4)
    return unit(band(noise(2.4), 900, 7000)) * np.minimum(1, t / 0.08) * np.exp(-t / 0.8) + unit(band(noise(2.4), 90, 500)) * decay(t, 0.2) * 0.6


def squelch():
    """Kraak en piep van een veldradio die aangaat."""
    t = time(0.42)
    hiss = unit(band(noise(0.42), 700, 3200)) * (decay(t, 0.05) + 0.35 * np.minimum(1, np.minimum(t, 0.42 - t) / 0.02))
    beep = tone(t, 1250, (1, 0.2)) * (np.abs(t - 0.2) < 0.045)
    return band(hiss * 0.6 + beep * 0.5, 400, 3200)


def brass(notes):
    """Notenlijst van (start, duur, frequentie)."""
    end = max(s + d for s, d, _ in notes) + 0.5
    x = np.zeros(int(end * RATE))
    for start, length, f in notes:
        t = time(length + 0.35)
        vibrato = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t - 0.15, 0, 1)
        phase = 2 * np.pi * np.cumsum(f * vibrato) / RATE
        bright = np.clip(t / 0.09, 0, 1)
        voice = sum(np.sin(phase * k) * bright ** (k * 0.35) / k ** 1.15 for k in range(1, 9))
        envelope = np.clip(t / 0.035, 0, 1) * np.where(t < length, 1, np.exp(-(t - length) / 0.09))
        n = int(start * RATE)
        x[n:n + len(voice)] += (voice * envelope)[: len(x) - n]
    return echo(x, ((0.09, 0.2), (0.19, 0.12)), 0.3)


def snare(seconds=0.16, level=1.0):
    t = time(seconds)
    return level * (unit(band(noise(seconds), 900, 6500)) * decay(t, 0.05) + 0.6 * sweep(t, 260, 170, 0.02) * decay(t, 0.05))


def march():
    """Rustige trom met lage tonen, vier maten."""
    beat = 60 / 84
    total = beat * 16
    x = np.zeros(int(total * RATE))

    def add(at, part, level=1.0):
        n = int(at * RATE) % len(x)
        index = (n + np.arange(len(part))) % len(x)
        x[index] += part * level

    for bar in range(4):
        for step, level in ((0, 0.8), (0.75, 0.3), (1, 0.6), (1.5, 0.3), (1.75, 0.35), (2, 0.8), (2.75, 0.3), (3, 0.6),
                            (3.25, 0.25), (3.5, 0.4), (3.75, 0.45)):
            add((bar * 4 + step) * beat, snare(level=level) * 0.32)
        for step in (0, 2):
            t = time(0.7)
            add((bar * 4 + step) * beat, sweep(t, 95, 48, 0.06) * decay(t, 0.22, 0.004), 0.9)
        f = (73.4, 73.4, 58.3, 65.4)[bar]
        t = time(beat * 4 + 0.6)
        pad = sum(np.sin(2 * np.pi * f * k * t + k) / k ** 1.4 for k in (1, 2, 3, 4)) + 0.5 * np.sin(2 * np.pi * f * 1.5 * 2 * t)
        add(bar * 4 * beat, pad * np.clip(t / 0.5, 0, 1) * np.clip((t[-1] - t) / 0.6, 0, 1), 0.2)
    return x


def ambience():
    """Wind met af en toe een vogel."""
    seconds = 14.0
    t = time(seconds)
    gust = 0.6 + 0.25 * np.sin(2 * np.pi * t / 7) + 0.15 * np.sin(2 * np.pi * t / 3.5 + 1)
    x = unit(band(noise(seconds), 120, 650, 0.8)) * gust * 0.5 + unit(band(noise(seconds), 1500, 5000, 0.8)) * gust ** 3 * 0.05
    for at, f, count in ((1.6, 3300, 3), (4.9, 2700, 2), (8.2, 3700, 4), (11.3, 3000, 3)):
        for i in range(count):
            p = time(0.09)
            chirp = np.sin(2 * np.pi * np.cumsum(f + 700 * np.sin(np.pi * p / 0.09)) / RATE) * np.sin(np.pi * p / 0.09) ** 2
            n = int((at + i * 0.17) * RATE)
            x[n:n + len(chirp)] += chirp * 0.05
    return seamless(x, 1.0)


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for i, pitch in enumerate((1.0, 0.9, 1.12)):
        save(f"rifle_{i + 1}", rifle(pitch), 0.6, 2.0)
    save("cannon_light", cannon(0.75), 0.75, 2.2)
    save("cannon_heavy", cannon(1.15), 0.85, 2.4)
    save("mortar", mortar(), 0.75, 1.8)
    save("rocket", rocket(), 0.7, 1.6)
    for i, size in enumerate((0.55, 0.65)):
        save(f"explosion_small_{i + 1}", explosion(size), 0.75, 2.0)
    for i, size in enumerate((1.1, 1.3)):
        save(f"explosion_large_{i + 1}", explosion(size), 0.95, 2.4)
    save("collapse", collapse(), 0.85, 1.8)
    save("engine_loop", engine(), 0.5, 1.4, 0)
    save("ambience_loop", ambience(), 0.35, 1.0, 0)
    save("march_loop", march(), 0.7, 1.3, 0)

    t = time(0.05)
    save("ui_click", unit(band(noise(0.05), 1200, 5000)) * decay(t, 0.006) + sweep(t, 900, 500, 0.01) * decay(t, 0.012), 0.5)
    save("ui_select", radio((880,), 0.05), 0.4)
    save("ui_order", radio((660, 880), 0.05, 0.01), 0.4)
    save("ui_denied", radio((220, 185), 0.11), 0.5, 2.0)
    save("ui_building_ready", radio((587, 740, 880), 0.1), 0.55)
    save("ui_unit_ready", radio((740, 988), 0.08), 0.5)
    t = time(0.5)
    save("ui_place", unit(band(noise(0.5), 60, 900)) * decay(t, 0.09) + sweep(t, 120, 45, 0.04) * decay(t, 0.12), 0.8, 1.8)
    t = time(1.5)
    siren = np.sin(2 * np.pi * np.cumsum(520 + 180 * np.sin(2 * np.pi * t / 0.75 - np.pi / 2)) / RATE)
    save("ui_alert", band(np.tanh(siren * 2), 300, 2600) * np.minimum(1, np.minimum(t, 1.5 - t) / 0.08), 0.5)
    t = time(0.7)
    coins = sum(np.where(t > d, tone(np.maximum(t - d, 0), f, (1, 0, 0.4)) * np.exp(-np.maximum(t - d, 0) / 0.08), 0) for d, f in ((0, 1900), (0.07, 2350), (0.15, 2700)))
    save("ui_sell", coins, 0.4)
    save("ui_objective", brass([(0, 0.14, 392), (0.17, 0.14, 494), (0.34, 0.45, 587)]), 0.6, 1.3)
    save("victory", brass([(0, 0.2, 392), (0.24, 0.1, 392), (0.38, 0.35, 523), (0.78, 0.2, 494), (1.02, 0.2, 523), (1.26, 1.1, 659),
                           (1.26, 1.1, 392), (1.26, 1.1, 523)]), 0.75, 1.3)
    save("defeat", brass([(0, 0.4, 294), (0.5, 0.4, 277), (1.0, 0.4, 262), (1.5, 1.3, 220), (1.5, 1.3, 131), (1.5, 1.3, 156)]), 0.7, 1.3)

    for i, pitch in enumerate((1.0, 0.94, 1.06)):
        save(f"machine_gun_{i + 1}", machine_gun(pitch), 0.5, 2.0)
    save("shell_whistle", whistle(), 0.5, 1.4)
    save("ui_radio", squelch(), 0.45, 1.5)
    save("plane", plane(), 0.85, 1.5)
    save("air_raid_siren", air_raid_siren(), 0.55, 1.3)
    save("tree_fall", tree_fall(), 0.75, 1.5)
    save("train_whistle", train_whistle(), 0.7, 1.4)
    save("train_arrival", train_arrival(), 0.75, 1.4)
    save("train_steam", train_steam(), 0.55, 1.2)
    for i, pitch in enumerate((1.0, 0.92)):
        save(f"sniper_{i + 1}", sniper(pitch), 0.85, 1.8)
    save("howitzer", howitzer(), 0.95, 2.3)


if __name__ == "__main__":
    main()
