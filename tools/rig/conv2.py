import bpy,bmesh,glob,math,numpy as np,cv2
from mathutils import Vector,Matrix
for n,scale,base,out in (('in_gun',.42,0,'gun'),('in_mask',.73,0,'wolf')):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    f=glob.glob(n+'/*/*.fbx')[0];bpy.ops.import_scene.fbx(filepath=f)
    o=[x for x in bpy.data.objects if x.type=='MESH'][0];bpy.context.view_layer.objects.active=o;o.select_set(True)
    o.data.transform(o.matrix_world);o.matrix_world=Matrix();o.parent=None
    P=np.array([v.co[:] for v in o.data.vertices]);c=(P.min(0)+P.max(0))/2
    o.data.transform(Matrix.Scale(scale,4)@Matrix.Translation((.27,0,.07)) if out=='gun' else Matrix.Translation((0,-.015,-.18))@Matrix.Scale(scale,4)@Matrix.Translation((0,-.13,.426)))
    if out=='hammer':
        o.data.update();dg=bpy.context.evaluated_depsgraph_get()
        for sg in(-1,1): print('plate',sg,[[round(o.evaluated_get(dg).ray_cast(Vector((x*scale,sg*2,(z-base)*scale)),Vector((0,-sg,0)))[1].y,4) for x in(-.05,0,.05)] for z in(.27,.31,.35)])
    m=o.data
    if m.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
    # soft normals for the ink line, kept in the vertex colours (already in Godot's axes)
    bm=bmesh.new();bm.from_mesh(m);acc={}
    for v in bm.verts: k=tuple(round(x,4) for x in v.co);acc[k]=acc.get(k,Vector())+v.normal
    bm.free();cl=m.color_attributes.new('Col','FLOAT_COLOR','POINT')
    for v in m.vertices: q=acc[tuple(round(x,4) for x in v.co)].normalized();cl.data[v.index].color=(q.x*.5+.5,q.z*.5+.5,-q.y*.5+.5,1)
    m.color_attributes.active_color=cl;m.materials.clear();o.name=out
    for a in [x for x in bpy.data.objects if x!=o]: bpy.data.objects.remove(a)
    bpy.ops.export_scene.gltf(filepath='/home/claude/brawl/assets/%s.glb'%out,export_vertex_color='ACTIVE',export_animations=False,export_materials='NONE',export_tangents=True)
    t=glob.glob(n+'/*/*_texture.png')[0]
    for suf,to in(('',''),('_normal','_n')): cv2.imwrite('/home/claude/brawl/assets/%s%s.png'%(out,to),cv2.resize(cv2.imread(t.replace('.png',suf+'.png')),(4096,4096) if out=='wolf' and not suf else (2048,2048),interpolation=cv2.INTER_AREA))
    P=np.array([v.co[:] for v in m.vertices]);print(out,len(m.polygons),P.min(0).round(3),P.max(0).round(3))
