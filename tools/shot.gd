extends SceneTree
var m; var n := 0
func _initialize() -> void: seed(5); m = load("res://main.tscn").instantiate(); root.add_child(m); m.args.demo = "1"; m._round(); RenderingServer.render_loop_enabled = false # needs --fixed-fps
func _process(_d: float) -> bool:
	n += 1; RenderingServer.render_loop_enabled = n % 200 > 190
	if n % 200 == 0: root.get_texture().get_image().save_png("/tmp/full%d.png" % (n / 200))
	return n >= 1000
