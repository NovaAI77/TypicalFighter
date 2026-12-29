import os
# Every sound in the game that isn't a voice, made from nothing: python3 tools/sounds.py   (writes snd/*.ogg and snd/music.ogg)
import numpy as np, subprocess, os, sys
from scipy.signal import butter, sosfilt, sosfiltfilt, fftconvolve, lfilter
SR=44100; O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../snd/'); os.makedirs(O,exist_ok=True); R=np.random.default_rng(7)
T=lambda s:np.arange(int(s*SR))/SR
def no(s): return R.standard_normal(int(s*SR))
def bp(x,lo,hi,o=2):
    if lo and hi: return sosfilt(butter(o,[lo,min(hi,SR*.49)],'band',fs=SR,output='sos'),x)
    return sosfilt(butter(o,hi if hi else lo,'low' if hi else 'high',fs=SR,output='sos'),x)
def env(s,a=.002,d=.1,p=1.0):
    t=T(s); return np.minimum(1,t/max(a,1e-5))*np.exp(-np.maximum(0,t-a)/d)**p
def swp(s,f0,f1,k=8.0,ph=0): # a falling (or rising) tone
    t=T(s); f=f1+(f0-f1)*np.exp(-t*k); return np.sin(2*np.pi*np.cumsum(f)/SR+ph)
def drive(x,g): return np.tanh(x*g)/np.tanh(g)
def fit(x,s): n=int(s*SR); return np.pad(x,(0,max(0,n-len(x))))[:n]
def mix(*q): # (sound, volume, starts at)
    n=max(len(a)+int(c*SR) for a,b,c in q); y=np.zeros(n)
    for a,b,c in q: i=int(c*SR); y[i:i+len(a)]+=a*b
    return y
def room(x,wet=.18,size=.35,hi=5200): # a low concrete basement
    n=int(size*SR); ir=R.standard_normal(n)*np.exp(-np.arange(n)/(size*.22*SR)); ir=bp(ir,180,hi); ir/=np.sqrt((ir**2).sum())
    for d,g in((.007,.5),(.013,.4),(.021,.3)): ir[int(d*SR)]+=g
    return mix((x,1,0),(fftconvolve(x,ir),wet,0.004))
def ring(s,fs,ds,amps): t=T(s); return sum(a*np.sin(2*np.pi*f*t+i)*np.exp(-t/d) for i,(f,d,a) in enumerate(zip(fs,ds,amps)))
def vary(s,rate,amt): # slow random wobble
    n=max(2,int(s*rate)+2); return np.interp(np.linspace(0,n-1,int(s*SR)),np.arange(n),R.standard_normal(n))*amt
TAKEN=set(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'eleven.txt')).read().split())
def save(name,x,peak=.89,q=5,fade=.012):
    if name in TAKEN: return # an ElevenLabs take lives here (tools/eleven.py)
    x=np.asarray(x,float); 
    if x.ndim==1: x=x-x.mean()
    m=np.abs(x).max(); x=x/m*peak
    if fade: k=int(fade*SR); x[-k:]=(x[-k:].T*np.linspace(1,0,k)).T
    c=1 if x.ndim==1 else 2
    p=subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac',str(c),'-i','-','-c:a','libvorbis','-q:a',str(q),O+name+'.ogg'],input=x.astype(np.float32).tobytes()); assert p.returncode==0; made[name]=(len(x)/SR,20*np.log10(np.sqrt((x**2).mean())+1e-9))
made={}
# ---- fists and feet: a crack on top, meat in the middle, weight underneath
def hit(crack,meat,low,s=.42,f=150,tail=.07):
    a=bp(no(s),1800,9000)*env(s,.0006,.010)*1.5+bp(no(s),700,3200)*env(s,.001,.022)
    b=bp(no(s),160,900)*env(s,.002,tail)*(1+.5*np.sin(2*np.pi*(38+R.random()*10)*T(s)))
    c=swp(s,f*2.3,f*.42,26)*env(s,.002,.085)
    return room(drive(a*crack+b*meat*1.6+c*low,1.9),.16)
