import subprocess, numpy as np, sys
R=48000
def load(path, ch=2):
    raw=subprocess.run(['ffmpeg','-v','quiet','-i',path,'-f','f32le','-ac',str(ch),'-ar',str(R),'-'],capture_output=True).stdout
    return np.frombuffer(raw,np.float32).reshape(-1,ch).copy()
def save(path, x):
    x=np.clip(x,-1,1)
    ch = 1 if x.ndim==1 else x.shape[1]
    subprocess.run(['ffmpeg','-v','quiet','-y','-f','f32le','-ac',str(ch),'-ar',str(R),'-i','-',path],input=x.astype(np.float32).tobytes())
d='/mnt/project-files/audio-demo/nuovi-giri/'
a=load(d+'2_vamp_dorico_la_arpeggio.wav'); b=load(d+'2_vamp_dorico_la_battito.wav')
track=np.concatenate([a*0.8,b])
track/= np.abs(track).max()/0.89
save('/tmp/video/out/track.wav',track)
m=np.abs(track).max(1)
n=len(m)//480
peaks=(m[:n*480].reshape(n,480).max(1)*32767).astype(np.uint16)
peaks.tofile('/tmp/video/out/peaks.u16'); print('track s',len(track)/R,'peaks',n)
# tuner: open A string (A1) plucked twice; the first flat, the peg brought up while it rings
s=load('/home/user/low-end/assets/bass/A1v4t1.flac',1)[:,0]
def pluck(cents_fn, dur):
    out=np.zeros(int(dur*R),np.float32); pos=0.0
    for i in range(len(out)):
        if pos>=len(s)-1: break
        k=int(pos); f=pos-k
        out[i]=s[k]*(1-f)+s[k+1]*f
        pos+=2**(cents_fn(i/R)/1200)
    return out
# the recording's own pitch, measured every 0.1 s (cents from A1), so that the string can be held where wanted
mt=np.arange(0.2,1.85,0.1)
mc=np.array([-1.7,3.0,5.9,2.7,2.5,-2.8,1.3,-3.6,-3.2,-8.3,-8.9,-11.7,-11.8,-10.4,-9.4,-4.2,-4.3])
mc=np.convolve(np.pad(mc,1,mode='edge'),[0.25,0.5,0.25],'valid')
own=lambda t: float(np.interp(t,mt,mc))
def glide(t):
    want=-28.0 if t<0.3 else (-28.0+28.0*min(1,(t-0.3)/0.8)**0.8)
    return want-own(t)
p1=pluck(glide,1.85); p2=pluck(lambda t: -own(t),1.85)
for p in (p1,p2): p[-2400:]*=np.linspace(1,0,2400,dtype=np.float32)
tun=np.zeros(int(3.9*R),np.float32)
tun[:len(p1)]+=p1; o=int(1.9*R); tun[o:o+len(p2)]+=p2
tun/=np.abs(tun).max()/0.8
save('/tmp/video/out/tuner.wav',tun)
r16=subprocess.run(['ffmpeg','-v','quiet','-f','f32le','-ac','1','-ar',str(R),'-i','-','-f','f32le','-ar','16000','-'],input=tun.tobytes(),capture_output=True).stdout
open('/tmp/video/out/tuner16k.f32','wb').write(r16); print('tuner ok', len(r16)//4)
