import numpy as np
from scipy.ndimage import gaussian_filter1d as G
def load(f, step=2):
    L=open(f).read().split('\n'); names=[];par=[];off=[];ch=[];st=[];i=0
    while 'MOTION' not in L[i]:
        t=L[i].split()
        if t and t[0] in('ROOT','JOINT'): names.append(t[1]);par.append(st[-1] if st else -1);st.append(len(names)-1);off.append(None);ch.append(None)
        elif t and t[0]=='End': st.append(-2)
        elif t and t[0]=='OFFSET' and st[-1]>=0: off[st[-1]]=[float(x) for x in t[1:]]
        elif t and t[0]=='CHANNELS': ch[st[-1]]=t[2:]
        elif t and t[0]=='}': st.pop()
        i+=1
    n=int(L[i+1].split()[1]); D=np.array([l.split() for l in L[i+3:i+3+n] if l.strip()],float)[::step]; F=len(D); P=[];R=[];k=0
    for j in range(len(names)):
        p=np.tile(np.array(off[j],float),(F,1)); r=np.tile(np.eye(3),(F,1,1))
        for c in ch[j]:
            v=D[:,k];k+=1
            if c.endswith('position'): p[:,'XYZ'.index(c[0])]=v+off[j]['XYZ'.index(c[0])]
            else:
                a=np.radians(v);C,S=np.cos(a),np.sin(a);m=np.tile(np.eye(3),(F,1,1));x='XYZ'.index(c[0]);u,w=[(1,2),(2,0),(0,1)][x];m[:,u,u]=C;m[:,w,w]=C;m[:,u,w]=-S;m[:,w,u]=S;r=r@m
        if par[j]<0: P.append(p);R.append(r)
        else: P.append(P[par[j]]+np.einsum('fij,fj->fi',R[par[j]],p));R.append(R[par[j]]@r)
    return {n:i for i,n in enumerate(names)},np.array(P),np.array(R)
class M:
    def __init__(s,f):
        s.id,s.P,s.R=load(f); s.name=f; d=lambda a,b:np.linalg.norm(s.p(a)[5]-s.p(b)[5]); s.leg=d('LeftUpLeg','LeftLeg')+d('LeftLeg','LeftFoot'); s.arm=d('LeftArm','LeftForeArm')+d('LeftForeArm','LeftHand'); s.floor=np.percentile(np.minimum(s.p('LeftFoot')[:,1],s.p('RightFoot')[:,1]),10)
    def p(s,n): return s.P[s.id[n]]
    def r(s,n): return s.R[s.id[n]]