for i in range(4): save('punch%d'%i,hit(.55+.1*i,.8,.55,.32,150+14*i,.045))
for i in range(3): save('heavy%d'%i,mix((hit(.8,1.2,1.25,.6,112-9*i,.10),1,0),(bp(no(.3),90,420)*env(.3,.004,.09),.9,.018)))
for i in range(2): save('kick%d'%i,hit(.35,1.15,1.0,.45,128-12*i,.075))
for i in range(2): save('slap%d'%i,room(bp(no(.25),900+200*i,7500)*env(.25,.0005,.017)+bp(no(.25),500,1500)*env(.25,.001,.03)*.7,.30,.4))
save('tap',room(bp(no(.12),300,1800)*env(.12,.002,.012)+swp(.12,260,150,30)*env(.12,.002,.02),.1))
for i in range(2): save('block%d'%i,room(drive(bp(no(.35),250,1500)*env(.35,.001,.03)*1.4+swp(.35,240,95,30)*env(.35,.002,.05)+bp(no(.35),2500,6000)*env(.35,.001,.008)*.6,1.5),.14))
# ---- air
def whoosh(s,lo,hi,peak=.5):
    t=T(s)/s; e=np.where(t<peak,(t/peak)**2,((1-t)/(1-peak))**1.6); n=no(s); y=np.zeros_like(n)
    for k in range(7):
        w=np.exp(-((t-k/6)/.13)**2); f=lo+(hi-lo)*np.sin(np.pi*min(.98,max(.02,k/6))); y+=bp(n,f*.62,f*1.5)*w
    return y*e
for i in range(3): save('whoosh%d'%i,whoosh(.20+.03*i,420+60*i,1700+260*i),.6)
for i in range(2): save('swing%d'%i,whoosh(.36+.05*i,190,900+140*i,.55),.75)
save('jump',mix((whoosh(.24,300,1200,.4),1,0),(bp(no(.1),120,700)*env(.1,.002,.03),.7,0)),.5)
for i in range(2): save('fall%d'%i,room(drive(swp(.45,95,42,18)*env(.45,.004,.08)*1.1+bp(no(.45),60,420)*env(.45,.006,.06)*1.3,1.2),.14,.25),.6)
save('land',room(swp(.25,120,52,26)*env(.25,.002,.05)+bp(no(.25),200,1400)*env(.25,.002,.025)*.9,.14),.6)
def cloth(s): return bp(no(s),700,5200)*np.clip(vary(s,38,1),0,3)*env(s,.02,s*.4)
save('grab',mix((cloth(.34),1,0),(bp(no(.2),150,800)*env(.2,.004,.05),1.2,.03)),.7)
# ---- the big stuff
def boom(s=1.3,f=85,g=2.2): return drive(swp(s,f*2,f*.38,9)*env(s,.002,.30)*1.4+bp(no(s),40,260)*env(s,.003,.22)*1.6+bp(no(s),500,4000)*env(s,.001,.05)*.7,g)
def rubble(s=1.1,k=46):
    q=[]
    for i in range(k):
        t0=R.random()**1.6*(s-.15); f=R.uniform(350,2600); d=.05+R.random()*.05; q.append((ring(.12,[f,f*1.53,f*2.31],[.012,.009,.006],[1,.6,.4])+bp(no(.12),f*.6,f*2.2)*env(.12,.0008,.014),R.uniform(.12,.6)*(1-t0/s*.7),t0))
    return mix(*q)
