extends SceneTree
func _initialize() -> void:
	for w in ["brenda", "redditmod"]:
		var s: Node = load("res://assets/%s.fbx" % w).instantiate(); var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
		var A := (load("res://assets/%s_body.res" % w) as Mesh).surface_get_arrays(0); var v: PackedVector3Array = A[0]; var bo = A[Mesh.ARRAY_BONES]; var we = A[Mesh.ARRAY_WEIGHTS]; var k: int = bo.size() / v.size(); var c: PackedColorArray = A[Mesh.ARRAY_COLOR]
		var sl := {}; var arm := {}
		for i in v.size():
			var best := 0.0; var bn := ""; var p := Vector3(v[i].x, v[i].z, -v[i].y) * 100
			for j in k: if we[i * k + j] > best: best = we[i * k + j]; bn = String(mi.skin.get_bind_name(bo[i * k + j])); bn = bn if bn != "" else sk.get_bone_name(mi.skin.get_bind_bone(bo[i * k + j]))
			bn = bn.get_slice("_", 1).get_slice(":", 0) if bn.contains("_") else bn
			if bn in ["Hips", "Spine", "Spine1", "Spine2"] or (bn.ends_with("UpLeg") and p.y > .85):
				if c[i].r > .05: continue
				var h := int(p.y / .06); if not sl.has(h): sl[h] = [0.0, 0.0, 0.0, {}]
				sl[h][0] = maxf(sl[h][0], absf(p.x)); sl[h][1] = maxf(sl[h][1], p.z); sl[h][2] = minf(sl[h][2], p.z); sl[h][3][bn] = 1
			for a in [["LeftArm", "LeftForeArm"], ["LeftForeArm", "LeftHand"]]:
				if bn == a[0]:
					var q0 := (Transform3D(Basis(Vector3(100, 0, 0), Vector3(0, 0, -100), Vector3(0, 100, 0)), Vector3.ZERO) * sk.get_bone_global_rest(sk.find_bone("mixamorig_" + a[0]))).origin; var q1 := (Transform3D(Basis(Vector3(100, 0, 0), Vector3(0, 0, -100), Vector3(0, 100, 0)), Vector3.ZERO) * sk.get_bone_global_rest(sk.find_bone("mixamorig_" + a[1]))).origin
					var u := clampf((p - q0).dot(q1 - q0) / (q1 - q0).length_squared(), 0, 1); var d := p.distance_to(q0.lerp(q1, u)); var key: String = a[0] + str(int(u * 3.99)); if not arm.has(key): arm[key] = []
					arm[key].append(d)
		print(w); var ks := sl.keys(); ks.sort()
		for h in ks: print("  h %.2f  half %.2f  front %.2f  back %.2f  %s" % [h * .06 + .03, sl[h][0], sl[h][1], sl[h][2], sl[h][3].keys()])
		for a in arm: arm[a].sort(); print("  ", a, " thick ", snappedf(arm[a][arm[a].size() / 2], .001), " max ", snappedf(arm[a][-1], .001))
	quit()
