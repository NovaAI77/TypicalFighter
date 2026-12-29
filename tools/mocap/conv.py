import json; from bvh import *
C={}
def ms(f):
    if f not in C: C[f]=M(f+'.bvh')
    return C[f]
def eul(R): return np.degrees(np.stack([np.arcsin(np.clip(-R[:,1,2],-1,1)),np.arctan2(R[:,0,2],R[:,2,2]),np.arctan2(R[:,1,0],R[:,1,1])],1))
def slots(m,a,b,th,mir=False,root='smooth'):
    a=int(a*60);b=int(b*60);pad=30;A=max(0,a-pad);Bb=min(len(m.p('Hips')),b+pad); c,s=np.cos(-th),np.sin(-th); Y=np.array([[c,0,s],[0,1,0],[-s,0,c]])
    p=lambda n:m.p(n)[A:Bb]@Y.T; r=lambda n:np.einsum('ij,fjk->fik',Y,m.r(n)[A:Bb]); hip=p('Hips'); rt=G(hip,14 if root=='smooth' else 9,axis=0); rt[:,1]=0
    o=np.zeros((Bb-A,33)); st=m.floor+m.leg*.985+1.8
    o[:,0]=(hip[:,0]-rt[:,0])/m.leg;o[:,2]=(hip[:,2]-rt[:,2])/m.leg;o[:,1]=(hip[:,1]-st)/m.leg
    o[:,3:6]=eul(r('Hips'));o[:,6:9]=eul(r('Spine1'));h=eul(r('Head'));o[:,9:12]=h
    for i,S in enumerate(('Left','Right')):
        sh=p(S+'Arm');ha=(p(S+'Hand')-sh)/m.arm;o[:,12+3*i:15+3*i]=ha; e=p(S+'ForeArm')-sh;n=ha/np.linalg.norm(ha,axis=1)[:,None];e=e-n*(e*n).sum(1)[:,None];e/=np.linalg.norm(e,axis=1)[:,None]+1e-6
        ch=r('Spine1');sg=1 if i==0 else -1;best=np.full(len(o),-9.);bu=np.zeros(len(o))
        for up in np.linspace(0,1,21):
            q=np.einsum('fij,j->fi',ch,np.array([sg*(.55+.45*up),-1+1.25*up,-.45]));q=q-n*(q*n).sum(1)[:,None];q/=np.linalg.norm(q,axis=1)[:,None]+1e-6;d=(q*e).sum(1);k=d>best;best[k]=d[k];bu[k]=up
        o[:,28+i]=G(bu,2)
        f=p(S+'Foot');o[:,18+3*i]=(f[:,0]-rt[:,0])/m.leg;o[:,20+3*i]=(f[:,2]-rt[:,2])/m.leg;o[:,19+3*i]=np.maximum(0,(f[:,1]-m.floor)/m.leg)
        z=r(S+'Foot')[:,:,2];o[:,26+i]=np.degrees(np.unwrap(np.arctan2(z[:,0],z[:,2])));o[:,24+i]=np.degrees(np.arcsin(np.clip(z[:,1],-1,1)))
    for k in(4,7,10,26,27): o[:,k]=np.degrees(np.unwrap(np.radians(o[:,k]))); o[:,k]-=360*np.round(np.median(o[a-A:a-A+4,k])/360)
    o[:,30:32]=1;o[:,32]=np.gradient(rt[:,2])*60/m.leg
    o=G(o,.8,axis=0)[a-A:b-A]
    if mir:
        q=o.copy()
        for k in(0,4,5,7,8,10,11): q[:,k]*=-1
        for l,rr in((12,15),(18,21)):
            for i in range(3): s_=-1 if i==0 else 1; q[:,l+i]=o[:,rr+i]*s_; q[:,rr+i]=o[:,l+i]*s_
        for l in(24,26,28,30): s_=-1 if l==26 else 1; q[:,l]=o[:,l+1]*s_; q[:,l+1]=o[:,l]*s_
        o=q
    return o
def aim(m,t,limb,frm):
    t=int(t*60);d=m.p(limb)[t]-m.p(frm)[t];return np.arctan2(d[0],d[2])
