#!/usr/bin/env python3
"""Maakt de muziek en de klik van het hoofdmenu met opnames van echte instrumenten.

Bron: https://github.com/sgossner/VSCO-2-CE (CC0). De melodie is eigen werk.
Gebruik: python3 tools/audio/make_menu_music.py <map met die bibliotheek>
Vereist: numpy en ffmpeg met libvorbis.

Elke noot wijkt een klein beetje af in tijd, toon en sterkte, zoals bij echte
muzikanten. Een nieuwe versie klinkt daarom net iets anders dan de vorige.
"""
import re
import subprocess
import sys
from pathlib import Path

import numpy as np

RATE = 44100
OUTPUT = Path(__file__).resolve().parents[2] / "assets/audio"
BEAT = 60 / 63
SEMITONES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
# Per instrument de map met lange en die met korte noten.
BRASS = {
    "trumpet": ("Trumpet/susvib", "Trumpet/stac"),
    "horn": ("F Horn/sus", "F Horn/stac"),
    "trombone": ("Tenor Trombone/sus", "Tenor Trombone/stac"),
    "tuba": ("Tuba/sus", "Tuba/stac"),
}
SHORT_NOTE = 0.27
CHORDS = {"F": (5, 9, 0), "C": (0, 4, 7), "Bb": (10, 2, 5), "Gm": (7, 10, 2)}
PROGRESSION = ("F", "F", "C", "F", "Bb", "Gm", "C", "F")
# Noot en lengte in tellen; r is een rust.
MELODY = ("C4:1.5 F4:.5 A4:2  C5:3 A4:1  G4:1.5 A4:.5 Bb4:1 G4:1  A4:4 "
          "D5:2 C5:1 A4:1  Bb4:1.5 A4:.5 G4:2  A4:1 G4:1 E4:1 G4:1  F4:3.5 r:.5")
SNARE_PATTERN = ((0, 0.3), (1, 0.18), (1.5, 0.12), (1.75, 0.12), (2, 0.26), (3, 0.18), (3.25, 0.12), (3.5, 0.14), (3.75, 0.16))
BASS_DRUM = "Percussion/BDrumNewhit_v7_rr1_Sum.wav"
SOFT_SNARE = "Percussion/Snare2-HitSN_v3_rr1_Sum.wav"
MEDIUM_SNARE = "Percussion/Snare2-HitSN_v5_rr1_Sum.wav"
HARD_SNARE = "Percussion/Snare2-HitSN_v9_rr1_Sum.wav"

rng = np.random.default_rng(4)
cache = {}


def pitch(name):
    """C4 is 60."""
    letter, accidental, octave = re.match(r"([A-G])([#b]?)(\d)", name).groups()
    return SEMITONES[letter] + (accidental == "#") - (accidental == "b") + 12 * (int(octave) + 1)


