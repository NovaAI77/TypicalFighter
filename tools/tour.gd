extends SceneTree
## Walks through the menus and takes pictures: godot -s res://tools/tour.gd
var n := 0; var m; var k := 0; const STEPS := [[70, "", "title"], [10, "ok", ""], [130, "", "main"], [5, "down", ""], [5, "down", ""], [5, "down", ""], [5, "ok", ""], [40, "", "settings"], [5, "back", ""], [5, "up", ""], [5, "up", ""], [5, "up", ""], [5, "ok", ""], [30, "right", ""], [30, "ok", ""], [40, "", "select"], [5, "ok", ""], [100, "", "fight"], [5, "pause", ""], [40, "", "pause"], [5, "ok", ""], [5, "acid", ""], [60, "", "acid"], [5, "pixel", ""], [50, "", "pixel"], [5, "super", ""], [9, "", "super"]]
func _initialize() -> void: m = load("res://main.tscn").instantiate(); root.add_child(m); current_scene = m
func _process(_d: float) -> bool:
	n += 1; if n == 2 and m.menu == null: m._open_menu()
	if n < STEPS[k][0]: return false
	n = 3; var s: Array = STEPS[k]; k += 1
	match s[1]:
		"": root.get_texture().get_image().save_png("/tmp/tour_%s.png" % s[2])
		"pause": m.menu.pause()
		"acid": m.set_look(2)
		"pixel": m.set_look(3)
		"super": m.supers = 2; m.set_look(0); m.phase = "fight"; m.live = true; Rig.phys = 1.0; m.f[1].cpu = false; m.f[0].position.x = -.5; m.f[1].position.x = .5; m.f[0].start("haymaker")
		_: m.menu.act(s[1])
	return k >= STEPS.size()
