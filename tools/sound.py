"""Rebuild original sound bank with numpy, scipy and ffmpeg."""
import numpy as np
from scipy.signal import butter,sosfilt
import subprocess as sp
from pathlib import Path
out=Path(__file__).resolve().parents[1]/'game/audio'
rng=np.random.default_rng(42)
sr=24000
def time(n):return np.arange(int(sr*n))/sr
def noise(n,f):return sosfilt(butter(2,f,fs=sr,output='sos'),rng.normal(size=n))
def wave(t,f):return np.sin(2*np.pi*t*f)
def save(name,x):
    x=x/(np.max(abs(x))+1e-6)*.78
    sp.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(sr),'-i','-','-c:a','libvorbis','-q:a','4',str(out/(name+'.ogg'))],input=x.astype('<f4').tobytes(),check=True)
def mix(x,y,at):
    i=int(sr*at)
    x[i:i+len(y)]+=y[:max(0,len(x)-i)]
def bell(f,n,decay):
    t=time(n)
    return sum(a*wave(t,f*b) for a,b in [(1,1),(.48,1.005),(.36,2.01),(.22,3.98),(.1,6.1)])*np.exp(-decay*t)*(1-np.exp(-300*t))*np.minimum(1,(n-t)*10)
for name,n in [('night',64),('menu',24),('pair',8),('shore',21)]:
    t=time(n)
    x=noise(len(t),310)*.17+noise(len(t),3000)*.014
    if name=='pair':
        for i in range(16):
            mix(x,bell([146.8,155.56,146.8,110][i//4],.48,10),i*.5)
    else:
        for i in range(0,n,4):
            f=[73.416,77.78,58.27,73.416][i//4%4]
            if name=='shore':f=[73.416,110,98,73.416][i//4%4]
            u=time(7)
            mix(x,(wave(u,f)+.4*wave(u,1.501*f)+.32*wave(u,2.013*f))*.24*np.sin(np.pi*u/7)**2,i)
        for i in range(1,n-3,6 if name!='night' else 15):
            for j,f in enumerate([293.66,329.63 if name=='shore' else 311.13,440,369.99 if name=='shore' else 220]):
                mix(x,bell(f,4,1.5)*(.17 if name=='night' else .5),i+[0,.375,.75,2.25][j])
    for d,k in [(.127,.22),(.21,.17),(.409,.22),(.351,.24)]:
        x[int(d*sr):]+=k*x[:-int(d*sr)]
    save(name,x*np.minimum(1,np.minimum(t,n-t)*3))
for name,n,f,k in [('tick',.11,1500,52),('impact',.56,100,13),('turn',.48,3200,6),('erased',1.25,1450,3),('ghost',2,700,1.2),('knock',.62,180,13)]:
    t=time(n)
    x=noise(len(t),f)*np.exp(-t*k)
    if name in ['turn','erased','ghost']: x*=np.sin(t*np.pi/n)*(1+.5*wave(t,8))
    if name in ['impact','knock']: x+=(.75*wave(t,f*.8)+.3*wave(t,f*1.41)+noise(len(t),4400)*np.exp(-70*t))*np.exp(-t*k)
    if name=='impact': x+=bell(679,n,9)*.13
    if name=='ghost': x+=wave(t,290+2*np.sin(t*5))*.06*np.sin(t*np.pi/n)
    if name=='erased': x+=wave(t,120-t*22)*np.sin(t*np.pi/n)*.15
    save(name,x)
save('clean',bell(988,1.4,4)+bell(1481,1.4,6)*.4)
save('coin',bell(1700,.7,9)+np.roll(bell(2060,.7,11),2700))
