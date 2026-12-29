extends Node3D
## The test room: a grid, two fighters, rounds, camera and the writing on the screen.
const SIDES := ["YOU VS COMPUTER", "PUNCHBAG", "2 PLAYERS"]
const PAIRS := [[0, 2], [2, 0], [0, 1], [2, 2], [3, 5], [4, 5], [5, 3], [4, 3], [0, 3], [6, 3], [6, 5], [6, 2], [0, 6], [7, 6], [7, 0], [3, 7], [7, 5]] # who fights whom: F2 goes through these
var f: Array[Fighter] = []; var cam := Camera3D.new(); var live := false; var stop := 0.0; var shake := 0.0; var slow := 1.0; var slow_t := 0.0; var phase := "ready"; var pt := 0.0; var time := 60.0; var wins := [0, 0]; var round_n := 1; var mode := 1; var pair := 0; var show_bones := false; var slowmo := false; var drawn := false; var cx := 0.0; var cz := 5.4; var cy := 1.1
var ui := CanvasLayer.new(); var hud := Control.new(); var big := Label.new(); var help := Label.new(); var ghost := [100.0, 100.0]; var bones := MeshInstance3D.new(); var fx: Array = []
var args := {}

func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var q := a.trim_prefix("--").split("="); args[q[0]] = q[1] if q.size() > 1 else "1"
	var e := WorldEnvironment.new(); var n := Environment.new(); n.background_mode = Environment.BG_COLOR; n.background_color = Color(.085, .100, .125); n.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; n.ambient_light_color = Color("#c5d2ea"); n.ambient_light_energy = .5
	n.ssao_enabled = true; n.ssao_radius = .45; n.ssao_intensity = 1.5; n.ssao_light_affect = .2; n.ssr_enabled = true; n.ssr_max_steps = 48; n.ssr_fade_in = .1; n.ssr_fade_out = 1.2; n.ssr_depth_tolerance = .3; n.tonemap_mode = Environment.TONE_MAPPER_LINEAR; n.adjustment_enabled = true; n.adjustment_contrast = 1.06; n.adjustment_saturation = 1.10
	if RenderingServer.get_current_rendering_method() == "forward_plus": n.glow_enabled = true; n.glow_intensity = .5; n.glow_bloom = .0; n.glow_hdr_threshold = .95; n.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.environment = n; add_child(e)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-48, 30, 0); l.light_energy = .72; l.light_color = Color("#fff1de"); l.shadow_enabled = true; l.directional_shadow_max_distance = 18; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.shadow_blur = 1.8; add_child(l)
	var fl := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(80, 80); fl.mesh = p; var m := ShaderMaterial.new(); m.shader = load("res://shaders/grid.gdshader"); fl_m = m; fl.material_override = m; add_child(fl); plain.append(fl); m.set_shader_parameter("edge", 4.7)
	var bk := MeshInstance3D.new(); var bq := QuadMesh.new(); bq.size = Vector2(120, 40); bk.mesh = bq; bk.position = Vector3(0, 19.9, -26); var bm0 := ShaderMaterial.new(); bm0.shader = load("res://shaders/back.gdshader"); bk_m = bm0; bk.material_override = bm0; bk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(bk); plain.append(bk)
	for i in 2: # the basement: a wall and a floor, one picture across both
		var g := MeshInstance3D.new(); var k := ShaderMaterial.new(); k.shader = load("res://shaders/stage.gdshader"); k.set_shader_parameter("pic", load("res://assets/basement.png")); k.set_shader_parameter("level", float(i)); g.material_override = k; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i == 0: var gq := QuadMesh.new(); gq.size = Vector2(40, 14); g.mesh = gq; g.position = Vector3(0, 7, -3.67)
		else: var gp := PlaneMesh.new(); gp.size = Vector2(40, 17.0); g.mesh = gp; g.position = Vector3(0, 0, 4.83)
		add_child(g); room.append(g)
	var mo := CPUParticles3D.new(); mo.amount = 46; mo.lifetime = 9.0; mo.preprocess = 9.0; mo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; mo.emission_box_extents = Vector3(6, 1.6, 1.6); mo.position = Vector3(0, 1.9, -1.4); mo.gravity = Vector3(0, -.015, 0); mo.direction = Vector3(1, .2, 0); mo.spread = 180; mo.initial_velocity_min = .02; mo.initial_velocity_max = .10; mo.scale_amount_min = .5; mo.scale_amount_max = 1.4
	var mq := QuadMesh.new(); mq.size = Vector2(.016, .016); var mk := StandardMaterial3D.new(); mk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mk.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mk.albedo_color = Color(1, .86, .62, .55); mq.material = mk; mo.mesh = mq; mo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mo); room.append(mo)
	for q in [[Vector3(-3.98, 2.3, -3.0), Vector2(5.2, 4.5), Color("#ffb45a"), .08, 0.0, .26], [Vector3(2.75, 1.75, -2.6), Vector2(5.4, 4.0), Color("#ffcf86"), .15, -.42, .22]]: # light you can see: under the bulb, and down from the kitchen
		var sh := MeshInstance3D.new(); var sq := QuadMesh.new(); sq.size = q[1]; sh.mesh = sq; sh.position = q[0]; var sk := ShaderMaterial.new(); sk.shader = load("res://shaders/shaft.gdshader"); sk.set_shader_parameter("col", q[2]); sk.set_shader_parameter("top", q[3]); sk.set_shader_parameter("lean", q[4]); sk.set_shader_parameter("amount", q[5]); sh.material_override = sk; sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sh); room.append(sh)
	var pl := CanvasLayer.new(); pl.layer = 0; add_child(pl); sheet = ColorRect.new(); sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE; sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); var pm := ShaderMaterial.new(); pm.shader = load("res://shaders/post.gdshader"); sheet.material = pm; pl.add_child(sheet)
	if RenderingServer.get_current_rendering_method() == "forward_plus": var ca := CameraAttributesPractical.new(); ca.dof_blur_far_enabled = true; ca.dof_blur_far_transition = 3.5; ca.dof_blur_amount = .016; cam.attributes = ca
	_stage()
	cam.fov = 34; add_child(cam); cam.current = true; add_child(ui); _hud()
	bones.mesh = ImmediateMesh.new(); var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.vertex_color_use_as_albedo = true; bm.no_depth_test = true; bones.material_override = bm; add_child(bones)
	if args.has("seed"): seed(int(args.seed))
	_sound()
	Input.joy_connection_changed.connect(func(_a, _b): _help())
	_people()
var plain: Array[Node3D] = []; var room: Array[Node3D] = []; var in_room := true
func _stage() -> void:
	if args.has("grid"): in_room = false
	for q in plain: q.visible = not in_room
	for q in room: q.visible = in_room
	for x in f: x.rig.mat.set_shader_parameter("room", float(in_room))
var pick := [0, 2]; var was_pair := -1; var fl_m: ShaderMaterial; var bk_m: ShaderMaterial; var sheet: ColorRect
const CAST := [0, 2, 3, 4, 5, 6, 7]
func choose(side: int, who: int) -> void: pick[side] = who; if pick[0] == 0 and pick[1] == 0: pick[1] = 1
func step_pick(side: int) -> void: snd("tick"); choose(side, CAST[(CAST.find(pick[side] if pick[side] != 1 else 0) + 1) % CAST.size()]); _people(); _help()
func _people() -> void:
	if pair != was_pair: was_pair = pair; pick = PAIRS[pair].duplicate()
	for x in f: x.queue_free()
	for x in trails: trails[x][0].queue_free()
	trails = {}
	f = []
	for i in 2: var x := Fighter.new(); add_child(x); f.append(x); x.setup(self, pick[i], i); x.pad.side = i
	f[0].foe = f[1]; f[1].foe = f[0]; wins = [0, 0]; round_n = 1; _look(); _round()
