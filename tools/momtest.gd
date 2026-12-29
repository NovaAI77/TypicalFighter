extends SceneTree
## Does everything she has do what it says? godot --headless --fixed-fps 60 -s res://tools/momtest.gd
var m; var n := 0; var L := ["spoon", "slipper", "supper", "grounded", "seat", "lariat", "belly"]; var i := -1; var hp := 0.0; var seen := {}
func _initialize() -> void: m = load("res://main.tscn").instantiate(); m.mode = 0; m.args = {"do": "1"}; root.add_child(m)
func _process(_d: float) -> bool:
	n += 1
	if n == 150: m.f[0].cpu = false; m.f[1].cpu = false; m.f[1].mom = 1; m.f[1].owies = 2
	if n == 160: print("scene: ", m.phase)
	if n < 720: return false
	if n == 720: print("now: ", m.phase, " ", m.f[1].D.name, " watching: ", m.kid[1].D.name if m.kid[1] else "nobody")
	m.f[0].cpu = false; m.f[1].cpu = false
	if (n - 720) % 200 == 0:
		if i >= 0: print(L[i], "  damage ", snappedf(hp - m.f[0].hp, .1), "  states ", seen.keys(), "  her health ", m.f[1].hp)
		i += 1; seen = {}
		if i < L.size(): m.time = 60; m.f[0].hp = 100; m.f[1].hp = 80; hp = 100; m.f[0].go("stand"); m.f[1].go("stand"); m.f[0].rig.limp = false; m.f[0].position = Vector3(-.8, 0, 0); m.f[1].position = Vector3(.8 if L[i] != "slipper" else 2.5, 0, 0); m.f[0].safe = 0; m.f[1].wait = 0; m.f[1].start(L[i])
		else: m.f[0].hp = 0; m.ko(m.f[1], m.f[0])
	seen[m.f[0].st] = 1
	if n == 720 + 200 * L.size() + 480: print("next round: ", m.f[1].D.name, " called ", m.called, " wins ", m.wins, " ", m.phase, " song ", m.song.volume_db); quit()
	return false
