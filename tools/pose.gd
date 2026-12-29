extends SceneTree
## Close look at poses: godot -s res://tools/pose.gd -- who out POSE[:turn] ...
var n := 0; var a; var i := -1; var im: Image; var m; var x: Fighter; var fs := []
func _initialize() -> void: a = OS.get_cmdline_user_args(); m = load("res://main.tscn").instantiate(); m.mode = 1; m.args = {}; root.add_child(m)
func _process(_d: float) -> bool:
	n += 1
	if n == 2:
		m.set_physics_process(false); m.set_process(false); m.ui.visible = false; m.f[1 - int(a[0])].visible = false; x = m.f[int(a[0])]; x.position = Vector3.ZERO; m.cam.position = Vector3(0, 1.05, 4.0); m.cam.rotation = Vector3.ZERO; im = Image.create(520 * (a.size() - 2), 600, false, Image.FORMAT_RGB8)
	if n > 2 and n % 4 == 3:
		if i >= 0: var s := root.get_texture().get_image(); s.convert(Image.FORMAT_RGB8); im.blit_rect(s, Rect2i((s.get_width() - 520) / 2, 0, 520, 600), Vector2i(i * 520, 0))
		i += 1
		if i >= a.size() - 2: im.save_png(a[1]); return true
		var q: PackedStringArray = a[i + 2].split(":"); var p: PackedFloat32Array
		if Moves.P.has(q[0]) or q[0] == "STAND": p = x.want(q[0])
		else: p = x.turned(Moves.keys(q[0])[int(q[2]) if q.size() > 2 else 1][1])
		x.rig.snap(p); if OS.has_environment('NEAR'): m.cam.fov = 14; m.cam.position.y = 1.2; m.cam.position.x = float(OS.get_environment('NEAR'))
		x.rotation_degrees.y = 90 * x.face + (float(q[1]) if q.size() > 1 else 0.0)
	return false
