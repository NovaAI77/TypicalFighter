extends SceneTree
func _initialize() -> void:
	var s: Node = load("res://assets/dahgger.fbx").instantiate(); var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
	print("mi ", mi.transform, " sk ", sk.transform, " parent ", (sk.get_parent() as Node3D).transform if sk.get_parent() is Node3D else "")
	var X := Transform3D.IDENTITY; var q: Node = sk
	while q != s: X = (q as Node3D).transform * X; q = q.get_parent()
	var A := mi.mesh.surface_get_arrays(0); print(mi.mesh.get_aabb(), " surfaces ", mi.mesh.get_surface_count())
	var nm := []; for b in sk.get_bone_count(): nm.append(sk.get_bone_name(b).replace("mixamorig_", "") + str((X * sk.get_bone_global_rest(b)).origin.snapped(Vector3.ONE * .01)))
	print(nm)
	var v: PackedVector3Array = A[0]; var uv: PackedVector2Array = A[Mesh.ARRAY_TEX_UV]; var im := (load("res://assets/dahgger.png") as Texture2D).get_image(); im.decompress(); var bo = A[Mesh.ARRAY_BONES]; var we = A[Mesh.ARRAY_WEIGHTS]; var k: int = bo.size() / v.size(); var sl := {}; var hair := {}; var hb := {}; var up := mi.mesh.get_aabb().size.y > mi.mesh.get_aabb().size.z
	for i in v.size():
		var p := v[i] if up else Vector3(v[i].x, v[i].z, -v[i].y) * 100; var c := im.get_pixelv(Vector2i((uv[i] * 2047).clamp(Vector2.ZERO, Vector2.ONE * 2047))); var best := 0.0; var bn := ""
		for j in k: if we[i * k + j] > best: best = we[i * k + j]; bn = String(mi.skin.get_bind_name(bo[i * k + j])).replace("mixamorig_", "").replace("mixamorig:", "")
		var h := int(p.y / .08)
		if c.v < .12:
			if not hair.has(h): hair[h] = [9.0, -9.0, 9.0, -9.0, 0]
			hair[h] = [minf(hair[h][0], p.x), maxf(hair[h][1], p.x), minf(hair[h][2], p.z), maxf(hair[h][3], p.z), hair[h][4] + 1]; hb[bn] = hb.get(bn, 0) + 1
		elif bn in ["Hips", "Spine", "Spine1", "Spine2"] or bn.ends_with("UpLeg"):
			if not sl.has(h): sl[h] = [0.0, 0.0, 0.0]
			sl[h] = [maxf(sl[h][0], absf(p.x)), maxf(sl[h][1], p.z), minf(sl[h][2], p.z)]
	for d in [["body half front back", sl], ["hair x x z z n", hair]]:
		print(d[0]); var ks: Array = d[1].keys(); ks.sort()
		for h in ks: print("  %.2f " % (h * .08 + .04), d[1][h].map(func(q): return snappedf(q, .01)))
	print("hair hangs on ", hb); quit()
