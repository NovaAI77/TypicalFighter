extends SceneTree
## Computer against computer, no pictures: godot --headless --fixed-fps 60 -s res://tools/soak.gd
var m; var n := 0; var seen := {}; var res := []; var ph := ""; var worst := 0.0; var lens := []; var dig := {}
func _initialize() -> void: m = load("res://main.tscn").instantiate(); root.add_child(m); m.args.demo = "1"
func _process(_d: float) -> bool:
	n += 1; if n == 1: m.mode = 0; m.pair = int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else 0; m._people(); m._round()
	for x in m.f:
		seen[x.st] = seen.get(x.st, 0) + 1; if x.st == "attack" and x.t < .02: seen[x.atk] = seen.get(x.atk, 0) + 1
		for p in x.rig.P: if not p.is_finite() or p.length() > 14.5: print("BROKEN ", x.st, x.atk, p); quit(1); return true
		for i in [16, 20]: worst = minf(worst, x.rig.at(i).y)
	for x in m.f:
		var b: float = x.rig.buried(); var k: String = x.D.file + (" limp" if x.rig.limp else " " + x.st); if not dig.has(k): dig[k] = [0, 0, 0.0]
		dig[k][0] += 1; dig[k][1] += int(b > .03); dig[k][2] = maxf(dig[k][2], b)
	if m.phase == "finish" and ph != "finish": seen["FINISH"] = seen.get("FINISH", 0) + 1
	if m.phase == "over" and ph != "over": res.append([m.f[0].hp, m.f[1].hp, m.time])
	ph = m.phase
	if n > 60 * 420: print(seen); _rep(); print("rounds ", res.map(func(r): return "%d-%d @%d" % [r[0], r[1], r[2]])); print("lowest foot ", worst); return true
	return false
func _rep() -> void:
	for k in dig: print(k, "  over 3 cm: ", snappedf(100.0 * dig[k][1] / dig[k][0], .1), "%  worst ", snappedf(dig[k][2], .01))
