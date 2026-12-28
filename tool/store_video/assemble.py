import json, subprocess, sys, numpy as np
from PIL import Image, ImageDraw, ImageFont
out=sys.argv[1]; titles=json.loads(sys.argv[2]); final=sys.argv[3]
R=48000
def load(path, ch=2):
    raw=subprocess.run(['ffmpeg','-v','quiet','-i',path,'-f','f32le','-ac',str(ch),'-ar',str(R),'-'],capture_output=True).stdout
    return np.frombuffer(raw,np.float32).reshape(-1,ch).copy()
log=json.load(open(out+'/log.json')); ev=log['events']; frames=log['frames']
END=1.6  # end card
total=frames/30+END
mix=np.zeros((int(total*R)+R,2),np.float32)
def fade(x,n=480):
    n=min(n,len(x)//2)
    if n<1: return x
    r=np.linspace(0,1,n,dtype=np.float32)[:,None]
    x[:n]*=r; x[-n:]*=r[::-1]; return x
def put(x,t):
    i=int(round(t*R)); x=x[:max(0,len(mix)-i)]; mix[i:i+len(x)]+=x
# piano: bar lines from the steps the screen showed
loop=load(out+'/harmony_loop.wav')
first=[e for e in ev if e['e']=='piano'][0]
bpm=first['bpm']; L=60/bpm*first['numerator']
vol=first.get('volume',1.0)
stops=[e['t'] for e in ev if e['e']=='pianoStop']
segs=[]; prev=None
for e in ev:
    if e['e']!='step' or not e['playing'] or e['starting']: continue
    if prev is not None and e['step']==prev['step']: continue  # second half of a bar
    segs.append((e['t'],e['step'])); prev=e
stop=stops[0] if stops else frames/30
for i,(t,s) in enumerate(segs):
    t1=segs[i+1][0] if i+1<len(segs) else stop
    if t>=stop: break
    t1=min(t1,stop)
    a=int((s*L)*R); n=int((t1-t)*R)
    idx=(np.arange(a,a+n+240))%len(loop)
    chunk=loop[idx].copy()
    if t1==stop: chunk[-2400:]*=np.linspace(1,0,2400,dtype=np.float32)[:,None]; chunk=chunk[:n]
    put(fade(chunk,120),t)
print('piano segments',len(segs),'L',L,'stop',stop)
# click
clicks=[e for e in ev if e['e']=='click']; cstops=[e['t'] for e in ev if e['e']=='clickStop']
for c in clicks:
    w=load(out+'/'+c['wav']); t0=c['t']+c['delay']
    t1=min([s for s in cstops if s>c['t']] or [frames/30])
    n=int((t1-t0)*R)
    if n<=0: continue
    idx=np.arange(n)%len(w); put(fade(w[idx].copy(),240),t0)
    print('click',t0,t1)
# tuner
ts=[e['t'] for e in ev if e['e']=='tunerSound'][0]
tun=load(out+'/tuner.wav'); 
tend=[e['t'] for e in ev if e['e']=='scene' and e['name']=='player'][0]
tun=tun[:int((tend-ts)*R)]; put(fade(tun,2400)*2.2,ts)
# player
track=load(out+'/track.wav')
rows=log['player']; seg=None; segsP=[]
for t,pl,pos,sp in rows:
    if pl and seg and pos>=seg[3]-1e-3: seg[1]=t; seg[3]=pos
    else:
        if seg: segsP.append(seg); seg=None
        if pl: seg=[t,t,pos,pos,sp]
if seg: segsP.append(seg)
for t0,t1,p0,p1,sp in segsP:
    # the frame row says where the track is once the frame is done: it began a frame earlier
    t0-=1/30; p0-=sp/30
    src=track[int(p0*R):int((p1+0.2)*R)]
    st=subprocess.run(['ffmpeg','-v','quiet','-f','f32le','-ac','2','-ar',str(R),'-i','-','-af',f'atempo={sp}','-f','f32le','-'],input=src.tobytes(),capture_output=True).stdout
    x=np.frombuffer(st,np.float32).reshape(-1,2).copy()[:int((t1-t0+1/30)*R)]
    put(fade(x,240)*0.8,t0); print('player seg',t0,t1,p0,p1)
mix[int((frames/30)*R):]*=0
endn=int(0.8*R); i=int((frames/30)*R)
mix[i-endn:i]*=np.linspace(1,0,endn,dtype=np.float32)[:,None]
mix=mix[:int(total*R)]
mix/=max(1e-6,np.abs(mix).max()/0.89)
subprocess.run(['ffmpeg','-v','quiet','-y','-f','f32le','-ac','2','-ar',str(R),'-i','-',out+'/sound.wav'],input=mix.tobytes())
# picture
W,H=1080,1920; S=0.84; aw,ah=int(1080*S)//2*2,int(1920*S)//2*2
ax=(W-aw)//2; ay=H-ah-60
font=ImageFont.truetype('/home/user/low-end/assets/fonts/Edwin-Bold.otf',92)
bg=np.array([0x18,0x14,0x0F],np.uint8)
def title_img(text):
    im=Image.new('L',(W,260),0); d=ImageDraw.Draw(im)
    w=d.textlength(text,font=font); d.text(((W-w)/2,ay/2-60),text,font=font,fill=255)
    return np.array(im,np.float32)/255
scenes=[(e['t'],e['name']) for e in ev if e['e']=='scene']
T={n:title_img(titles[n]) for _,n in scenes if n in titles}
ivory=np.array([0xF1,0xE8,0xD5],np.float32)
mask=Image.new('L',(aw,ah),0); ImageDraw.Draw(mask).rounded_rectangle((0,0,aw-1,ah-1),radius=44,fill=255)
mask=np.array(mask,np.float32)[:,:,None]/255
border=Image.new('L',(aw+6,ah+6),0); ImageDraw.Draw(border).rounded_rectangle((0,0,aw+5,ah+5),radius=47,outline=255,width=3)
border=np.array(border,np.float32)[:,:,None]/255
bronze=np.array([0xD4,0xA3,0x73],np.float32)
logo=Image.open('/home/user/low-end/assets/brand/logo.png').convert('RGBA'); logo=logo.resize((420,int(420*logo.height/logo.width)))
endcard=np.zeros((H,W,3),np.float32)+bg
lg=np.array(logo,np.float32); a=lg[:,:,3:]/255; ly=H//2-lg.shape[0]//2-120; lx=(W-lg.shape[1])//2
endcard[ly:ly+lg.shape[0],lx:lx+lg.shape[1]]=endcard[ly:ly+lg.shape[0],lx:lx+lg.shape[1]]*(1-a)+lg[:,:,:3]*a
im=Image.fromarray(endcard.astype(np.uint8)); d=ImageDraw.Draw(im)
f2=ImageFont.truetype('/home/user/low-end/assets/fonts/Edwin-Bold.otf',110)
w=d.textlength('Low End',font=f2); d.text(((W-w)/2,ly+lg.shape[0]+50),'Low End',font=f2,fill=(0xF1,0xE8,0xD5))
endcard=np.array(im,np.float32)
base=np.zeros((H,W,3),np.float32)+bg
by,bx=ay-3,ax-3
base[by:by+ah+6,bx:bx+aw+6]=base[by:by+ah+6,bx:bx+aw+6]*(1-border*0.35)+bronze*border*0.35
dec=subprocess.Popen(['ffmpeg','-v','quiet','-i',out+'/app.mp4','-vf',f'scale={aw}:{ah}:flags=lanczos','-f','rawvideo','-pix_fmt','rgb24','-'],stdout=subprocess.PIPE)
enc=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r','30','-i','-','-i',out+'/sound.wav',
  '-c:v','libx264','-preset','slow','-crf','18','-pix_fmt','yuv420p','-profile:v','high','-c:a','aac','-b:a','192k','-movflags','+faststart','-shortest',final],stdin=subprocess.PIPE)
