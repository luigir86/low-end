# Makes assets/violin/a4_left.flac and a4_right.flac, the tuning fork's violin A,
# from the University of Iowa recording: see tool/violin_samples.md.
# Usage: python3 tool/prepare_violin.py Violin.arco.mf.sulA.A4B4.aiff assets/violin
import numpy as np, sys, wave
sr=48000
import subprocess
src,out=sys.argv[1],sys.argv[2]
raw=subprocess.run(['ffmpeg','-loglevel','error','-i',src,'-ac','1','-ar','48000','-f','f32le','-'],capture_output=True,check=True).stdout
x=np.frombuffer(raw,dtype=np.float32).astype(np.float64)
def interp(sig,pos):
    i=np.floor(pos).astype(int); f=pos-i; i=np.clip(i,1,len(sig)-3)
    y0,y1,y2,y3=sig[i-1],sig[i],sig[i+1],sig[i+2]
    return y1+0.5*f*(y2-y0+f*(2*y0-5*y1+4*y2-y3+f*(3*(y1-y2)+y3-y0)))
def f0_at(seg):
    s=seg-seg.mean(); c=np.correlate(s,s,'full')[len(s)-1:]
    lo,hi=int(sr/600),int(sr/350); k=lo+np.argmax(c[lo:hi]); a,b,cc=c[k-1],c[k],c[k+1]; return sr/(k+0.5*(a-cc)/(a-2*b+cc))
def straighten(note,passes=3):
    for _ in range(passes):
        cen=[];ff=[]
        for i in range(0,len(note)-1440,240): cen.append(i+720); ff.append(f0_at(note[i:i+1440]))
        cen=np.array(cen);ff=np.array(ff);med=np.median(ff);ff[np.abs(1200*np.log2(ff/med))>20]=med
        ff=np.convolve(np.pad(ff,(2,2),mode='edge'),np.ones(5)/5,'valid'); f_t=np.interp(np.arange(len(note)),cen,ff)
        pos=np.cumsum(440.0/f_t); pos=pos[pos<len(note)-3]; note=interp(note,pos)
    return note
def eq(sig,bands):
    n=len(sig); F=np.fft.rfft(sig); f=np.fft.rfftfreq(n,1/sr); g=np.ones_like(f)
    for fc,db,q in bands:
        if q=='hs': g*=10**((db/20)/(1+(fc/np.maximum(f,1))**2))
        else: bw=fc/q; g*=10**((db/20)*np.exp(-0.5*((f-fc)/(bw/2))**2))
    return np.fft.irfft(F*g,n)
def env(sig,ms):
    n=int(ms/1000*sr); k=np.hanning(n); k/=k.sum(); return np.sqrt(np.convolve(sig**2,k,'same'))+1e-9
note=straighten(x[int(2.40*sr):int(8.0*sr)])
note=eq(note,[(2300,2.5,1.2),(3300,2.0,1.2),(9000,-4,'hs')])   # bridge hill up, soft top; no useless 280 Hz boost
# attack = first 0.45 s as recorded; sustain = 0.6..5.3 s, swell evened to <=2 dB
on=int(0.45*sr); s0,s1=int(0.6*sr),int(5.3*sr)
e=env(note,700); tgt=np.median(e[s0:s1])
g=(tgt/e)**0.85; g[:s0]=np.linspace(1,g[s0],s0)
note=note*g
sus=note[s0:s1]
down=sus; up=sus[::-1].copy()       # the up-bow: the same steady tone, turned round (fades where the down-bow grows)
xf=int(0.15*sr)
def bowjoin(a,b,dip_db=2.5):
    t=np.linspace(0,1,xf); dip=1-(1-10**(-dip_db/20))*np.sin(np.pi*t)    # a small breath at the turn of the bow
    fo=np.cos(t*np.pi/2); fi=np.sin(t*np.pi/2)
    return np.concatenate([a[:-xf],(a[-xf:]*fo+b[:xf]*fi)*dip,b[xf:]])
