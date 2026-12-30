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
END=2.0; total=appEnd+END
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
    ring=int(1.8*R) if t1>=stop else 240
    a=int(s*L*R); n=int((t1-t)*R)+ring
    chunk=loop[(np.arange(a,a+n))%len(loop)].copy()
    if t1>=stop: chunk[-ring:]*=(np.linspace(1,0,ring,dtype=np.float32)**2)[:,None]
    put(fade(chunk,120 if i else 9600, 120),t)
# click
cstop=[e['t'] for e in ev if e['e']=='clickStop'][0]
for c in [e for e in ev if e['e']=='click']:
    w=load(out+'/'+c['wav']); t0=c['t']+c['delay']; n=int((cstop-t0)*R)
    if n>0: put(fade(w[np.arange(n)%len(w)].copy(),240,240),t0)
# player: split where it jumps back or changes speed
track=load(out+'/track.wav')
rows=log['player']; segsP=[]; seg=None
for t,pl,pos,sp in rows:
    if pl and seg and pos>=seg[3]-1e-3 and abs(sp-seg[4])<1e-6: seg[1]=t; seg[3]=pos; continue
    if seg: segsP.append(seg); seg=None
    if pl: seg=[t-1/FPS,t,pos-sp/FPS,pos,sp]
if seg: segsP.append(seg)
pfade0=1e9; pfade1=1e9+1
for t0,t1,p0,p1,sp in segsP:
    src=track[int(p0*R):int((p1+0.3)*R)]
    st=subprocess.run(['ffmpeg','-v','quiet','-f','f32le','-ac','2','-ar',str(R),'-i','-','-af',f'atempo={sp}','-f','f32le','-'],input=src.tobytes(),capture_output=True).stdout
    x=np.frombuffer(st,np.float32).reshape(-1,2).copy()[:int((t1-t0)*R)+240]
    tt=t0+np.arange(len(x))/R
    g=np.clip((pfade1-tt)/(pfade1-pfade0),0,1).astype(np.float32)[:,None]
    put(fade(x,240,2400)*g,t0,1.45)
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
LY=860
qy,qx=np.mgrid[0:H//4,0:W//4].astype(np.float32)
def ground(t):
    b=0.5+0.5*math.sin(2*math.pi*t/4.2)
    c1x,c1y=W/8+4*math.sin(t*0.35),LY/4+4*math.cos(t*0.27)
    c2x,c2y=W/8-120*math.cos(t*0.21),H/8+300+50*math.sin(t*0.31)
    d1=((qx-c1x)**2+(qy-c1y)**2)/(170+25*b)**2
    d2=((qx-c2x)**2+(qy-c2y)**2)/(150)**2
    k=(0.20+0.10*b)*np.exp(-d1)+0.10*np.exp(-d2)
    img=ebony+(bronze-ebony)*k[:,:,None]
    return np.array(Image.fromarray(img.astype(np.uint8)).resize((W,H),Image.BILINEAR),np.float32)
# camera keyframes: time, scale (0.84 = whole phone in sight), focus in app pixels
T=scene; h=T['harmony']
B=0.88
K=[(0.0,0.74,540,960),(2.4,B,540,960)]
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
    x0=(W-s)//2; y0=LY-s//2
    x1,y1=max(0,x0),max(0,y0); x2,y2=min(W,x0+s),min(H,y0+s)
    sub=fr[y1:y2,x1:x2]; sl=(slice(y1-y0,y2-y0),slice(x1-x0,x2-x0))
    sub[:]=sub*(1-hal[sl])+bronze*hal[sl]
    sub[:]=sub*(1-al[sl])+a[sl][:,:,:3]*al[sl]
    ty=LY+330; ta=txt[:,:,None]*k_in
    fr[ty:ty+200]=fr[ty:ty+200]*(1-ta)+ivory*ta
    return fr
dec=subprocess.Popen(['ffmpeg','-v','quiet','-i',out+'/app.mp4','-f','rawvideo','-pix_fmt','rgb24','-'],stdout=subprocess.PIPE)
enc=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-i',out+'/sound2.wav',
  '-c:v','libx264','-preset','slow','-crf','18','-pix_fmt','yuv420p','-c:a','aac','-b:a','192k','-movflags','+faststart','-shortest',final],stdin=subprocess.PIPE)
cards=[(0.0,2.0,None)]
for e in ev:
    if e['e']=='card' and e['name']!='opening':
        t0=2.0 if e['name']=='Harmony' else e['t']
        cards.append((t0,t0+e['length'],e['name']))
tf=ImageFont.truetype('/home/user/low-end/assets/fonts/Edwin-Bold.otf',140)
def title(text):
    im=Image.new('L',(W,260),0); d=ImageDraw.Draw(im); w=d.textlength(text,font=tf)
    d.text(((W-w)/2,40),text,font=tf,fill=255); return np.array(im,np.float32)/255
TT={n:title(n) for _,_,n in cards if n}
def put_title(fr,name,k,t):
    if k<=0: return fr
    y=LY-130; al=TT[name][:,:,None]*k
    fr[y:y+260]=fr[y:y+260]*(1-al)+ivory*al; return fr
nframes=int(total*FPS); app=None; endStart=appEnd
for n in range(nframes):
    t=(n+1)/FPS
    if t<=appEnd+1e-6:
        raw=dec.stdout.read(W*H*3)
        if len(raw)==W*H*3: app=Image.frombytes('RGB',(W,H),raw)
    g=ground(t); fr=g.copy()
    # the phone, whole, on the bronze ground
    if app is not None and t<appEnd+0.6:
        s=B; sw,sh=int(W*s),int(H*s); ox,oy=(W-sw)//2,(H-sh)//2
        im=app.resize((sw,sh),Image.BILINEAR); mk=mask_full.resize((sw,sh),Image.BILINEAR)
        canvas=Image.fromarray(fr.astype(np.uint8))
        sh_=shadow.resize((sw+int(240*s),sh+int(240*s)),Image.BILINEAR)
        canvas.paste(Image.new('RGB',sh_.size,(5,4,3)),(ox-int(120*s),oy-int(120*s)+18),Image.fromarray((np.array(sh_,np.float32)*0.7).astype(np.uint8)))
        canvas.paste(im,(ox,oy),mk)
        fr=np.array(canvas,np.float32)
    # the cards: the bronze ground over the phone, with the lion or the section's name
    cover=0; content=[]
    for i,(a0,a1,name) in enumerate(cards):
        fin=1 if a0==0 else ss((t-(a0-0.3))/0.3)
        nxt=cards[i+1][0] if i+1<len(cards) and abs(cards[i+1][0]-a1)<0.01 else None
        fout=1 if nxt else 1-ss((t-a1)/0.35)
        c=min(fin,fout) if a0-0.3<=t<=a1+0.35 else 0
        if c>0: cover=max(cover,c)
        # what the card shows fades on its own, so that lion and title cross
        kk=ss((t-a0)/0.3) if a0>0 else 1
        kk=min(kk,1-ss((t-a1+0.3)/0.3)) if nxt else min(kk,fout)
        if a0-0.3<=t<=a1+0.35 and kk>0: content.append((name,kk))
    if t>=endStart: cover=1; content=[(None,ss((t-endStart-0.2)/0.6))]
    if cover>0:
        fr=fr*(1-cover)+g*cover
        for name,kk in content:
            fr=card(fr,t,kk,0.95+0.05*kk) if name is None else put_title(fr,name,kk,t)
    enc.stdin.write(fr.astype(np.uint8).tobytes())
enc.stdin.close(); enc.wait(); print('frames',nframes)
