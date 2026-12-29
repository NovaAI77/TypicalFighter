# the wooden spoon and the slipper: python3 tools/rig/momprops.py
import bpy,bmesh,math,numpy as np,cv2
from mathutils import Vector
A='/home/claude/brawl/assets/';rng=np.random.default_rng(4)
def finish(bm,name,tex):
    me=bpy.data.meshes.new(name);bmesh.ops.triangulate(bm,faces=bm.faces);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(me);o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o)
    me.polygons.foreach_set('use_smooth',[True]*len(me.polygons));o.select_set(True);bpy.context.view_layer.objects.active=o
    cl=me.color_attributes.new('Col','FLOAT_COLOR','POINT')
    for v in me.vertices: q=v.normal;cl.data[v.index].color=(q.x*.5+.5,q.z*.5+.5,-q.y*.5+.5,1)
    me.color_attributes.active_color=cl;bpy.ops.export_scene.gltf(filepath=A+name+'.glb',use_selection=True,export_vertex_color='ACTIVE',export_animations=False,export_materials='NONE',export_tangents=True)
    cv2.imwrite(A+name+'.png',tex);n=np.zeros((64,64,3),np.uint8);n[:]=(255,128,128);cv2.imwrite(A+name+'_n.png',n);print(name,len(me.polygons),[round(x,2) for x in o.dimensions])
def ring(bm,pts): return [bm.verts.new(p) for p in pts]
def loft(bm,rs,uvs,uv):
    n=len(rs[0])
    for i in range(len(rs)-1):
        for k in range(n):
            q=(k+1)%n;f=bm.faces.new((rs[i][k],rs[i][q],rs[i+1][q],rs[i+1][k]))
            for l,(a,b) in zip(f.loops,((i,k),(i,k+1),(i+1,k+1),(i+1,k))): l[uv].uv=(b/n,uvs[a])
# ---------------- spoon: grip at the origin, bowl up. Blender z is the game's y
bpy.ops.wm.read_factory_settings(use_empty=True);bm=bmesh.new();uv=bm.loops.layers.uv.new('uv');N=28
P=[(-.20,.0),(-.20,.022),(-.18,.034),(-.05,.030),(.12,.026),(.32,.024),(.45,.030),(.50,.052),(.56,.098),(.64,.132),(.72,.140),(.80,.122),(.86,.080),(.885,.036),(.89,.0)]
Z=[];R=[]
for (z0,r0),(z1,r1) in zip(P,P[1:]):
    for t in np.linspace(0,1,5)[:-1]: Z.append(z0+(z1-z0)*t);R.append(r0+(r1-r0)*(3*t*t-2*t**3))
Z.append(P[-1][0]);R.append(0);rs=[]
for z,r in zip(Z,R):
    b=min(max((z-.46)/.10,0),1)*min(max((.89-z)/.08,0),1);pts=[]
    for k in range(N):
        a=k/N*2*math.pi;x=math.cos(a)*max(r,.0004);d=math.sin(a)*max(r,.0004)*(1-b)+math.sin(a)*b*.058*math.sqrt(max(0,min(r/.14,1)))
        if b>0 and math.sin(a)<0: # scooped out on the front (blender -y)
            u=max(0,1-(math.cos(a)*1.12)**2);d=-.022*b+u**.7*b*.050*min(1,r/.10)
        pts.append((x,d,z))
    rs.append(ring(bm,pts))
