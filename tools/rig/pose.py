import bpy,sys,math,numpy as np
from mathutils import Matrix,Vector,Quaternion
src,out=sys.argv[1],sys.argv[2];which=sys.argv[3].split(',') if len(sys.argv)>3 else None
if src.endswith('.blend'): bpy.ops.wm.open_mainfile(filepath=src)
else: bpy.ops.wm.read_factory_settings(use_empty=True);(bpy.ops.import_scene.fbx if src.endswith('fbx') else bpy.ops.import_scene.gltf)(filepath=src)
ar=[o for o in bpy.data.objects if o.type=='ARMATURE'][0];me=[o for o in bpy.data.objects if o.type=='MESH' and len(o.data.vertices)>5000][0]
for o in bpy.data.objects:
    if o.type=='MESH' and o!=me: o.hide_render=True
if ar.animation_data: ar.animation_data_clear()
mat=me.data.materials[0];nt=mat.node_tree;tx=[n for n in nt.nodes if n.type=='TEX_IMAGE'];
if len(sys.argv)>4: tx[0].image=bpy.data.images.load(sys.argv[4])
b=[n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'][0];b.inputs['Metallic'].default_value=0
for l in list(nt.links):
    if l.to_node==b and l.to_socket.name in('Metallic','Roughness'): nt.links.remove(l)
b.inputs['Roughness'].default_value=.6
s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.samples=12;s.cycles.use_denoising=False;s.cycles.max_bounces=2;s.render.resolution_x=460;s.render.resolution_y=620;s.view_settings.view_transform='Standard'
w=bpy.data.worlds.new('w');s.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.55,.57,.62,1);w.node_tree.nodes['Background'].inputs[1].default_value=.8
sl=bpy.data.lights.new('s','SUN');sl.energy=2.6;so=bpy.data.objects.new('s',sl);so.rotation_euler=(.8,.2,.6);bpy.context.collection.objects.link(so)
cd=bpy.data.cameras.new('c');cam=bpy.data.objects.new('c',cd);bpy.context.collection.objects.link(cam);s.camera=cam;cd.type='ORTHO'
P='mixamorig:'
mz=np.array([(me.matrix_world@v.co)[2] for v in me.data.vertices]);zc=(mz.min()+mz.max())/2;k=(mz.max()-mz.min())/1.9
def rot(n,ax,deg): # turn a joint about a world axis
    pb=ar.pose.bones[P+n];bpy.context.view_layer.update();h=(ar.matrix_world@pb.matrix).translation;R=Matrix.Translation(h)@Matrix.Rotation(math.radians(deg),4,Vector(ax))@Matrix.Translation(-h);pb.matrix=ar.matrix_world.inverted()@R@ar.matrix_world@pb.matrix;bpy.context.view_layer.update()
X=(1,0,0);Y=(0,1,0);Z=(0,0,1)
def fist(s):
    for f in('Index','Middle','Ring','Pinky'):
        for i in(1,2,3): q=ar.pose.bones[P+s+'Hand%s%d'%(f,i)];q.rotation_mode='QUATERNION';q.rotation_quaternion=Quaternion(Vector(X),math.radians(80))
def aim(n,c,d): # point joint n's child c along d
    bpy.context.view_layer.update();a=(ar.matrix_world@ar.pose.bones[P+n].matrix).translation;e=(ar.matrix_world@ar.pose.bones[P+c].matrix).translation;q=(e-a).normalized().rotation_difference(Vector(d).normalized());ax,an=q.to_axis_angle();rot(n,ax,math.degrees(an))
POSE={
 'rest':lambda:None,
 'armsup':lambda:[(rot(s+'Shoulder',Y,-g*18),aim(s+'Arm',s+'ForeArm',(g*.35,0,1)),aim(s+'ForeArm',s+'Hand',(g*.15,0,1))) for s,g in(('Left',1),('Right',-1))],
 'guard':lambda:[(aim(s+'Arm',s+'ForeArm',(g*.35,-.45,-1)),aim(s+'ForeArm',s+'Hand',(-g*.35,-.7,1)),fist(s)) for s,g in(('Left',1),('Right',-1))],
 'kick':lambda:(aim('LeftUpLeg','LeftLeg',(.1,-1,.35)),aim('LeftLeg','LeftFoot',(.1,-1,.45)),aim('RightUpLeg','RightLeg',(-.05,-.3,-1)),aim('RightLeg','RightFoot',(-.05,.35,-1)),rot('Spine',X,14),fist('Left'),fist('Right')),
 'squat':lambda:[(aim(s+'UpLeg',s+'Leg',(g*.55,-1,-.1)),aim(s+'Leg',s+'Foot',(g*.05,.25,-1)),aim(s+'Arm',s+'ForeArm',(g*1,0,0)),aim(s+'ForeArm',s+'Hand',(g*1,-.1,0))) for s,g in(('Left',1),('Right',-1))],
 'twist':lambda:(rot('Spine',Z,14),rot('Spine1',Z,14),rot('Spine2',Z,14),rot('Neck',Z,-25),rot('Head',Z,-35),rot('Head',X,-10)),
}
import cv2
rows=[]
for nm in (which or POSE):
    for q in ar.pose.bones: q.matrix_basis=Matrix()
    bpy.context.view_layer.update();POSE[nm]();bpy.context.view_layer.update();r=[]
    for a in (0,90) if nm!='twist' else (0,180):
        t=math.radians(a);cd.ortho_scale=2.35*k;c=Vector((0,-.1*k if a==90 else 0,zc+.1*k*(nm=='armsup')));cam.location=c+Vector((math.sin(t),-math.cos(t),0))*6*k;cam.rotation_euler=(math.pi/2,0,t);cd.clip_end=100;s.render.filepath='/tmp/_p.png';bpy.ops.render.render(write_still=True);r.append(cv2.imread('/tmp/_p.png'))
    rows.append(np.hstack(r))
n=len(rows);rr=[np.hstack(rows[i:i+3]+[np.zeros_like(rows[0])]*(3-len(rows[i:i+3])) if n>3 else rows[i:i+3]) for i in range(0,n,3)];cv2.imwrite(out,np.vstack(rr))