func _look() -> void:
	for x in f: x.rig.mat.set_shader_parameter("room", float(in_room))
	fl_m.set_shader_parameter("drawn", float(drawn)); bk_m.set_shader_parameter("drawn", float(drawn))
	for q in room: if q is MeshInstance3D: ((q as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("drawn", float(drawn))
	for k in props: props[k][1].set_shader_parameter("drawn", float(drawn))
	for x in f:
		x.rig.mat.set_shader_parameter("drawn", float(drawn)); x.rig.ink.set_shader_parameter("width", .0150 if drawn else .0068)
		if x.rig.glove_mat: x.rig.glove_mat.set_shader_parameter("drawn", float(drawn))
func _round() -> void:
	for q in shots: q.n.queue_free()
	shots = []; fin = [null, null]
	for i in 2: f[i].reset(i); ghost[i] = 100.0; f[i].cpu = i == 1 and mode == 0 or args.has("demo"); f[i].dummy = i == 1 and mode == 1
	big.offset_top = 0; big.offset_bottom = -260; phase = "ready"; pt = 0; time = 60; live = false; slow = 1; slow_t = 0; say("ROUND %d" % round_n if mode != 1 else "TRAINING")
func say(s: String) -> void: speak(s); big.text = s; big.modulate = Color.WHITE; big.modulate.a = 1.0; big.scale = Vector2.ONE * 1.5
var kick := 0.0; var tilt := 0.0; var bars := 0.0
func freeze(s: float) -> void:
	stop = maxf(stop, s); if s > .09: kick = maxf(kick, clampf((s - .06) * 5.5, 0, 1)); tilt = [-1.0, 1.0].pick_random()
var fin := [null, null]; var force_fin := false
func can_finish(by: Fighter) -> bool: return by.D.has("finish") and phase == "fight" and (force_fin or (mode != 1 and wins[f.find(by)] == 1))
func finish(by: Fighter, who: Fighter) -> void: fin = [by, who]; force_fin = false; phase = "finish"; pt = 0; snd("rise", 0, -2, 1, 0); snd("heavy", who.position.x); big.offset_top = 560; big.offset_bottom = 0; say("%s %s!" % [by.D.call, "HER" if who.D.has("her") else "HIM"]); big.modulate = Color("#ff4a2e"); slow = .3; slow_t = .5; by.wait = 0
func ko(by: Fighter, who: Fighter) -> void:
	if phase != "fight" and phase != "finish": return
	big.offset_top = 0; big.offset_bottom = -260; phase = "over"; pt = 0; live = false; slow = .28; slow_t = .9; snd("ko", who.position.x, 1, 1, .02); later(.55, "bell", 0, -5); say("K.O.!"); if mode != 1: wins[f.find(by)] += 1

func _physics_process(dt: float) -> void:
	var pads := Input.get_connected_joypads(); f[0].pad.joy = pads[0] if pads.size() > 0 else -1; f[1].pad.joy = pads[1] if pads.size() > 1 else -1
	if args.has("joy"): f[0].pad.joy = 0 # pretend, for testing
	pt += dt; slow_t -= dt; if slow_t < 0: slow = move_toward(slow, 1.0, dt * 3)
	match phase:
		"ready":
			var act: bool = (f[0].fours() or f[1].fours()) and not args.has("do")
			if act:
				for x in f:
					if not x.fours(): continue
					if pt < .03: x.position.x = -x.face * 3.5
					var was := x.intro; x.intro = 1 if absf(x.position.x) > 1.55 and pt < 1.9 else 2 if pt < 3.0 else 0
					if was == 1 and x.intro == 2: snd("howl", x.position.x, -1); fx_word("AWOOOOO!", x.position + Vector3(x.face * .4, 1.75, .2), Color("#d9a6ff"))
					if x.intro == 2 and fmod(pt, .26) < dt: fx_wave(x.rig.at(5) + Vector3(x.face * .35, .15, .2), x.face, Color("#c58bff"), .7)
			if pt > (3.1 if act else .9 if mode != 1 else .4): phase = "fight"; pt = 0; live = true; snd("bell", 0, -4, 1, 0); say("FIGHT!")
		"fight":
			if mode != 1:
				time -= dt
				if time <= 0:
					time = 0; phase = "over"; pt = 0; live = false; say("TIME!"); if f[0].hp != f[1].hp: wins[0 if f[0].hp > f[1].hp else 1] += 1
			else: for x in f: if x.combo_t > 1.6 and x.foe.combo_t > 1.6 and x.st == "stand": x.hp = minf(100, x.hp + dt * 60)
		"finish":
			fin[0].wait = 0
			if pt > 7.0 and not (fin[0].st == "attack" and fin[0].atk == fin[0].D.finish): var w: Fighter = fin[1]; w.hp = 0; w.go("limp"); w.rig.flop(Vector3(-w.face * .6, .4, 0), Vector3(0, 0, w.face * 1.5)); ko(fin[0], w)
		"over":
			for x in f: if pt > 1.5 and x.hp > 0 and x.st == "stand" and x.hp >= x.foe.hp: x.go("win")
			if pt > 6.5:
				if maxi(wins[0], wins[1]) >= 2: wins = [0, 0]; round_n = 0
				round_n += 1; _round()
			elif pt > 2.2 and big.text != "" and not big.text.ends_with("WINS"): for i in 2: if wins[i] >= 2: say(f[i].D.name + " WINS")
	if stop > 0: stop -= dt; return
	var h := dt * slow * (.25 if slowmo else 1.0)
	for x in f: x.tick(h)
	_shots(h)
	# big bodies can't walk through each other
	if not f[0].rig.limp and not f[1].rig.limp and f[0].rig.visible and f[1].rig.visible and not f[0].st in ["side", "flee"] and not f[1].st in ["side", "flee"]:
		var d := f[1].position.x - f[0].position.x; var need := .98; if absf(f[0].position.y - f[1].position.y) < 1.05 and absf(d) < need:
			var s := signf(d) if d != 0 else 1.0; var o := (need - absf(d)) * .5 * minf(1.0, h * 26); f[0].position.x -= s * o; f[1].position.x += s * o
			for x in f: x.position.x = clampf(x.position.x, -Fighter.WALL, Fighter.WALL)
func _process(dt: float) -> void:
	var a := f[0].center(); var b := f[1].center(); var k := 1 - exp(-9.0 * dt); var top := 0.0; for x in f: if x.st != "flat": top = maxf(top, x.rig.at(5).y)
	for x in f: if x.rig.limp: top = maxf(top, maxf(x.rig.at(0).y, x.rig.at(3).y))
	var high := maxf(0, top - 1.75); var kz := 1 - exp(-(9.0 if high > .3 else 4.5) * dt)
	cx = lerpf(cx, clampf((a + b) * .5, -4.6, 4.6), k); cz = lerpf(cz, clampf(maxf(absf(a - b) * .92 + 3.7, (5.0 if phase != "finish" else 4.3) + high * 1.5), 4.3 if phase == "finish" else 4.9, 10.0), kz); cy = lerpf(cy, 1.12 + high * .52, kz); shake *= exp(-9 * dt)
	if in_room: # never look past the ends of the wall
		var half := (cz + 3.67) * tan(deg_to_rad(cam.fov * .5)) * get_viewport().get_visible_rect().size.aspect(); var room_ := maxf(0.0, 8.0 - half); cx = clampf(cx, -room_, room_)
	kick *= exp(-5.5 * dt); cam.fov = 34.0 - kick * 4.2; bars = move_toward(bars, 1.0 if phase == "finish" else 0.0, dt * 4.0)
	if cam.attributes: (cam.attributes as CameraAttributesPractical).dof_blur_far_distance = cz + 1.7
	var pm := sheet.material as ShaderMaterial; pm.set_shader_parameter("kick", kick); pm.set_shader_parameter("drawn", float(drawn)); pm.set_shader_parameter("low", 1.0 if mode != 1 and phase == "fight" and f[0].hp < 22 else 0.0)
	cam.position = Vector3(cx, cy + .22, cz) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake; cam.look_at(Vector3(cam.position.x, cam.position.y - .28, 0)); cam.rotate_object_local(Vector3(0, 0, 1), tilt * kick * .022)
	if args.has("hand"): var hp_ := f[0].rig.at(13) + Vector3(.10, .03, 0); cam.fov = 30; cam.position = hp_ + Vector3(0, .05, 1.3); cam.look_at(hp_)
	if args.has("close"): cam.position = Vector3(cx, 1.05, float(args.close)); cam.look_at(Vector3(cx, .95, 0))
	big.scale = big.scale.lerp(Vector2.ONE, 1 - exp(-14 * dt)); if pt > .8 and phase == "fight" or phase == "finish" and pt > 1.8 or (phase == "ready" and mode == 1 and pt > .3): big.modulate.a = move_toward(big.modulate.a, 0, dt * 4)
	for i in 2: ghost[i] = move_toward(ghost[i], f[i].hp, dt * 45) if f[i].combo_t > .0 and f[1 - i].combo_t > .5 or ghost[i] < f[i].hp else ghost[i]
	hud.queue_redraw(); _fx(dt); _rubble(dt); _bones(); _swoosh()
func _input(ev: InputEvent) -> void: # the small buttons on a controller
	if not ev is InputEventJoypadButton or not ev.pressed: return
	match ev.button_index:
		JOY_BUTTON_START: _cards()
		JOY_BUTTON_BACK: mode = (mode + 1) % 3; wins = [0, 0]; round_n = 1; _round(); _help()
		JOY_BUTTON_RIGHT_STICK: step_pick(0)
		JOY_BUTTON_LEFT_STICK: step_pick(1)
func _unhandled_key_input(ev: InputEvent) -> void:
	if not ev.pressed or ev.echo: return
	match ev.physical_keycode:
		KEY_ESCAPE: get_tree().quit()
		KEY_TAB: mode = (mode + 1) % 3; wins = [0, 0]; round_n = 1; _round(); _help()
		KEY_C: if f[0].st == "stand": f[0].go("win")
		KEY_M: _cards()
		KEY_N: music_on = not music_on; song.stream_paused = not music_on
		KEY_MINUS, KEY_EQUAL: AudioServer.set_bus_volume_db(0, clampf(AudioServer.get_bus_volume_db(0) + (3.0 if ev.physical_keycode == KEY_EQUAL else -3.0), -36, 6))
		KEY_F1: help.visible = not help.visible
		KEY_F2: step_pick(0)
		KEY_F8: step_pick(1)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5: choose(0, CAST[ev.physical_keycode - KEY_1]); _people(); _help()
		KEY_6, KEY_7, KEY_8, KEY_9: choose(1, CAST[ev.physical_keycode - KEY_6]); _people(); _help()
		KEY_0: choose(1, CAST[4]); _people(); _help()
		KEY_F3: slowmo = not slowmo; _help()
		KEY_F4: show_bones = not show_bones
		KEY_F7: if phase == "fight" and f[0].D.has("finish"): f[1].dazed(); mode = mode; finish(f[0], f[1])
		KEY_F5: wins = [0, 0]; round_n = 1; _round()
		KEY_T: if not f[1].rig.limp: f[1].go("limp"); f[1].rig.flop(Vector3(f[0].face * 4, 5, 0), Vector3(0, 2, -f[0].face * 6)) # throw the other one about, just to look at it
		KEY_F9: in_room = not in_room; _stage()
		KEY_F6: drawn = not drawn; _look()
		KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)

# ------------------------------------------------------------ sound
var desk: Array[AudioStreamPlayer3D] = []; var heard := {}; var lastly := {}; var song := AudioStreamPlayer.new(); var hum := AudioStreamPlayer.new(); var talk: Array[AudioStreamPlayer] = []; var said_i := 0; var music_on := true
func _sound() -> void:
	for b in ["Music", "Fx", "Voice"]:
		if AudioServer.get_bus_index(b) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	if AudioServer.get_bus_effect_count(0) == 0:
		var li := AudioEffectHardLimiter.new(); li.ceiling_db = -.6; AudioServer.add_bus_effect(0, li)
		var du := AudioEffectCompressor.new(); du.sidechain = &"Voice"; du.threshold = -26; du.ratio = 5; du.release_ms = 320; AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), du)
	for i in 22: var p := AudioStreamPlayer3D.new(); p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED; p.panning_strength = .55; p.bus = "Fx"; p.max_db = 6; add_child(p); desk.append(p)
	for i in 3: var p := AudioStreamPlayer.new(); p.bus = "Voice"; add_child(p); talk.append(p)
	for q in [[song, "music", -13.0], [hum, "basement", -19.0]]: var st: AudioStreamOggVorbis = load("res://snd/%s.ogg" % q[1]); st.loop = true; q[0].stream = st; q[0].volume_db = q[2]; q[0].bus = "Music"; add_child(q[0]); q[0].play()
