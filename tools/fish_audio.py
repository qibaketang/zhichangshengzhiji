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
effect("safe", "pluck", [(0, 67, .13), (.09, 72, .18)], .42)
effect("caught", "bass", [(0, 56, .23), (.19, 53, .23), (.40, 47, .58)], .83, -.12)
effect("win", "bell", [(0, 72, .35), (.105, 76, .36), (.21, 79, .38), (.32, 83, .39),
                        (.48, 84, .65), (.48, 79, .63), (.48, 76, .6)], .84)


# A parallel eight-bar rhythm follows the same 120 BPM harmony. Godot raises
# this layer as the streak grows, then fades it out when work resumes.
groove = [0.] * round(32 * BEAT * R)
for bar, (root, chord) in enumerate(chords):
    for b, index in zip([.58, 1, 1.58, 2.58, 3.58], [0, 1, 3, 2, 1]):
        at = (bar * 4 + b) * BEAT
        tone(groove, at, chord[index] + 12, .14, .13, "pluck")
        tone(groove, at + .045, chord[index], .1, .035, "keys")
    for b in range(4):
        at = (bar * 4 + b) * BEAT
        tone(groove, at, root + 12, .115, .122, "bass")
        tone(groove, at + .16, 84, .07, .046, "brush")
        tone(groove, at + .29, 78, .08, .074, "brush")
write("groove", groove, .65)

# Short, low wooden taps during work. Detuned damped resonances give each
# key a different weight and a quieter mechanical return.
for idx, offsets in enumerate([[0, .104, .235], [0, .15], [0, .086, .208, .32]]):
    keys = [0.] * round((offsets[-1] + .16) * R)
    for at in offsets:
        base = rand.uniform(390, 525)
        gain = rand.uniform(.66, 1.)
        for dt, scale in [(0., 1.), (.062, .46)]:
            for i in range(round(.087 * R)):
                t = i / R
                p = tau * t * base * (1.23 if dt else 1)
                v = .39 * sin(p) + .23 * sin(2.13*p) + .17 * sin(4.27*p)
                v += rand.uniform(-1, 1) * exp(-145*t)
                keys[round((at+dt)*R)+i] += gain * scale * v * exp(-76*t) * min(1, 2500*t)
    write("keys"+str(idx), keys, .45)

effect("point", "keys", [(0, 74, .11)], .33, .19)
effect("proud", "pluck", [(0, 72, .15), (.08, 76, .14), (.16, 79, .26), (.16, 83, .23)], .63)
effect("cover", "keys", [(0, 64, .11), (.07, 71, .18), (.16, 76, .25)], .56, .018)
effect("ready", "pluck", [(0, 60, .12), (.11, 67, .12), (.22, 72, .28)], .62)
effect("combo2", "bell", [(0, 76, .18), (.069, 81, .21), (.14, 84, .28)], .49)
effect("combo3", "bell", [(0, 76, .15), (.058, 79, .16), (.12, 83, .2), (.18, 86, .31)], .55)
effect("combo4", "bell", [(0, 76, .17), (.05, 79, .19), (.10, 83, .19),
                         (.15, 86, .25), (.21, 88, .38), (.21, 81, .41)], .64)


# Two bands of filtered noise for the fabric, with a muted clipboard knock.
# All three turn types use the same clip. The sound never announces a check.
def fabric(name, duration, swipes, knock, peak):
    track = [0.] * round(duration*R)
    for at, length, amount in swipes:
        bass, body, air = 0., 0., 0.
        for j in range(round(length*R)):
            x = j / (length*R)
            noise = rand.uniform(-1, 1)
            bass += .044 * (noise - bass)
            body += (.25 + .10*x) * (noise - body)
            air += .60 * (noise - air)
            grain = 1 + .17*sin(44*x) + .08*sin(117*x)
            track[round(at*R)+j] += amount * sin(math.pi*x)**2 * grain * (body-bass + .25*(air-body))
    if knock:
        tone(track, .086, 47, .105, .33, "bass", -.14)
        tone(track, .098, 60, .08, .12, "pluck")
    write(name, track, peak)


fabric("rustle", .40, [(0, .21, .65), (.16, .22, .42)], False, .48)
fabric("turn", .26, [(0, .14, 1.), (.054, .19, .64)], True, .67)
effect("bluff", "pluck", [(0, 71, .14), (.066, 76, .19), (.134, 83, .32)], .56)
