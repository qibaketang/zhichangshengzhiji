"""Render the original Yunfan office loop and one-shots, using the Python standard library."""
import math
import random
import wave
from array import array
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets" / "fish"
OUT.mkdir(exist_ok=True)
R = 22050
BEAT = 60 / 120
sin, tau, exp = math.sin, math.tau, math.exp
rand = random.Random(1841)


def write(name, track, level):
    scale = level * 32767 / max(map(abs, track))
    data = array('h', (round(v * scale) for v in track))
    with wave.open(str(OUT / (name + ".wav")), "wb") as f:
        f.setparams((1, 2, R, 0, "NONE", ""))
        f.writeframes(data.tobytes())
    print("%-12s %6.2fs  peak %.2f  rms %.3f" %
          (name, len(track) / R, level, math.sqrt(sum(v*v for v in data)/len(data))/32767))


def tone(track, at, pitch, duration, vol, kind="pluck", slide=0):
    start = round(at * R)
    freq = 440 * 2 ** ((pitch - 69) / 12)
    for j in range(round(duration * R)):
        t = j / R
        p = tau * freq * t * (1 + slide * t / duration)
        env = min(1, t * 260, (duration - t) * 35)
        if kind == "bass":
            v = (sin(p) + .38*sin(2*p) + .23*sin(3*p)) * exp(-4*t)
        elif kind == "keys":
            v = sin(p + .64*sin(2*p)*exp(-9*t)) * exp(-4*t)
        elif kind == "bell":
            v = (sin(p) + .38*sin(2.01*p) + .15*sin(3.98*p)) * exp(-6*t)
        elif kind == "brush":
            v = (rand.uniform(-1, 1) + .2*sin(p)) * exp(-40*t)
        elif kind == "kick":
            v = sin(p + 8*(1-exp(-40*t))) * exp(-16*t)
        else:
            v = (sin(p)+.32*sin(2*p)+.22*sin(3*p)+.09*sin(6*p))*exp(-8*t)
        track[(start+j) % len(track)] += env * vol * v


# "老板往哪看" – 24 bars of swung, muted keys, walking bass, brushed backbeat and mallet answers.
chords = [
    (38, [53, 57, 60, 64]), (43, [53, 57, 59, 64]),
    (36, [52, 55, 59, 62]), (41, [52, 55, 57, 60]),
    (35, [50, 53, 57, 62]), (40, [50, 56, 59, 65]),
    (33, [48, 52, 55, 59]), (45, [49, 55, 58, 64])]
tunes = [
    [69, 72, 76, 74, 72], [71, 69, 67, 64], [67, 71, 74, 76, 79], [76, 72, 69],
    [74, 77, 81, 77, 74], [71, 68, 65, 64], [69, 72, 71, 67, 64], [70, 69, 67, 64],
    [77, 76, 72, 69], [67, 69, 71, 74, 76], [79, 76, 74], [72, 69, 67, 64, 60],
    [62, 65, 69, 71, 74], [77, 76, 74, 71], [72, 76, 79, 83, 81], [82, 81, 79, 76],
    [74, 72, 69], [71, 74, 76, 79], [83, 79, 76, 74, 71], [72, 76, 81],
    [77, 74, 71, 69], [68, 71, 74, 77, 76], [72, 71, 69, 64, 60], [61, 64, 67, 70]]
song = [0.] * round(96 * BEAT * R)
for bar, notes in enumerate(tunes):
    beat = bar * 4
    root, chord = chords[bar % 8]
    for b, n in zip([0, 1.58, 2, 3.58], [root, root+12, root+7, chords[(bar+1)%8][0]-1]):
        tone(song, (beat+b)*BEAT, n, .34 if int(b)==b else .17, .21, "bass")
    for b in ([.58, 2.58] if bar%2 else [0, 1.58, 3]):
        for k, n in enumerate(chord):
            tone(song, (beat+b)*BEAT+.009*k, n, .34, .055, "keys")
    for b in range(4):
        tone(song, (beat+b)*BEAT, 34 if b%2==0 else 52, .18, .118, "kick" if b%2==0 else "brush")
        tone(song, (beat+b+.58)*BEAT, 88, .11, .044, "brush")
    positions = {3:[0, .58, 2], 4:[.58, 1, 2.58, 3], 5:[0, .58, 1, 2, 2.58]}
    for b, n in zip(positions[len(notes)], notes):
        at = (beat+b)*BEAT
        tone(song, at, n, .38, .15, "bell" if 8<=bar<16 else "pluck")
        tone(song, at+.18, n, .32, .026, "keys")
write("sneak", song, .78)


def effect(name, kind, sequence, peak, bend=0):
    clip = [0.] * round((max(at + length for at, _, length in sequence) + .015) * R)
    for at, n, length in sequence:
        tone(clip, at, n, length, 1., kind, bend)
    write(name, clip, peak)


effect("splash", "keys", [(0, 69, .10), (.064, 76, .15)], .48, .40)
effect("switch", "brush", [(0, 70, .054), (.05, 63, .06)], .42)
effect("combo", "bell", [(0, 81, .12), (.082, 88, .19)], .37)
effect("alert", "bell", [(0, 84, .17), (.116, 90, .26)], .88, -.035)
effect("safe", "pluck", [(0, 67, .13), (.09, 72, .18)], .42)
effect("caught", "bass", [(0, 56, .23), (.19, 53, .23), (.40, 47, .58)], .83, -.12)
effect("win", "bell", [(0, 72, .35), (.105, 76, .36), (.21, 79, .38), (.32, 83, .39),
                        (.48, 84, .65), (.48, 79, .63), (.48, 76, .6)], .84)
