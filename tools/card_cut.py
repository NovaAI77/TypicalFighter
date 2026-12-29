import sys,cv2,numpy as np
A='/home/claude/brawl/assets/';row=[[],[]]
for k in(sys.argv[1:] or('redditmod','blackbloc','maga','magawoman','bluesky')): # careful: this overwrites the real portraits in the health bars, run faces.py after it
    for j,p in enumerate(('hero','face')):
        b=cv2.imread('/tmp/cut_%s_%s_b.png'%(k,p)).astype(np.float32);w=cv2.imread('/tmp/cut_%s_%s_w.png'%(k,p)).astype(np.float32)
        a=np.clip(1-(w-b).mean(2)/255,0,1);a[a<.03]=0;c=np.where(a[...,None]>0,b/np.maximum(a[...,None],.02),0);im=np.dstack([c.clip(0,255),a*255]).astype(np.uint8)
        cv2.imwrite('/home/claude/fonts/%s_%s.png'%(p,k),im);bg=np.array((90,110,70),np.float32);row[j].append(cv2.resize((im[...,:3]*(a[...,None])+bg*(1-a[...,None])).astype(np.uint8),(480,480),interpolation=cv2.INTER_AREA))
        if p=='face': cv2.imwrite(A+'face_%s.png'%k,cv2.resize(im,(512,512),interpolation=cv2.INTER_AREA))
cv2.imwrite('/tmp/cut.png',np.vstack([np.hstack(r) for r in row]))
