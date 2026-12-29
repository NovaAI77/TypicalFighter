# Every voice in the game, spoken by Kokoro (Apache 2.0, runs offline): python3 tools/voices.py   Needs sherpa-onnx and the model in /home/claude/tts
import sherpa_onnx,numpy as np,subprocess,os,sys,re
from scipy.signal import butter,sosfilt,resample_poly,fftconvolve
M='/home/claude/tts/kokoro-multi-lang-v1_0/';B='/home/claude/brawl/snd/';V=B+'voice/';SR=24000
k=sherpa_onnx.OfflineTtsKokoroModelConfig(model=M+'model.onnx',voices=M+'voices.bin',tokens=M+'tokens.txt',data_dir=M+'espeak-ng-data',dict_dir=M+'dict',lexicon=M+'lexicon-us-en.txt')
tts=sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(kokoro=k,num_threads=4)))
ID=dict(bella=2,heart=3,jessica=4,kore=5,nicole=6,sarah=9,sky=10,adam=11,echo=12,eric=13,fenrir=14,liam=15,michael=16,onyx=17,puck=18,santa=19,emma=21,george=26)
def say(t,who,sp=1.0): a=tts.generate(t,sid=ID[who],speed=sp); return np.array(a.samples,np.float32)
def trim(x,th=.02): m=np.abs(x)>th*np.abs(x).max(); i=np.where(m)[0]; return x[max(0,i[0]-200):i[-1]+900]
def ff(x,f): return np.frombuffer(subprocess.run(['ffmpeg','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-af',f,'-f','f32le','-ar',str(SR),'-ac','1','-'],input=x.astype(np.float32).tobytes(),capture_output=True,check=True).stdout,np.float32)
def pitch(x,semi,stretch=1.0): return ff(x,'rubberband=pitch=%.4f:tempo=%.4f:formant=%s:transients=smooth'%(2**(semi/12),1/stretch,'preserved' if abs(semi)<5 else 'shifted'))
def eq(x,lo,hi): return sosfilt(butter(2,[lo,min(hi,SR*.49)],'band',fs=SR,output='sos'),x)
def shout(x,g=3.0): # squeezed, pushed, and brighter in the middle: how a raised voice differs from a calm one
    x=x/np.abs(x).max(); e=np.sqrt(np.convolve(x**2,np.ones(480)/480,'same'))+.03; x=x*(e**-.3); x=x/np.abs(x).max(); x=x+eq(x,1700,4200)*.6; return np.tanh(x*g)/np.tanh(g)
def room(x,s=.5,wet=.2,hi=5000): r=np.random.default_rng(1); n=int(s*SR); ir=r.standard_normal(n)*np.exp(-np.arange(n)/(s*.2*SR)); ir=eq(ir,200,hi); ir/=np.sqrt((ir**2).sum()); y=fftconvolve(np.pad(x,(0,n)),ir)[:len(x)+n]; y[:len(x)]*=1; return np.pad(x,(0,n))+y*wet
TAKEN=set(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'eleven.txt')).read().split())
def save(p,x,pk=.88):
    if os.path.basename(p)[:-4] in TAKEN: return # an ElevenLabs take lives here (tools/eleven.py)
    x=np.asarray(x,np.float32); x=x/np.abs(x).max()*pk; f=int(.02*SR); x[-f:]*=np.linspace(1,0,f); subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','5','-ar','44100',p],input=x.tobytes(),check=True); done.append((p,len(x)/SR))
def slug(s): return re.sub('_+','_',re.sub('[^a-z0-9]','_',s.lower().replace("'",''))).strip('_')
done=[]
import difflib
_W='/home/claude/tts/sherpa-onnx-whisper-base.en/base.en-'
_r=sherpa_onnx.OfflineRecognizer.from_whisper(encoder=_W+'encoder.int8.onnx',decoder=_W+'decoder.int8.onnx',tokens=_W+'tokens.txt',num_threads=2)
def heard(x): y=resample_poly(np.asarray(x,np.float32)/np.abs(x).max()*.7,2,3).astype(np.float32); s=_r.create_stream(); s.accept_waveform(16000,np.pad(y,(4000,9000))); _r.decode_stream(s); return s.result.text.strip()
def clean(t): return re.sub('[^a-z]','',t.lower())
bad=[]
P={ # voice, semitones, speed, push, room
 'ann':('onyx',-3.0,.92,3.2,.34),'pat':('puck',2.5,1.05,3.0,.16),'dad':('michael',-2.0,1.0,4.5,.45),'fur':('eric',1.0,1.05,3.2,.16),'mod':('liam',.5,1.0,2.4,.14),'bill':('fenrir',-3.0,1.0,4.8,.18),'chr':('michael',1.5,.95,1.8,.14),'belle':('bella',.5,1.0,2.8,.14),'skye':('kore',-1.5,1.0,3.0,.14),'m':('fenrir',0,1.05,3.6,.16),'f':('sarah',0,1.05,3.4,.16)}
def line(who,text,name=None,want=None):
    v,semi,s,g,w=P[who]; best=(-1,None,'')
    for sp,gg in((1,.55),(.88,.55),(.8,.35),(1.0,.3),(.72,.3)):
        x=trim(say(text,v,s*sp),.008); x=pitch(x,semi) if semi else x; x=shout(x,max(1.0,g*gg)); x=room(x,.6 if who in('ann','dad') else .3,w*.6)
        if who=='dad': x=eq(x,180,2900) # through a door
        h=heard(x); q=max(difflib.SequenceMatcher(None,clean(h),clean(z)).ratio() for z in [text]+(want or []))
        if q>best[0]: best=(q,x,h)
        if q>.93: break
    save(V+(name or slug(text))+'.ogg',best[1])
    if best[0]<.75: bad.append((name or text,round(best[0],2),best[2]))