save('slam',room(mix((boom(1.3,82),1,0),(rubble(),.42,.05)),.25,.6))
save('crack',room(mix((bp(no(.5),600,6000)*env(.5,.0006,.03),1,0),(rubble(.7,26),.6,.02)),.2))
save('rubble',room(rubble(1.0,40),.2),.7)
save('ko',room(mix((boom(1.9,68,2.8),1,0),(hit(1,1.3,1.2,.6,96),.9,0),(ring(1.8,[61,92,123],[.8,.5,.4],[1,.5,.3]),.35,0)),.35,1.1))
g=mix((bp(no(.5),1200,12000)*env(.5,.0002,.012),1.7,0),(bp(no(.7),250,2600)*env(.7,.0008,.055),1.5,0),(swp(.7,210,44,24)*env(.7,.0006,.09),1.7,0),(ring(.06,[2100,3400,4700],[.01,.008,.006],[.5,.4,.3]),.5,.055))
save('gun',room(drive(g,3.2),.5,.85,6500),.96)
save('draw',mix((cloth(.16),.8,0),(ring(.07,[2300,3900,5200],[.012,.01,.006],[1,.7,.5])+bp(no(.07),1800,7000)*env(.07,.0005,.01),1,.14),(ring(.09,[1500,2900,4100],[.015,.01,.008],[1,.8,.5])+bp(no(.09),1200,6000)*env(.09,.0005,.012),1.2,.21)),.55)
def tink(f,s=.25): return ring(s,[f,f*1.51,f*2.27,f*3.1],[.07,.05,.03,.02],[1,.6,.4,.2])*env(s,.0004,.09)
save('casing',room(mix((tink(3900),1,0),(tink(4250),.6,.13),(tink(3700),.4,.22),(tink(4400),.25,.28)),.2),.4)
save('lock',room(mix((ring(.5,[820,1310,2140,3420,4800],[.10,.08,.06,.04,.03],[1,.8,.7,.5,.3]),1,0),(bp(no(.1),900,5000)*env(.1,.0005,.012),1.2,0),(ring(.3,[1200,2500,3900],[.05,.03,.02],[1,.7,.4]),.8,.09)),.2),.8)
z=bp(no(1.7),90,9000)*env(1.7,.0008,.10)*1.8+bp(no(1.7),35,240)*env(1.7,.01,.55)*2.2*(1+.7*vary(1.7,11,.6))
crk=np.zeros(int(.35*SR)); 
for i in range(40): crk[int(R.random()**1.5*.33*SR)]+=R.uniform(-1,1)
save('thunder',room(drive(mix((z,1,0),(bp(crk,1200,11000)*9,1,0)),2.2),.35,1.3),.95)
save('charge',mix((np.sin(2*np.pi*np.cumsum(np.linspace(300,1500,int(.32*SR)))/SR)*T(.32)/.32,.3,0),(bp(no(.32),2000,9000)*(T(.32)/.32)**2,.7,0)),.4)
# ---- props
t=T(.95); trill=1+.55*np.sin(2*np.pi*31*t+1.4*np.sin(2*np.pi*5*t)); f=2850+130*np.sin(2*np.pi*31*t)+vary(.95,14,30); ph=2*np.pi*np.cumsum(f)/SR; e=np.minimum(1,t/.02)*np.minimum(1,(.95-t)/.05)
save('whistle',room((np.sin(ph)+.28*np.sin(2*ph)+.12*np.sin(3*ph)+bp(no(.95),2200,6500)*.16)*trill*e,.3,.6),.62)
t=T(.45); fb=np.sin(2*np.pi*np.cumsum(1750+500*t+20*np.sin(2*np.pi*7*t))/SR)*np.minimum(1,t/.12)*np.minimum(1,(.45-t)/.08)
save('mega',room(drive(mix((fb,.45,0),(bp(no(.45),900,3200)*env(.45,.01,.18),.5,0)),3),.3),.5)
def voice(s,f,forms,br=.05,rough=0.0): # a throat: buzz through moving vowels
    n=int(s*SR); f=np.broadcast_to(f,n)*(1+vary(s,6,.006)+np.sin(2*np.pi*5.3*T(s))*.008); ph=np.cumsum(f)/SR; b=2*(ph%1)-1; b=np.where((ph%1)<.6,np.sin(np.pi*(ph%1)/.6)**2,0)-.3; b=b*(1+rough*vary(s,70,1))+R.standard_normal(n)*br; y=np.zeros(n); B=1024
    for i,(lo,q,a) in enumerate(forms):
        c=np.broadcast_to(lo,n); zi=np.zeros(2); o=np.zeros(n)
        for j in range(0,n,B):
            w=2*np.pi*c[j]/SR; r=np.exp(-np.pi*q/SR); o[j:j+B],zi=lfilter([1-r],[1,-2*r*np.cos(w),r*r],b[j:j+B],zi=zi)
        y+=o*a
    return y
