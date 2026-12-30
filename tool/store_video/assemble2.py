import json, math, subprocess, sys, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
out=sys.argv[1]; final=sys.argv[2]
R=48000; FPS=30; W,H=1080,1920
def load(path, ch=2):
    raw=subprocess.run(['ffmpeg','-v','quiet','-i',path,'-f','f32le','-ac',str(ch),'-ar',str(R),'-'],capture_output=True).stdout
    return np.frombuffer(raw,np.float32).reshape(-1,ch).copy()
log=json.load(open(out+'/log.json')); ev=log['events']; frames=log['frames']
appEnd=frames/FPS
scene={e['name']:e['t'] for e in ev if e['e']=='scene'}
END=2.8; total=appEnd+END-0.6
mix=np.zeros((int(total*R)+R,2),np.float32)
def fade(x,a=480,b=480):
    a=min(a,len(x)//2); b=min(b,len(x)//2)
    if a>0: x[:a]*=np.linspace(0,1,a,dtype=np.float32)[:,None]
    if b>0: x[-b:]*=np.linspace(1,0,b,dtype=np.float32)[:,None]
    return x
def put(x,t,g=1.0):
    i=int(round(t*R)); x=x[:max(0,len(mix)-i)]; mix[i:i+len(x)]+=x*g
# piano
loop=load(out+'/harmony_loop.wav')
first=[e for e in ev if e['e']=='piano'][0]; L=60/first['bpm']*first['numerator']
stop=[e['t'] for e in ev if e['e']=='pianoStop'][0]
segs=[]; prev=None
for e in ev:
    if e['e']!='step' or not e['playing'] or e['starting']: continue
    if prev is not None and e['step']==prev['step']: continue
    t=e['t']
    # a bar chosen while it plays is shown at once, but heard on the bar line the hand-over waits for
    ho=[h for h in ev if h['e']=='handOver' and abs(h['t']-t)<0.05]
    if ho: t+=ho[0]['wait']
    segs.append((t,e['step'])); prev=e
segs.sort()
for i,(t,s) in enumerate(segs):
    if t>=stop: break
    t1=min(segs[i+1][0] if i+1<len(segs) else stop, stop)
    a=int(s*L*R); n=int((t1-t)*R)+(240 if t1<stop else 0)
    chunk=loop[(np.arange(a,a+n))%len(loop)].copy()
    put(fade(chunk,120 if i else 9600, 120 if t1<stop else 7200),t)
# click
cstop=[e['t'] for e in ev if e['e']=='clickStop'][0]
for c in [e for e in ev if e['e']=='click']:
    w=load(out+'/'+c['wav']); t0=c['t']+c['delay']; n=int((cstop-t0)*R)
    if n>0: put(fade(w[np.arange(n)%len(w)].copy(),240,7200),t0)
# player: split where it jumps back or changes speed
track=load(out+'/track.wav')
rows=log['player']; segsP=[]; seg=None
for t,pl,pos,sp in rows:
    if pl and seg and pos>=seg[3]-1e-3 and abs(sp-seg[4])<1e-6: seg[1]=t; seg[3]=pos; continue
    if seg: segsP.append(seg); seg=None
    if pl: seg=[t-1/FPS,t,pos-sp/FPS,pos,sp]
if seg: segsP.append(seg)
pfade0=scene['tuner']-0.3; pfade1=scene['tuner']+0.9
for t0,t1,p0,p1,sp in segsP:
    src=track[int(p0*R):int((p1+0.3)*R)]
    st=subprocess.run(['ffmpeg','-v','quiet','-f','f32le','-ac','2','-ar',str(R),'-i','-','-af',f'atempo={sp}','-f','f32le','-'],input=src.tobytes(),capture_output=True).stdout
    x=np.frombuffer(st,np.float32).reshape(-1,2).copy()[:int((t1-t0)*R)+240]
    tt=t0+np.arange(len(x))/R
    g=np.clip((pfade1-tt)/(pfade1-pfade0),0,1).astype(np.float32)[:,None]
    put(fade(x,240,240)*g,t0,1.45)
# tuner
ts=[e['t'] for e in ev if e['e']=='tunerSound'][0]
tun=load(out+'/tuner.wav'); put(fade(tun,240,24000),ts,1.1)
mix=mix[:int(total*R)]
mix/=max(1e-6,np.abs(mix).max()/0.89)
subprocess.run(['ffmpeg','-v','quiet','-y','-f','f32le','-ac','2','-ar',str(R),'-i','-',out+'/sound2.wav'],input=mix.tobytes())
print('audio ok', total)

# ---------- picture
def ss(x): x=min(1,max(0,x)); return x*x*(3-2*x)
ebony=np.array([0x18,0x14,0x0F],np.float32); bronze=np.array([0xD4,0xA3,0x73],np.float32); ivory=np.array([0xF1,0xE8,0xD5],np.float32)
# the breathing bronze ground, worked out at quarter size
qy,qx=np.mgrid[0:H//4,0:W//4].astype(np.float32)
def ground(t):
    b=0.5+0.5*math.sin(2*math.pi*t/4.2)
    c1x,c1y=W/8+60*math.sin(t*0.35),H/8-40+50*math.cos(t*0.27)
    c2x,c2y=W/8-140*math.cos(t*0.21),H/8+330+60*math.sin(t*0.31)
    d1=((qx-c1x)**2+(qy-c1y)**2)/(170+25*b)**2
    d2=((qx-c2x)**2+(qy-c2y)**2)/(150)**2
    k=(0.20+0.10*b)*np.exp(-d1)+0.10*np.exp(-d2)
    img=ebony+(bronze-ebony)*k[:,:,None]
    return np.array(Image.fromarray(img.astype(np.uint8)).resize((W,H),Image.BILINEAR),np.float32)
# camera keyframes: time, scale (0.84 = whole phone in sight), focus in app pixels
T=scene; h=T['harmony']
K=[(0.0,0.70,540,960),(2.4,0.84,540,960),(3.9,1.06,540,760),(4.25,1.06,540,760),(4.8,1.18,540,1130),(7.4,1.18,540,1030),
   (7.95,0.84,540,960),(8.5,0.84,540,960),(9.0,1.18,540,700),(12.5,1.22,540,700),(13.0,0.84,540,960),
   (13.7,0.84,540,960),(14.3,1.12,540,760),(15.0,1.12,540,760),(15.4,1.0,620,1250),(16.6,1.0,620,1250),(17.2,1.14,540,800),
   (18.3,1.14,540,800),(18.4,0.84,540,960),(19.1,0.84,540,960),(19.7,1.25,540,640),(21.7,1.30,540,640)]
# move the keyframes by where the scenes really began
def cam(t):
    if t<=K[0][0]: return K[0][1:]
    for (a,*p),(b,*q) in zip(K,K[1:]):
        if a<=t<=b:
            k=ss((t-a)/(b-a)); return tuple(p[i]+(q[i]-p[i])*k for i in range(3))
    return K[-1][1:]
mask_full=Image.new('L',(W,H),0); ImageDraw.Draw(mask_full).rounded_rectangle((0,0,W-1,H-1),radius=52,fill=255)
shadow=Image.new('L',(W//4+60,H//4+60),0); ImageDraw.Draw(shadow).rounded_rectangle((30,30,W//4+30,H//4+30),radius=13,fill=255)
shadow=shadow.filter(ImageFilter.GaussianBlur(10))
mark=Image.open('/home/user/low-end/assets/brand/mark.png').convert('RGBA')
font=ImageFont.truetype('/home/user/low-end/assets/fonts/Edwin-Bold.otf',120)
txt=Image.new('L',(W,200),0); d=ImageDraw.Draw(txt); w=d.textlength('Low End',font=font); d.text(((W-w)/2,20),'Low End',font=font,fill=255)
txt=np.array(txt,np.float32)/255
def card(fr,t,k_in,scale):
    # the lion with a soft bronze halo, and the name under it
    if k_in<=0: return fr
    s=int(760*scale); m=mark.resize((s,s),Image.LANCZOS); a=np.array(m,np.float32)
    al=a[:,:,3:]/255*k_in
    halo=Image.fromarray((a[:,:,3]).astype(np.uint8)).resize((s//4,s//4)).filter(ImageFilter.GaussianBlur(12)).resize((s,s),Image.BILINEAR)
    hal=np.array(halo,np.float32)[:,:,None]/255*0.55*k_in*(0.8+0.2*math.sin(t*2.2))
    x0=(W-s)//2; y0=760-s//2
    x1,y1=max(0,x0),max(0,y0); x2,y2=min(W,x0+s),min(H,y0+s)
    sub=fr[y1:y2,x1:x2]; sl=(slice(y1-y0,y2-y0),slice(x1-x0,x2-x0))
    sub[:]=sub*(1-hal[sl])+bronze*hal[sl]
    sub[:]=sub*(1-al[sl])+a[sl][:,:,:3]*al[sl]
    ty=760+380; ta=txt[:,:,None]*k_in
    fr[ty:ty+200]=fr[ty:ty+200]*(1-ta)+ivory*ta
    return fr
dec=subprocess.Popen(['ffmpeg','-v','quiet','-i',out+'/app.mp4','-f','rawvideo','-pix_fmt','rgb24','-'],stdout=subprocess.PIPE)
enc=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-i',out+'/sound2.wav',
  '-c:v','libx264','-preset','slow','-crf','18','-pix_fmt','yuv420p','-c:a','aac','-b:a','192k','-movflags','+faststart','-shortest',final],stdin=subprocess.PIPE)
nframes=int(total*FPS); app=None; endStart=appEnd-0.6
for n in range(nframes):
    t=(n+1)/FPS
    if t<=appEnd+1e-6:
        raw=dec.stdout.read(W*H*3)
        if len(raw)==W*H*3: app=Image.frombytes('RGB',(W,H),raw)
    fr=ground(t)
    # the phone, from the opening to the closing
    pa=ss((t-1.5)/0.8)*(1-ss((t-endStart)/0.6))
    if pa>0 and app is not None:
        s,fx,fy=cam(min(t,appEnd))
        if t>endStart: s*=1-0.25*ss((t-endStart)/0.6)
        sw,sh=int(W*s),int(H*s)
        # where the app's focus lands: the centre, but never past the phone's edge when zoomed in
        ox=W/2-fx*s; oy=H/2-fy*s
        if s>=1: ox=min(0,max(W-sw,ox)); oy=min(0,max(H-sh,oy))
        else: ox=(W-sw)/2; oy=(H-sh)/2+ (fy-960)*0
        ox,oy=int(ox),int(oy)
        im=app.resize((sw,sh),Image.BILINEAR); mk=mask_full.resize((sw,sh),Image.BILINEAR)
        canvas=Image.fromarray(fr.astype(np.uint8))
        if s<1.0:
            sh_=shadow.resize((sw+int(240*s),sh+int(240*s)),Image.BILINEAR)
            dark=Image.new('RGB',sh_.size,(5,4,3))
            canvas.paste(dark,(ox-int(120*s),oy-int(120*s)+18),Image.fromarray((np.array(sh_,np.float32)*0.7*pa).astype(np.uint8)))
        mk=Image.fromarray((np.array(mk,np.float32)*pa).astype(np.uint8))
        canvas.paste(im,(ox,oy),mk)
        fr=np.array(canvas,np.float32)
    # opening card, then closing card
    if t<2.3:
        k=ss(t/0.6)*(1-ss((t-1.5)/0.7)); fr=card(fr,t,k,0.85+0.15*ss(t/1.4)+0.1*ss((t-1.5)/0.7))
    if t>endStart+0.3:
        k=ss((t-endStart-0.3)/0.7); fr=card(fr,t,k,0.9+0.1*ss((t-endStart-0.3)/1.5))
    enc.stdin.write(fr.astype(np.uint8).tobytes())
enc.stdin.close(); enc.wait(); print('frames',nframes)
