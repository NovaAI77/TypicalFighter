extends SceneTree
## Cut-outs for the player cards and the health bars: every fighter alone, on black and on white, so card.py can work out the see-through parts.
const WHO := [0, 2, 3, 4, 5, 6, 7] # give a number to start there: -- 5
var m; var n := 0; var i := -1; var x: Fighter; var env: Environment; var step := 0
func _initialize() -> void: m = load("res://main.tscn").instantiate(); m.mode = 1; m.args = {"grid": "1"}; root.add_child(m)
func _process(_d: float) -> bool:
	n += 1; if n == 1 and OS.get_cmdline_user_args().size() > 0: i = int(OS.get_cmdline_user_args()[0]) - 1
	if n == 3:
		m.set_physics_process(false); m.set_process(false); m.ui.visible = false; m.sheet.visible = false
		for q in m.plain + m.room: q.visible = false
		for q in m.get_children(): if q is WorldEnvironment: env = q.environment
		env.glow_enabled = false; env.ssao_enabled = false; env.ssr_enabled = false; env.adjustment_enabled = false; env.background_mode = Environment.BG_COLOR
	if n < 6: return false
	match step % 8:
		0:
			i += 1; if i >= WHO.size(): return true
			for q in m.f: q.visible = false
			m.pick = [WHO[i], 2]; m._people(); m.f[1].visible = false; x = m.f[0]; x.set_process(false); m.f[1].set_process(false); x.position = Vector3.ZERO; x.wear(false)
			var p: Dictionary = [Moves.ATK.banham.keys[0][1], Moves.WHO[2].poses.SCARED, Moves.ATK.fin_orbit.keys[2][1], Moves.ATK.fin_splat.keys[3][1], Moves.ATK.fin_cancel.keys[2][1], Moves.ATK.gun.keys[2][1], {}][i].duplicate()
			if i == 5: p.merge({"pel": Vector3(0, -10, 0), "chest": Vector3(0, -14, -3), "head": Vector3(0, -10, 6), "rh": Vector3(-.50, .20, .34), "lh": Vector3(.42, -.34, .10), "el": Vector2(1, .9), "lf": Vector3(.16, 0, .08), "rf": Vector3(-.18, 0, -.06), "fy": Vector2(16, -24)}, true)
			if i == 2: p.merge({"pel": Vector3(0, -6, 0), "chest": Vector3(-4, -6, 0), "head": Vector3(6, -10, 0), "lh": Vector3(.72, .46, .20), "rh": Vector3(-.72, .46, .20), "fy": Vector2(20, -20), "lf": Vector3(.24, 0, .06), "rf": Vector3(-.26, 0, -.04)}, true)
			if i in [3, 4]: p.merge({"pel": Vector3(0, -8, 4), "chest": Vector3(-2, -10, -4), "head": Vector3(2, -12, 6), "fy": Vector2(14, -24), "lf": Vector3(.14, 0, .10), "rf": Vector3(-.16, 0, -.08)}, true)
			if i == 3: p.merge({"lh": Vector3(.46, -.40, .06), "rh": Vector3(-.46, -.40, .06), "el": Vector2(1, 1), "fist": Vector2(.7, .7)}, true)
			if i == 4: p.merge({"lh": Vector3(.60, -.34, .16), "rh": Vector3(-.60, -.34, .16), "el": Vector2(1, 1), "head": Vector3(-4, -14, 10), "fist": Vector2(.7, .7)}, true)
			x.rig.mat.set_shader_parameter("room", 1.0); x.rig.snap(Rig.pack(Moves.own(x.D), p)); x.rig.sa.clear(); x.rig.tp = Vector3.INF; x.rotation_degrees.y = [52.0, 40.0, 4.0, 14.0, 12.0, 12.0, 14.0][i]; x.rig.draw(.001); x.rig.soften(.001); x.rig.draw(.001)
			if i == 5: x.st = "attack"; x.atk = "gun"; x.t = .3; x._hammer()
			if i == 0: x.st = "attack"; x.atk = "banham"; x.t = .3; x._hammer()
			m.cam.fov = 20; m.cam.position = Vector3([.0, .05, 0, 0, .0, .12, 0][i], [1.32, .96, 1.02, .92, .86, 1.0, 1.0][i], [8.6, 6.4, 6.6, 6.0, 5.6, 6.4, 6.6][i]); m.cam.rotation = Vector3.ZERO; env.background_color = Color.BLACK
		2: _snap("hero_b"); env.background_color = Color.WHITE
		4:
			_snap("hero_w")
			if x.ham: x.ham.visible = false
			for q in x.held.values(): q.visible = false
			var h := x.rig.at(5); x.rig.snap(Moves.own(x.D) if i != 1 else Rig.pack(Moves.own(x.D), Moves.WHO[2].poses.SCARED)); x.rig.sa.clear(); x.rig.tp = Vector3.INF; x.rotation_degrees.y = [62.0, 36.0, 48.0, 52.0, 24.0, 34.0, 34.0][i]; x.rig.v[13] = -.9; x.rig.v[16] = -.9; x.rig.snap(x.rig.v.duplicate()); x.rig.draw(.001); x.rig.soften(.001); x.rig.draw(.001); h = x.rig.at(5)
			m.cam.fov = 14; m.cam.position = Vector3(h.x + .03, h.y + [.10, .06, .07, .10, .10, .08, .08][i], [2.7, 2.7, 2.9, 2.3, 2.4, 2.6, 2.7][i]); env.background_color = Color.BLACK
		6: _snap("face_b"); env.background_color = Color.WHITE
		7: pass
	if step % 8 == 7: pass
	step += 1
	if step % 8 == 0 and i >= 0: _snap("face_w")
	return false
func _snap(k: String) -> void: root.get_texture().get_image().save_png("/tmp/cut_%s_%s.png" % [x.D.file, k])
