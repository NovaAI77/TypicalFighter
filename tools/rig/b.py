import bpy,bmesh,numpy as np,cv2,json
from mathutils import Vector,Matrix
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
# --- reference rolls from the Mixamo style skeleton
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath='/home/claude/brawl/assets/zara.fbx')
ref={b.name:(np.array(b.matrix_local.to_3x3()),) for a in bpy.data.objects if a.type=='ARMATURE' for b in a.data.bones}
bpy.ops.wm.open_mainfile(filepath='low.blend')
o=[x for x in bpy.data.objects if x.type=='MESH'][0];o.name='body';sc=bpy.context.view_layer
G=lambda x,y,z:Vector((x,-z,y)) # glTF -> Blender
im=cv2.imread('tex0.jpg');H=im.shape[0]
# --- hair by colour
m=o.data;uv=np.empty(len(m.loops)*2);m.uv_layers.active.data.foreach_get('uv',uv);uv=uv.reshape(-1,2)
tv=np.array([p.vertices[:] for p in m.polygons]);tu=uv.reshape(-1,3,2).mean(1)
c=im[np.clip(((1-tu[:,1])*H).astype(int),0,H-1),np.clip((tu[:,0]*H).astype(int),0,H-1)].astype(float)[:,::-1]
co=np.empty(len(m.vertices)*3);m.vertices.foreach_get('co',co);co=co.reshape(-1,3);tc=co[tv].mean(1)
hair=(c[:,0]<120)&(c[:,0]>c[:,1]*1.6)&(c[:,2]<c[:,0])&(tc[:,2]>.5)
print('hair colour',np.median(c[hair],0),hair.sum())
def big(mask):
    idx=np.where(mask)[0];e=[];ed={}
    for i in idx:
        for a,b in ((0,1),(1,2),(2,0)):
            k=tuple(sorted((tv[i,a],tv[i,b])));
            if k in ed: e.append((ed[k],i))
            else: ed[k]=i
    e=np.array(e);n,l=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(tv),)*2),False);cn=np.bincount(l[idx],minlength=n);return l,cn
l,cn=big(hair);hair=hair&(cn[l]>150)
l,cn=big(~hair);hair=hair|(cn[l]<120)&(~hair)&(tc[:,2]>.55)&(np.abs(tc[:,2]-.75)>.0)&False|hair
# small islands of 'skin' inside the hair become hair (keep earrings with the head anyway)
isl=(~hair)&(cn[l]<120);hair|=isl;print('hair tris',hair.sum(),'islands',isl.sum())
skin=np.median(c[(~hair)&(c[:,0]>190)&(c[:,1]>130)&(tc[:,2]>.5)&(tc[:,2]<.6)],0)
sk=np.argmin(np.abs(c-skin).sum(1)+1e3*(hair|(tc[:,2]<.5)|(tc[:,2]>.62)));skuv=tu[sk]
# --- stray specks of colour: hair left on the shoulders, chips of the top in the armpits
teal=(c[:,1]>c[:,0]*1.4)&(c[:,2]>c[:,0]*1.2)&(c[:,1]<130)
top=teal&(tc[:,2]>.27)&(tc[:,2]<.70);l,cn=big(top);chip=top&(cn[l]<400);print('chips of top',chip.sum())
dark=(~hair)&(c.max(1)<110)&(~teal)&(tc[:,2]>.27)&(tc[:,2]<.665);print('dark specks',dark.sum())
top&=~chip
cc=im[np.clip(((1-uv[:,1])*H).astype(int),0,H-1),np.clip((uv[:,0]*H).astype(int),0,H-1)].astype(float)[:,::-1].reshape(-1,3,3)
ct=((cc[:,:,1]>cc[:,:,0]*1.2)&(cc[:,:,1]<140)).any(1)
pit=(~top)&(~hair)&ct&(np.abs(tc[:,0])>.13)&(np.abs(tc[:,0])<.23)&(tc[:,2]>.36)&(tc[:,2]<.58);chip|=pit;print('armpit specks',pit.sum())
rest=(~top)&(tc[:,2]>.27)&(tc[:,2]<.70)&(~hair);l,cn=big(rest);fleck=rest&(cn[l]<60);print('flecks in top',fleck.sum())
tealuv=tu[np.where(top)[0][np.argmin(np.abs(c[top]-np.median(c[top],0)).sum(1))]]
near=__import__('scipy.spatial',fromlist=['x']).cKDTree(tc[top|((~hair)&(c[:,0]>170))]);lab=top[top|((~hair)&(c[:,0]>170))]
isT=lab[near.query(tc,k=5)[1]].mean(1)>.5
recol={}
for i in np.where(chip|dark)[0]: recol[i]=tealuv if (dark[i] and isT[i]) else skuv
topmask=top|fleck
# --- cut the hair loose from neck and shoulders, close the skin behind it
bm=bmesh.new();bm.from_mesh(m);bm.faces.ensure_lookup_table();hl=bm.faces.layers.int.new('hair')
for f,h in zip(bm.faces,hair): f[hl]=int(h)
cut=[e for e in bm.edges if len(e.link_faces)==2 and e.link_faces[0][hl]!=e.link_faces[1][hl]]
bmesh.ops.split_edges(bm,edges=cut)
ul=bm.loops.layers.uv.active
tl=bm.faces.layers.int.new('top')
bm.faces.ensure_lookup_table()
for i,u in recol.items():
    for q in bm.faces[i].loops: q[ul].uv=Vector(u)