def load(path):
    """Leest een opname, knipt de stilte ervoor weg en maakt alle opnames even hard."""
    if path not in cache:
        command = ["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"]
        x = np.frombuffer(subprocess.run(command, capture_output=True, check=True).stdout, "f4").astype(float)
        start = max(0, np.argmax(abs(x) > 0.06 * abs(x).max()) - int(0.006 * RATE))
        x = x[start:start + 6 * RATE]
        cache[path] = x / np.sqrt((x[:RATE // 2] ** 2).mean())
    return cache[path]


def find_samples(library, folder, loud):
    """Geeft per toon de opnames van de hardste of de middelste aanslag."""
    found = {}
    for path in sorted((library / "Brass" / folder).glob("*.wav")):
        match = re.search(r"_([A-G]#?)(\d)_v(\d)", path.name)
        if match:
            # De bestanden tellen octaven lager; bij de hoorn wisselt dat halverwege.
            shift = 24 if "Horn" in folder and int(match[2]) < 2 else 12
            layers = found.setdefault(pitch(match[1] + match[2]) + shift, {})
            layers.setdefault(int(match[3]), []).append(path)
    return {note: layers[max(layers) if loud else sorted(layers)[(len(layers) - 1) // 2]] for note, layers in found.items()}


def play_note(library, instrument, note, seconds, loud):
    is_short = seconds < SHORT_NOTE
    samples = find_samples(library, BRASS[instrument][is_short], loud)
    nearest = min(samples, key=lambda other: abs(other - note))
    x = load(samples[nearest][rng.integers(len(samples[nearest]))])
    speed = 2 ** ((note - nearest + rng.normal(0, 0.03)) / 12)
    count = min(int((seconds + 0.12) * RATE), int(len(x) / speed) - 1)
    x = np.interp(np.arange(count) * speed, np.arange(len(x)), x)
    release = int(0.1 * RATE)
    x[-release:] *= np.linspace(1, 0, release) ** 1.5
    if not is_short and len(x) > RATE // 2:
        x *= 0.85 + 0.15 * np.exp(-np.arange(len(x)) / (0.35 * RATE))
    return x


def hit(library, path, seconds):
    x = load(library / path)[:int(seconds * RATE)].copy()
    if "Snare" in path:
        # De trom zingt op 238 Hz en dat botst met de toonsoort.
        f = np.fft.rfftfreq(len(x), 1 / RATE)
        x = np.fft.irfft(np.fft.rfft(x) * (1 - 0.8 * np.exp(-((f - 238) / 45) ** 2)) * (f / (f + 120)), len(x))
    fade = min(len(x), int(0.2 * RATE))
    x[-fade:] *= np.linspace(1, 0, fade)
    return x


def above(pitch_class, lowest):
    return lowest + (pitch_class - lowest) % 12


def add_room(y, wet, seconds):
    t = np.arange(int(seconds * 1.3 * RATE)) / RATE
    channels = []
    for channel in y:
        room = rng.normal(0, 1, len(t)) * np.exp(-6.9 * t / seconds) * np.minimum(1, t / 0.02)
        size = len(channel) + len(room)
        f = np.fft.rfftfreq(size, 1 / RATE)
        response = np.fft.rfft(room, size) / (1 + (f / 3800) ** 2) * (f / (f + 180))
        echo = np.fft.irfft(np.fft.rfft(channel, size) * response, size)[:len(channel)]
        channels.append(channel + echo * wet * channel.std() / echo.std())
    return np.array(channels)


def make_music(library):
    """Eén trompet boven zachte trommels en koper, acht maten."""
    length = int(len(PROGRESSION) * 4 * BEAT * RATE)
    y = np.zeros((2, length + 4 * RATE))

    def add(at, x, level, pan, spread=0.006):
        start = max(0, int((at * BEAT + rng.normal(0, spread)) * RATE))
        x = x[:y.shape[1] - start] * level * (1 + rng.normal(0, 0.05))
        y[0, start:start + len(x)] += x * np.sqrt((1 - pan) / 2)
        y[1, start:start + len(x)] += x * np.sqrt((1 + pan) / 2)

    def play(instrument, note, at, beats, level, pan, loud=False):
        add(at, play_note(library, instrument, note, beats * BEAT * 0.95, loud), level, pan)

    at = 0.0
    for part in MELODY.split():
        name, beats = part.split(":")
        if name != "r":
            play("trumpet", pitch(name), at, float(beats), 0.16, -0.1, True)
        at += float(beats)
    for bar, chord in enumerate(PROGRESSION):
        start = bar * 4
        # De trompet begint alleen.
        if bar > 0:
            for index, pitch_class in enumerate(CHORDS[chord]):
                play("horn", above(pitch_class, 53), start, 4, 0.055, -0.4 + 0.15 * index)
                play("trombone", above(pitch_class, 48), start, 4, 0.03, 0.5 - 0.1 * index)
            play("tuba", above(CHORDS[chord][0], 36), start, 3.8, 0.06, 0.2)
        for step, level in SNARE_PATTERN:
            add(start + step, hit(library, SOFT_SNARE, 1.2), level * 0.255, 0.1, 0.003)
        add(start, hit(library, BASS_DRUM, 4), 0.127, 0, 0.003)
    y = add_room(y, 0.4, 2.6)
    y = np.tanh(y * 0.115 / y[:, :length].std())
    # Wat na de laatste maat naklinkt, hoort bij het begin van de herhaling.
    music = y[:, :length].copy()
    music[:, :y.shape[1] - length] += y[:, length:]
    return music * 0.715


def make_click(library):
    """Korte roffel die eindigt in een klap."""
    y = np.zeros(RATE)
    for path, at, level in ((MEDIUM_SNARE, 0, 0.3), (MEDIUM_SNARE, 0.055, 0.4), (BASS_DRUM, 0.11, 1), (HARD_SNARE, 0.11, 0.5)):
        start = int(at * RATE)
        x = load(library / path)[:len(y) - start]
        y[start:start + len(x)] += x * level / abs(x).max()
    y = add_room(y[None], 0.2, 0.8)[0]
    y = np.tanh(1.5 * y / abs(y).max())
    y *= np.minimum(1, (1 - np.arange(len(y)) / RATE) / 0.45) ** 1.5
    return y[None] * 0.63 / abs(y).max()


def save(name, x, *options):
    command = ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", str(len(x)), "-i", "-", *options, str(OUTPUT / name)]
    subprocess.run(command, input=x.T.astype("f4").tobytes(), check=True)


if __name__ == "__main__":
    source = Path(sys.argv[1])
    save("menu_music.ogg", make_music(source), "-c:a", "libvorbis", "-q:a", "6")
    save("ui_menu_click.wav", make_click(source), "-c:a", "pcm_s16le")