func _find(n: String) -> Array: # punch -> punch0, punch1, punch2 ...
	if not heard.has(n):
		var l := []; if ResourceLoader.exists("res://snd/%s.ogg" % n): l.append(load("res://snd/%s.ogg" % n))
		for i in 6: if ResourceLoader.exists("res://snd/%s%d.ogg" % [n, i]): l.append(load("res://snd/%s%d.ogg" % [n, i]))
		heard[n] = l
	return heard[n]
func snd(n: String, x := 0.0, db := 0.0, pitch := 1.0, loose := .06) -> void:
	var l := _find(n); var now := Time.get_ticks_msec(); if l.is_empty() or now - int(lastly.get(n, -999)) < 45: return
	lastly[n] = now; var best := desk[0]
	for p in desk: if not p.playing: best = p; break
	best.stream = l.pick_random(); best.position = Vector3(x, 1.2, 0); best.volume_db = db + randf_range(-1.0, .6); best.pitch_scale = pitch * randf_range(1.0 - loose, 1.0 + loose); best.play()
func later(s: float, n: String, x := 0.0, db := 0.0, pitch := 1.0) -> void: get_tree().create_timer(s).timeout.connect(func(): snd(n, x, db, pitch))
## Voices: a file in snd/voice named after the words on the screen is spoken when they appear. "BAN HIM!" -> ban_him   (.ogg, .mp3 or .wav)
static func slug(s: String) -> String:
	var o := ""; for c in s.to_lower(): o += c if c in "abcdefghijklmnopqrstuvwxyz0123456789" else "" if c == "'" else "_"
	while o.contains("__"): o = o.replace("__", "_")
	return o.trim_prefix("_").trim_suffix("_")
func speak(s: String) -> bool:
	var k := "v:" + slug(s)
	if not heard.has(k):
		heard[k] = []; for e in ["ogg", "mp3", "wav"]: var f_ := "res://snd/voice/%s.%s" % [slug(s), e]; if ResourceLoader.exists(f_): heard[k].append(load(f_))
	if heard[k].is_empty(): return false
	said_i = (said_i + 1) % talk.size(); talk[said_i].stream = heard[k][0]; talk[said_i].play(); return true
# ------------------------------------------------------------ little effects
func fx_hit(p: Vector3, size: float, c: Color) -> void:
	for k in 2:
		var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * (1.15 if k == 0 else 1.25) * size; m.mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/star.gdshader"); s.set_shader_parameter("col", c if k == 0 else c.lerp(Color.WHITE, .3)); s.set_shader_parameter("seed", randf() * 50.0); s.set_shader_parameter("ring", float(k)); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.position = p + Vector3(0, 0, .25 - k * .05); m.rotation.z = randf() * TAU
		var tw := create_tween(); tw.tween_method(func(v: float): s.set_shader_parameter("t", v), 0.0, 1.0, .22 if k == 0 else .32); tw.tween_callback(m.queue_free)
	for i in 6:
		var d := Vector3(randf_range(-1, 1), randf_range(-.4, 1), .2).normalized(); _bit(p + d * .1, d * randf_range(2.5, 5.5) * size, Vector3.ONE * randf_range(.02, .045) * size, c.lerp(Color.WHITE, randf() * .7), .26 + randf() * .14, 0, false, true)
func fx_dust(p: Vector3, k: float) -> void:
	for i in int(clampf(3 + k * 5, 3, 10)): var s := -1.0 if i % 2 else 1.0; var z := randf_range(.07, .13) * (.7 + minf(k, 1.6) * .8); puff(p + Vector3(s * randf_range(.05, .3), z * .7, randf_range(.0, .4)), Vector3(s * randf_range(.8, 2.6) * (.6 + k), randf_range(.2, .9), 0), z, Color(.66, .70, .78).lerp(Color(.85, .87, .92), randf()), randf_range(.32, .55), 1.4)
