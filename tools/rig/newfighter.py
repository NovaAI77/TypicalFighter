# python3 -I tools/rig/newfighter.py in.fbx name : takes the pictures out of a Meshy fbx, writes a lean fbx beside them, prints the bones
import bpy,os,sys,glob
src,name=sys.argv[1:3];T='/tmp/mm/tex';os.makedirs(T,exist_ok=True)
import addon_utils;addon_utils.enable('io_scene_fbx')
from io_scene_fbx import parse_fbx,encode_bin
import cv2,numpy as np
D=parse_fbx.data_types;root,ver=parse_fbx.parse(src)
R=encode_bin.FBXElem(b'')
M={getattr(D,a):b for a,b in dict(INT8='add_int8',INT16='add_int16',BOOL='add_bool',INT32='add_int32',FLOAT32='add_float32',FLOAT64='add_float64',INT64='add_int64',BYTES='add_bytes',STRING='add_string',INT32_ARRAY='add_int32_array',FLOAT32_ARRAY='add_float32_array',FLOAT64_ARRAY='add_float64_array',INT64_ARRAY='add_int64_array',BOOL_ARRAY='add_bool_array',BYTE_ARRAY='add_byte_array').items() if hasattr(D,a)}
pics=[]
def cp(e,to):
    if e.id==b'Video':
        fn=next((c.props[0] for c in e.elems if c and c.id in(b'RelativeFilename',b'Filename')),b'');co=next((c.props[0] for c in e.elems if c and c.id==b'Content' and c.props),b'')
        if len(co)>100: pics.append((os.path.basename(fn.decode(errors='ignore').replace('\\','/')),co))
        return
    if e.id in(b'Content',b'Texture'): return
    n=encode_bin.FBXElem(e.id)
    for p,t in zip(e.props,e.props_type): (getattr(n,M[t]) if t in M else n.add_bool if isinstance(p,bool) else n.add_char)(p)
    for c in e.elems:
        if c is not None: cp(c,n)
    to.elems.append(n)
for e in root.elems:
    if e is not None: cp(e,R)
A='/home/claude/brawl/assets/'+name;encode_bin.write(A+'.fbx',R,ver);print('fbx',os.path.getsize(A+'.fbx'))
for n,c in pics: i=cv2.imdecode(np.frombuffer(c,np.uint8),-1);print(n,len(c),i.shape,i.reshape(-1,i.shape[2] if i.ndim>2 else 1).mean(0).round());cv2.imwrite(T+'/'+n.rsplit('.',1)[0]+'.png',i)
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=A+'.fbx')
for o in bpy.data.objects: print(o.type,o.name,[round(x,2) for x in o.dimensions],len(o.data.polygons) if o.type=='MESH' else len(o.data.bones) if o.type=='ARMATURE' else '')
a=[o for o in bpy.data.objects if o.type=='ARMATURE'][0];print([b.name for b in a.data.bones][:12]);print({k:tuple(round(x,3) for x in (a.matrix_world@b.head_local)) for b in a.data.bones for k in [b.name.split(':')[-1].split('_')[-1]] if k in('Hips','Spine','Spine2','Head','LeftHand','LeftLeg','LeftFoot','LeftArm')})