# endless loop: down + up, and the turn back to down inside the loop too
cyc=bowjoin(down,up); 
loop=np.concatenate([cyc[xf:-xf], ((cyc[-xf:]*np.cos(np.linspace(0,np.pi/2,xf))+cyc[:xf]*np.sin(np.linspace(0,np.pi/2,xf)))*(1-(1-10**(-2.5/20))*np.sin(np.pi*np.linspace(0,1,xf))))])
# hall, wrapped round the loop so it repeats without a seam
rng=np.random.default_rng(11)
def ir(t60=2.3,pre=0.022):
    n=int((t60+pre)*sr); t=np.arange(n)/sr; outs=[]
    for ch in range(2):
        r=rng.standard_normal(n)*10**(-3*np.maximum(t-pre,0)/t60); r[:int(pre*sr)]=0
        r=eq(r,[(4000,-6,'hs')])
        for d,a in [(0.011,0.5),(0.017,0.4),(0.023,0.35),(0.031,0.3),(0.041,0.25)]:
            j=int((d+rng.uniform(-0.003,0.003))*sr); r[j]+=a*np.sqrt(np.sum(r**2))/30
        outs.append(r/np.sqrt(np.sum(r**2)))
    return outs
IR=ir(); mix=0.40
def wet_circ(sig):
    n=len(sig); res=[]
    for r in IR:
        rr=np.zeros(n); 
        for k in range(0,len(r),n): seg=r[k:k+n]; rr[:len(seg)]+=seg    # fold the IR onto the loop length
        res.append(np.fft.irfft(np.fft.rfft(sig)*np.fft.rfft(rr),n))
    return np.stack(res,1)
def wet_lin(sig):
    m=len(sig)+len(IR[0]); return np.stack([np.fft.irfft(np.fft.rfft(sig,m)*np.fft.rfft(r,m),m)[:len(sig)] for r in IR],1)
def norm(v): return v/np.sqrt(np.mean(v**2))
Lw=wet_circ(loop); Ld=np.stack([loop,loop],1)
k_d=1/np.sqrt(np.mean(loop**2)); k_w=1/np.sqrt(np.mean(Lw**2))
loopS=(1-mix)*Ld*k_d+mix*Lw*k_w
# the start: attack into the loop (attack's own reverb added linearly)
att=note[:on+xf]; a_fade=np.concatenate([att[:-xf],att[-xf:]*np.cos(np.linspace(0,np.pi/2,xf))])
A=np.stack([a_fade,a_fade],1)*k_d*(1-mix)+wet_lin(np.concatenate([a_fade,np.zeros(len(loop))]))[:len(a_fade)]*k_w*mix
startL=loopS[:xf]*np.sin(np.linspace(0,np.pi/2,xf))[:,None]
start=np.concatenate([A[:-xf],A[-xf:]+startL])
# One file: the attack, then the loop turned round so that it starts just
# after the attack's crossfade; the app loops from loop_start to the end.
head=start[:-xf]; over=start[-xf:]
rot=np.concatenate([loopS[xf:],loopS[:xf]])
f=np.concatenate([head,over,rot]); loop_start=len(head)+xf
f=f/np.sqrt(np.mean(f**2,0))*np.sqrt(np.mean(f**2))   # both sides as loud: the violin in the centre
# as loud as the synthetic tone it replaces (RMS of DroneSound.loop at 440 Hz)
rng2=np.random.default_rng(7); root=440.0; rootCycles=180*max(1,round(2*root/180)); length=round(rootCycles*sr/root)
i=np.arange(length); lp=np.zeros(length); h=1
while h*root<5000 and h<=24:
    amp=h**-1.4*(1.3 if h in (2,3) else 1.0); br=1+rng2.integers(2); bph=rng2.random()*2*np.pi; ph=rng2.random()*2*np.pi
    lp+=amp*(1+0.25*np.sin(bph+2*np.pi*br*i/length))*np.sin(ph+2*np.pi*h*rootCycles*i/length); h+=1
lp*=0.85/np.abs(lp).max(); target=np.sqrt(np.mean(lp**2))
f=f*target/np.sqrt(np.mean(f[loop_start:]**2))
# a recorded violin has higher peaks than the tone: kept just below full scale
if np.abs(f).max()>0.95: f*=0.95/np.abs(f).max()
print('violin rms %.3f'%np.sqrt(np.mean(f[loop_start:]**2)))
print('peak %.3f, drone rms %.3f'%(np.abs(f).max(),target))
assert np.abs(f).max()<0.99
for ch,name in ((0,'a4_left'),(1,'a4_right')):
    pcm=(np.clip(f[:,ch],-1,1)*32767).round().astype('<i2').tobytes()
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','s16le','-ar','48000','-ac','1','-i','-','-compression_level','12',out+'/'+name+'.flac'],input=pcm,check=True)
print('frames %d, loop start frame %d (%.4f s), loop %.3f s'%(len(f),loop_start,loop_start/sr,(len(f)-loop_start)/sr))
