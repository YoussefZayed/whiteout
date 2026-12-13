"""Render The Break, the original stereo cue for the Avalanche Chase opening.

Run from the project root with NumPy, SciPy and ffmpeg. No source samples.
The percussion moves from two long pulses to the chase score's 156 BPM.
"""
from pathlib import Path
import subprocess

import numpy as np
from scipy.signal import butter, oaconvolve, sosfilt

RATE = 44100
LENGTH = 13.76
BPM = 156
RNG = np.random.default_rng(13801)
TAU = np.pi * 2
MIX = np.zeros((round(LENGTH * RATE), 2))


def seconds(length):
    return np.arange(round(length * RATE)) / RATE


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def air(t, low, high):
    filt = butter(3, [low, high], fs=RATE, btype="bandpass", output="sos")
    data = sosfilt(filt, RNG.standard_normal(len(t)))
    return data / data.std()


def add(start, mono, gain, pan=0):
    start = round(start * RATE)
    n = min(len(MIX) - start, len(mono))
    c = np.array([np.cos((1 + pan) * np.pi / 4), np.sin((1 + pan) * np.pi / 4)])
    MIX[start:start + n] += gain * mono[:n, None] * c


def bowed(start, note, length, power, pan, attack=.34, release=.58):
    t = seconds(length)
    edge = (1 - np.exp(-t / attack)) * np.minimum(1, (length - t) / release) ** 1.7
    rate = RNG.uniform(3.28, 5.76)
    for player in (-1, 1):
        pitch = hz(note) * (1 + player * RNG.uniform(.001, .0038))
        phase = TAU * pitch * t + .086 * np.sin(TAU * rate * t + player)
        phase += .34 * np.sin(TAU * .46 * t + pan) + RNG.random() * TAU
        vibrato = .83 + .17 * np.sin(TAU * t * 1.47 + note)
        string = np.zeros_like(t)
        for harmonic in range(1, 9):
            body = 1 + .33 * np.sin(t * 2.71 + harmonic)
            string += body * np.sin(phase * harmonic) / harmonic ** 1.58
        string += air(t, 980, 2450) * .019
        add(start, string * edge * vibrato, power * .49, pan + player * .19)


def chime(start, note, power, pan):
    t = seconds(3.35)
    phase = TAU * hz(note) * t
    bell = sum(np.sin(k * phase) * np.exp(-t * k * .82) * v
               for k, v in [(1, 1), (2, .32), (3.02, .24), (4.7, .17), (7.89, .04)])
    add(start, bell * (1 - np.exp(-255 * t)) * np.clip((3.35 - t) * 9, 0, 1), power, pan)


def strike(start, root, power, length=.32):
    t = seconds(length * 5)
    hit = TAU * hz(root) * t + 9.48 * (1 - np.exp(-t * 37))
    skin = np.sin(hit) + np.sin(1.69 * hit) * .29 * np.exp(-11 * t)
    skin += .41 * air(t, 81, 368) * np.exp(-t * 13)
    skin += .14 * air(t, 890, 3500) * np.exp(-t * 37)
    add(start, skin * (1 - np.exp(-t * 293)) * np.exp(-t / length), power)


def sweep(start, length, power, pan):
    t = seconds(length)
    y = air(t, 113, 544) + air(t, 1320, 6280) * t / length * .44
    add(start, y * (t / length) ** 2.7 * (1 - np.exp((t - length) * 13)), power, pan)


# An open fifth, a falling bell figure, then space for the wolf's call.
for i, note in enumerate([38, 45, 52, 62, 65, 69]):
    bowed(.12 + i * .043, note, 3.43, [.8, .56, .38, .37, .23, .25][i],
          -.46 if i % 2 else .46, .46, 1.18)
for i, note in enumerate([81, 76, 74]):
    chime(.49 + i * .64, note, .274, [.38, -.38, .21][i])
strike(.62, 26, .87, .52)
bowed(2.41, 34, 3.69, .61, -.14, 1.08, .41)
bowed(3.1, 41, 3.32, .35, .34, 1.2, .58)
sweep(4.46, 1.46, .33, .61)
sweep(4.14, 1.74, .34, -.61)

# The slab shears, the pack breaks into a gallop.
strike(5.92, 26, 1.57, .68)
strike(6.71, 33, .79)
for start, chord in [(5.92, [38, 45, 53, 57]), (7.36, [34, 41, 53, 62]),
                     (8.92, [36, 43, 52, 64]), (10.41, [38, 45, 53, 65])]:
    for i, note in enumerate(chord):
        bowed(start, note, 2.07, .69 - .09 * i, (-1) ** i * .47, .094, .47)
for i in range(20):
    start = 7.36 + i * 30 / BPM
    note = [50, 57, 62, 57, 53, 57, 62, 65][i % 8]
    bowed(start, note, .286, .53 if i % 3 == 0 else .32,
          -.56 if i % 2 else .56, .013, .255)
    if i % 8 in (0, 3, 6):
        strike(start, 26 if i % 8 == 0 else 33, 1.34 if i % 8 == 0 else .83, .138)
for pan in [-.63, .67]:
    sweep(10.19, .97, .38, pan)
chime(11.16, 81, .34, .14)
chime(11.39, 74, .27, -.31)
bowed(11.21, 50, 2.29, .44, .0, .19, 1.6)

# Different early reflections in each channel, with a linked soft ceiling.
for channel in (0, 1):
    t = seconds(3.41)
    impulse = air(t, 130, 5290) * np.exp(-t * 2.21) * (1 - np.exp(-29 * t))
    impulse /= np.linalg.norm(impulse)
    echo = oaconvolve(MIX[:, channel], impulse)[:len(MIX)]
    MIX[:, channel] += echo * .45
MIX *= np.clip((LENGTH - seconds(LENGTH)) / .55, 0, 1)[:, None]
out = .88 * np.tanh(MIX * .69)
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2",
                "-i", "pipe:0", "-c:a", "libvorbis", "-q:a", "4.5", Path("sound/prelude.ogg")],
               input=out.astype("<f4").tobytes(), check=True)
