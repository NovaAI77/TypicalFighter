extends SceneTree
## godot -s res://tools/looks.gd -- --look=3 --out=/tmp/x.png
var m; var n := 0; var o := {}
func _initialize() -> void:
	for a in OS.get_cmdline_user_args(): var q := a.trim_prefix("--").split("="); o[q[0]] = q[1] if q.size() > 1 else "1"
	m = load("res://main.tscn").instantiate(); m.mode = 1; m.args = o; root.add_child(m)
func _process(_d: float) -> bool:
	n += 1
	if n == 20: m.set_look(int(o.get("look", "3")))
	if n == 60: m.f[0].position.x = -.7; m.f[1].position.x = .7; m.f[int(o.get("who", "0"))].start("jab")
	RenderingServer.render_loop_enabled = n < 30 or n > 120 # needs --fixed-fps
	if n == 130:
		root.get_texture().get_image().save_png(o.out); quit()
	return false
