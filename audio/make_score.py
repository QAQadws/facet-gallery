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


kunzite_cuts = (21, 38, 52, 66, 78, 89, 100, 109, 119, 128, 137, 145, 153, 160, 167, 174)
tanzanite_cuts = (24, 40, 55, 69, 82, 94, 106, 116, 126, 136, 144, 151, 158, 165, 171, 176, 180, 184)
cats_eye_cuts = (23, 40, 56, 69, 81, 92, 103, 113, 123, 132, 141, 149, 157, 163)
malachite_cuts = (20, 34, 48, 61, 74, 85, 97, 109, 119, 130, 140, 149, 157, 165, 172)


def lap_stroke(duration, rng):
    """A short band of abrasive noise, tapering as the lap leaves the dome."""
    t = clock(duration)
    noise = rng.normal(size=len(t) + 12)
    grit = np.convolve(noise, np.ones(4) / 4, mode="valid")[:len(t)]
    grit -= np.convolve(noise, np.ones(13) / 13, mode="valid")
    return grit * (1 - np.exp(-t / .012)) * np.sin(np.pi * t / duration)**1.6


def cabochon(duration, polish, pitch, cut_frames, ringing, rng):
    track = np.zeros((round(RATE * duration), 2))
    place(track, .16, .04 * bell(pitch * 1.5, .9, .16))
    for i, frame in enumerate(cut_frames):
        start = frame / FPS
        next_beat = cut_frames[i + 1] / FPS if i + 1 < len(cut_frames) else polish
        travel = min(.27, .83 * (next_beat - start))
        progress = start / polish
        pan = .18 * math.sin(i * 1.7)
        # The early strikes remove stock. Finer laps ride the curved surface
        # for most of the interval left before the next change of direction.
        contact = chip(pitch * (2 + progress), 1.07 - .53 * progress, rng)
        place(track, start, (.145 - .085 * progress) * contact, pan)
        place(track, start + .012, (.037 + .10 * progress) * lap_stroke(travel, rng), pan)

    decay = .85 if ringing else .39
    place(track, polish, .27 * bell(pitch, 3.1, decay), -.05)
    place(track, polish + .08, .12 * bell(pitch * 1.5, 2.2, decay * .64), .12)
    for i, ratio in enumerate((2, 2.25, 2) if ringing else (1.25, 1.5, 1)):
        # A narrow gliding return crosses the cat's eye. The banded green
        # stone settles into shorter, lower resonances.
        pan = -.34 + .34 * i
        place(track, polish + .65 + .78 * i, .065 * bell(pitch * ratio, 1.4, decay * .45), pan)
    return track


def aster_chime(pitch, duration):
    """A struck crystal doublet: its upper pair beats, then leaves a single note."""
    t = clock(duration)
    fundamental = np.sin(TAU * pitch * t) * np.exp(-t / .72)
    doublet = np.sin(TAU * 2.01 * pitch * t) * np.cos(TAU * 1.7 * t)
    upper = .19 * doublet + .12 * np.sin(TAU * 3.94 * pitch * t)
    envelope = (1 - np.exp(-t / .008)) * np.minimum(1, (duration - t) / .10)
    return (fundamental + upper * np.exp(-t / .43)) * envelope


def aurora_aster(rng):
    cuts = (21, 36, 50, 63, 75, 86, 97, 107, 117, 127, 136, 145, 153, 161, 168, 175, 181, 187, 192)
    polish = 6.6
    track = np.zeros((12 * RATE, 2))
    root = 293.66  # D4. The cutting phrase foreshadows D–A–B–F# at the reveal.
    motif = (1.0, 1.5, 5 / 3, 1.25)
    for i, frame in enumerate(cuts):
        start = frame / FPS
        size = 1.08 - .52 * start / polish
        pan = .18 * math.sin(i * TAU / 8)
        place(track, start, .13 * chip(root * (2.5 + start / polish), size, rng), pan)
        if i % 4 == 0:
            note = motif[(i // 4) % len(motif)]
            place(track, start + .012, .09 * bell(root * note, .68, .14), pan)

    # A bowed fifth leads into the polish. The high voice answers the first
    # four-note phrase in reverse, ending on the same D, two octaves up.
    bow = aster_chime(1.5 * root, .53)[::-1]
    place(track, polish - .53, .068 * bow, -.18)
    place(track, polish, .19 * bell(root, 3.2, .81), -.12)
    phrase = [(0, 2.0, .25, -.12), (.28, 3.0, .16, .14),
              (.51, 10 / 3, .14, .28), (.97, 2.5, .14, .04),
              (2.03, 2.5, .10, .26), (2.36, 10 / 3, .095, .14),
              (2.83, 3.0, .08, -.10), (3.40, 4.0, .092, -.21)]
    for delay, ratio, level, pan in phrase:
        chime = level * aster_chime(root * ratio, min(2.0, 12 - polish - delay - .14))
        place(track, polish + delay, chime, pan)
        place(track, polish + delay + .14, .095 * chime, -pan)
    return track


def showcase(rng):
    track = np.zeros((round(9.5 * RATE), 2))
    # The camera approaches from the left. Each sound starts when its stone
    # first touches a tread, panned in the order heard across the three rows.
    seats = (392, 659, 494, 740, 523, 880, 587.33, 698.46, 554.37, 783.99, 349.23, 587.33)
    for i, pitch in enumerate(seats):
        pan = .23 * (i % 4 - 1.5)
        start = (22 + 7 * i) / FPS
        place(track, start, .073 * chip(pitch * 2, .8, rng), pan)
        place(track, start + .016, .094 * bell(pitch, .95, .22), pan)

    closure = 140 / FPS
    for pitch, level, tail in [(135, .23, .49), (269.3, .12, .75), (537.1, .064, 1.7)]:
        place(track, closure, level * bell(pitch, 4.8, tail))
    place(track, closure + .07, .051 * bell(805, 3.3, .71), .29)
    return track


def main():
    rng = np.random.default_rng(43)
    tracks = {name: exhibit(*settings, rng) for name, *settings in clips}
    tracks["showcase"] = showcase(rng)
    tracks["quartz_beer"] = quartz_beer(np.random.default_rng(67))
    tracks["kunzite"] = exhibit(10.5, 6, 349.23, .10, kunzite_cuts, np.random.default_rng(71))
    tracks["tanzanite"] = exhibit(11, 6.3, 466.16, -.10, tanzanite_cuts, np.random.default_rng(73))
    tracks["cats_eye"] = cabochon(10, 5.6, 415.30, cats_eye_cuts, True, np.random.default_rng(79))
    tracks["malachite"] = cabochon(10.5, 5.9, 261.63, malachite_cuts, False, np.random.default_rng(83))
    tracks["aurora_aster"] = aurora_aster(np.random.default_rng(89))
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
