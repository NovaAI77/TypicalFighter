# his spoon: python3 tools/rig/spoon.py <folder of the zip>
import bpy,bmesh,glob,math,sys,numpy as np,cv2
from mathutils import Vector,Matrix
A='/home/claude/brawl/assets/';d=sys.argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=glob.glob(d+'/*/*.fbx')[0])
o=[x for x in bpy.data.objects if x.type=='MESH'][0];bpy.context.view_layer.objects.active=o;o.select_set(True);o.data.transform(o.matrix_world);o.matrix_world=Matrix();o.parent=None
for v in o.data.vertices: # a longer handle, so two big gloves fit on it; the grip goes to the origin
    if v.co.z<-.1: v.co.z=-.1+(v.co.z+.1)*1.6
    v.co=(v.co+Vector((0,.04,.52)))*.70
m=o.data
if m.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38));bm=bmesh.new();bm.from_mesh(m);acc={}
for v in bm.verts: k=tuple(round(x,4) for x in v.co);acc[k]=acc.get(k,Vector())+v.normal
bm.free();cl=m.color_attributes.new('Col','FLOAT_COLOR','POINT')
for v in m.vertices: q=acc[tuple(round(x,4) for x in v.co)].normalized();cl.data[v.index].color=(q.x*.5+.5,q.z*.5+.5,-q.y*.5+.5,1)
m.color_attributes.active_color=cl;m.materials.clear();o.name='spoon'
for a in [x for x in bpy.data.objects if x!=o]: bpy.data.objects.remove(a)
bpy.ops.export_scene.gltf(filepath=A+'spoon.glb',export_vertex_color='ACTIVE',export_animations=False,export_materials='NONE',export_tangents=True)
t=glob.glob(d+'/*/*_texture.png')[0]
for s,to in(('',''),('_normal','_n')): cv2.imwrite(A+'spoon%s.png'%to,cv2.resize(cv2.imread(t.replace('.png',s+'.png')),(2048,2048),interpolation=cv2.INTER_AREA))
P=np.array([v.co[:] for v in m.vertices]);print('spoon',P.min(0).round(2),P.max(0).round(2))
