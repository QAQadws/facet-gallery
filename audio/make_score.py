"""Generate each specimen's cutting soundtrack and the showcase soundtrack."""

import math
from pathlib import Path
import subprocess
import sys

import numpy as np


RATE = 32000
FPS = 30
TAU = 2 * math.pi


def clock(duration):
    return np.arange(round(duration * RATE)) / RATE


def place(track, start, sound, pan=0):
    index = round(start * RATE)
    count = min(len(sound), len(track) - index)
    angle = (pan + 1) * math.pi / 4
    track[index:index + count] += sound[:count, None] * [math.cos(angle), math.sin(angle)]


def bell(frequency, duration, decay):
    """Glass modes decay at different rates, leaving a clean fundamental."""
    t = clock(duration)
    wave = np.zeros_like(t)
    for ratio, strength, damping in [(1, 1, 1), (2.08, .3, 1.9), (3.81, .17, 2.7), (5.32, .08, 3.4)]:
        wobble = .0023 * np.sin(TAU * 3.1 * t)
        phase = TAU * frequency * ratio * t + wobble
        wave += strength * np.sin(phase) * np.exp(-t * damping / decay)
    return wave * (1 - np.exp(-t / .004)) * np.minimum(1, (duration - t) / .05)


def chip(frequency, size, rng):
    """A brief grit noise followed by a pitched stone contact."""
    t = clock(.19 * size)
    samples = rng.normal(size=len(t) + 3)
    grit = np.diff(np.convolve(samples, [.24, .52, .24], mode="valid"))
    strike = np.sin(TAU * (frequency * t + .55 * (1 - np.exp(-t * 95))))
    contact = .7 * strike * np.exp(-t / (.021 * size))
    scrape = .76 * grit * np.exp(-t / (.032 * size))
    return (contact + scrape) * (1 - np.exp(-t / .0018)) * np.minimum(1, (.19 * size - t) / .012)


def exhibit(duration, polish, pitch, pan, cut_frames, rng):
    track = np.zeros((round(RATE * duration), 2))
    place(track, .16, .045 * bell(pitch * 1.5, 1.1, .21), pan * .4)
    previous_frame = 0
    for frame in cut_frames:
        when = frame / FPS
        progress = when / polish
        gap = frame - previous_frame
        # The one-frame finishing cuts have short, light contacts so each new
        # facet remains audible. Keep the slower, heavier first strikes intact.
        size = min(1.1, .25 + gap * .08)
        strength = (.09 + .07 * progress) * min(1.0, .36 + gap * .085)
        frequency = pitch * (2.25 + .7 * progress + .40 * (1.1 - size))
        position = pan + .14 * math.sin(when * 2.7)
        place(track, when, strength * chip(frequency, size, rng), position)
        previous_frame = frame

    # A quiet inhalation opens into the ringing reflection at the polish cut.
    t = clock(.26)
    breath = np.sin(TAU * (pitch * 2 * t + 510 * t**2))
    swell = (t / .26)**2 * np.minimum(1, (.26 - t) / .02)
    place(track, polish - .26, .029 * breath * swell, -pan)
    for delay, ratio, strength, decay in [(0, 1, .31, 1.05), (.074, 1.5, .15, .74), (.195, 2, .085, .57)]:
        tone = strength * bell(pitch * ratio, 3.6, decay)
        place(track, polish + delay, tone, pan)
        place(track, polish + delay + .147, tone * .11, -pan)
    for delay, ratio in [(.82, 2.67), (1.31, 2.25), (1.94, 3), (2.57, 2)]:
        place(track, polish + delay, .042 * bell(pitch * ratio, .93, .18), -pan * .8)
    return track


# Measured local frame numbers. The longer demonstrations share their opening
# rhythm, then finish at the rate their particular profile needs.
round_cut = (30, 45, 60, 75, 90, 98, 105, 113, 120, 124, 128, 132, 135, 139, 143, 147, 150)
fluorite = (30, 45, 60, 75, 90, 105, 120)
opal = (30, 45, 60, 68, 75, 83, 90, 94, 98, 102, 105, 109, 113, 117, *range(120, 127))
diamond = (*round_cut, *range(151, 163), 164, 165, 166, 168, 170, 172, 173)

# File name, local duration and polish time, original base pitch, pan and cuts.
clips = [
    ("ruby", 10, 6, 392.00, -.23, round_cut),
    ("emerald", 10.5, 6, 329.63, .25, (*round_cut, 152, 153, 154, 155)),
    ("sapphire", 10, 6, 493.88, -.16, (*round_cut, 151, 152, 153, 154, 155, 157)),
    ("fluorite", 9, 5, 369.99, .19, fluorite),
    ("opal", 10, 5, 523.25, -.20, opal),
    ("diamond", 11, 6, 440.00, .16, diamond),
]


def quartz_beer(rng):
    pitch = 293.66
    cuts = (22, 38, 53, 67, 80, 91, 101, 110, 118, 126, 133, 139, 145, 150, 155, 160, 164, 168, 172, 175)
    polish = 6.0
    track = exhibit(10.5, polish, pitch, 0, cuts, rng)
    # Give the first three pairs a low answering resonance. Later girdle cuts
    # use only the short chip so the individual contacts stay distinct.
    for i, frame in enumerate(cuts[:6]):
        body = bell(pitch * (1.0 if i % 2 == 0 else 1.5), .30, .062)
        place(track, frame / FPS, (.072 - .006 * i) * body, -.22 if i % 2 == 0 else .22)
    for delay, ratio in [(.44, 1.25), (1.63, 1.5), (2.9, 1)]:
        place(track, polish + delay, .038 * bell(pitch * ratio, 1.3, .26))
    return track


def showcase(rng):
    track = np.zeros((8 * RATE, 2))
    arrivals = [(.50, 392, -.28), (.70, 659, .28), (.92, 494, -.28), (1.16, 740, .28),
                (1.42, 523, -.28), (1.65, 880, .28), (2.12, 587.33, 0)]
    for start, pitch, pan in arrivals:
        place(track, start, .073 * chip(pitch * 2, .8, rng), pan)
        place(track, start + .016, .094 * bell(pitch, .95, .22), pan)

    for pitch, level, tail in [(135, .23, .49), (269.3, .12, .75), (537.1, .064, 1.7)]:
        place(track, 2.70, level * bell(pitch, 4.8, tail))
    place(track, 2.77, .051 * bell(805, 3.3, .71), .29)
    return track


def main():
    rng = np.random.default_rng(43)
    tracks = {name: exhibit(*settings, rng) for name, *settings in clips}
    tracks["showcase"] = showcase(rng)
    tracks["quartz_beer"] = quartz_beer(np.random.default_rng(67))
    # A shared gain preserves the original balance between specimens.
    gain = 28000 / max(np.max(np.abs(track)) for track in tracks.values())
    encoder = sys.argv[1] if len(sys.argv) > 1 else "ffmpeg"
    for name, track in tracks.items():
        output = Path(__file__).with_name(name + ".ogg")
        audio = (track * gain).astype("<i2")
        subprocess.run([encoder, "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(RATE),
                        "-ac", "2", "-i", "pipe:0", "-c:a", "libvorbis", "-q:a", "4", "-fflags", "+bitexact",
                        str(output)], input=audio.tobytes(), check=True)


if __name__ == "__main__":
    main()