if __name__=='__main__':
    for a in os.listdir(V):
        if a.endswith(('.ogg','.ogg.import')): os.remove(V+a)
    # ---- hurt, and landing on concrete
    G=[('Urmph!',1.15),('Oof!',1.1),('Ugh!',1.1),('Argh!',1.2),('Hngh!',1.1),('Ooh!',1.3)]
    for tag,vs in (('lo',('fenrir','adam','onyx')),('hi',('sarah','bella','kore'))):
        for i,(t,s) in enumerate(G): x=trim(say(t,vs[i%3],s)); save(B+'oof_%s%d.ogg'%(tag,i),room(shout(x,3.4),.3,.14),.8)
        for i,(t,s) in enumerate((('Urmph.',.95),('Oomph.',1.0),('Uhhgh.',.95),('Unghh.',.95))): x=pitch(trim(say(t,vs[i%3],s)),-1.0); save(B+'ugh_%s%d.ogg'%(tag,i),room(shout(eq(x,120,4200),2.8),.35,.18),.8)
    for i,(t,s) in enumerate((('Ow!',1.1),('Eek!',1.1),('Ah!',1.2),('Ouch!',1.15))): save(B+'oof_pat%d.ogg'%i,room(shout(pitch(trim(say(t,'puck',s)),3.5),3.0),.3,.14),.8)
    for i,t in enumerate(('Urmph.','Oomph.')): save(B+'ugh_pat%d.ogg'%i,room(shout(pitch(trim(say(t,'puck',1.0)),2.5),2.6),.35,.18),.8)
    # ---- MOOOOM: stand-ins, only written when there is no acted take (drop pat.mp3 / mom.mp3 in snd/acted and run tools/acted.py)
    for name,st,semi in(('mooom',1.5,2.0),('moooom',2.0,3.0),('moooooom',2.6,4.0)):
        best=(-1,None,'')
        for t in('Mom!','Mooom!','Mahm!','Mom.'):
            for vv in('puck','liam','eric'):
                for sp in(.9,.7,.55):
                    x=shout(pitch(trim(say(t,vv,sp),.008),semi,st),1.5); h=heard(x); q=difflib.SequenceMatcher(None,clean(h),'mom').ratio()
                    if q>best[0]: best=(q,x,h+' '+t+vv)
                if best[0]>.95: break
            if best[0]>.95: break
        save(V+name+'.ogg',room(best[1],.6,.2)); print(name,best[0],best[2])
    A='ann'
    for t,n in(('Round one!','round_1'),('Round two!','round_2'),('Final round!','round_3'),('Fight!','fight'),('K.O.!','k_o'),('Time!','time'),('Training.','training'),('Super hit!','super_hit'),('Owned!','owned'),('Unfriended!','unfriended'),('Saved!','saved'),('One of us!','one_of_us'),('Canceled!','canceled'),('Banned!','banned'),('Permanently banned!','permabanned')): line(A,t,n)
    for c in('Ban','Own','Save','Cancel','Convert','Unfriend','Ground'):
        for h in('him','her'): line(A,'%s %s!'%(c,h))
    for n,t in(('Reddit Mod','The Reddit Mod'),('Pat',"And... Pat"),('Alt Account','The Alt Account'),*((q,q) for q in('Big Beautiful Bill','Liberty Belle','Blue Skye','Christian Man','Furry Man'))): line(A,t+'!',slug(n)); line(A,(t if n!='Pat' else 'Pat')+' wins!',slug(n)+'_wins')
    line(A,'Pats Mom!','pats_mom'); line(A,'Pats Mom wins!','pats_mom_wins'); line(A,'Grounded!','grounded')
    for t in("Get a job!","I'm not your mother!","Keep it down!","Pay some rent!"): line('dad',t)
    line('dad',"It's three in the afternoon!",'its_3_in_the_afternoon')
    for t in('Medic!','Not the face!','My goggles!','I bruise easily!','I have a note!','Time out!','Ow ow ow!','So tired.','Guys?','Wait, what?!'): line('pat',t)
    line('pat',"It's hydration.",'its_hydration'); line('pat',"You can't move me!",'you_cant_move_me')
    for t in('My head!',"Don't look at me!",'My fursona!'): line('fur',t)
    line('chr','Forgive me.'); line('chr','Smite!'); line('mod','Appeal denied!'); line('mod','Thread locked.'); line('bill','Fake news!'); line('bill','Build the wall!'); line('bill','America first!'); line('belle','Bless your heart!'); line('belle','Thoughts and prayers.','thoughts_prayers'); line('skye','Problematic!'); line('skye','Safe space!')
    for who,suf in(('m',''),('f','_f')):
        for t,n in(('My ears!','my_ears'),('Stop it!','stop_it'),('Argh!','aaagh'),('What?!','what'),('Achoo!','achoo'),("I'm allergic!",'im_allergic'),("It's in my mouth!",'its_in_my_mouth'),('Ew!','ewww')): line(who,t,n+suf)
    print('hard to make out:',bad); print(len(done),'files',round(sum(d for _,d in done)),'seconds')

# the acted takes go over the stand-ins
if __name__=='__main__': subprocess.run([sys.executable,'/home/claude/brawl/tools/acted.py','/home/claude/brawl/tools/acted/pat.mp3','/home/claude/brawl/tools/acted/mom.mp3'])
