import bpy,bmesh,math,numpy as np,cv2
from PIL import Image,ImageDraw,ImageFont
from mathutils import Vector
from mathutils.geometry import delaunay_2d_cdt
A='/home/claude/brawl/assets/';U='/mnt/user-data/uploads/'
def cut(f,holes,tol):
    im=cv2.imread(f if f[0]=='/' else U+f);H,W=im.shape[:2];m=np.zeros((H+2,W+2),np.uint8)
    for s in [(3,3),(W-4,3),(3,H-4),(W-4,H-4)]+holes: cv2.floodFill(im.copy(),m,s,0,(tol,)*3,(tol,)*3,4|cv2.FLOODFILL_MASK_ONLY|cv2.FLOODFILL_FIXED_RANGE|(255<<8))
    a=(m[1:-1,1:-1]==0).astype(np.uint8)*255;a=cv2.morphologyEx(a,cv2.MORPH_OPEN,np.ones((3,3),np.uint8));n,l,st,_=cv2.connectedComponentsWithStats(a);a=(l==1+np.argmax(st[1:,4])).astype(np.uint8)*255
    return im,cv2.erode(a,np.ones((3,3),np.uint8))
def build(name,im,a,org,s,T,rot=0,back=None,bulge=.03):
    H,W=a.shape;fill=cv2.inpaint(im,cv2.bitwise_not(cv2.erode(a,np.ones((3,3),np.uint8)))&cv2.dilate(a,np.ones((13,13),np.uint8)),5,cv2.INPAINT_TELEA) # so no grey fringe
    cs,_=cv2.findContours(a,cv2.RETR_CCOMP,cv2.CHAIN_APPROX_NONE);V=[];E=[]
    for c in cs:
        if cv2.contourArea(c)<250: continue
        p=cv2.approxPolyDP(c,1.3,True)[:,0];n=len(V);V+=[Vector((float(x),float(y))) for x,y in p];E+=[(n+i,n+(i+1)%len(p)) for i in range(len(p))]
    d=cv2.distanceTransform(a,cv2.DIST_L2,5)
    V+=[Vector((x+.3,y+.3)) for x in range(16,W,34) for y in range(16,H,34) if d[y,x]>18]
    vo,eo,fo,*_=delaunay_2d_cdt(V,E,[],0,1e-4);D=cv2.GaussianBlur(np.minimum(d/70.,1),(0,0),8)
    bpy.ops.wm.read_factory_settings(use_empty=True);bm=bmesh.new();uv=bm.loops.layers.uv.new('uv');c_,s_=math.cos(math.radians(rot)),math.sin(math.radians(rot))
    def pos(v,side):
        x=(v.x-org[0])*s;z=(org[1]-v.y)*s;q=min(1,D[min(H-1,int(v.y)),min(W-1,int(v.x))]);y=side*(T/2+bulge*math.sqrt(max(0,q)));return Vector((x*c_-z*s_,y,x*s_+z*c_))
    F=[bm.verts.new(pos(v,-1)) for v in vo];B=[bm.verts.new(pos(v,1)) for v in vo];k=.5 if back is not None else 1
    def face(vs,us):
        f=bm.faces.new(vs);f.smooth=True
        for l,u in zip(f.loops,us): l[uv].uv=u
    cnt={}
    for f in fo:
        c=sum((vo[i] for i in f),Vector((0,0)))/3
        if a[int(c.y),int(c.x)]<128: continue
        area=(vo[f[1]]-vo[f[0]]).cross(vo[f[2]]-vo[f[0]]);f=list(f) if area<0 else list(f)[::-1]
        fu=[(vo[i].x/W*k,1-vo[i].y/H) for i in f];face([F[i] for i in f],fu)
        bu=[(1-vo[i].x/W*k if back is not None else vo[i].x/W,1-vo[i].y/H) for i in f];face([B[i] for i in f[::-1]],bu[::-1])
        for p,q in zip(f,f[1:]+f[:1]): cnt[(p,q)]=1
    for (p,q) in cnt:
        if (q,p) not in cnt: face([F[q],F[p],B[p],B[q]],[(vo[i].x/W*k,1-vo[i].y/H) for i in (q,p,p,q)])
    bm.normal_update();m=bpy.data.meshes.new(name);bm.to_mesh(m);bm.free();o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o);o.select_set(True);bpy.context.view_layer.objects.active=o
    cl=m.color_attributes.new('Col','FLOAT_COLOR','POINT')
    for v in m.vertices: q=v.normal;cl.data[v.index].color=(q.x*.5+.5,q.z*.5+.5,-q.y*.5+.5,1)
    m.color_attributes.active_color=cl;bpy.ops.export_scene.gltf(filepath=A+name+'.glb',use_selection=True,export_vertex_color='ACTIVE',export_animations=False,export_materials='NONE',export_tangents=True)
    cv2.imwrite(A+name+'.png',fill if back is None else np.hstack([fill,back(fill)]));print(name,len(m.polygons),[round(x,2) for x in o.dimensions])
def text(im,lines):
    P=Image.fromarray(im[...,::-1]).convert('RGBA');L=Image.new('RGBA',P.size,(0,0,0,0));d=ImageDraw.Draw(L)
    for t,cx,cy,w,h,c in lines:
        z=40
        while True:
            ft=ImageFont.truetype('marker.ttf',z);b=d.textbbox((0,0),t,font=ft,stroke_width=5)
            if b[2]-b[0]>w or b[3]-b[1]>h: break
            z+=4
        d.text((cx-(b[2]+b[0])/2,cy-(b[3]+b[1])/2),t,font=ft,fill=c,stroke_width=5,stroke_fill=c)
    r=np.array(Image.alpha_composite(P,L).convert('RGB'))[...,::-1].copy();return r
K=(24,16,18,238);R=(196,28,30,240);Bl=(24,74,190,240)
im,a=cut('/home/claude/props/gun_src.png',[(600,680),(530,690)],10);build('gun',im,a,(330,800),.00034,.05,0,None,.02)
