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
def glide(t):
    # the recording itself is about 11 cents flat
    if t<0.3: return -28.0
    if t<1.1: return -28.0+39.0*((t-0.3)/0.8)**0.8
    return 11.0
p1=pluck(glide,2.6)
tun=p1.copy()
tun/=np.abs(tun).max()/0.8
save('/tmp/video/out/tuner.wav',tun)
r16=subprocess.run(['ffmpeg','-v','quiet','-f','f32le','-ac','1','-ar',str(R),'-i','-','-f','f32le','-ar','16000','-'],input=tun.tobytes(),capture_output=True).stdout
open('/tmp/video/out/tuner16k.f32','wb').write(r16); print('tuner ok', len(r16)//4)