def howl(s,top,seed=0):
    x=T(s)/s; f=np.interp(x,[0,.10,.28,.70,.90,1],[top*.52,top*.66,top,top*.97,top*.80,top*.60]); e=np.interp(x,[0,.05,.3,.75,1],[0,.7,1,.85,0])
    return voice(s,f,[(np.interp(x,[0,.2,.5,1],[420,620,480,360]),90,1.0),(np.interp(x,[0,.2,.5,1],[1100,1000,820,700]),130,.55),(2500,220,.12)],.07,.10)*e
save('howl',room(howl(1.35,520),.45,1.4),.85); save('howl2',room(howl(1.7,455),.5,1.6),.8)
def grunt(s,f0,f1,v=(620,1150),r=.25): x=T(s)/s; return voice(s,f0+(f1-f0)*x,[(v[0],110,1),(v[1],140,.6),(2600,240,.2)],.10,r)*np.minimum(1,x/.06)*np.maximum(0,1-x)**1.2
# (hurt and landing voices now come from tools/voices.py)
save('fur',mix((cloth(.5),1,0),(whoosh(.5,300,1500,.3),.8,0)),.5)
def splat(s=.5): return mix((bp(no(s),200,1600)*env(s,.002,.05)*(1+vary(s,60,.8)),1,0),*[(swp(.09,R.uniform(500,1100),R.uniform(1200,2300),18)*env(.09,.004,.02),R.uniform(.15,.4),R.random()*.22) for _ in range(9)])
save('splash',room(splat(),.15),.7)
q=[(swp(.05,R.uniform(700,1500),R.uniform(1500,2600),20)*env(.05,.002,.012),R.uniform(.1,.35),R.random()*.65) for _ in range(60)]
save('trickle',room(mix((bp(no(.75),1500,6000)*env(.75,.05,.4)*.3,1,0),*q),.2),.45)
t=T(.30); save('slip',np.sin(2*np.pi*np.cumsum(np.interp(t,[0,.1,.3],[700,1700,900]))/SR)*np.minimum(1,t/.02)*np.exp(-t/.12)*(1+.5*np.sin(2*np.pi*90*t)),.4)
save('sneeze',room(mix((voice(.28,np.linspace(190,300,int(.28*SR)),[(700,120,1),(1200,150,.5)],.5)*np.linspace(.1,.8,int(.28*SR)),.6,0),(bp(no(.4),1200,8000)*env(.4,.004,.07)+drive(grunt(.4,260,150),1.5)*.8,1.3,.31)),.2),.7)
save('stamp',room(drive(swp(.5,170,55,22)*env(.5,.001,.08)*1.4+bp(no(.5),300,2600)*env(.5,.0008,.03)*1.3,2.1),.22),.9)
save('poof',mix((bp(no(.5),150,2200)*env(.5,.012,.10),1,0),(swp(.3,500,140,14)*env(.3,.004,.06),.4,0)),.6)
save('bubble',mix(*[(swp(.22,300+i*140,520+i*190,9)*env(.22,.01,.07),.6,i*.035) for i in range(5)]),.5); save('pop',swp(.12,320,1300,34)*env(.12,.001,.02)+bp(no(.12),1500,7000)*env(.12,.0005,.008)*.7,.55)
def bell(f,s=1.6): return ring(s,[f,f*2.0,f*2.76,f*4.1,f*5.4],[.7,.45,.3,.16,.1],[1,.5,.45,.25,.12])*env(s,.001,.6)
save('heal',room(mix(*[(bell(f,1.2),.5,i*.07) for i,f in enumerate((523,659,784,1047,1319))]),.4,1.0),.5); save('ding',room(bell(2349,1.2),.4,1.0),.45)
save('bell',room(mix((bell(740,1.5)+bp(np.r_[1,np.zeros(int(1.5*SR)-1)],1000,8000)*3,1,0),(bell(740,1.7),1,.19)),.35,.9),.7)
def choir(s): # aaaah
    y=np.zeros(int(s*SR))
    for f in(196,246.9,293.7,392,493.9,587.3):
        for d in(-.006,.004,.009): y+=voice(s,f*(1+d),[(720,110,1),(1150,130,.6),(2750,260,.25)],.03)
    x=T(s)/s; return y*np.interp(x,[0,.18,.75,1],[0,1,1,0])