loft(bm,rs,[(z+.2)/1.09 for z in Z],uv)
H=1024;t=np.zeros((H,H,3),float);yy,xx=np.mgrid[0:H,0:H]/H
wood=np.array([74,128,196.]);g=np.zeros((H,H))
for i in range(60): c=rng.random();g+=np.exp(-((xx-c-.012*np.sin(yy*rng.uniform(4,14)+i))/rng.uniform(.001,.004))**2)*rng.uniform(.2,1)
t=wood*(1-np.clip(g,0,1)[...,None]*.34)*(1+.10*np.sin(yy*9+xx*5))[...,None];t=t.astype(np.uint8)
v=1-yy;front=np.abs(((xx-.75)+.5)%1-.5)
edge=.70+.035*np.sin(xx*2*np.pi*3)+.03*np.sin(xx*2*np.pi*7+1);sauce=v>edge
for i in range(7): c=(i+.5)/7+rng.uniform(-.03,.03);l=rng.uniform(.06,.24);d=np.abs(((xx-c)+.5)%1-.5);sauce|=(d<.012+.006*np.clip((.7-v)/l,0,1))&(v>.70-l)
s=sauce.astype(np.uint8);t[sauce]=(26,38,176);hl=cv2.dilate(s,np.ones((3,3)))-s
sh=(cv2.warpAffine(s,np.float32([[1,0,14],[0,1,14]]),(H,H))==0)&sauce;t[sh]=(70,96,232)
t[cv2.morphologyEx(s,cv2.MORPH_GRADIENT,np.ones((9,9)))>0]=(16,18,40)
for i in range(26): c=(int(rng.uniform(0,H)),int(rng.uniform(.10,.30)*H));cv2.circle(t,c,int(rng.uniform(5,16)),(18,26,120),-1)
#finish(bm,'spoon',t) # his own spoon took its place: spoon.py
# ---------------- slipper: toe towards +x
bpy.ops.wm.read_factory_settings(use_empty=True);bm=bmesh.new();uv=bm.loops.layers.uv.new('uv')
def outline(x): # half width of the sole
    return .058*(1-max(0,(-x-.05)/.115)**3.2 if x<-.05 else 1)+.012*math.sin(max(0,min((x+.05)/.2,1))*math.pi) if x<.10 else .062*math.sqrt(max(0,1-((x-.10)/.066)**2))
X=np.linspace(-.1649,.1659,34);M=22
def slab(z0,z1,k,v0,v1): # closed, rounded slab
    rs=[]
    for x in X:
        w=max(outline(x)*k,.0006);pts=[]
        for j in range(M):
            a=j/M*2*math.pi;c,s=math.cos(a),math.sin(a);e=.35;pts.append((x*(1+.02*(k-1)),w*math.copysign(abs(c)**e,c),(z0+z1)/2+(z1-z0)/2*math.copysign(abs(s)**e,s)))
        rs.append(ring(bm,pts))
    loft(bm,rs,np.linspace(v0,v1,len(X)),uv)
    for r in (rs[0],rs[-1]):
        f=bm.faces.new(r)
        for l in f.loops: l[uv].uv=(.5,v0+.01)
slab(-.030,-.004,1.0,.02,.22);slab(-.006,.012,.93,.27,.47)
rs=[] # the fluffy upper, an open arch over the toes
for x in np.linspace(.005,.150,16):
    w=outline(x)*1.10+.004;h=.085*math.sin(min(1,(.168-x)/.10)*math.pi/2)+.008;pts=[]
    for j in range(M): a=j/(M-1)*math.pi;pts.append((x+.006*rng.normal(),(w+.003*rng.normal())*math.cos(a),(h+.004*rng.normal())*math.sin(a)-.004))
    for j in range(M): a=math.pi-j/(M-1)*math.pi;pts.append((x,w*.80*math.cos(a),h*.80*math.sin(a)-.004))
    rs.append(ring(bm,pts))
loft(bm,rs,np.linspace(.52,.97,16),uv)
for r in (rs[0],rs[-1]):
    for j in range(M-1):
        f=bm.faces.new((r[j],r[j+1],r[2*M-2-j],r[2*M-1-j]))
        for l in f.loops: l[uv].uv=(.3,.6)
t=np.zeros((H,H,3),np.uint8);V=1-yy;t[:]=(170,90,240);t[V<.245]=(92,82,96);t[(V>=.245)&(V<.495)]=(214,190,250)
for i in range(1500):
    x,y=int(rng.uniform(0,H)),int(rng.uniform(.0,.50)*H);a=rng.uniform(0,6.28);l=rng.uniform(8,26);c=[(120,50,190),(205,140,255),(230,190,255),(60,20,110)][rng.integers(4)];cv2.line(t,(x,y),(int(x+l*math.cos(a)),int(y+l*math.sin(a))),c,2 if c[0]!=60 else 1)
finish(bm,'slipper',t)
