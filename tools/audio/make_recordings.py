#!/usr/bin/env python3
"""Knipt echte wapenopnames uit The Free Firearm Sound Library (CC0).

Bron: https://github.com/buddingmonkey/FreeFirearmsSFXLibrary
Gebruik: python3 tools/audio/make_recordings.py <map met die bibliotheek>
Vereist: numpy en ffmpeg.
"""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 44100
OUTPUT = Path(__file__).resolve().parents[2] / "assets/audio"
# naam: bestand, begin, duur, hardheid van het luidste moment (RMS over 0,1 s), deel dat uitdooft
CLIPS = {
    "rifle_1": ("Prepared SFX/1917/B_16P.wav", 0.5, 0.95, 0.16, 0.6),
    "rifle_2": ("Prepared SFX/Mosin Nagant/M_26P.wav", 1.0, 0.95, 0.16, 0.6),
    "rifle_3": ("Prepared SFX/1917/B_24P.wav", 1.2, 0.95, 0.16, 0.6),
    # Eén schot per bestand: het spel speelt er vijf tot zeven per seconde achter elkaar.
    "machine_gun_1": ("Prepared SFX/SKS/U_19P.wav", 2.56, 0.45, 0.17, 0.7),
    "machine_gun_2": ("Prepared SFX/SKS/U_19P.wav", 7.96, 0.45, 0.17, 0.7),
    "machine_gun_3": ("Prepared SFX/SKS/U_19P.wav", 12.73, 0.45, 0.17, 0.7),
    "sniper_1": ("Prepared SFX/Tikka/W_24P.wav", 0.7, 1.5, 0.28, 0.6),
    "sniper_2": ("Prepared SFX/Tikka/W_24P.wav", 5.32, 1.5, 0.28, 0.6),
    "ui_unit_ready": ("Master Tracks/1917/B_10.wav", 0.92, 0.55, 0.12, 0.15),
}


def load(path, start, seconds):
    command = ["ffmpeg", "-v", "error", "-ss", str(start), "-t", str(seconds + 0.5), "-i", str(path), "-ac", "1",
               "-af", "highpass=f=35", "-ar", str(RATE), "-f", "f32le", "-"]
    return np.frombuffer(subprocess.run(command, capture_output=True, check=True).stdout, "f4").astype(float)


def loudness(x):
    n = RATE // 10
    return np.sqrt(np.convolve(x * x, np.ones(n) / n, "valid").max())


def main():
    library = Path(sys.argv[1])
    for name, (path, start, seconds, level, fade) in CLIPS.items():
        x = load(library / path, start, seconds)
        # Een schot begint meteen; de grendel houdt zijn eigen aanloop.
        if not name.startswith("ui_"):
            x = x[max(0, np.argmax(np.abs(x) > 0.08 * np.abs(x).max()) - 90):]
        x = x[: int(seconds * RATE)].copy()
        n = int(fade * len(x))
        x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
        x = np.tanh(x * level / loudness(x))
        with wave.open(str(OUTPUT / f"{name}.wav"), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes((x * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    main()