save('heaven',room(mix((choir(3.0),1,0),*[(bell(f,1.4),.05*2,.25+i*.16) for i,f in enumerate((1175,1568,1976,2349,1976,2349,3136,2349,3136))]),.6,1.8),.75)
save('glass',room(mix((bp(no(.4),400,5000)*env(.4,.001,.04),1,0),(swp(.5,150,60,18)*env(.5,.002,.09),1.3,0),*[(tink(R.uniform(2500,6000)),R.uniform(.1,.3),R.random()*.2) for _ in range(10)]),.2),.85)
t=T(1.3); f=np.interp(t,[0,1.3],[620,190])+18*np.sin(2*np.pi*9*t); save('squeak',np.sin(2*np.pi*np.cumsum(f)/SR)*(1+.6*np.sign(np.sin(2*np.pi*np.cumsum(f*.06)/SR)))*np.interp(t,[0,.1,1,1.3],[0,1,.7,0]),.35)
save('launch',mix((whoosh(1.1,250,2600,.25),1,0),(swp(1.1,260,1500,2.2)*env(1.1,.03,.5),.35,0)),.7)
save('rise',mix((bp(no(1.0),200,6000)*(T(1.0))**2.2,1,0),(swp(1.0,60,190,1.2)*T(1.0)**1.5,.8,0)),.6)
save('tick',ring(.06,[1600,2600],[.012,.008],[1,.5]),.4); save('page',mix((bp(no(.2),1800,8000)*env(.2,.02,.05),1,0),(ring(.06,[900,1500],[.02,.01],[1,.5]),.5,.05)),.4)
save('error',mix(*[(np.sign(np.sin(2*np.pi*f*T(.16)))*env(.16,.003,.2)*.5,1,i*.17) for i,f in enumerate((330,247))]),.4)
save('sad',room(mix(*[(voice(.36 if i<3 else .9,np.linspace(f,f*(.97 if i<3 else .82),int((.36 if i<3 else .9)*SR)),[(700,140,1),(1500,200,.5)],.02)*env(.36 if i<3 else .9,.03,.5),1,i*.34) for i,f in enumerate((233,220,208,196))]),.25),.55)
# ---- a basement, going round for ever
def loop(x,s,f=.5): n=int(s*SR);k=int(f*SR); y=x[:n].copy(); y[:k]=y[:k]*np.linspace(0,1,k)**.5+x[n:n+k]*np.linspace(1,0,k)**.5; return y
s=12; t=T(s+1); hum=sum(np.sin(2*np.pi*60*k*t+k)*a for k,a in((1,.5),(2,.8),(3,.3),(4,.25),(6,.1))); fan=bp(no(s+1),200,1400)*.35*(1+.12*np.sin(2*np.pi*2*t)); amb=hum*.35+fan
for d in(1.7,5.2,8.9): amb+=fit(mix((np.zeros(1),0,0),(room(swp(.08,900,1700,30)*env(.08,.001,.015),.8,1.0),1.1,d)),s+1)
save('basement',loop(amb,s),.5,4,0)
# ---- the music: palm muted, 142 to the minute, E minor, 16 bars
if 'nomusic' not in sys.argv:
    bpm=142; b=60/bpm; bars=16; L=bars*4*b; N=int(L*SR)
    def ks(f,s,mute=.996,br=.5): # a plucked string
        n=int(s*SR); p=int(SR/f); x=np.zeros(n); x[:p]=bp(R.uniform(-1,1,p),None,2500+4000*br); a=np.zeros(p+2); a[0]=1; a[p]=-mute*.5; a[p+1]=-mute*.5; return lfilter([1],a,x)
    memo={}
    def chord(f,s,m):
        k=(round(f,1),round(s,3),m)
        if k not in memo: memo[k]=[sum(ks(f*r*(1+R.uniform(-.0015,.0015)),s,.9988 if not m else .955,.7)*g for r,g in((1,1),(1.498,.8),(2,.6)))*np.minimum(1,(s-T(s))/.012)[:int(s*SR)] for _ in range(2)]
        return memo[k]
    Gt=[np.zeros(N+SR*2),np.zeros(N+SR*2)]; Bs=np.zeros(N+SR*2); Dr=np.zeros((N+SR*2,2))
    def put(d,x,at,g=1.0): i=int(at*SR); d[i:i+len(x)]+=x*g
    E=82.41; st=lambda k:E*2**(k/12); riffA=[(0,.5,1),(.5,.25,1),(.75,.25,1),(1,.5,1),(1.5,.5,0,3),(2,.25,1),(2.25,.25,1),(2.5,.5,0,5),(3,.5,1),(3.5,.5,0,2)]; roots=[0,0,-2+12-12,0,0,0,3,-2]
    for bar in range(bars):
        big=bar>=8; ro=[0,0,0,0,3,3,-2,-2][bar%8] if not big else [0,0,5,5,3,3,-2,2][bar%8]
        notes=[(q[0],q[1],q[2],(q[3] if len(q)>3 else 0)) for q in riffA] if not big else [(0,1.5,0,0),(1.5,.5,1,0),(2,1.0,0,0),(3,.5,1,0),(3.5,.5,0,-2 if bar%2 else 2)]
        for at,ln,m,k in notes:
            c=chord(st(ro+k),ln*b,m)
            for j in range(2): put(Gt[j],c[j],(bar*4+at)*b+R.uniform(0,.006))
            put(Bs,ks(st(ro+k)/2,ln*b,.997 if not m else .985,.3),(bar*4+at)*b)
    amp=lambda x:sosfilt(butter(2,[95,4600],'band',fs=SR,output='sos'),drive(bp(x,110,None),16)+.25*drive(bp(x,700,2200),20))
    kickd=drive(swp(.3,190,46,34)*env(.3,.001,.09)*1.4+bp(no(.3),2500,8000)*env(.3,.0004,.004)*.8,1.8); sn=drive(swp(.3,270,175,30)*env(.3,.001,.05)+bp(no(.3),900,9500)*env(.3,.001,.075)*1.2,1.6); sn=room(sn,.35,.5,8000)
    hat=lambda d:bp(no(.35),7000,15000)*env(.35,.0006,d); cr=bp(no(1.8),3500,15000)*env(1.8,.001,.5)
    for bar in range(bars):
        big=bar>=8; o=bar*4
        for k in((0,.5,1.5,2.5,2.75) if not big else (0,1.5,2,3.5)) if bar%8!=7 else (0,1,2,3): put(Dr,np.c_[kickd,kickd],(o+k)*b,1.0)
        for k in(1,3): put(Dr,np.c_[sn,sn*.94],(o+k)*b,.8)
        if bar%8==7:
            for i in range(8): put(Dr,np.c_[sn,sn]*(.35+.06*i),(o+2+i*.25)*b,.8)
        for i in range(8): h=hat(.022 if i%4!=3 else .11); put(Dr,np.c_[h*.7,h],(o+i*.5)*b,.20 if i%2 else .30)
        if bar in(0,8,12): put(Dr,np.c_[cr,cr[::1]*.9],o*b,.42)
    lead=np.zeros(N+SR*2)
    for bar in range(8,16): # a wailing line over the second half
        for at,ln,k in [((0,1.5,12),(1.5,.5,15),(2,1,17),(3,1,15)),((0,2,19),(2,.5,17),(2.5,.5,15),(3,1,12))][bar%2]:
            s=ln*b*1.04; tt=T(s); fr=st(k+(3 if bar in(12,13) else -2 if bar==14 else 0))*2*(1+.006*np.sin(2*np.pi*5.6*tt)*np.minimum(1,tt/.25)); put(lead,(2*((np.cumsum(fr)/SR)%1)-1)*np.minimum(1,tt/.008)*np.minimum(1,(s-tt)/.03),(bar*4+at)*b)
    lead=bp(drive(bp(lead,300,3800),4),300,4200); d=int(b*.75*SR); lead[d:]+=lead[:-d]*.35
    g0,g1=amp(Gt[0]),amp(Gt[1]); bs=drive(bp(Bs,45,900),5); nz=lambda x:x/np.abs(x).max()
    y=np.c_[nz(g0)*.42+nz(g1)*.10,nz(g1)*.42+nz(g0)*.10]+nz(bs)[:,None]*.34+Dr*.62+nz(lead)[:,None]*np.array([.12,.15]); y=np.tanh(y*1.25); y[:SR*2]+=y[N:N+SR*2]*np.linspace(1,0,SR*2)[:,None]; save('music',y[:N],.8,5,0)
    # the same song on a toy: two squares, a triangle, some noise
    C8=np.zeros(N+SR*2); sq=lambda f,s,d:np.where((np.cumsum(np.broadcast_to(f,int(s*SR)))/SR)%1<d,1.,-1.)*np.minimum(1,(s-T(s))/.006)
    for bar in range(bars):
        big=bar>=8; ro=[0,0,0,0,3,3,-2,-2][bar%8] if not big else [0,0,5,5,3,3,-2,2][bar%8]; o=bar*4
        for at,ln,m_,k in ([(q[0],q[1],q[2],(q[3] if len(q)>3 else 0)) for q in riffA] if not big else [(i*.5,.5,1,[0,7,12,7,0,7,10,7][i]) for i in range(8)]): s_=ln*b*.92; e_=np.exp(-T(s_)/(.10 if m_ else .4)); put(C8,sq(st(ro+k)*2,s_,.25)*e_,(o+at)*b,.20); put(C8,(2*np.abs(2*((T(s_)*st(ro+(k if not big else 0)))%1)-1)-1)*np.minimum(1,(s_-T(s_))/.01),(o+at)*b,.42)
        for i in range(16): # a quick arpeggio on top
            if not big or bar%2: put(C8,sq(st(ro+[0,3,7,12,15,12,7,3][i%8])*4,b*.22,.5)*np.exp(-T(b*.22)/.05),(o+i*.25)*b,.085)
        for k in(0,1.5,2.5) if not big else (0,1.5,2,3.5): put(C8,np.sign(swp(.12,210,50,30))*env(.12,.001,.05),(o+k)*b,.42)
        for k in(1,3): put(C8,np.repeat(R.uniform(-1,1,int(.13*SR/6)+1),6)[:int(.13*SR)]*env(.13,.001,.045),(o+k)*b,.42)
        for i in range(8): put(C8,np.repeat(R.uniform(-1,1,int(.03*SR/2)+1),2)[:int(.03*SR)]*env(.03,.001,.010),(o+i*.5)*b,.16)
        if big:
            for at,ln,k in [((0,1.5,12),(1.5,.5,15),(2,1,17),(3,1,15)),((0,2,19),(2,.5,17),(2.5,.5,15),(3,1,12))][bar%2]: s_=ln*b*.96; put(C8,sq(st(k+(3 if bar in(12,13) else -2 if bar==14 else 0))*4*(1+.008*np.sin(2*np.pi*6*T(s_))),s_,.5),(o+at)*b,.17)
    save('music8',np.round(np.tanh(C8[:N]*.9)*24)/24,.72,5,0)
for k,v in made.items(): print('%-12s %5.2fs  %6.1f dB'%(k,*v))
