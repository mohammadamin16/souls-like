from array import array
from pathlib import Path
import wave, math, random
sr=22050
def render(name,duration):
    rng=random.Random(name)
    buff=array('h')
    low=drift=0.0
    for i in range(int(sr*duration)):
        t=i/sr
        n=rng.uniform(-1,1)
        low+=0.055*(n-low)
        drift+=0.003*(n-drift)
        if name=='storm':
            cyc=math.tau*t/duration
            amp=0.6+0.28*math.sin(cyc)+0.14*math.cos(2*cyc)
            y=amp*(0.032*math.sin(44*math.tau*t+0.9*math.sin(cyc))+0.046*math.sin(55*math.tau*t)+0.62*drift+0.14*low)
        elif name=='thunder':
            e=math.exp(-2.7*t)
            y=e*(1.4*low+2.1*drift+0.35*math.sin(2*math.pi*(52*t-7*t*t)))+0.6*math.exp(-25*t)*n
        elif name=='warning':
            e=math.sin(math.pi*t/duration)**1.3
            y=e*(0.12*math.sin(2*math.pi*(156*t+130*t*t))+0.12*math.sin(2*math.pi*(159*t+130*t*t))+0.36*low)
        elif name=='steel':
            y=math.exp(-7*t)*(0.21*math.sin(t*5100)+0.11*math.sin(t*7309)+0.28*low)+0.65*math.exp(-27*t)*n
        elif name=='swish':
            y=math.sin(math.pi*t/duration)**2*(low*1.15+n*0.08)
        elif name=='hurt':
            y=math.exp(-10*t)*(0.47*math.sin(2*math.pi*(101*t-65*t*t))+n*0.14+low)
        edge=min(1,t/0.004,(duration-t)/0.025)
        buff.append(round(max(-1,min(1,y*edge))*31000))
    with wave.open(str(Path('art/sound')/(name+'.wav')),'wb') as out:
        out.setparams((1,2,sr,0,'NONE','not compressed'))
        out.writeframes(buff.tobytes())
for name, duration in [('storm',8),('warning',0.84),('thunder',1.9),('steel',0.44),('swish',0.38),('hurt',0.48)]:
    render(name,duration)
