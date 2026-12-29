extends SceneTree
## (toon.fbx now lives outside the project, with the other fighters)
## Turns the dance that came with the toon model into assets/dance.bin: how every joint is turned from rest, where each limb points, and the hips. 30 frames a second.
func _initialize() -> void:
	var s: Node = load("res://assets/toon.fbx").instantiate(); root.add_child(s); var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]; var ap: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]; var an := ap.get_animation(ap.get_animation_list()[0]); var X := Transform3D.IDENTITY; var q: Node = sk
	while q != s: X = (q as Node3D).transform * X; q = q.get_parent()
	print(range(3).map(func(t): return [an.track_get_type(t), str(an.track_get_path(t)), an.track_get_key_count(t)])); var id := []; var rb := []; var rp := []
	for n in Rig.J: var b := sk.find_bone("mixamorig_" + n); id.append(b); var g := X * sk.get_bone_global_rest(b); rb.append(g.basis.orthonormalized()); rp.append(g.origin)
	var leg: float = (rp[14] as Vector3).distance_to(rp[15]) + (rp[15] as Vector3).distance_to(rp[16]); var tr := {}
	for t in an.get_track_count(): var nm := String(an.track_get_path(t)).get_slice(":", 1) if not String(an.track_get_path(t)).contains("mixamorig:") else "mixamorig_" + String(an.track_get_path(t)).get_slice("mixamorig:", 1); tr["%d/%d" % [an.track_get_type(t), sk.find_bone(nm)]] = t
	print("tracks ", an.get_track_count(), " matched ", tr.keys().filter(func(k): return not k.ends_with("-1")).size()); var out := PackedFloat32Array(); var base := Vector3.INF; var n := int(an.length * 30)
	for f in n:
		for b in sk.get_bone_count():
			var a: int = tr.get("%d/%d" % [Animation.TYPE_ROTATION_3D, b], -1); if a >= 0: sk.set_bone_pose_rotation(b, an.rotation_track_interpolate(a, f / 30.0))
			a = tr.get("%d/%d" % [Animation.TYPE_POSITION_3D, b], -1); if a >= 0: sk.set_bone_pose_position(b, an.position_track_interpolate(a, f / 30.0))
		var gp := {} # worked out by hand: the engine only refreshes it on a drawn frame
		for b in sk.get_bone_count(): var pa := sk.get_bone_parent(b); gp[b] = (gp[pa] if pa >= 0 else Transform3D.IDENTITY) * Transform3D(Basis(sk.get_bone_pose_rotation(b)).scaled_local(sk.get_bone_pose_scale(b)), sk.get_bone_pose_position(b))
		var Q := []
		for j in 22: var g := X * (gp[id[j]] as Transform3D); Q.append((g.basis.orthonormalized() * (rb[j] as Basis).inverse()).get_rotation_quaternion())
		for j in 22: var c: Quaternion = Q[j]; out.append_array([c.x, c.y, c.z, c.w])
		for j in Rig.LB: var d: Vector3 = Q[j] * ((rp[j + 1] as Vector3) - rp[j]).normalized(); var p: Vector3 = Q[j] * Vector3(0, 0, -1 if j < 14 else 1); out.append_array([d.x, d.y, d.z, p.x, p.y, p.z])
		var h: Vector3 = ((X * (gp[id[0]] as Transform3D)).origin - rp[0]) / leg; if base == Vector3.INF: base = h
		out.append_array([clampf(h.x - base.x, -.5, .5), h.y, clampf(h.z - base.z, -.5, .5)])
	FileAccess.open("res://assets/dance.bin", FileAccess.WRITE).store_buffer(out.to_byte_array()); print("dance ", n, " frames, ", out.size() / n, " each"); quit()
