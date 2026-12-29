# A padded glove, wrist at the origin, +Y to the knuckles, +X to the thumb, +Z the back of the hand. u runs along Y so the colours are bands.
import numpy as np
from skimage.measure import marching_cubes
s=.0045;x,y,z=[np.arange(a,b,s) for a,b in((-.11,.12),(-.09,.20),(-.10,.10))];X,Y,Z=np.meshgrid(x,y,z,indexing='ij')
def ell(c,r): 
    a=np.sqrt(((X-c[0])/r[0])**2+((Y-c[1])/r[1])**2+((Z-c[2])/r[2])**2);return (a-1)*min(r)
def cap(p,q,r0,r1):
    p,q=np.array(p),np.array(q);d=q-p;t=np.clip(((X-p[0])*d[0]+(Y-p[1])*d[1]+(Z-p[2])*d[2])/(d@d),0,1);return np.sqrt((X-p[0]-t*d[0])**2+(Y-p[1]-t*d[1])**2+(Z-p[2]-t*d[2])**2)-(r0+(r1-r0)*t)
def su(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1);return b+(a-b)*h-k*h*(1-h)
def cuff(y0,y1,rx,rz,r=.008):
    q=(np.sqrt((X/rx)**2+(Z/rz)**2)-1)*min(rx,rz)+r;w=np.abs(Y-(y0+y1)/2)-(y1-y0)/2+r;return np.minimum(np.maximum(q,w),0)+np.sqrt(np.maximum(q,0)**2+np.maximum(w,0)**2)-r
d=su(ell((0,.092,.012),(.064,.070,.050)),ell((-.002,.082,-.022),(.056,.052,.036)),.03)
d=su(d,cuff(-.005,.05,.044,.038),.03)
d=su(d,cap((.046,.045,-.018),(.050,.098,-.040),.021,.019),.009)
d=np.minimum(d,cuff(-.055,.004,.048,.043,.010))
v,f,n,_=marching_cubes(d,0,spacing=(s,)*3);v+=[x[0],y[0],z[0]]
g=np.stack(np.gradient(d,s),-1);i=np.clip(((v-[x[0],y[0],z[0]])/s).round().astype(int),0,np.array(d.shape)-1);n=g[tuple(i.T)];n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
e=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]);
if (e*n[f[:,0]]).sum()<0: f=f[:,::-1]
for nm,m in(('glove_a',1),('glove_b',-1)):
    w=v*[m,1,1];k=n*[m,1,1];q=f if m>0 else f[:,::-1]
    open('assets/%s.obj'%nm,'w').write('\n'.join(['v %.5f %.5f %.5f'%tuple(p) for p in w]+['vt %.4f 0.5'%((p[1]+.06)/.24) for p in w]+['vn %.4f %.4f %.4f'%tuple(p) for p in k]+['f '+' '.join('%d/%d/%d'%(a+1,a+1,a+1) for a in t) for t in q])+'\n')
print(len(v),len(f))
