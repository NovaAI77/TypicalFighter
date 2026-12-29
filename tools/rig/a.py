# step 1: weld, find hair, shrink, save .blend
import bpy,bmesh,numpy as np,cv2,time
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/mnt/user-data/uploads/highpoly.glb')
o=[x for x in bpy.data.objects if x.type=='MESH'][0]; bpy.context.view_layer.objects.active=o;o.select_set(True)
print(o.matrix_world,o.dimensions)
bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-6);bm.to_mesh(o.data);bm.free()
if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
o.data.polygons.foreach_set('use_smooth',[True]*len(o.data.polygons))
def comps(m):
    n=len(m.vertices);e=np.empty(len(m.edges)*2,int);m.edges.foreach_get('vertices',e);e=e.reshape(-1,2)
    return connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)),False)
m=o.data;k,l=comps(m);v=np.empty(len(m.vertices)*3);m.vertices.foreach_get('co',v);v=v.reshape(-1,3)
print('verts',len(v),'pieces',k)
cn=np.bincount(l)
for c in np.argsort(-cn)[:14]: q=v[l==c];print(cn[c],q.min(0).round(3),q.max(0).round(3))
t=time.time();d=o.modifiers.new('d','DECIMATE');d.ratio=46000/len(m.polygons);bpy.ops.object.modifier_apply(modifier='d');print('tris',len(o.data.polygons),'verts',len(o.data.vertices),time.time()-t)
e=np.zeros(len(o.data.edges)*2,int);print('nonmanifold',sum(1 for x in [0]));k,l=comps(o.data);print('pieces',k,np.sort(np.bincount(l))[::-1][:14])
bpy.ops.wm.save_as_mainfile(filepath='/home/claude/rig/low.blend')
