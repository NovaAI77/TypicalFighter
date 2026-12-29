# Cuts the acted ElevenLabs takes into the game's voice files: python3 tools/acted.py pat.mp3 mom.mp3
import subprocess,sys,numpy as np,os
V=os.path.dirname(os.path.abspath(__file__))+'/../snd/voice/';SR=44100
CUT={'pat':[('mooom',.0,1.25),('moooom',2.36,3.95),('moooooom',4.85,6.75),('shes_gonna_be_so_mad_at_you',7.05,9.7)],
 'mom':[('what_mom',.0,.95),('who_touched_my_baby',1.62,3.85),('i_just_mopped_down_there',4.52,6.6),('you_are_so_grounded',7.25,9.35),('go_to_your_room',9.82,11.0),('dinners_in_five_minutes',11.75,13.6)]}
for who,p in zip(('pat','mom'),sys.argv[1:]):
    x=np.frombuffer(subprocess.run(['ffmpeg','-loglevel','error','-i',p,'-ar',str(SR),'-ac','1','-f','f32le','-'],capture_output=True,check=True).stdout,np.float32)
    for n,a,b in CUT[who]:
        y=x[int(a*SR):int(b*SR)].copy(); e=np.convolve(np.abs(y),np.ones(441)/441,'same'); i=np.where(e>e.max()*.02)[0]; y=y[max(0,i[0]-400):i[-1]+2000]; y=y/np.abs(y).max()*.88; k=800; y[-k:]*=np.linspace(1,0,k)
        subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','6',V+n+'.ogg'],input=y.tobytes(),check=True); print(n,round(len(y)/SR,2))
