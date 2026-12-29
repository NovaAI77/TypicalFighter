import bpy,bmesh,math,numpy as np,cv2,random
from mathutils import Vector,Matrix
from PIL import Image,ImageDraw,ImageFont
from fontTools.ttLib import TTFont
import glob
A='/home/claude/brawl/assets/'
f=TTFont(glob.glob('/home/claude/fonts/fontsource-permanent-marker-*/package/files/permanent-marker-latin-400-normal.woff2')[0]);f.flavor=None;f.save('marker.ttf')
def noise(H,W,ks,seed): r=np.random.default_rng(seed);return sum(cv2.resize(r.random((max(2,H//k+1),max(2,W//k+1))).astype(np.float32),(W,H),interpolation=cv2.INTER_CUBIC)*w for k,w in ks)
def hatch(im,n,seed,box,col=(20,18,24),L=(14,46),th=3):
    r=random.Random(seed);x0,y0,x1,y1=box
    for _ in range(n):
        x=r.uniform(x0,x1);y=r.uniform(y0,y1);l=r.uniform(*L)
        for k in range(r.randint(2,5)): cv2.line(im,(int(x+k*9),int(y)),(int(x+k*9+l*.5),int(y-l)),col,th,16)
def out(o,name,tex):
    o.name=name;bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40));m=o.data;acc={}
    for v in m.vertices: k=tuple(round(x,4) for x in v.co);acc[k]=acc.get(k,Vector())+v.normal
    cl=m.color_attributes.new('Col','FLOAT_COLOR','POINT')
    for v in m.vertices: q=acc[tuple(round(x,4) for x in v.co)].normalized();cl.data[v.index].color=(q.x*.5+.5,q.z*.5+.5,-q.y*.5+.5,1)
    m.color_attributes.active_color=cl;m.materials.clear();bpy.ops.export_scene.gltf(filepath=A+name+'.glb',use_selection=True,export_vertex_color='ACTIVE',export_animations=False,export_materials='NONE',export_tangents=True)
    cv2.imwrite(A+name+'.png',tex);n=np.zeros((64,64,3),np.uint8);n[:]=(255,128,128);cv2.imwrite(A+name+'_n.png',n);print(name,len(m.polygons))
def new(): bpy.ops.wm.read_factory_settings(use_empty=True)
def mesh(bm,uvl=None):
    m=bpy.data.meshes.new('m');bm.to_mesh(m);bm.free();o=bpy.data.objects.new('o',m);bpy.context.collection.objects.link(o);return o
# ---------------- the sign: board u 0-.5 (front) .5-1 (back) in the top 3/4 of the picture, wood along the bottom
new();bm=bmesh.new();uv=bm.loops.layers.uv.new('uv');W,H,T=.80,.60,.028;nx,nz=10,8;rng=random.Random(4)
def edge(i,j):
    x=(i/nx-.5)*W;z=(j/nz-.5)*H;e=(i in(0,nx))or(j in(0,nz));x+=rng.uniform(-.012,.012)*e;z+=rng.uniform(-.012,.012)*e;y=.030*math.sin(i/nx*3.1+.4)-.018*math.cos(j/nz*4.0);c=min(i,nx-i)+min(j,nz-j)
    if c==0: y+=.05*(1 if i==0 else -1)*(1 if j==0 else -.6)
    return Vector((x,y,z+.92))
G=[[edge(i,j) for j in range(nz+1)] for i in range(nx+1)]
F=[[bm.verts.new(G[i][j]+Vector((0,-T/2,0))) for j in range(nz+1)] for i in range(nx+1)];B=[[bm.verts.new(G[i][j]+Vector((0,T/2,0))) for j in range(nz+1)] for i in range(nx+1)]
def quad(vs,us):
    f=bm.faces.new(vs)
    for l,u in zip(f.loops,us): l[uv].uv=u
fu=lambda i,j:(.01+.48*i/nx,.27+.72*j/nz);bu=lambda i,j:(.99-.48*i/nx,.27+.72*j/nz)
for i in range(nx):
    for j in range(nz):
        quad([F[i][j],F[i+1][j],F[i+1][j+1],F[i][j+1]],[fu(i,j),fu(i+1,j),fu(i+1,j+1),fu(i,j+1)]);quad([B[i+1][j],B[i][j],B[i][j+1],B[i+1][j+1]],[bu(i+1,j),bu(i,j),bu(i,j+1),bu(i+1,j+1)])
ring=[(i,0) for i in range(nx)]+[(nx,j) for j in range(nz)]+[(i,nz) for i in range(nx,0,-1)]+[(0,j) for j in range(nz,0,-1)]
for a,b in zip(ring,ring[1:]+ring[:1]): quad([B[a[0]][a[1]],B[b[0]][b[1]],F[b[0]][b[1]],F[a[0]][a[1]]],[(.02,.24),(.06,.24),(.06,.255),(.02,.255)])
# stick, behind the board
s=.024;zs=[-.34+k*.145 for k in range(11)];R=[]
for k,z in enumerate(zs): R.append([bm.verts.new((sx*(s+rng.uniform(-.004,.004)),.052+sy*(s*.8+rng.uniform(-.003,.003)),z)) for sx,sy in((-1,-1),(1,-1),(1,1),(-1,1))])
for k in range(10):
    for q in range(4): a,b=q,(q+1)%4;quad([R[k][a],R[k][b],R[k+1][b],R[k+1][a]],[(k/10,.02+q*.055),(k/10,.07+q*.055),((k+1)/10,.07+q*.055),((k+1)/10,.02+q*.055)])
quad(R[0][::-1],[(0,.02),(.03,.02),(.03,.06),(0,.06)]);quad(R[-1],[(0,.02),(.03,.02),(.03,.06),(0,.06)]);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);o=mesh(bm)
S=2048;im=np.zeros((S,S,3),np.float32);n=noise(S,S,((6,.25),(30,.3),(140,.45)),2);im[:]=np.array((92,140,184));im*=(.72+.5*n)[...,None]
for x in range(0,S,22): im[:int(S*.75),x:x+2]*=.94
im=im.astype(np.uint8).copy()
def words(lines,x0,seed,cols):
    P=Image.fromarray(im);d=ImageDraw.Draw(P);y=44
    for t,c in zip(lines,cols):
        z=60
        while True:
            ft=ImageFont.truetype('marker.ttf',z);b=d.textbbox((0,0),t,font=ft)
            if b[2]-b[0]>880 or b[3]-b[1]>400: break
            z+=6
        d.text((x0+512-(b[2]-b[0])/2-b[0],y-b[1]),t,font=ft,fill=c,stroke_width=7,stroke_fill=c);y+=b[3]-b[1]+46
    return np.array(P)
im=words(["I AM","VERY","UPSET"],0,1,[(22,16,20),(40,34,196),(22,16,20)]);im=words(["AND I","VOTE!","(online)"],1024,2,[(22,16,20),(190,80,20),(22,16,20)])
st=noise(S,S,((90,.5),(200,.5)),7);stain=(st>.66)[...,None];im=np.where(stain,(im*.80).astype(np.uint8),im);im=im.copy()
for x0 in(0,1024): cv2.rectangle(im,(x0+14,10),(x0+1010,int(S*.735)-6),(24,20,28),16,16);hatch(im,26,x0+3,(x0+30,int(S*.60),x0+940,int(S*.73)),(50,70,96))
y=int(S*.75);im[y:]=np.array((52,92,140))*np.ones((S-y,S,1));gr=noise(S-y,S,((3,.2),(40,.8)),9);gr=cv2.GaussianBlur(gr,(301,1),0);im[y:]=(im[y:]*(.55+.9*(gr-gr.min())/(gr.max()-gr.min()))[...,None]).clip(0,255);im=im.copy()
for k in range(60): yy=random.Random(k).randint(y+8,S-8);xx=random.Random(k+99).randint(0,S-300);cv2.line(im,(xx,yy),(xx+random.Random(k+5).randint(80,300),yy+random.Random(k).randint(-5,5)),(20,30,48),3,16)
out(o,'sign',im)
# ---------------- lathes
def lathe(bm,uv,prof,seg,M,v0,v1,cap=True):
    R=[[bm.verts.new(M@Vector((x,math.cos(a)*r,math.sin(a)*r))) for a in [2*math.pi*q/seg for q in range(seg)]] for x,r in prof];L=[0]
    for a,b in zip(prof,prof[1:]): L.append(L[-1]+math.hypot(b[0]-a[0],b[1]-a[1]))
    for k in range(len(prof)-1):
        for q in range(seg):
            f=bm.faces.new([R[k][q],R[k+1][q],R[k+1][(q+1)%seg],R[k][(q+1)%seg]]);us=[(L[k],q),(L[k+1],q),(L[k+1],q+1),(L[k],q+1)]
            for l,(a,b) in zip(f.loops,us): l[uv].uv=(a/L[-1],v0+(v1-v0)*b/seg)
def box(bm,uv,M,sx,sy,sz,r):
    b2=bmesh.new();bmesh.ops.create_cube(b2,size=1);bmesh.ops.scale(b2,vec=(sx,sy,sz),verts=b2.verts);bmesh.ops.bevel(b2,geom=b2.edges[:],offset=min(sx,sy,sz)*.28,segments=2,affect='EDGES',profile=.6);vm={v:bm.verts.new(M@v.co) for v in b2.verts}
    for f in b2.faces:
        g=bm.faces.new([vm[v] for v in f.verts])
        for l,v in zip(g.loops,f.verts): l[uv].uv=(r[0]+(r[2]-r[0])*(v.co.x/sx+.5),r[1]+(r[3]-r[1])*(v.co.z/sz+.5))
    b2.free()
# megaphone: horn to +X, grip down, hand at the origin
new();bm=bmesh.new();uv=bm.loops.layers.uv.new('uv');M=Matrix.Translation((0,0,.11))
lathe(bm,uv,[(-.17,0),(-.17,.045),(-.15,.058),(-.05,.060),(-.04,.050),(.04,.056),(.16,.085),(.27,.135),(.34,.190),(.352,.208),(.372,.208),(.378,.196),(.36,.180),(.27,.118),(.16,.064),(.06,.035),(.05,0)],28,M,.5,1.0)
box(bm,uv,Matrix.Translation((-.015,0,-.02))@Matrix.Rotation(math.radians(-8),4,'Y'),.055,.046,.20,(.02,.02,.30,.46));box(bm,uv,Matrix.Translation((.028,0,.045)),.03,.02,.05,(.34,.02,.44,.2));bmesh.ops.recalc_face_normals(bm,faces=bm.faces);o=mesh(bm)
S=1024;n=noise(S,S,((4,.25),(20,.3),(90,.45)),3);im=np.zeros((S,S,3),np.float32);im[:]=(236,238,240);im[:,:int(S*.24)]=(214,120,26);im[:,int(S*.53):int(S*.62)]=(214,120,26);im[:,int(S*.66):]=(60,52,50);im[S//2:,:int(S*.55)]=(200,108,22);im*=(.72+.42*n)[...,None];im=im.clip(0,255).astype(np.uint8).copy()
for x in(.24,.53,.62,.655): cv2.line(im,(int(S*x),0),(int(S*x),S//2),(18,16,22),7,16)
hatch(im,34,8,(int(S*.25),40,int(S*.5),S//2-10),(120,120,128),(12,40),3);hatch(im,20,5,(20,S//2+40,290,S-30),(70,36,10),(12,40),3)
for k in range(26): r=random.Random(k);p=(r.randint(260,540),r.randint(10,500));cv2.line(im,p,(p[0]+r.randint(-40,40),p[1]+r.randint(-14,14)),(70,70,78),2,16)
out(o,'mega',im)
# whistle: mouthpiece to -X
new();bm=bmesh.new();uv=bm.loops.layers.uv.new('uv');lathe(bm,uv,[(-.034,0),(-.034,.042),(-.028,.050),(.028,.050),(.034,.042),(.034,0)],24,Matrix.Rotation(math.radians(90),4,'Z'),.5,1);box(bm,uv,Matrix.Translation((-.065,0,.030)),.12,.056,.034,(.05,.05,.6,.4));bmesh.ops.recalc_face_normals(bm,faces=bm.faces);o=mesh(bm)
S=512;im=np.zeros((S,S,3),np.float32);im[:]=(24,120,250);n=noise(S,S,((4,.3),(30,.7)),6);im*=(.7+.5*n)[...,None];im=im.clip(0,255).astype(np.uint8).copy();cv2.rectangle(im,(190,90),(330,150),(14,14,20),-1);hatch(im,20,2,(20,40,480,480),(8,50,130),(10,30),2);out(o,'whistle',im)