for i in np.where(topmask)[0]: bm.faces[i][tl]=1
for side in (0,1):
    be=[e for e in bm.edges if e.is_boundary and e.link_faces[0][hl]==side]
    r=bmesh.ops.holes_fill(bm,edges=be,sides=0);nf=r['faces'];
    r=bmesh.ops.triangulate(bm,faces=nf);print('patched',side,len(be),len(r['faces']))
    huv=Vector(tu[np.where(hair)[0][len(np.where(hair)[0])//2]])
    for f in r['faces']:
        f[hl]=side;f.smooth=True
        for q in f.loops: q[ul].uv=huv if side else Vector(skuv)
bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(m);bm.free()
# --- joints
V=np.load('m.npz')['V']
def mid(x,y,r=.006):
    k=(np.abs(V[:,0]-x)<r)&(np.abs(V[:,1]-y)<r);return (V[k,2].min()+V[k,2].max())/2
J={'Hips':(0,.075,-.03),'Spine':(0,.17,-.03),'Spine1':(0,.285,-.035),'Spine2':(0,.40,-.045),'Neck':(0,.60,-.05),'Head':(0,.69,-.015),'HeadTop_End':(0,.945,-.005)}
L={'Shoulder':(.03,.565,-.03),'Arm':(.172,.553,-.052),'ForeArm':(.268,.283,-.05),'Hand':(.397,.066,.002),
 'UpLeg':(.103,.035,-.02),'Leg':(.185,-.405,-.038),'Foot':(.247,-.855,-.08),'ToeBase':(.285,-.922,.04),'Toe_End':(.318,-.935,.135)}
fing={'Thumb':[(.427,.062),(.470,.046),(.508,.035),(.546,.030)],'Index':[(.478,-.008),(.496,-.045),(.511,-.072),(.527,-.103)],'Middle':[(.455,-.015),(.474,-.056),(.489,-.087),(.506,-.123)],'Ring':[(.433,-.02),(.450,-.057),(.464,-.088),(.480,-.122)],'Pinky':[(.409,-.022),(.420,-.052),(.428,-.075),(.437,-.104)]}
for f,p in fing.items():
    for i,(x,y) in enumerate(p): L['Hand%s%d'%(f,i+1)]=(x,y,mid(x,y))
for k,(x,y,z) in L.items(): J['Left'+k]=(x,y,z);J['Right'+k]=(-x,y,z)
chain={'Hips':'Spine','Spine':'Spine1','Spine1':'Spine2','Spine2':'Neck','Neck':'Head','Head':'HeadTop_End'};par={'Hips':None,'Spine':'Hips','Spine1':'Spine','Spine2':'Spine1','Neck':'Spine2','Head':'Neck'}
for s in('Left','Right'):
    for a,b,p in (('Shoulder','Arm',0),('Arm','ForeArm','Shoulder'),('ForeArm','Hand','Arm'),('Hand','HandMiddle1','ForeArm'),('UpLeg','Leg',1),('Leg','Foot','UpLeg'),('Foot','ToeBase','Leg'),('ToeBase','Toe_End','Foot')):
        chain[s+a]=s+b;par[s+a]={0:'Spine2',1:'Hips'}.get(p) if not isinstance(p,str) else s+p
    for f in fing:
        for i in (1,2,3): chain[s+'Hand%s%d'%(f,i)]=s+'Hand%s%d'%(f,i+1);par[s+'Hand%s%d'%(f,i)]=s+('Hand' if i==1 else 'Hand%s%d'%(f,i-1))
ad=bpy.data.armatures.new('Armature');ar=bpy.data.objects.new('Armature',ad);bpy.context.collection.objects.link(ar)
bpy.ops.object.select_all(action='DESELECT');sc.objects.active=ar;ar.select_set(True);bpy.ops.object.mode_set(mode='EDIT');P='mixamorig:'
for k,t in chain.items():
    b=ad.edit_bones.new(P+k);b.head=G(*J[k]);b.tail=G(*J[t])
    R=Matrix(ref[P+k][0].tolist());y=R.col[1].copy();d=(b.tail-b.head).normalized();b.align_roll(y.rotation_difference(d)@R.col[2])
for k in chain:
    if par[k]: ad.edit_bones[P+k].parent=ad.edit_bones[P+par[k]]
bpy.ops.object.mode_set(mode='OBJECT')
# --- weights: heat from the bones through the body, hair left out
bpy.ops.object.select_all(action='DESELECT');o.select_set(True);sc.objects.active=o
b2=o.copy();b2.data=o.data.copy();bpy.context.collection.objects.link(b2);bm=bmesh.new();bm.from_mesh(b2.data);hl=bm.faces.layers.int['hair']
bmesh.ops.delete(bm,geom=[f for f in bm.faces if f[hl]],context='FACES');bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-6);bm.to_mesh(b2.data);bm.free()
bpy.ops.object.select_all(action='DESELECT');b2.select_set(True);ar.select_set(True);sc.objects.active=ar
print(bpy.ops.object.parent_set(type='ARMATURE_AUTO'))
names=[P+k for k in chain];ix={n:i for i,n in enumerate(names)}
def W(ob):
    w=np.zeros((len(ob.data.vertices),len(names)));g=[ix.get(x.name,-1) for x in ob.vertex_groups]
    for v in ob.data.vertices:
        for q in v.groups: w[v.index,g[q.group]]=q.weight
    return w
w=W(b2);bv=np.array([v.co[:] for v in b2.data.vertices]);print('no weight',(w.sum(1)<1e-3).sum(),'of',len(w))
from scipy.spatial import cKDTree
bad=w.sum(1)<1e-3;good=np.where(~bad)[0];t=cKDTree(bv[good])
if bad.any(): w[bad]=w[good[t.query(bv[bad])[1]]]
e=np.array([x.vertices[:] for x in b2.data.edges]);n=len(bv);A=coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(n,n)).tocsr();dg=np.asarray(A.sum(1)).ravel()
w/=w.sum(1,keepdims=True)
S=lambda w,k,a:[w:=w*(1-a)+a*(A@w)/dg[:,None] for _ in range(k)][-1]
w=S(w,3,.5)
# the skull does not bend
hd=ix[P+'Head'];h=np.clip((bv[:,2]-.68-np.clip(-(-bv[:,1])*0,0,1))/.05,0,1);jaw=np.clip((bv[:,2]-.655)/.03,0,1)*np.clip((-bv[:,1]-.02)/.03,0,1);h=np.maximum(h,jaw)[:,None];one=np.zeros(len(names));one[hd]=1;w=w*(1-h)+one*h
# the top belongs to the chest: arms slide under it instead of dragging it along
tf=np.zeros(n)
for p in b2.data.polygons:
    if b2.data.attributes['top'].data[p.index].value:
        for q in p.vertices: tf[q]=1
tf=S(tf[:,None],14,.5)[:,0]
for sd in('Left','Right'):
    a=ix[P+sd+'Arm'];q=ix[P+sd+'Shoulder'];mv=w[:,a]*tf*.6;w[:,a]-=mv;w[:,ix[P+'Spine2']]+=mv*.75;w[:,q]+=mv*.25
near2=(np.abs(bv[:,0])<.26)&(bv[:,2]>.3)&(bv[:,2]<.64);w2=S(w,22,.6);w[near2]=w2[near2]
# write back, hair on the head and its loose ends partly with the back
t=cKDTree(bv);ov=np.array([v.co[:] for v in o.data.vertices]);full=w[t.query(ov)[1]]
at=np.zeros(len(ov),int)
hm=np.array([a.value for a in o.data.attributes['hair'].data]);
for p in o.data.polygons:
    if hm[p.index]:
        for q in p.vertices: at[q]=1
sp=ix[P+'Spine2'];k=np.clip((.70-ov[:,2])/.12,0,1);k=k*k*(3-2*k)*.75;hw=np.zeros_like(full);hw[:,hd]=1-k;hw[:,sp]=k;full[at==1]=hw[at==1]
s=np.argsort(-full,1)[:,:4];keep=np.zeros_like(full);np.put_along_axis(keep,s,np.take_along_axis(full,s,1),1);keep[keep<.01]=0;keep/=keep.sum(1,keepdims=True)
o.vertex_groups.clear()
for i,nm in enumerate(names):
    g=o.vertex_groups.new(name=nm)
    for q in np.where(keep[:,i]>0)[0]: g.add([int(q)],float(keep[q,i]),'REPLACE')
bpy.data.objects.remove(b2);o.parent=ar;md=o.modifiers.new('Armature','ARMATURE');md.object=ar
o.data.attributes['hair'].name='hair_f'
nn=[v.normal.copy() for v in o.data.vertices]
for v in o.data.vertices:
    if at[v.index]: v.co+=nn[v.index]*.0012
cl=o.data.color_attributes.new('Col','BYTE_COLOR','CORNER')
for p in o.data.polygons:
    for q in p.loop_indices: cl.data[q].color=(1,0,0,1) if hm[p.index] else (0,0,0,1)
# stand on the floor
for ob in (o,ar): ob.location.z=0
T=Matrix.Translation((0,0,.951));o.data.transform(T);ar.data.transform(T)
o.data.materials[0].name='Scarlett'
np.savez('w.npz',w=keep,v=ov,names=names,hair=at)
bpy.ops.wm.save_as_mainfile(filepath='/home/claude/rig/rigged.blend')

bpy.ops.object.select_all(action='DESELECT');o.select_set(True);ar.select_set(True)
bpy.ops.export_scene.gltf(filepath='Scarlett_rigged.glb',use_selection=True,export_image_format='AUTO',export_vertex_color='NONE',export_animations=False)
bpy.ops.export_scene.fbx(filepath='Scarlett_rigged.fbx',use_selection=True,path_mode='COPY',embed_textures=True,add_leaf_bones=False,bake_anim=False,mesh_smooth_type='FACE')
o.data.materials.clear()
bpy.ops.export_scene.fbx(filepath='/home/claude/brawl/assets/vex.fbx',use_selection=True,path_mode='STRIP',embed_textures=False,add_leaf_bones=False,bake_anim=False,colors_type='LINEAR')
