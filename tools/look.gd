extends SceneTree
var n := 0
func setup():
	root.size = Vector2i(1500, 800)
	var e := WorldEnvironment.new(); var en := Environment.new(); en.background_mode = Environment.BG_COLOR; en.background_color = Color(.3,.33,.38); en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color.WHITE; en.ambient_light_energy = .7; e.environment = en; root.add_child(e)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-35, 30, 0); root.add_child(l)
	var c := Camera3D.new(); root.add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 2.3; c.position = Vector3(0, 1, 6); c.current = true
	var i := 0
	for w in ["cookie", "zara"]:
		for a in [0, 90, 180]:
			var m: Node3D = load("res://assets/%s.fbx" % w).instantiate(); root.add_child(m); m.position = Vector3(-1.75 + i * .7, 0, 0); m.rotation_degrees.y = a
			var mi: MeshInstance3D = m.find_children("*", "MeshInstance3D", true, false)[0]; var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
			var s := StandardMaterial3D.new(); pass; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/fighter.gdshader"); sm.set_shader_parameter("skin", load("res://assets/%s.png" % w)); sm.set_shader_parameter("debug", float(OS.get_cmdline_user_args().size())); var ik := ShaderMaterial.new(); ik.shader = load("res://shaders/ink.gdshader"); sm.next_pass = ik; mi.mesh = load("res://assets/%s_body.res" % w); mi.material_override = sm
			if a == 0:
				print(w, " surf ", mi.mesh.get_surface_count(), " tris ", mi.mesh.surface_get_array_index_len(0) / 3, " aabb ", mi.mesh.get_aabb(), " mi ", mi.global_transform, " sk ", sk.global_transform, " bones ", sk.get_bone_count())
				for b in ["Hips","Spine","Spine1","Spine2","Neck","Head","HeadTop_End","LeftShoulder","LeftArm","LeftForeArm","LeftHand","LeftUpLeg","LeftLeg","LeftFoot","LeftToeBase","LeftToe_End"]:
					for x in ["mixamorig_", "mixamorig:"]:
						var k := sk.find_bone(x + b)
						if k >= 0: print("  ", x + b, " ", (sk.global_transform * sk.get_bone_global_rest(k)).origin - m.position)
			i += 1
func _process(_d):
	n += 1
	if n == 1: setup()
	if n == 8: root.get_texture().get_image().save_png("/tmp/look.png"); return true
	return false
