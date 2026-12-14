import math, random, wave, array
from pathlib import Path
R=22050
random.seed(372)
PI2=math.tau
S=math.sin
def note(start,midi,length,gain,kind=0):
    freq=440*2**((midi-69)/12)
    omega=PI2*freq/R
    loc=round(start*R)
    n=round(length*R)
    for j in range(n):
        t=j/R
        p=j*omega
        env=min(1,t*105,(n-j)/R*9)*math.exp(-t*(3.8 if kind==1 else 1.8))
        if kind==0: wave=S(p)+.3*S(2*p+.23*S(3*p))+.13*S(3*p)
        elif kind==1: wave=S(p)+.42*S(2*p)+.21*S(4*p)
        elif kind==2: wave=.77*S(p)+.15*S(3*p)+.06*S(5*p)
        else: wave=.74*S(p)+.28*S(3*p)+.13*S(5*p)+.08*S(7*p)
        track[(loc+j)%len(track)]+=gain*env*wave
def drum(at,kind):
    for j in range(int(.24*R)):
        t=j/R
        noise=random.uniform(-1,1)
        if kind==0: v=.115*S(PI2*(65*t-65*t*t))*math.exp(-18*t)
        elif kind==1: v=(.023*noise+.024*S(PI2*185*t))*math.exp(-24*t)
        else: v=.021*noise*math.exp(-56*t)
        track[(int(at*R)+j)%len(track)]+=v
def output(name):
    with wave.open("assets/"+name+".wav","wb") as f:
        f.setparams((1,2,R,0,"NONE","NONE"))
        f.writeframes(array.array("h",(int(math.tanh(v*1.25)*32767) for v in track)).tobytes())
beat=60/96
track=[0.0]*round(beat*4*24*R)
chords=[(41,57,60,64,67),(43,59,62,65,69),(40,55,59,62,67),(45,55,60,64,71),
        (38,57,60,65,72),(43,55,59,64,69),(36,55,59,62,64),(36,55,58,62,64)]
melody=[
[76,0,79,0,0,81,79,0],[74,0,0,0,71,72,74,0],[71,0,67,0,0,71,74,0],[76,0,0,0,0,0,0,0],
[69,0,72,0,76,0,77,0],[74,0,0,0,0,72,71,0],[67,0,0,0,69,0,71,0],[72,0,0,0,0,0,0,0],
[81,0,79,0,76,0,72,0],[74,76,0,0,79,0,0,0],[76,0,74,0,71,0,67,0],[69,0,0,0,72,0,76,0],
[77,0,0,0,0,76,72,0],[71,0,0,67,0,69,71,0],[72,0,0,0,0,0,0,0],[0,0,0,0,67,0,69,0]]
for bar in range(24):
    a=beat*4*bar
    ch=chords[bar%8]
    for j,pitch in enumerate(ch[1:]):
        note(a+.018*j,pitch,1.75,.058)
        if bar%3!=1: note(a+beat*2.58+.015*j,pitch,.73,.029)
    for n in [0,1.55,2.5]: note(a+beat*n,ch[0]+(7 if n==1.55 else 0),.75,.13,2)
    for j in range(8):
        t=a+beat*(j*.5+.055*(j%2))
        if bar<16:
            pitch=melody[bar][j]
            if pitch:
                note(t,pitch,.86,.113,1)
                note(t+beat*.75,pitch,.59,.022,1)
        elif j in [0,2,3,5,6]:
            note(t,ch[[1,4,2,4,3,2,4,1][j]]+12,1,.062,1)
        if bar<16 or bar>=20:
            drum(t,0 if j in [0,5] else (1 if j in [2,6] else 2))
output("coast")
for name,notes,speed in [("select",[76,83],.045),("bonus",[72,76,79,83,88],.095),("rest",[79,76,72,67],.19),("bad",[65,61,55],.15)]:
    track=[0.0]*int((len(notes)*speed+.35)*R)
    for i,p in enumerate(notes): note(i*speed,p,speed+.07 if name=="select" else .38,.2,3 if name=="select" else 1)
    output(name)