func fx_ring(p: Vector3, r: float) -> void:
	var m := MeshInstance3D.new(); var k := TorusMesh.new(); k.inner_radius = .86; k.outer_radius = 1.0; k.rings = 40; m.mesh = k; var q := StandardMaterial3D.new(); q.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; q.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; q.albedo_color = Color(1, .85, .55, .9); m.material_override = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.position = p + Vector3(0, .05, 0); m.scale = Vector3.ONE * .05
	var tw := create_tween().set_parallel(); tw.tween_property(m, "scale", Vector3(r, .25 * r, r), .32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.tween_property(q, "albedo_color:a", 0.0, .32); tw.chain().tween_callback(m.queue_free)
var tag := ["", ""]; var tag_t := [9.0, 9.0]
func move_tag(x: Fighter, s: String) -> void: var i := f.find(x); if i >= 0: tag[i] = s; tag_t[i] = 0.0; speak(s)
func fx_word(s: String, p: Vector3, c: Color) -> void:
	speak(s)
	var l := Label3D.new(); l.text = s; l.font = load("res://assets/shout.ttf"); l.font_size = 96; l.pixel_size = .0021; l.outline_size = 30; l.modulate = c; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; add_child(l); l.position = p; fx.append([l, Vector3(0, .5, 0), .9, .9, 0.0, Vector3.ONE])
## things that get thrown, badly
var shots := []
var props := {}
func _box(x: float, y: float, z: float) -> BoxMesh: var b := BoxMesh.new(); b.size = Vector3(x, y, z); return b
## the real models, each with its paint, its dents and an ink line
func make(what: String) -> Node3D:
	var n := Node3D.new(); var file: String = {"down": "arrow"}.get(what, what)
	if not props.has(file):
		var src: Node = load("res://assets/%s.glb" % file).instantiate(); var k := ShaderMaterial.new(); k.shader = load("res://shaders/prop.gdshader"); k.set_shader_parameter("skin", load("res://assets/%s.png" % file)); k.set_shader_parameter("bumps", load("res://assets/%s_n.png" % file)); k.set_shader_parameter("drawn", float(drawn))
		var ik := ShaderMaterial.new(); ik.shader = load("res://shaders/prop_ink.gdshader"); k.next_pass = ik; props[file] = [(src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh, k]; src.free()
	var m := MeshInstance3D.new(); m.mesh = props[file][0]; m.material_override = props[file][1]; n.add_child(m)
	if what in ["mega", "whistle", "sign"]: k_ink(m, what)
	if what == "hammer": # the word is stamped into the brass plates, front and back
		for i in 2:
			var q := MeshInstance3D.new(); var u := QuadMesh.new(); u.size = Vector2(.162, .128); q.mesh = u; q.position = Vector3(0, .70, .1885 if i == 0 else -.1885); q.rotation_degrees.y = 180 * i; q.name = "ban%d" % i
			var k := StandardMaterial3D.new(); k.albedo_texture = load("res://assets/ban.png"); k.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; q.material_override = k; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(q)
	return n
func k_ink(_m: MeshInstance3D, _w: String) -> void: pass
## noise you can see
func fx_wave(p: Vector3, dir: int, c: Color, size: float) -> void:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(4.4, 3.0) * size; m.mesh = q; var k := ShaderMaterial.new(); k.shader = load("res://shaders/wave.gdshader"); k.set_shader_parameter("col", c); m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.position = p + Vector3(dir * 2.2 * size, 0, .2); m.scale.x = 1.0 if dir > 0 else -1.0
	var tw := create_tween(); tw.tween_method(func(v: float): k.set_shader_parameter("t", v), 0.0, 1.0, .42); tw.tween_callback(m.queue_free)
func fx_shot(p: Vector3, dir: int, far: float) -> void:
	snd("gun", p.x, 2.0, 1, .03); later(.42, "casing", p.x, -6)
	fx_hit(p + Vector3(dir * .10, 0, .15), .85, Color("#ffd23e")); shake = maxf(shake, .11); kick = maxf(kick, .5)
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(1, 1, 1); m.mesh = b; var k := StandardMaterial3D.new(); k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.albedo_color = Color(2.4, 2.0, 1.1, 1); k.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.position = p + Vector3(dir * far * .5, 0, .12); m.scale = Vector3(far, .035, .02)
	var tw := create_tween(); tw.tween_property(m, "scale:y", .004, .12); tw.parallel().tween_property(k, "albedo_color:a", 0.0, .12); tw.tween_callback(m.queue_free)
	for i in 6: puff(p + Vector3(dir * randf_range(.0, .3), randf_range(-.04, .08), .1), Vector3(dir * randf_range(.6, 3.2), randf_range(.1, 1.0), 0), randf_range(.07, .16), Color(.80, .80, .84), randf_range(.35, .7), .7)
	var l := OmniLight3D.new(); l.light_color = Color("#ffc46a"); l.light_energy = 6.0; l.omni_range = 5.0; add_child(l); l.position = p + Vector3(0, .1, .6); var t2 := create_tween(); t2.tween_property(l, "light_energy", 0.0, .12); t2.tween_callback(l.queue_free)
	var c := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = .014; cy.bottom_radius = .016; cy.height = .06; c.mesh = cy; var ck := StandardMaterial3D.new(); ck.albedo_color = Color("#e0a83c"); ck.metallic = .8; ck.roughness = .3; c.material_override = ck; add_child(c); c.scale = Vector3.ONE * 1.4; c.position = p + Vector3(-dir * .24, .06, .12); rubble.append([c, Vector3(-dir * randf_range(1.0, 2.0), randf_range(2.6, 3.6), randf_range(.4, 1.0)), Vector3(9, 4, 14), 1.6, 1.4])
func _light(x: float, wide: float, c: Color) -> Array: # a shaft from above
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(wide, 8.0); m.mesh = q; var k := ShaderMaterial.new(); k.shader = load("res://shaders/holy.gdshader"); k.set_shader_parameter("col", c); k.set_shader_parameter("amount", 0.0); m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.position = Vector3(x, 4.0, .45); return [m, k]
func _smite(by: Fighter) -> void: snd("charge", by.foe.center(), -4); _smite2(by)
func _smite2(by: Fighter) -> void: # marks the spot, then the bolt: move and it misses
	var e := by.foe; var x := e.center(); var s := _light(x, 1.3, Color("#ffe9a0")); var tw := create_tween(); tw.tween_property(s[1], "shader_parameter/amount", .55, .30); fx_ring(Vector3(x, 0, 0), .8)
	tw.tween_callback(func():
		snd("thunder", x, 2.0); s[1].set_shader_parameter("bolt", 1.0); s[1].set_shader_parameter("amount", 1.0); s[1].set_shader_parameter("seed", randf() * 50.0); shake = maxf(shake, .16); fx_crack(Vector3(x, 0, 0), 1.3, Color("#ffe27a")); fx_rubble(Vector3(x, 0, .2), Color("#6b7486"), 1.1); fx_dust(Vector3(x, 0, .1), 1.4)
		if live and absf(e.center() - x) < .55 and e.safe <= 0 and not e.st in ["held", "daze", "rise", "flat"] and not (e.st == "limp" and e.juggle >= 4): e.take(by, {"dmg": 15, "push": 1.5, "up": 6.2, "type": "launch", "stun": .5, "stop": .18, "limb": "sky", "shot": true, "air": true}, Vector3(x, 1.4, .35)))
	tw.tween_interval(.14); tw.tween_property(s[1], "shader_parameter/amount", 0.0, .22); tw.tween_callback(s[0].queue_free)
## now there are two of them
func _convert(by: Fighter, who: Fighter) -> void:
	if phase != "finish": return
	snd("pop", who.position.x, 3, .7); snd("fur", who.position.x, 2); snd("heavy", who.position.x); later(.95, "howl", who.position.x); later(1.75, "howl2", by.position.x, -1)
	fx_hit(who.rig.at(5) + Vector3(0, 0, .4), 1.8, Color("#c58bff")); freeze(.2); shake = .16; if by.masked: by.wear(false)
	who.rig.limp = false; who.rig.snap(who.want("STAND")); who.rig.draw(.016); who.wear(true); who.go("flat"); _done(by, who, "ONE OF US", Color("#c58bff")); big.modulate.a = 0; var x0 := who.position.x
	for i in 16: puff(who.rig.at(5) + Vector3(randf_range(-.3, .3), randf_range(-.3, .4), .3), Vector3(randf_range(-2, 2), randf_range(-.4, 2), 0), randf_range(.05, .14), Color("#8b8f9c").lerp(Color.WHITE, randf() * .6), randf_range(.5, 1.0), .5)
	var tw := create_tween(); tw.tween_method(func(v: float): who.position.x = x0 + sin(v * 46.0) * .05 * (1.0 - v); who.position.z = 0.0, 0.0, 1.0, .75)
	tw.tween_callback(func(): who.rig.snap(who.want("AWOO")); who.rig.draw(.016); big.modulate.a = 1.0; fx_word("AWOOOO!", who.position + Vector3(0, 2.35, .2), Color("#d9a6ff")); fx_wave(who.rig.at(5) + Vector3(who.face * .3, .2, .2), who.face, Color("#c58bff"), .9))
	tw.tween_interval(.8); tw.tween_callback(func(): fx_word("AWOOOO!", by.position + Vector3(0, 2.35, .2), Color("#d9a6ff")); fx_wave(who.rig.at(5) + Vector3(who.face * .3, .2, .2), who.face, Color("#c58bff"), .9))
## one shot, and up they go, forgiven
func _rapture(by: Fighter, who: Fighter) -> void:
	if phase != "finish": return
	var p := who.position; fx_shot(by.muzzle(), by.face, absf(p.x - by.muzzle().x)); fx_hit(Vector3(p.x, 1.35, .5), 1.7, Color("#ffd23e")); freeze(.2); who.rig.limp = false; who.rig.snap(who.want("HI")); who.rig.draw(.016); who.go("flat"); _done(by, who, "SAVED", Color("#ffe27a")); big.modulate.a = 0
	later(.5, "heaven", p.x, 0); var s := _light(p.x, 2.6, Color("#ffeeb0")); var ring := MeshInstance3D.new(); var to := TorusMesh.new(); to.inner_radius = .15; to.outer_radius = .20; ring.mesh = to; var rk := StandardMaterial3D.new(); rk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rk.albedo_color = Color(2.2, 1.8, .7); ring.material_override = rk; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ring.visible = false; add_child(ring)
	var tw := create_tween(); tw.tween_interval(.45); tw.tween_property(s[1], "shader_parameter/amount", .9, .35)
	tw.tween_callback(func(): who.rig.snap(who.want("SPLAT")); who.rig.draw(.016); who.position = p + Vector3(0, .15, 0); who.rotation_degrees = Vector3(0, 0, 0); ring.visible = true; big.modulate.a = 1.0)
	tw.tween_method(func(v: float):
		who.position = p + Vector3(sin(v * 9.0) * .06, .15 + v * v * 5.6, 0); who.rotation_degrees.z = sin(v * 7.0) * 5.0; ring.position = who.rig.at(5) + Vector3(0, .36, 0); ring.rotation_degrees = Vector3(18, v * 200.0, 0)
		if randf() < .3: puff(who.position + Vector3(randf_range(-.5, .5), randf_range(-.2, 1.6), randf_range(-.2, .4)), Vector3(0, randf_range(-.6, .4), 0), randf_range(.03, .08), Color("#fff3c4"), .6), 0.0, 1.0, 2.1)
	tw.tween_callback(func(): who.rig.visible = false; ring.queue_free()); tw.tween_property(s[1], "shader_parameter/amount", 0.0, .5); tw.tween_callback(s[0].queue_free)
func puff(p: Vector3, vel: Vector3, size: float, c: Color, life: float, drag := .6) -> void:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(2, 2); m.mesh = q; var k := ShaderMaterial.new(); k.shader = load("res://shaders/puff.gdshader"); k.set_shader_parameter("col", c); k.set_shader_parameter("seed", randf() * 40.0); m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.position = p; m.scale = Vector3.ONE * .01; fx.append([m, vel, life, life, drag, Vector3.ONE * size, k])
func fx_crack(p: Vector3, size: float, hot := Color("#ff6a2a")) -> void:
	snd("slam", p.x, -3.0 + minf(size, 1.8) * 2.0)
	var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(2, 2) * size; m.mesh = q; var k := ShaderMaterial.new(); k.shader = load("res://shaders/crack.gdshader"); k.set_shader_parameter("seed", randf() * 40.0); k.set_shader_parameter("hot", hot); m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.position = Vector3(p.x, .012, p.z)
	var tw := create_tween(); tw.tween_method(func(v: float): k.set_shader_parameter("age", v), 0.0, 1.0, 3.4); tw.tween_callback(m.queue_free)
func fx_rubble(p: Vector3, c: Color, k: float) -> void:
	snd("rubble", p.x, -7.0)
	for i in int(9 * k):
		var a := randf() * TAU; var s := randf_range(.04, .11) * k; var m := MeshInstance3D.new(); var bz := Vector3(1, randf_range(.6, 1.1), .8)
		if i % 2: var b := PrismMesh.new(); b.size = bz; m.mesh = b
		else: m.mesh = _box(bz.x, bz.y, bz.z)
		var q := StandardMaterial3D.new(); q.albedo_color = c.darkened(randf() * .45); q.roughness = 1.0; var ik := StandardMaterial3D.new(); ik.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; ik.albedo_color = Color(.02, .02, .03); ik.cull_mode = BaseMaterial3D.CULL_FRONT; ik.grow = true; ik.grow_amount = .10; q.next_pass = ik; m.material_override = q; m.scale = Vector3.ONE * s; add_child(m); m.position = p + Vector3(cos(a) * .2, .08, absf(sin(a)) * .2); rubble.append([m, Vector3(cos(a) * randf_range(1.2, 3.6), randf_range(2.2, 5.2), sin(a) * 1.4 + .5) * sqrt(k), Vector3(randf(), randf(), randf()) * 14.0, randf_range(.9, 1.5), s])
var rubble := []
func _rubble(dt: float) -> void:
	for q in rubble.duplicate():
		q[3] -= dt; q[1].y -= 16.0 * dt; q[0].position += q[1] * dt; q[0].rotation += q[2] * dt; q[0].scale = Vector3.ONE * q[4] * clampf(q[3] * 4.0, .01, 1.0)
		if q[0].position.y < q[4] * .5: q[0].position.y = q[4] * .5; q[1] = Vector3(q[1].x * .55, absf(q[1].y) * .32, q[1].z * .55); q[2] *= .5
		if q[3] <= 0: q[0].queue_free(); rubble.erase(q)
func _shots(dt: float) -> void:
	for q in shots.duplicate():
		q.life -= dt; var e: Fighter = q.by.foe; var hit := false
		if q.kind == "lock":
			q.n.position.x += q.dir * 8.2 * dt; q.n.rotation.y += dt * 9.0 * q.dir
			if absf(q.n.position.x - e.center()) < .42 and e.safe <= 0 and not e.down() and e.position.y < .75 and e.st != "daze":
				hit = true
				if e.pad.block and e.st in ["stand", "guard"] and not e.D.has("weak"): fx_hit(q.n.position, .5, Color("#9fd0ff")); e.stun = .2; e.go("guard")
				elif e.clock < e.cold: fx_hit(q.n.position, .5, Color("#9fd0ff"))
				else: e.lock(1.5); snd("lock", e.position.x, 2); fx_hit(q.n.position, .8, Color("#f0b429")); fx_word("LOCKED", e.position + Vector3(0, 2.2, 0), Color("#f0b429")); freeze(.08)
		elif q.kind == "down":
			q.v += 34.0 * dt; q.n.position.y = maxf(0, q.n.position.y - q.v * dt)
			if not q.done and absf(q.n.position.x - e.center()) < .55 and q.n.position.y < e.rig.at(5).y + .2 and e.safe <= 0 and e.st != "held" and not (e.st == "limp" and e.juggle >= 4) and e.st != "daze":
				q.done = true; e.take(q.by, {"dmg": 13, "push": 1.6, "up": 3.4, "type": "trip", "stun": .5, "stop": .14, "limb": "sky", "shot": true, "air": true}, Vector3(q.n.position.x, 1.6, .35)); fx_word("-1", q.n.position + Vector3(.5, 1.2, .3), Color("#7b8cff"))
			if q.n.position.y <= 0 and q.v > 0: q.v = -999.0; q.life = .55; q.done = true; fx_dust(Vector3(q.n.position.x, 0, .1), 1.4); fx_crack(Vector3(q.n.position.x, 0, 0), .95, Color("#6f86ff")); fx_rubble(Vector3(q.n.position.x, 0, .1), Color("#5a6fd0"), 1.2); shake = maxf(shake, .10)
			if q.v < -900: q.v = -999.0; q.n.scale = Vector3.ONE * maxf(.01, minf(1.0, q.life * 7))
		elif q.kind == "word":
			q.n.position.x += q.dir * q.speed * dt; var gr: float = minf(1.0, (1.5 - q.life) * 7.0); q.n.scale = Vector3.ONE * (.3 + .7 * gr) * (1.0 + sin(q.life * 40.0) * .025); q.n.rotation.z = sin(q.life * 23.0) * .05
			for w in shots: if w.kind == "wall" and w.by != q.by and absf(w.n.position.x - q.n.position.x) < .5: hit = true; w.life = minf(w.life, .25)
			if not hit and absf(q.n.position.x - e.center()) < .62 and e.safe <= 0 and not e.down() and e.st != "daze" and not (e.pad.down and e.grounded()) and e.position.y < 1.0: hit = true; e.take(q.by, {"dmg": q.dmg, "push": 6.0, "up": 4.2, "type": "throw", "stun": .5, "stop": .14, "limb": "sky", "shot": true}, Vector3(e.center() - q.dir * .25, 1.35, .35))
			if hit: for i in 9: puff(q.n.position + Vector3(randf_range(-.6, .6), randf_range(-.25, .25), .1), Vector3(randf_range(-2, 2), randf_range(-1, 2), 0), randf_range(.10, .20), Color(q.col).lerp(Color.WHITE, randf() * .6), randf_range(.3, .5), .8)
		elif q.kind == "puddle":
			q.age += dt; q.k.set_shader_parameter("grow", minf(1.0, q.age * 3.5) * clampf(q.life * 2.0, 0, 1))
			if q.age > .35 and q.life > .5 and absf(q.n.position.x - e.position.x) < .42 and e.grounded() and e.safe <= 0 and not e.down() and not e.st in ["daze", "side", "flat"] and absf(e.vx) > .4: q.life = .5; e.take(q.by, {"dmg": 10, "push": 2.0, "up": 3.2, "type": "trip", "stun": .5, "stop": .10, "limb": "sky", "shot": true, "low": true}, Vector3(q.n.position.x, .2, .35)); snd("slip", e.position.x, -2); snd("splash", e.position.x); fx_word("EWWW!", e.position + Vector3(0, 1.9, .2), Color("#ffe14a"))
		elif q.kind == "wall":
			q.age += dt; var up: float = 1.0 - pow(1.0 - clampf(q.age / .16, 0, 1), 3.0); q.n.position.y = lerpf(-1.9, 0.0, up); var side := signf(e.center() - q.n.position.x)
			if not q.done and q.age > .04 and absf(e.center() - q.n.position.x) < .62 and e.position.y < 1.5 and e.safe <= 0 and not e.down() and e.st != "daze": q.done = true; e.take(q.by, {"dmg": 15, "push": 4.0, "up": 7.0, "type": "launch", "stun": .5, "stop": .18, "limb": "sky", "shot": true}, Vector3(q.n.position.x, 1.0, .4))
			elif q.age > .2 and not e.rig.limp and e.position.y < 1.6 and absf(e.position.x - q.n.position.x) < .62: e.position.x = q.n.position.x + (side if side != 0 else 1.0) * .62; e.vx = 0
			for w in shots: if w.kind == "lock" and w.by != q.by and absf(w.n.position.x - q.n.position.x) < .4: w.life = 0; fx_hit(w.n.position, .5, Color("#f0b429"))
			if q.life <= 0: # down it comes
				shake = maxf(shake, .06); fx_rubble(q.n.position + Vector3(0, .9, .2), Color("#a8483a"), 1.5); fx_rubble(q.n.position + Vector3(0, .3, .2), Color("#8d3a30"), 1.6); fx_dust(q.n.position, 1.8)
		if hit or q.life <= 0 or absf(q.n.position.x) > 9: q.n.queue_free(); shots.erase(q)
func fx_poof(p: Vector3, z := .25) -> void:
	snd("poof", p.x)
	for i in 13: puff(p + Vector3(randf_range(-.28, .28), randf_range(.2, 1.7), z + randf_range(-.15, .15)), Vector3(randf_range(-1.8, 1.8), randf_range(-.2, 1.5), 0), randf_range(.16, .32), Color("#58a6ff").lerp(Color.WHITE, randf_range(.25, .85)), randf_range(.35, .65), .8)
func fx_stamp(file: String, p: Vector3, wide: float, stay: float) -> MeshInstance3D:
	later(.11, "stamp", p.x)
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.0, .366); m.mesh = q; var k := StandardMaterial3D.new(); k.albedo_texture = load("res://assets/%s.png" % file); k.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.no_depth_test = true; k.render_priority = 6; m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.position = p; m.rotation.z = randf_range(.10, .22)
	var tw := create_tween(); tw.tween_property(m, "scale", Vector3.ONE * wide, .13).from(Vector3.ONE * wide * 3.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC); tw.tween_interval(stay); tw.tween_property(k, "albedo_color:a", 0.0, .25); tw.tween_callback(m.queue_free); return m
func _done(by: Fighter, who: Fighter, words: String, c: Color) -> void: who.hp = 0; ko(by, who); say(words); big.modulate = c
## straight up and out of sight
func _orbit(by: Fighter, who: Fighter) -> void:
	if phase != "finish": return
	later(.22, "launch", who.position.x); later(1.0, "ding", who.position.x, 2); var p := who.position; who.rig.limp = false; who.rig.snap(who.want("HI")); who.rig.draw(.016); who.go("flat"); fx_hit(Vector3(p.x, 1.5, .5), 2.2, Color("#ff7a2e")); fx_crack(Vector3(by.position.x, 0, 0), 1.8); fx_rubble(Vector3(by.position.x, 0, .3), Color("#6b7486"), 1.6); fx_dust(p, 2.2); shake = .3; freeze(.22); _done(by, who, "OWNED", Color("#ff3b30"))
	var tw := create_tween(); tw.tween_interval(.22); tw.tween_property(who, "position", Vector3(p.x + by.face * 1.2, 15.0, -9.0), .75).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.parallel().tween_property(who, "rotation_degrees:z", 1080.0, .75); tw.parallel().tween_property(who, "rotation_degrees:x", 540.0, .75)
	for i in 9: var d := .24 + i * .05; get_tree().create_timer(d).timeout.connect(func(): if who.st == "flat": puff(who.position, Vector3(0, -1.0, 0), .30, Color(.86, .88, .93), .7))
	tw.tween_callback(func(): who.rig.visible = false; var far := cam.position + Vector3(by.face * .9, .95, -6.0); fx_hit(far, .8, Color("#fff2b0")); fx_word("*ding*", far + Vector3(.0, -.35, 0), Color("#fff2b0")))
## into the glass, and down it
func _splat(by: Fighter, who: Fighter) -> void:
	if phase != "finish": return
	var p := who.position; fx_hit(Vector3(p.x, 1.4, .5), 2.0, Color("#ffcf4a")); freeze(.16); shake = .2; who.rig.limp = false; who.rig.snap(who.want("SPLAT")); who.rig.draw(.016); who.go("flat"); _done(by, who, "UNFRIENDED", Color("#ffcf4a")); big.modulate.a = 0
	var tw := create_tween(); tw.tween_interval(.16); var glass := func(v: float): var goal := cam.position + Vector3(.25, -1.18, -1.75); who.position = p.lerp(goal, v) + Vector3(0, sin(v * PI) * .5, 0); who.rotation_degrees = Vector3(lerpf(0, -360, v), lerpf(who.yaw, 0, v), 8.0 * v)
	tw.tween_method(glass, 0.0, 1.0, .38).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	later(.1, "launch", p.x, -4); later(1.10, "squeak", 0, -5); tw.tween_callback(func(): snd("glass", 0, 3); shake = .22; big.modulate.a = 1.0; who.rig.scale = Vector3(1.12, .98, .30); for i in 7: puff(cam.position + Vector3(randf_range(-.6, .8), randf_range(-.4, .4), -1.9), Vector3(randf_range(-1, 1), randf_range(-.6, .8), 0), randf_range(.05, .10), Color(.9, .92, .97), .5))
	tw.tween_interval(.55); var from := [0.0]; tw.tween_method(func(v: float): who.position = cam.position + Vector3(.25, -1.18 - v * 1.7, -1.75); who.rotation_degrees = Vector3(0, 0, 8.0 + v * 14.0), 0.0, 1.0, 1.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_callback(func(): who.rig.visible = false)
## one stamp, and nobody has ever heard of them
func _cancel(by: Fighter, who: Fighter) -> void:
	if phase != "finish": return
	who.rig.limp = false; var p := who.position; fx_stamp("stamp", Vector3(p.x, 1.12, .75), 2.3, 1.5)
	get_tree().create_timer(.13).timeout.connect(func():
		if phase != "finish": return
		who.go("flat"); who.rig.mat.set_shader_parameter("cold", 1.0); fx_hit(Vector3(p.x, 1.1, .5), 1.8, Color("#ff2a2a")); fx_dust(p, 2.0); fx_crack(p, 1.6, Color("#ff3a3a")); shake = .3; freeze(.15); _done(by, who, "CANCELED", Color("#ff3a3a")))
	get_tree().create_timer(1.75).timeout.connect(func():
		if who.st != "flat": return
		who.rig.visible = false; for i in 26: puff(p + Vector3(randf_range(-.4, .4), randf_range(.1, 1.7), randf_range(-.1, .3)), Vector3(by.face * randf_range(.4, 2.6), randf_range(.2, 1.6), 0), randf_range(.08, .20), Color(.42, .45, .52).lerp(Color(.75, .78, .84), randf()), randf_range(.5, 1.1), .3)
		snd("error", p.x, -4); fx_word("page not found", p + Vector3(0, 1.0, 0), Color("#aab4c4")))
## the end of somebody's account
func _perma(by: Fighter, who: Fighter) -> void:
	var n := make("hammer"); add_child(n); var s := 3.8; n.scale = Vector3.ONE * s; n.rotation_degrees.z = 180; var x := who.center(); var drop := func(v: float): n.position = Vector3(x + by.face * .55, v, -.1) # head down
	for i in 2: n.get_node("ban%d" % i).rotation_degrees.z = 180
	drop.call(12.0); var tw := create_tween(); tw.tween_method(drop, 12.0, 3.58, .55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(func():
		if phase != "finish": return
		who.rig.limp = false; who.go("flat"); who.position = Vector3(x, .01, .5); who.rig.scale = Vector3(1.5, .05, 1.5); shake = .35; fx_hit(Vector3(x, .4, 1.0), 2.4, Color("#ff4a2e")); fx_ring(Vector3(x, 0, 0), 3.0); fx_dust(Vector3(x, 0, .5), 2.6); fx_crack(Vector3(x + by.face * .55, 0, .4), 3.0); fx_rubble(Vector3(x - by.face * .6, 0, .9), Color("#6b7486"), 2.2); fx_rubble(Vector3(x + by.face * 1.6, 0, .9), Color("#6b7486"), 2.2); who.hp = 0; ko(by, who); say("PERMABANNED"); big.modulate = Color("#ff4a2e"))
	tw.tween_interval(.7); tw.tween_method(drop, 3.58, 13.0, .5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_callback(n.queue_free); tw.tween_interval(.25)
	tw.tween_callback(func(): if who.st == "flat": fx_poof(who.position - Vector3(0, .5, 0), -.6); who.rig.visible = false; fx_word("[deleted]", who.position + Vector3(0, .5, 0), Color("#aab4c4")))
func fx_prop(what: String, p: Vector3, dir: int, by: Fighter = null) -> void:
	var ps: Array = {"lock": ["swing", -2], "down": ["charge", -6], "word": ["swing", 0], "wall": ["slam", 0], "heal": ["heal", 0], "bubble": ["bubble", 0], "smoke": ["poof", 2], "fur": ["fur", 0], "puddle": ["trickle", 0]}.get(what, []); if ps.size() > 0: snd(ps[0], by.position.x if by else 0.0, ps[1])
	if what == "lock": var n := make("lock"); add_child(n); n.position = Vector3(p.x, 1.22, .1); shots.append({"kind": "lock", "n": n, "dir": dir, "by": by, "life": 1.6}); return
	if what == "down": var n := make("down"); add_child(n); n.position = Vector3(by.foe.center() + by.foe.vx * .12, 4.6, .34); shots.append({"kind": "down", "n": n, "by": by, "life": 2.0, "v": 2.0, "done": false}); return
	if what == "perma": _perma(by, by.foe); return
	if what == "orbit": _orbit(by, by.foe); return
	if what == "splat": _splat(by, by.foe); return
	if what == "cancel": _cancel(by, by.foe); return
	if what == "rapture": _rapture(by, by.foe); return
	if what == "smite": _smite(by); return
	if what == "convert": _convert(by, by.foe); return
	if what == "fur":
		for i in 34: var a := randf() * TAU; puff(by.position + Vector3(cos(a) * .4, randf_range(.3, 1.6), sin(a) * .3 + .2), Vector3(cos(a) * randf_range(1.5, 6.0), randf_range(.0, 2.0), sin(a)), randf_range(.05, .15), [Color("#6d717c"), Color("#a9adb8"), Color("#e9e6de")].pick_random(), randf_range(.5, 1.2), .5)
		return
	if what == "puddle":
		var n := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(1.5, .8); n.mesh = pm; var k := ShaderMaterial.new(); k.shader = load("res://shaders/puddle.gdshader"); k.set_shader_parameter("seed", randf() * 20.0); n.material_override = k; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.position = Vector3(clampf(by.position.x + dir * .75, -4.4, 4.4), .014, .12)
		for i in 14: _bit(Vector3(by.position.x + dir * .2, .72, .25), Vector3(dir * randf_range(1.0, 2.8), randf_range(.2, 1.2), randf_range(-.2, .4)), Vector3.ONE * randf_range(.02, .04), Color("#ffe14a"), randf_range(.25, .5), 0, false, true)
		shots.append({"kind": "puddle", "n": n, "by": by, "life": 6.0, "k": k, "age": 0.0}); return
	if what == "word":
		var W: Array = Moves.ATK[by.atk].word; var n := Node3D.new(); add_child(n); n.position = Vector3(by.position.x + dir * .95, 1.42, .2)
		for i in 3: # thick letters: ink behind, shade, face
			var l := Label3D.new(); l.text = W[0]; l.font = load("res://assets/shout.ttf"); l.font_size = 120; l.pixel_size = .0036; l.position = Vector3(dir * -.012 * (2 - i), -.012 * (2 - i), i * .012); l.modulate = [Color(.02, .02, .03), Color(W[1]).darkened(.45), Color(W[1])][i]; l.outline_size = 46 if i == 0 else 0; l.outline_modulate = Color(.02, .02, .03); l.render_priority = i * 2; l.outline_render_priority = i * 2 - 1; n.add_child(l)
		shots.append({"kind": "word", "n": n, "dir": dir, "by": by, "life": 1.5, "dmg": W[2], "speed": W[3], "col": W[1]}); return
	if what == "wall":
		var n := Node3D.new(); add_child(n); n.position = Vector3(clampf(by.position.x + dir * 1.25, -4.7, 4.7), -1.9, 0); n.rotation_degrees.y = -dir * 34.0; var bx := MeshInstance3D.new(); bx.mesh = _box(.36, 1.85, 1.7); bx.position.y = .925; var k := ShaderMaterial.new(); k.shader = load("res://shaders/brick.gdshader"); k.set_shader_parameter("skin", load("res://assets/wall.png")); k.set_shader_parameter("drawn", float(drawn)); bx.material_override = k; n.add_child(bx)
		var ed := MeshInstance3D.new(); ed.mesh = _box(.385, 1.875, 1.725); ed.position.y = .925; var ek := StandardMaterial3D.new(); ek.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; ek.albedo_color = Color(.02, .02, .03); ek.cull_mode = BaseMaterial3D.CULL_FRONT; ed.material_override = ek; n.add_child(ed)
		shots.append({"kind": "wall", "n": n, "by": by, "life": 2.6, "age": 0.0, "done": false}); fx_dust(Vector3(n.position.x, 0, .5), 1.6); fx_crack(Vector3(n.position.x, 0, .2), .9, Color("#ffb070")); shake = maxf(shake, .08); return
	if what == "heal":
		by.hp = minf(100, by.hp + 10); fx_word("+10", by.position + Vector3(0, 1.9, 0), Color("#ffe27a"))
		for i in 12: puff(by.position + Vector3(randf_range(-.5, .5), randf_range(.1, 1.2), randf_range(-.3, .3)), Vector3(0, randf_range(1.0, 2.6), 0), randf_range(.06, .14), Color("#ffe27a").lerp(Color.WHITE, randf() * .7), randf_range(.5, .9), .3)
		return
	if what == "bubble": by.bub = 2.2; by.pop = 1.0; fx_hit(by.position + Vector3(0, 1.0, .9), .9, Color("#7fd0ff")); return
	if what == "smoke":
		for i in 26: puff(p + Vector3(randf_range(-.35, .35), .15, randf_range(-.3, .6)), Vector3(randf_range(-1.7, 1.7), randf_range(.5, 4.8), 0), randf_range(.20, .44), Color(.60, .64, .62).lerp(Color(.86, .88, .86), randf()), randf_range(1.1, 2.3), .4)
		return
	var b := Node3D.new(); add_child(b); var parts := [[.045, .17, Vector3.ZERO, Color("#8fd3ff")], [.022, .04, Vector3(0, .10, 0), Color("#2f6fd6")], [.047, .06, Vector3(0, -.01, 0), Color("#f4f6fa")]]
	for q in parts: var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = q[0]; c.bottom_radius = q[0]; c.height = q[1]; m.mesh = c; m.position = q[2]; var k := StandardMaterial3D.new(); k.albedo_color = q[3]; k.roughness = .3; m.material_override = k; b.add_child(m)
	b.position = p; var to := Vector3(p.x + dir * .32, .05, .25); var tw := create_tween()
	tw.tween_method(func(t: float): b.position = p.lerp(to, t) + Vector3(0, sin(t * PI) * .12, 0); b.rotation = Vector3(0, 0, -dir * t * 7.85), 0.0, 1.0, .34)
	tw.tween_callback(func(): for i in 10: _bit(to, Vector3(randf_range(-1, 1), randf_range(.6, 2.0), randf_range(-.4, .6)), Vector3.ONE * randf_range(.02, .05), Color("#a9dcff"), .35, 0, false, true))
	tw.tween_property(b, "position:x", to.x - dir * .22, .9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); tw.parallel().tween_property(b, "rotation:y", 1.2, .9); tw.tween_interval(1.2); tw.tween_callback(b.queue_free)
func _bit(p: Vector3, vel: Vector3, size: Vector3, c: Color, life: float, drag: float, streak: bool, ball := false) -> void:
	var m := MeshInstance3D.new()
	if ball: var s := SphereMesh.new(); s.radius = .5; s.height = 1; s.radial_segments = 12; s.rings = 6; m.mesh = s
	else: m.mesh = BoxMesh.new()
	var k := StandardMaterial3D.new(); k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.albedo_color = c; m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.position = p
	if streak: m.basis = Basis(Quaternion(Vector3.UP, vel.normalized()))
	m.scale = size; fx.append([m, vel, life, life, drag, size])
func _fx(dt: float) -> void:
	for q in fx.duplicate():
		q[2] -= dt
		if q[2] <= 0: q[0].queue_free(); fx.erase(q); continue
		q[0].position += q[1] * dt; q[1] *= exp(-(3.0 + q[4]) * dt)
		if q.size() > 6: var a: float = 1.0 - float(q[2]) / float(q[3]); q[6].set_shader_parameter("age", a); q[0].scale = q[5] * (.35 + .65 * (1.0 - pow(1.0 - minf(1.0, a * 2.6), 3.0)) + a * .30); continue
		if q[0] is Label3D: q[0].modulate.a = minf(1, q[2] * 4); q[0].outline_modulate.a = q[0].modulate.a
		else: q[0].scale = q[5] * maxf(.02, sin(minf(1.0, q[2] / q[3] + .15) * PI * .5))
var trails := {}
func _swoosh() -> void:
	for x in f:
		if not trails.has(x): var m := MeshInstance3D.new(); m.mesh = ImmediateMesh.new(); var q := ShaderMaterial.new(); q.shader = load("res://shaders/swoosh.gdshader"); m.material_override = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); trails[x] = [m, []]; q.set_shader_parameter("col", Color(x.D.color).lerp(Color.WHITE, .55))
		var L: Array = trails[x][1]; var A: Dictionary = Moves.ATK[x.atk] if x.st == "attack" else {}
		if A.has("limb") and A.limb in ["lhand", "rhand", "lfoot", "rfoot", "feet", "hands"] and x.t > A.hit[0] - .09 and x.t < A.hit[1] + .05:
			var t: Vector3 = x.tip(A.limb); var c: Vector3 = x.rig.at(3) if A.limb.ends_with("hand") or A.limb == "hands" else x.rig.at(0); L.push_front([t + (t - c).normalized() * .05, t.lerp(c, .34), 1.0])
		elif L.size() > 0: L.push_front([L[0][0], L[0][1], 0.0])
		if L.size() > 13: L.resize(13)
		if L.size() > 0 and L.all(func(q): return q[2] == 0.0): L.clear()
		var im: ImmediateMesh = trails[x][0].mesh; im.clear_surfaces(); if L.size() < 3: continue
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in L.size(): for k in 2: im.surface_set_uv(Vector2(float(i) / (L.size() - 1), k)); im.surface_set_color(Color(1, 1, 1, L[i][2])); im.surface_add_vertex(L[i][k] + Vector3(0, 0, .03))
		im.surface_end()
func _bones() -> void:
	var im: ImmediateMesh = bones.mesh; im.clear_surfaces(); if not show_bones: return
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for x in f:
		for i in range(1, 22): im.surface_set_color(Color.WHITE); im.surface_add_vertex(x.rig.at(i)); im.surface_add_vertex(x.rig.at(Rig.PAR[i]))
		for b in Fighter.BODY: _ring(im, x.rig.at(b[0]) + Vector3(0, .13 if b[0] == 5 else 0.0, 0), b[1], Color(.3, 1, .5))
		if x.st == "attack": var A: Dictionary = Moves.ATK[x.atk]; _ring(im, x.tip(A.limb), A.reach, Color.RED if x.t >= A.hit[0] and x.t <= A.hit[1] else Color(1, .8, .2))
	im.surface_end()
func _ring(im: ImmediateMesh, p: Vector3, r: float, c: Color) -> void:
	for i in 20: for k in 2: var a := (i + k) * TAU / 20; im.surface_set_color(c); im.surface_add_vertex(p + Vector3(cos(a), sin(a), 0) * r)

# ------------------------------------------------------------ writing on the screen
func _hud() -> void:
	ui.add_child(hud); hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hud.draw.connect(_draw_hud)
	big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); big.offset_bottom = -260; big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; big.add_theme_font_override("font", load("res://assets/shout.ttf")); big.add_theme_font_size_override("font_size", 170); big.add_theme_color_override("font_outline_color", Color.BLACK); big.add_theme_constant_override("outline_size", 46); ui.add_child(big); big.resized.connect(func(): big.pivot_offset = big.size * .5)
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); help.offset_top = -78; help.offset_bottom = -14; help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; help.add_theme_font_size_override("font_size", 19); help.add_theme_color_override("font_outline_color", Color(0, 0, 0, .8)); help.add_theme_constant_override("outline_size", 6); help.modulate = Color(1, 1, 1, .85); ui.add_child(help); _help()
func _help() -> void:
	help.text = "A D move   W jump   S crouch   F punch   G kick   H block   R special   E grab   C dance   M player cards%s\nTAB  %s     1-5 pick you (F2)     6-0 pick them (F8)     F3 slow motion%s     F4 hit areas     F6 comic look     F9 plain grid     N music     - = volume     F7 the finish     F5 restart     F1 hide this" % ["        P2: arrows   J punch   K kick   L block   I special   U grab" if mode == 2 else "", SIDES[mode], " (on)" if slowmo else ""]
	if Input.get_connected_joypads().size() > 0 or args.has("joy"): help.text = "CONTROLLER   stick or D-pad move   A jump   X punch   B kick   Y special   RB or RT block   LB or LT grab   START player cards   BACK %s   STICK CLICKS: change fighters\n" % SIDES[mode] + help.text.get_slice("\n", 1)
var card := 0 # 0: none, 1: your card, 2: theirs
func _cards() -> void: snd("page"); card = (card + 1) % 3
var pic := {}
func _pic(n: String) -> Texture2D:
	if not pic.has(n): pic[n] = load("res://assets/%s.png" % n)
	return pic[n]
var heavy: Font = preload("res://assets/anton.ttf"); var loud: Font = preload("res://assets/shout.ttf"); var jolt := [0.0, 0.0]; var had := [100.0, 100.0]
func _slab(x0: float, x1: float, y0: float, y1: float, k: float, a: Color, b: Color) -> void: # a slanted bar, lighter on top
	if absf(x1 - x0) < 1.0: return
	hud.draw_polygon(PackedVector2Array([Vector2(x0 + k * (y1 - y0), y0), Vector2(x1 + k * (y1 - y0), y0), Vector2(x1, y1), Vector2(x0, y1)]), PackedColorArray([a, a, b, b]))
func _draw_hud() -> void:
	var S := hud.size.y / 1080.0; var W := hud.size.x; var dt := get_process_delta_time(); var ink := Color("#08070a"); var w := minf(W * .5 - 330.0 * S, 700.0 * S)
	if bars > 0: for q in 2: hud.draw_rect(Rect2(0, (hud.size.y - 92 * S * bars) * q, W, 92 * S * bars), Color.BLACK)
	for i in 2:
		var x: Fighter = f[i]; var c := Color(x.D.color); var m := -1.0 if i == 0 else 1.0; var k := .36 * m
		if x.hp < had[i] - .4: jolt[i] = 1.0
		had[i] = x.hp; jolt[i] = move_toward(jolt[i], 0, dt * 4.0); tag_t[i] += dt
		var sh: Vector2 = Vector2(sin(jolt[i] * 40.0) * 9.0, cos(jolt[i] * 33.0) * 6.0) * jolt[i] * S; var inn := W * .5 + m * 78.0 * S + sh.x; var out := inn + m * w; var y := 46.0 * S + sh.y; var h := 40.0 * S
		_slab(inn - m * 9 * S, out + m * 60 * S, y - 9 * S, y + h + 9 * S, k, ink, ink); _slab(inn, out, y, y + h, k, Color("#26232b"), Color("#141218"))
		var g: float = ghost[i] / 100.0; var v: float = x.hp / 100.0; _slab(inn, inn + m * w * g, y, y + h, k, Color("#fff6e0"), Color("#ffb09a"))
		var hot := c if x.hp > 22 else c.lerp(Color("#ff2a1a"), .5 + .5 * sin(Time.get_ticks_msec() * .012)); _slab(inn, inn + m * w * v, y, y + h, k, hot.lightened(.22), hot.darkened(.30)); if v > .02: _slab(inn, inn + m * w * v, y + 4 * S, y + 13 * S, k, Color(1, 1, 1, .42), Color(1, 1, 1, .10))
		for q in range(1, 10): var lx := inn + m * w * q / 10.0; hud.draw_line(Vector2(lx + k * h, y), Vector2(lx, y + h), Color(0, 0, 0, .28), 2.5 * S)
		if x.wait > 0 and x.st != "attack" or x.D.has("weak") == false: # the special meter, underneath
			var rr := clampf(1.0 - x.wait / 3.0, 0, 1); var y2 := y + h + 13 * S; _slab(inn + m * 4 * S - k * 14 * S, inn + m * (w * .46) - k * 14 * S, y2 - 3 * S, y2 + 11 * S, k, ink, ink); _slab(inn + m * 8 * S - k * 14 * S, inn + m * (8 * S + (w * .46 - 14 * S) * rr) - k * 14 * S, y2, y2 + 8 * S, k, Color("#8fe9ff") if rr >= 1 else Color("#7a8794"), Color("#1d9fe0") if rr >= 1 else Color("#4a535e"))
		# the face, in a tilted frame
		var fs := 168.0 * S; var fc := Vector2(out + m * 72 * S, y + 50 * S); var fr := PackedVector2Array(); var fr2 := PackedVector2Array(); for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: fr.append(fc + Vector2(q[0] * fs * .5 - m * q[1] * 13 * S, q[1] * fs * .5)); fr2.append(fc + Vector2(q[0] * (fs * .5 + 9 * S) - m * q[1] * 14 * S, q[1] * (fs * .5 + 9 * S)))
		hud.draw_colored_polygon(fr2, ink); hud.draw_polygon(fr, PackedColorArray([c.lightened(.25), c.lightened(.1), c.darkened(.6), c.darkened(.5)]))
		var uv := PackedVector2Array(); for q in 4: var u: Vector2 = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)][q]; uv.append(u if i == 0 or x.D.file in ["maga", "magawoman"] else Vector2(1 - u.x, u.y)) # a hat with words on it never gets mirrored
		hud.draw_colored_polygon(fr, Color.WHITE if jolt[i] < .6 else Color(2.2, 1.1, .9), uv, _pic("face_" + x.D.file + ("_off" if x.D.has("mask") and not x.masked else ""))); if x.hp <= 0: hud.draw_colored_polygon(fr, Color(.1, 0, 0, .55))
		# the name, and for a moment what they just did
		var nt := _pic("name_" + x.D.file); var nh := 58.0 * S; nh *= minf(1.0, w * .52 / (nh * nt.get_width() / nt.get_height())); var nw := nh * nt.get_width() / nt.get_height(); var nx := out - m * 26 * S; var ny := y + h + 14 * S; hud.draw_texture_rect(nt, Rect2(nx if i == 0 else nx - nw, ny, nw, nh), false)
		if tag_t[i] < .85 and tag[i] != "": var a := clampf(tag_t[i] * 14, 0, 1) * clampf((.85 - tag_t[i]) * 5, 0, 1); var z := int(27 * S); var tw := heavy.get_string_size(tag[i], HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; _say(heavy, Vector2((nx + 12 * S if i == 0 else nx - tw - 12 * S) - m * (1.0 - clampf(tag_t[i] * 9, 0, 1)) * -30 * S, ny + nh + 27 * S), tag[i], z, Color(c.lightened(.35), a))
		if mode != 1: for q in 2: var p := Vector2(inn + m * (26 + q * 40) * S, y + h + 47 * S); _star(p, 19 * S, ink); _star(p, 13 * S, Color("#ffd23e") if wins[i] > q else Color("#3a3742"))
		if x.combo > 1: var a := clampf((1.1 - x.combo_t) * 4, 0, 1); var big_ := 1.0 + .5 * maxf(0, 1.0 - x.combo_t * 9.0); var z := int(84 * S * big_); var tx := "%d HITS" % x.combo; var tw := loud.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; _say(loud, Vector2(70 * S if i == 0 else W - 70 * S - tw, 400 * S), tx, z, Color(c.lightened(.3), a))
	var tt := "%d" % ceili(time) if mode != 1 else "TRAIN"; var tz := int((74 if mode != 1 else 34) * S); var tw := heavy.get_string_size(tt, HORIZONTAL_ALIGNMENT_LEFT, -1, tz).x; _star(Vector2(W * .5, 68 * S), 74 * S, ink, 12); _star(Vector2(W * .5, 68 * S), 64 * S, Color("#ffb21e") if time > 10 or mode == 1 else Color("#ff3a24"), 12); _say(heavy, Vector2(W * .5 - tw * .5, (95 if mode != 1 else 80) * S), tt, tz, Color.WHITE)
	if phase == "finish" and fin[0] != null and not (fin[0].st == "attack" and fin[0].atk == fin[0].D.finish) and fmod(pt, .5) < .34:
		var pr: String = "PRESS  " + ("Y" if fin[0].pad.joy >= 0 else ["R", "I"][fin[0].pad.side]); var pz := int(46 * S); var pw := heavy.get_string_size(pr, HORIZONTAL_ALIGNMENT_LEFT, -1, pz).x; _say(heavy, Vector2((W - pw) * .5, 1056 * S), pr, pz, Color.WHITE)
	if card > 0:
		hud.draw_rect(Rect2(Vector2.ZERO, hud.size), Color(0, 0, 0, .72)); var file: String = f[card - 1].D.file; var ch := hud.size.y * .93; var cw := ch / 1.4
		for q in 2: hud.draw_texture_rect(_pic("card_%s_%s" % [file, ["front", "back"][q]]), Rect2(W * .5 + (q - 1) * (cw + 16 * S) + 8 * S, hud.size.y * .035, cw, ch), false)
func _star(p: Vector2, rad: float, c: Color, n := 5) -> void:
	var a := PackedVector2Array(); for i in n * 2: var g := i * PI / n - PI * .5; a.append(p + Vector2(cos(g), sin(g)) * rad * (1.0 if i % 2 == 0 else (.5 if n == 5 else .84)))
	hud.draw_colored_polygon(a, c)
func _say(ft: Font, p: Vector2, s: String, z: int, c: Color) -> void: hud.draw_string_outline(ft, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, maxi(6, z / 4), Color(.03, .027, .04, c.a)); hud.draw_string(ft, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
func _txt(p: Vector2, s: String, z: int, c: Color) -> void: hud.draw_string_outline(ThemeDB.fallback_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, 10, Color(0, 0, 0, c.a)); hud.draw_string(ThemeDB.fallback_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)