out={};buf=[]
def add(n,o,peak=0): out[n]={'off':sum(len(b) for b in buf),'n':len(o),'peak':round(peak,3)};buf.append(o.astype('<f4'));print('%-10s %.2fs peak %.2f  lh %s rh %s lf %s rf %s chest %s pel %s el %s'%(n,len(o)/60,peak,*[o[int(peak*60) if peak else 0,k:k+3].round(2) for k in(12,15,18,21)],o[int(peak*60),6:9].round(0),o[int(peak*60),3:6].round(0),o[int(peak*60),28:30].round(1)))
# idle: the calmest window that joins up with itself
best=(9e9,)
for f in('14_03','13_17','14_01','13_18','14_02'):
    m=ms(f);F=len(m.p('Hips'));th=np.arctan2(*[(m.p('LeftFoot')-m.p('RightFoot'))[:,k] for k in(0,2)]); wid=np.linalg.norm((m.p('LeftFoot')-m.p('RightFoot'))[:,[0,2]],axis=1)/m.leg; ex=[np.linalg.norm(m.p(s+'Hand')-m.p(s+'Arm'),axis=1)/m.arm for s in('Left','Right')]
    ff=m.r('Spine1')[:,:,2];face=ff[:,0]*np.sin(th)+ff[:,2]*np.cos(th); X=np.concatenate([(m.p(j)-m.p('Hips'))/m.leg for j in('LeftHand','RightHand','Head','LeftFoot','RightFoot')],1);hy=m.p('Hips')[:,1]/m.leg
    for a in range(60,F-200,6):
        for L in(84,102,120,144):
            w=slice(a,a+L)
            if a+L>F-40 or ex[0][w].max()>.88 or ex[1][w].max()>.8 or wid[w].min()<.55 or face[w].mean()<.62 or np.abs(np.unwrap(th[w])-np.unwrap(th[w])[0]).max()>.35: continue
            sc=np.linalg.norm(X[a]-X[a+L])+3*np.linalg.norm(X[a+1]-X[a]-X[a+L+1]+X[a+L])-2.0*hy[w].std()-.6*X[w].std(0)[:6].mean()
            if sc<best[0]: best=(sc,f,a,L,float(np.arctan2(np.sin(th[w]).mean(),np.cos(th[w]).mean())))
print('idle',best); _,f,a,L,th=best; o=slots(ms(f),a/60,(a+L)/60+.25,th+.12); k=15; w=np.linspace(0,1,k)[:,None]; o[:k]=o[L:L+k]*(1-w)+o[:k]*w; add('idle',o[:L])
def strike(n,f,t,limb,frm,pre,post,mir=False): m=ms(f);th=aim(m,t,limb,frm);add(n,slots(m,t-pre,t+post,th,mir),pre)
strike('jab','14_03',36.22,'LeftHand','LeftArm',.17,.20); strike('cross','14_03',14.68,'RightHand','RightArm',.20,.38); strike('jab2','14_03',17.00,'LeftHand','LeftArm',.17,.12); strike('hook','14_03',39.33,'RightHand','RightArm',.30,.45); strike('big','13_17',21.83,'RightHand','RightArm',.34,.45); strike('body','14_03',27.03,'RightHand','RightArm',.24,.30)
strike('front','135_04',3.12,'RightFoot','RightUpLeg',.42,.50); strike('round','135_07',6.43,'RightFoot','RightUpLeg',.46,.55); strike('side','135_11',7.35,'RightFoot','RightUpLeg',.50,.55)
# run
m=ms('09_01');v=np.gradient(G(m.p('Hips'),20,axis=0),axis=0);t0=len(v)//2;th=np.arctan2(v[t0,0],v[t0,2]);o=slots(m,0.05,len(v)/60-.05,th);X=o[:,[18,19,20,21,22,23,14,17]];b2=(9e9,)
for a in range(0,max(1,len(o)-36)):
    for L in range(30,54):
        if a+L+6<=len(o):
            d=np.abs(X[a:a+5]-X[a+L:a+L+5]).sum()
            if d<b2[0]: b2=(d,a,L)
print('run',b2,len(o)); _,a,L=b2; q=o[a:a+L+6].copy();w=np.linspace(0,1,6)[:,None];q[:6]=q[L:L+6]*(1-w)+q[:6]*w; add('run',q[:L]); out['run']['speed']=round(float(np.abs(q[:,32].mean())),2);print('run speed legs/s',out['run']['speed'])
np.concatenate(buf).tofile('/home/claude/brawl/assets/mocap.bin'); json.dump(out,open('/home/claude/brawl/assets/mocap.json','w')); print(sum(map(len,buf)),'frames')
