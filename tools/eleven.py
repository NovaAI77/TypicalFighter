# Cuts the ElevenLabs takes in tools/eleven into the game's sounds: python3 tools/eleven.py
import subprocess, os, glob, numpy as np
H=os.path.dirname(os.path.abspath(__file__)); S=H+'/../snd/'; D=H+'/eleven/'; SR=44100
def load(n): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',D+n+'.mp3','-f','f32le','-ac','1','-ar',str(SR),'-'],capture_output=True,check=True).stdout,np.float32).copy()
def trim(x,lo=.02):
    on=np.nonzero(np.abs(x)>np.abs(x).max()*lo)[0]; return x[max(0,on[0]-44):on[-1]+441]
def pitch(x,k): return np.interp(np.arange(0,len(x)-1,k),np.arange(len(x)),x)
def mix(*a):
    o=np.zeros(max(len(x) for x in a))
    for x in a: o[:len(x)]+=x
    return o
def norm(x,p=.89): return x/np.abs(x).max()*p
def save(n,x,p=.89):
    x=norm(x,p); f=min(len(x),int(.02*SR)); x[-f:]*=np.linspace(1,0,f)
    subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','5',S+n+'.ogg'],input=x.astype(np.float32).tobytes(),check=True); made.append(n)
made=[]
t=lambda n,lo=.02: trim(load(n),lo)
for n,src in {'punch0':'punch_2','punch1':'punch_0','punch2':'punch_1','kick0':'kick_0','kick1':'kick_1','heavy0':'heavy_0','heavy1':'heavy_1','block0':'block_0','slipper':'slipper_0','fall0':'fall_0','fall1':'fall_1','slam':'slam_0','launch':'launch_0','jump':'jump_0','land':'stomp_0','whoosh0':'whoosh_0','swing0':'swing_0','swing1':'swing_1','door':'door_0','burst':'burst_0','gun':'gun_0','howl':'howl_0','whistle':'whistle_0','mega':'mega_0','thunder':'thunder_0','lock':'lock_0','glass':'glass_0','ko':'ko_0','bell':'bell_0'}.items():
    save(n,t(src,.06 if n=='punch2' else .02))
save('stomp',mix(norm(t('stomp_0')),norm(pitch(t('fall_1'),.7))*.7))
save('howl2',pitch(t('howl_0'),1.18))
# the slap, spoon and grab takes came back almost silent, so these are built from good ones
save('slap0',mix(norm(pitch(t('slipper_0'),1.22)),norm(t('punch_2'))*.25))
save('spoon',mix(norm(pitch(t('block_0'),1.7)),norm(pitch(t('kick_1'),2.1))*.8))
save('grab',mix(norm(pitch(t('fall_0'),1.6)[:int(.22*SR)]),norm(pitch(t('whoosh_0'),1.5))*.5),.7)
for f in glob.glob(S+'*.ogg'):
    b=os.path.basename(f)[:-4]
    if b.rstrip('0123456789') in ('punch','kick','heavy','block','slap','fall','whoosh','swing') and b not in made:
        os.remove(f)
        if os.path.exists(f+'.import'): os.remove(f+'.import')
# grunts: each recording is 7 noises said about twice over, split on the gaps
def cut(x):
    w=441; r=np.array([np.sqrt((x[i:i+w]**2).mean()) for i in range(0,len(x),w)]); on=r>r.max()*.04; seg=[]; s=None; gap=0; e=0
    for i,o in enumerate(on):
        if o:
            if s is None: s=i
            gap=0; e=i
        elif s is not None:
            gap+=1
            if gap>18: seg.append(x[s*w:(e+1)*w]); s=None
    if s is not None: seg.append(x[s*w:(e+1)*w])
    return [g for g in seg if len(g)>.12*SR]
for tag,n in (('lo','grunt_lo_0'),('hi','grunt_hi_0')):
    g=cut(load(n)); assert len(g)>=13,len(g)
    for i,k in enumerate((0,1,4,5,6,12)): save('oof_%s%d'%(tag,i),g[k])
    for i,k in enumerate((2,3,8,9)): save('ugh_%s%d'%(tag,i),g[k])
    if tag=='lo':
        for i,k in enumerate((0,4,6,12)): save('oof_pat%d'%i,pitch(g[k],1.18))
        for i,k in enumerate((2,8)): save('ugh_pat%d'%i,pitch(g[k],1.15))
open(H+'/eleven.txt','w').write('\n'.join(made)+'\n')
print(len(made),'sounds')