def title_alpha(t):
    best=None
    for i,(st,n) in enumerate(scenes):
        if n not in T: continue
        en=scenes[i+1][0] if i+1<len(scenes) else 1e9
        if st-0.01<=t<en: 
            k=min(1,(t-st)/0.25,(en-t)/0.25) if i>0 else min(1,(en-t)/0.25)
            best=(n,max(0,k))
    return best
last=None
n=1
while True:
    raw=dec.stdout.read(aw*ah*3)
    if len(raw)<aw*ah*3: break
    t=n/30; app=np.frombuffer(raw,np.uint8).reshape(ah,aw,3).astype(np.float32)
    fr=base.copy()
    fr[ay:ay+ah,ax:ax+aw]=fr[ay:ay+ah,ax:ax+aw]*(1-mask)+app*mask
    ta=title_alpha(t)
    if ta:
        nme,k=ta; al=T[nme][:,:,None]*k
        fr[:260]=fr[:260]*(1-al)+ivory*al
    last=fr
    enc.stdin.write(fr.astype(np.uint8).tobytes()); n+=1
# end card: crossfade from the last frame
for j in range(int(END*30)):
    k=min(1,j/12)
    fr=last*(1-k)+endcard*k
    enc.stdin.write(fr.astype(np.uint8).tobytes())
enc.stdin.close(); enc.wait(); print('frames',n,'final',final)
