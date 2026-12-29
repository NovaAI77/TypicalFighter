import bpy,os,sys,cv2,numpy as np
import addon_utils;addon_utils.enable('io_scene_fbx')
from io_scene_fbx import parse_fbx,encode_bin
D=parse_fbx.data_types
root,ver=parse_fbx.parse('/mnt/user-data/uploads/christianman.fbx')
R=encode_bin.FBXElem(b'')
T={getattr(D,a):b for a,b in dict(INT8='add_int8',INT16='add_int16',BOOL='add_bool',INT32='add_int32',FLOAT32='add_float32',FLOAT64='add_float64',INT64='add_int64',BYTES='add_bytes',STRING='add_string',INT32_ARRAY='add_int32_array',FLOAT32_ARRAY='add_float32_array',FLOAT64_ARRAY='add_float64_array',INT64_ARRAY='add_int64_array',BOOL_ARRAY='add_bool_array',BYTE_ARRAY='add_byte_array').items() if hasattr(D,a)}
def cp(e,to):
    if e.id in(b'Content',b'Texture',b'Video'): return
    n=encode_bin.FBXElem(e.id)
    for p,t in zip(e.props,e.props_type): (getattr(n,T[t]) if t in T else n.add_bool if isinstance(p,bool) else n.add_char)(p)
    for c in e.elems:
        if c is not None: cp(c,n)
    to.elems.append(n)
for e in root.elems:
    if e is not None: cp(e,R)
A='/home/claude/brawl/assets/christian';encode_bin.write(A+'.fbx',R,ver);print(os.path.getsize(A+'.fbx'))
S='/tmp/cm/texture_0'
cv2.imwrite(A+'.png',cv2.imread(S+'.png'));cv2.imwrite(A+'_n.png',cv2.resize(cv2.imread(S+'_normal.png'),(2048,2048),interpolation=cv2.INTER_AREA))
r=cv2.resize(cv2.imread(S+'_roughness.png',0),(1024,1024),interpolation=cv2.INTER_AREA);m=cv2.resize(cv2.imread(S+'_metallic.png',0),(1024,1024),interpolation=cv2.INTER_AREA);cv2.imwrite(A+'_rm.png',np.dstack([np.zeros_like(r),m,r]))
n=np.zeros((64,64,3),np.uint8);n[:]=(255,128,128);cv2.imwrite('/home/claude/brawl/assets/gun_n.png',n)
