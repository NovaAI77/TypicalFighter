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
	if args.is_empty() and get_tree().current_scene == self: _open_menu()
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
	for i in 2: if kid[i]: kid[i].queue_free(); kid[i] = null
	if act.size() > 0: act.mom.queue_free()
	act = {}; f = []
	for i in 2: var x := Fighter.new(); add_child(x); f.append(x); x.setup(self, pick[i], i); x.pad.side = i
	f[0].foe = f[1]; f[1].foe = f[0]; wins = [0, 0]; round_n = 1; _look(); _round()
func _open_menu() -> void:
	var l := CanvasLayer.new(); l.layer = 4; add_child(l); menu = Menu.new(); menu.m = self; l.add_child(menu); later(.25, "slam", 0, 3); later(.27, "stamp", 0, 2); menu.start_demo()
## one look at a time: normal, comic, acid, or pixel people in front of a soft room
const VIEWS := ["NORMAL", "COMIC", "ACID", "PIXEL"]
func set_look(v: int) -> void:
	look = v; trip = 1 if v == 2 else 2 if v == 3 else 0
	if drawn != (v == 1): drawn = v == 1; _look()
	_trip(); _pixels(v == 3)
func next_look() -> void:
	set_look((look + 1) % VIEWS.size()); if menu: menu.S.look = look
	move_tag(f[0], VIEWS[look] + " LOOK")
func _trip() -> void:
	if haze == null:
		if trip == 0: return
		past = SubViewport.new(); past.size = Vector2i(640, 360); past.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER; past.disable_3d = true; add_child(past); var pr := ColorRect.new(); pr.size = Vector2(640, 360); var pk := ShaderMaterial.new(); pk.shader = load("res://shaders/past.gdshader"); pk.set_shader_parameter("now_", get_viewport().get_texture()); pr.material = pk; past.add_child(pr)
		var l := CanvasLayer.new(); l.layer = 2; add_child(l); var bb := BackBufferCopy.new(); bb.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT; l.add_child(bb); haze = ColorRect.new(); haze.mouse_filter = Control.MOUSE_FILTER_IGNORE; haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); var k := ShaderMaterial.new(); k.shader = load("res://shaders/trip.gdshader"); k.set_shader_parameter("past", past.get_texture()); haze.material = k; l.add_child(haze)
	haze.visible = trip > 0; past.render_target_update_mode = SubViewport.UPDATE_ALWAYS if trip == 1 else SubViewport.UPDATE_DISABLED; (haze.material as ShaderMaterial).set_shader_parameter("kind", trip)
	var want := "music8" if trip == 2 and _loop("music8") else "music"; if song.get_meta("n", "music") != want and _loop(want): var at := song.get_playback_position(); var st := _loop(want); song.stream = st; song.set_meta("n", want); song.play(fmod(at, maxf(.1, st.get_length()))); song.stream_paused = not music_on
	if trip != 1: song.pitch_scale = 1.0
var look := 0; var cut_: SubViewport; var cut_cam: Camera3D; var hud_: SubViewport; var hud_show: TextureRect
const CUT := 1 << 10 # the layer only the fighters are on
func _pixels(on: bool) -> void:
	if on and cut_ == null:
		cut_ = SubViewport.new(); cut_.transparent_bg = true; cut_.world_3d = get_viewport().find_world_3d(); add_child(cut_)
		cut_cam = Camera3D.new(); cut_cam.cull_mask = CUT; var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0, 0, 0, 0); cut_cam.environment = env; cut_.add_child(cut_cam); cut_cam.current = true
		hud_ = SubViewport.new(); hud_.transparent_bg = true; hud_.disable_3d = true; add_child(hud_)
		var l := CanvasLayer.new(); l.layer = 3; add_child(l); hud_show = TextureRect.new(); hud_show.texture = hud_.get_texture(); hud_show.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; hud_show.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; hud_show.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud_show.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); l.add_child(hud_show)
		(haze.material as ShaderMaterial).set_shader_parameter("cut", cut_.get_texture()); (haze.material as ShaderMaterial).set_shader_parameter("lines", float(args.get("lines", "102")))
	if cut_ == null: return
	cut_.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	hud_.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on: _hud_home(ui); hud_show.visible = false
	if cam.attributes: var a := cam.attributes as CameraAttributesPractical; a.dof_blur_amount = .13 if on else .016; a.dof_blur_far_transition = .9 if on else 3.5
func _hud_home(to: Node) -> void:
	if hud.get_parent() == to: return
	hud.reparent(to, false); if to == ui: ui.move_child(hud, 0)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func _pixel_step() -> void: # keep the cut-out camera and the chunky scoreboard up to date
	if look != 3: return
	var size := get_viewport().get_visible_rect().size; var real := Vector2(get_viewport().size); var px := maxf(2.0, floorf(real.y / float(args.get("lines", "102"))))
	var cells := Vector2i((real / px).ceil()); if cut_.size != cells: cut_.size = cells
	cut_cam.global_transform = cam.global_transform; cut_cam.fov = cam.fov
	var small := Vector2i((real / clampf(floorf(px * .6), 3.0, maxf(3.0, floorf(real.y / 180.0)))).ceil()); if hud_.size != small: hud_.size = small; hud_.size_2d_override = Vector2i(size); hud_.size_2d_override_stretch = true
	var cards := card > 0; _hud_home(ui if cards else hud_); hud_show.visible = not cards and ui.visible # player cards stay sharp enough to read
	for x in get_children():
		if not x is Fighter: continue
		var mine: Array = [x]; mine.append_array(x.held.values()); if x.mask: mine.append(x.mask)
		for n in mine:
			for v in [n] + n.find_children("*", "VisualInstance3D", true, false):
				if v is VisualInstance3D and v != x.under: v.layers |= CUT
var trip_fx := []
func super_hit(p: Vector3, who: Fighter) -> void: # everything stops, then nobody is where they were
	super_t = 0; slow = .16; slow_t = .55; kick = 1.0; shake = .34; freeze(.26); snd("ko", p.x, 4); snd("thunder", p.x, 0); fx_hit(p, 3.0, Color("#ff3b2e")); later(.05, "launch", p.x, 0); fx_word("SUPER HIT!", p + Vector3(0, .95, .3), Color("#ffe14a")); (fx[-1][0] as Label3D).pixel_size = .0072; fx[-1][2] = 1.3
	fx_crack(Vector3(p.x, 0, 0), 2.0, Color("#ffcf4a")); fx_rubble(Vector3(p.x, 0, .3), Color("#6b7486"), 1.7); for i in 14: var a := i / 14.0 * TAU; puff(p + Vector3(cos(a), sin(a), 0) * .3, Vector3(cos(a), sin(a), 0) * randf_range(4.0, 7.5), randf_range(.14, .28), Color("#fff0c0"), randf_range(.4, .7), .5)
func _look() -> void:
	for x in f: x.rig.mat.set_shader_parameter("room", float(in_room))
	fl_m.set_shader_parameter("drawn", float(drawn)); bk_m.set_shader_parameter("drawn", float(drawn))
	for q in room: if q is MeshInstance3D: ((q as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("drawn", float(drawn))
	for k in props: props[k][1].set_shader_parameter("drawn", float(drawn))
	for x in f:
		x.rig.mat.set_shader_parameter("drawn", float(drawn)); x.rig.ink.set_shader_parameter("width", .0150 if drawn else .0068)
		if x.rig.glove_mat: x.rig.glove_mat.set_shader_parameter("drawn", float(drawn))
func _round() -> void:
	_mom_home()
	for q in shots: q.n.queue_free()
	shots = []; fin = [null, null]
	for i in 2: f[i].reset(i); ghost[i] = 100.0; f[i].cpu = i == 1 and mode == 0 or args.has("demo") or demo; f[i].dummy = i == 1 and mode == 1
	big.offset_top = 0; big.offset_bottom = -260; phase = "ready"; pt = 0; time = 60; live = false; slow = 1; slow_t = 0; say("ROUND %d" % round_n if mode != 1 else "TRAINING")
# ------------------------------------------------------------ MOOOM!
var kid := [null, null]; var called := [false, false]; var act := {}; var door: MeshInstance3D; var door_k := 0.0; var glow: OmniLight3D; var spoon1: Node3D
const TOP := Vector3(3.80, 1.77, -3.30); const FOOT := Vector3(4.20, 0.0, -2.75)
func can_call(x: Fighter) -> bool: var i := f.find(x); return i >= 0 and phase == "fight" and live and not called[i] and in_room
func _mom_home() -> void: # back upstairs, he fights his own battles again
	for i in 2:
		if kid[i] == null: continue
		_drop_trail(f[i]); f[i].queue_free(); f[i] = kid[i]; kid[i] = null; f[i].scale = Vector3.ONE
	if f.size() == 2: f[0].foe = f[1]; f[1].foe = f[0]; for x in f: x.mom = 0
	if round_n == 1 or mode == 1: called = [false, false]
	act = {}; if door: _set_door(0.0); glow.light_energy = 0
	if spoon1: spoon1.visible = false
	_duck(0.0)
func _duck(db: float) -> void: AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Music"), 0, true); song.volume_db = -13.0 + db
func _drop_trail(x: Fighter) -> void: if trails.has(x): trails[x][0].queue_free(); trails.erase(x)
func _set_door(k: float) -> void: # 1 shut, 0 wide open: it swings on the right-hand side
	door_k = k; if room.size() > 0: room[-1].visible = in_room and k < .5
	door.visible = k > .02; door.scale.x = maxf(k, .001); door.position.x = 4.373 - .6415 * k
func mom_scene(p: Fighter) -> void:
	var i := f.find(p); called[i] = true; phase = "mom"; pt = 0; live = false; slow = 1; slow_t = 0; big.text = ""
	for q in shots: q.n.queue_free()
	shots = []
	if door == null:
		door = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.283, 2.248); door.mesh = q; var k := StandardMaterial3D.new(); k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.albedo_texture = load("res://assets/door.png"); k.albedo_color = Color(.42, .40, .44); door.material_override = k; door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(door); k.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; k.alpha_scissor_threshold = .5; door.position = Vector3(3.7315, 2.874, -3.655)
		glow = OmniLight3D.new(); glow.light_color = Color("#ffcf86"); glow.omni_range = 6.5; glow.light_energy = 0; add_child(glow); glow.position = Vector3(3.75, 3.9, -2.2)
	_set_door(0.0)
	var m := Fighter.new(); add_child(m); m.setup(self, 8, i); m.pad.side = i; m.pad.joy = p.pad.joy; m.cpu = p.cpu; m.dummy = p.dummy; m.visible = false; m.foe = p.foe
	m.rig.mat.set_shader_parameter("room", float(in_room)); m.rig.mat.set_shader_parameter("drawn", float(drawn)); m.rig.ink.set_shader_parameter("width", .0150 if drawn else .0068)
	p.go("stand"); p.rig.stiff = 1.0; act = {"i": i, "kid": p, "mom": m, "from": p.position, "beat": 0, "spot": p.position.x, "step": -1, "cam": cam.position, "look": Vector3(cam.position.x, cam.position.y - .28, 0)}
	fx_word("MOOOOM!", p.position + Vector3(0, 1.95, .2), Color("#fff27a")); fx[-1][0].pixel_size = .0046; fx[-1][2] = 1.6; _duck(-9.0)
	if absf(act.spot) > 3.4: act.spot = signf(act.spot) * 3.4
func _pose(x: Fighter, to: PackedFloat32Array, dt: float) -> void: x.clock += dt; x.t += dt; x.rig.to = to; x.rig.low_ok = true
func _aim(x: Fighter, deg: float, dt: float) -> void: x.yaw = rad_to_deg(lerp_angle(deg_to_rad(x.yaw), deg_to_rad(deg), 1.0 - exp(-12.0 * dt))); x.rotation_degrees = Vector3(0, x.yaw, 0)
func _beat(n: int, at_: float) -> bool: # each thing happens once, on time
	if act.beat == n and pt >= at_: act.beat = n + 1; return true
	return false
func _bang_door(open: bool) -> void:
	snd("burst" if open else "door", 3.8, 3, 1.0, .02)
	for q in 16: puff(TOP + Vector3(randf_range(-.6, .6), randf_range(0, 2.1), .3), Vector3(randf_range(-1.6, 1.6), randf_range(-.4, 1.0), randf_range(.2, 1.4)), randf_range(.10, .24), Color("#c8b28c") if open else Color("#8f8a84"), randf_range(.5, 1.0), .5)
	shake = maxf(shake, .16 if open else .07); glow.light_energy = 2.2 if open else 0.0
func _mom_act(dt: float) -> void:
	var p: Fighter = act.kid; var m: Fighter = act.mom; var skip := false
	if pt > .6: for x in f: if not x.cpu and (Input.is_physical_key_pressed(KEY_ENTER) or Input.is_physical_key_pressed(KEY_SPACE) or x.pad.joy >= 0 and Input.is_joy_button_pressed(x.pad.joy, JOY_BUTTON_A)): skip = true
	if skip and pt < 8.35:
		if act.beat < 8: _set_door(0.0); glow.light_energy = .8; p.visible = true; p.position = TOP + Vector3(-.18, 0, 0); m.visible = true
		act.beat = 99; pt = 8.4; m.position = Vector3(act.spot, 0, 0); m.yaw = 90.0 * m.face; m.rotation_degrees = Vector3(0, m.yaw, 0)
	# ---- him: across the room, up the stairs, gone
	if pt < 2.0:
		var a: Vector3 = act.from; var t1 := clampf(a.distance_to(FOOT) / 6.6, .35, 1.15); var goal := FOOT if pt < t1 else TOP; var k := clampf(pt / t1, 0, 1) if pt < t1 else clampf((pt - t1) / .72, 0, 1); var was := p.position
		p.position = a.lerp(FOOT, k) if pt < t1 else FOOT.lerp(TOP, k); var d := p.position - was; if d.length() > .001: _aim(p, rad_to_deg(atan2(d.x, d.z)) if pt < t1 else 184.0, dt)
		var run: PackedFloat32Array = Rig.take("run", p.clock * 1.75, true).duplicate(); var up: PackedFloat32Array = Moves.pose("PANIC"); for q in range(12, 18): run[q] = up[q]
		run[13] += sin(p.clock * 30.0) * .16; run[16] -= sin(p.clock * 30.0) * .16; _pose(p, run, dt); if pt < t1 + .72 and fmod(pt, .13) < dt: snd("tap", p.position.x, -7, .8 if pt < t1 else 1.2)
		if k >= 1 and goal == TOP: p.visible = false
	elif act.beat <= 7: p.visible = false
	if _beat(0, 1.95): p.visible = false; _set_door(1.0); _bang_door(false)
	# ---- somebody heavy is coming
	for q in 3: if _beat(1 + q, 2.65 + q * .42): snd("stomp", 3.4, -1.0 + q * 2.0, 1.0 - q * .05); shake = maxf(shake, .05 + q * .025); for w in 5: _bit(Vector3(randf_range(2.6, 5.0), 4.1, randf_range(-3.2, -1.5)), Vector3(randf_range(-.2, .2), -randf_range(1.0, 2.6), 0), Vector3.ONE * randf_range(.015, .04), Color("#b9a98c"), .8, 0, false, true)
	if _beat(4, 4.15): _bang_door(true); m.visible = true; m.position = TOP; m.yaw = 0; m.rotation_degrees = Vector3.ZERO; m.rig.snap(Moves.pose("HIPS").duplicate()); m.carry = "taste"; kick = 1.0
	if act.beat >= 5 and pt < 4.5: _set_door(1.0 - clampf((pt - 4.15) / .09, 0, 1))
	if _beat(5, 4.45): fx_word("WHO TOUCHED MY BABY?!", TOP + Vector3(-.22, .22, 1.0), Color("#ff8ac0")); fx[-1][0].pixel_size = .0028; fx[-1][1] = Vector3.ZERO; fx[-1][2] = 1.9
	if act.beat == 6: glow.light_energy = lerpf(glow.light_energy, 1.0, 1 - exp(-3 * dt))
	# ---- down she comes, one step at a time
	var go_ := clampf((pt - 6.15) / 1.35, 0, 1); var walk := clampf((pt - 7.5) / .85, 0, 1)
	if m.visible and act.beat < 90:
		var to: PackedFloat32Array = Moves.pose("BLAME" if pt > 4.75 and pt < 5.9 else "HIPS").duplicate()
		if go_ > 0 and walk < 1:
			var st := go_ * 6.0; var n := int(st); var part := st - n; if n != act.step and go_ < 1: act.step = n; snd("stomp", m.position.x, -1); shake = maxf(shake, .055); m.rig.slap(Vector3(0, -3.0, 0)); m.rig.sqv -= 1.6; fx_dust(m.position, .6)
			if go_ < 1: m.position = TOP.lerp(FOOT, (n + smoothstep(.25, 1.0, part)) / 6.0)
			var side := 18 if n % 2 == 0 else 21; var w := part if go_ < 1 else 0.0; to[side + 1] += sin(w * PI) * .22; to[side + 2] += sin(w * PI) * .16; to[5] += (6.0 if n % 2 == 0 else -6.0) * sin(w * PI); to[8] -= (8.0 if n % 2 == 0 else -8.0) * sin(w * PI)
		if walk > 0:
			var was := m.position; m.position = FOOT.lerp(Vector3(act.spot, 0, 0), smoothstep(0, 1, walk)); var d := m.position - was; to = Moves.own(m.D).duplicate(); m.face = 1; m.vx = 3.4; m.rig.to = to; m.phase = fposmod(m.phase + d.length() / 1.5, 1.0); var s := sin(m.phase * TAU); to[20] += s * .30; to[23] -= s * .30; to[19] += maxf(0, cos(m.phase * TAU)) * .14; to[22] += maxf(0, -cos(m.phase * TAU)) * .14
			var fw := 90.0 if m.foe.position.x > act.spot else -90.0; _aim(m, rad_to_deg(atan2(d.x, d.z)) if walk < .8 and d.length() > .002 else fw, dt)
		_pose(m, to, dt)
	if _beat(6, 6.15): pass
	if _beat(7, 6.9): p.visible = true; p.position = TOP + Vector3(-.18, 0, 0); p.yaw = -14; p.rotation_degrees = Vector3(0, -14, 0); p.rig.snap(Moves.special(p.D, "SCARED").duplicate())
	if _beat(8, 7.35): fx_word("SHE'S GONNA BE SO MAD AT YOU!", TOP + Vector3(-.9, 2.25, .6), Color.WHITE); fx[-1][0].pixel_size = .0034; fx[-1][1] = Vector3.ZERO; fx[-1][2] = 1.7
	for x in [p, m]: if x.visible: x.rig.step(dt); x.rig.soften(dt)
	if pt >= 8.4: _mom_in()
func _mom_in() -> void:
	var i: int = act.i; var p: Fighter = act.kid; var m: Fighter = act.mom; _drop_trail(p); kid[i] = p; f[i] = m; m.foe.foe = m; m.position = Vector3(act.spot, 0, 0); m.face = 1 if m.foe.center() > act.spot else -1; m.yaw = 90.0 * m.face; m.rotation_degrees = Vector3(0, m.yaw, 0); m.vx = 0; m.carry = ""; m.go("stand"); ghost[i] = 100.0; had[i] = 100.0; m.safe = .5
	act = {}; phase = "fight"; pt = 0; live = true; _duck(0.0); snd("bell", 0, -4, 1, 0); say("FIGHT!"); fx_ring(m.position, 1.4); fx_dust(m.position, 1.4); snd("heavy", m.position.x, 0); shake = maxf(shake, .1); glow.light_energy = .8; cx = clampf((f[0].center() + f[1].center()) * .5, -4.6, 4.6)
func _kids(dt: float) -> void: # he watches from the top of the stairs
	for i in 2:
		var p: Fighter = kid[i]; if p == null: continue
		var to: PackedFloat32Array = Moves.special(p.D, "SCARED").duplicate(); var glad: bool = f[i].combo_t < 1.0 and f[i].combo > 0 or f[i].st == "win"
		if glad: var up: PackedFloat32Array = Moves.pose("PANIC"); for q in range(12, 18): to[q] = up[q]
		if glad: to[13] += sin(p.clock * 16.0) * .10; to[16] -= sin(p.clock * 16.0) * .10; to[1] += absf(sin(p.clock * 11.0)) * .06
		_pose(p, to, dt); p.rig.step(dt); p.rig.soften(dt)
## home run, up the stairs, door shut
func _room(by: Fighter, who: Fighter) -> void:
	if phase != "finish": return
	if door == null: return
	var p := who.position; who.rig.limp = false; who.rig.snap(who.want("SPLAT")); who.rig.draw(.016); who.go("flat"); fx_hit(Vector3(p.x, 1.2, .5), 2.3, Color("#ff5fa8")); fx_dust(p, 2.0); freeze(.24); shake = .3; snd("ko", p.x, 2); later(.2, "launch", p.x); _done(by, who, "GROUNDED", Color("#ff8ac0")); big.modulate.a = 0; var i := f.find(by); if kid[i]: kid[i].position.x = TOP.x - .55
	var tw := create_tween(); tw.tween_interval(.24); tw.tween_method(func(v: float): who.position = p.lerp(TOP + Vector3(.05, .9, 0), v) + Vector3(0, sin(v * PI) * 1.5, 0); who.rotation_degrees = Vector3(v * 700.0, v * 1100.0, v * 900.0); who.rig.scale = Vector3.ONE * lerpf(1.0, .72, v); if randf() < .6: puff(who.position, Vector3.ZERO, .16, Color(.9, .88, .92), .5), 0.0, 1.0, .62).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): who.rig.visible = false; _bang_door(false); _set_door(1.0); shake = .28; fx_hit(TOP + Vector3(0, 1.1, .4), 1.4, Color("#ffcf86")); big.modulate.a = 1.0; fx_word("AND STAY THERE!", by.position + Vector3(0, 2.2, .2), Color("#ff8ac0")))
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

var menu: Menu; var demo := false; var supers := 0; var trip := 0; var blur_k := 1.0; var smart := 1; var haze: ColorRect; var past: SubViewport; var super_t := 9.0
func _physics_process(dt: float) -> void:
	super_t += dt; if menu and menu.open() and not demo: return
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
	if phase == "mom": # only the other one is still on the floor
		_mom_act(dt)
		if phase == "mom": act.mom.foe.tick(dt); return
	_kids(dt)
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
	if trip == 1: var tm := Time.get_ticks_msec() / 1000.0; song.pitch_scale = 1.0 + sin(tm * .7) * .045 + sin(tm * 2.3) * .012; for q in trails: trails[q][4].set_shader_parameter("col", Color.from_hsv(fposmod(tm * .35 + float(q.position.x) * .1, 1.0), .9, 1.0))
	if phase == "mom" and act.size() > 0: # the camera goes to the stairs, waits there, and comes back with her
		var want_p := Vector3(3.0, 2.15, 3.3); var want_l := Vector3(3.40, 2.10, -3.0); if pt > 4.3 and pt < 6.1: want_p = Vector3(3.40, 2.35, 1.05); want_l = Vector3(3.62, 2.72, -3.3)
		elif pt >= 7.5: want_p = Vector3(cx, cy + .22, cz); want_l = Vector3(cx, cy - .06, 0)
		var kc := 1 - exp(-(4.2 if pt < 4.3 or pt > 6.1 else 9.0) * dt); act.cam = (act.cam as Vector3).lerp(want_p, kc); act.look = (act.look as Vector3).lerp(want_l, kc)
	kick *= exp(-5.5 * dt); cam.fov = 34.0 - kick * 4.2 + (sin(Time.get_ticks_msec() * .0011) * 2.6 if trip == 1 else 0.0); bars = move_toward(bars, 1.0 if phase in ["finish", "mom"] else 0.0, dt * 4.0)
	if cam.attributes: (cam.attributes as CameraAttributesPractical).dof_blur_far_distance = cz + (.7 if look == 3 else 1.7)
	var pm := sheet.material as ShaderMaterial; pm.set_shader_parameter("kick", kick); pm.set_shader_parameter("drawn", float(drawn)); pm.set_shader_parameter("low", 1.0 if mode != 1 and phase == "fight" and f[0].hp < 22 else 0.0)
	cam.position = Vector3(cx, cy + .22, cz) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake; cam.look_at(Vector3(cam.position.x, cam.position.y - .28, 0)); cam.rotate_object_local(Vector3(0, 0, 1), tilt * kick * .022 + (sin(Time.get_ticks_msec() * .0008) * .05 if trip == 1 else 0.0))
	if phase == "mom" and act.size() > 0: cam.position = act.cam + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake; cam.look_at(act.look); if cam.attributes: (cam.attributes as CameraAttributesPractical).dof_blur_far_distance = cam.position.distance_to(act.look) + .8 if look == 3 else 30.0
	if args.has("hand"): var hp_ := f[0].rig.at(int(args.hand) if int(args.hand) > 1 else 13) + Vector3(.10, .03, 0); cam.fov = 30; cam.position = hp_ + Vector3(0, .05, 1.3); cam.look_at(hp_)
	if args.has("close"): cam.position = Vector3(cx, 1.05, float(args.close)); cam.look_at(Vector3(cx, .95, 0))
	big.scale = big.scale.lerp(Vector2.ONE, 1 - exp(-14 * dt)); if pt > .8 and phase == "fight" or phase == "finish" and pt > 1.8 or (phase == "ready" and mode == 1 and pt > .3): big.modulate.a = move_toward(big.modulate.a, 0, dt * 4)
	for i in 2: ghost[i] = move_toward(ghost[i], f[i].hp, dt * 45) if f[i].combo_t > .0 and f[1 - i].combo_t > .5 or ghost[i] < f[i].hp else ghost[i]
	_pixel_step(); hud.queue_redraw(); _fx(dt); _rubble(dt); _bones(); _swoosh()
func _input(ev: InputEvent) -> void: # the small buttons on a controller
	if not ev is InputEventJoypadButton or not ev.pressed: return
	match ev.button_index:
		JOY_BUTTON_START:
			if menu: menu.pause()
			else: _cards()
		JOY_BUTTON_BACK: mode = (mode + 1) % 3; wins = [0, 0]; round_n = 1; _round(); _help()
		JOY_BUTTON_RIGHT_STICK: step_pick(0)
		JOY_BUTTON_LEFT_STICK: step_pick(1)
func _unhandled_key_input(ev: InputEvent) -> void:
	if not ev.pressed or ev.echo: return
	match ev.physical_keycode:
		KEY_ESCAPE:
			if menu: menu.pause()
			else: get_tree().quit()
		KEY_V, KEY_F6: next_look()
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
		KEY_F10:
			fxl = (fxl + 1) % 3
			if menu: menu.S.motion = fxl
			move_tag(f[0], "MOTION: " + LOOKS[fxl])
		KEY_F9: in_room = not in_room; _stage()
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
	for q in [[song, "music", -13.0], [hum, "basement", -19.0]]:
		q[0].volume_db = q[2]; q[0].bus = "Music"; add_child(q[0]); var st := _loop(q[1]); if st: q[0].stream = st; q[0].play()
func _loop(n: String) -> AudioStream: # a looping track, ogg or mp3, if there is one
	for e in ["ogg", "mp3"]: var p_ := "res://snd/%s.%s" % [n, e]; if ResourceLoader.exists(p_): var st: AudioStream = load(p_); st.set("loop", true); return st
	return null
func _find(n: String) -> Array: # punch -> punch, punch0, punch1 ... in ogg, wav or mp3
	if not heard.has(n):
		var l := []
		for q in ["", "0", "1", "2", "3", "4", "5"]:
			for e in ["ogg", "wav", "mp3"]: var p_ := "res://snd/%s%s.%s" % [n, q, e]; if ResourceLoader.exists(p_): l.append(load(p_)); break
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
func fx_word(s: String, p: Vector3, c: Color, who := "") -> void:
	if who == "" or not speak(s + who): speak(s)
	var l := Label3D.new(); l.text = s; l.font = load("res://assets/shout.ttf"); l.font_size = 96; l.pixel_size = .0021; l.outline_size = 30; l.modulate = c; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; add_child(l); l.position = p; fx.append([l, Vector3(0, .5, 0), .9, .9, 0.0, Vector3.ONE])
## things that get thrown, badly
var shots := []
var props := {}
func _box(x: float, y: float, z: float) -> BoxMesh: var b := BoxMesh.new(); b.size = Vector3(x, y, z); return b
## the real models, each with its paint, its dents and an ink line
func make(what: String) -> Node3D:
	var n := Node3D.new(); var file: String = {"down": "arrow", "taste": "spoon"}.get(what, what)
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
		elif q.kind == "shoe": # it always finds you
			q.n.position.x += q.dir * 9.6 * dt; q.n.position.y = lerpf(q.n.position.y, clampf(e.rig.at(3).y, .5, 3.0), 1.0 - exp(-7.0 * dt)); q.n.rotation.z -= q.dir * 17.0 * dt
			for w in shots: if w.kind == "wall" and w.by != q.by and absf(w.n.position.x - q.n.position.x) < .4: hit = true; fx_hit(q.n.position, .5, Color("#ffb070"))
			if not hit and absf(q.n.position.x - e.center()) < .46 and absf(q.n.position.y - e.rig.at(3).y) < .8 and e.safe <= 0 and not e.down() and e.st != "daze": hit = true; e.take(q.by, {"sfx": "slipper", "dmg": 11, "push": 5.0, "up": 3.8, "type": "throw", "stun": .5, "stop": .12, "limb": "sky", "shot": true}, q.n.position + Vector3(0, .1, .3))
			if hit: rubble.append([q.n, Vector3(-q.dir * 1.6, 3.4, .8), Vector3(0, 0, q.dir * 15.0), 1.4, 1.5]); shots.erase(q); continue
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
	if what == "slipper": var n := make("slipper"); add_child(n); n.scale = Vector3.ONE * 1.5; n.position = p + Vector3(dir * .15, .05, .1); snd("swing", p.x); shots.append({"kind": "shoe", "n": n, "dir": dir, "by": by, "life": 1.6}); return
	if what == "room": _room(by, by.foe); return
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
var trails := {} # for every fighter: the ribbon, its points [outer, inner, age], and what the blur needs
var fxl := 1 # how it moves: 0 clean, 1 comic ink, 2 all out (F10)
const LOOKS := ["CLEAN", "INKED", "ALL OUT"]
func _swoosh() -> void:
	var dt := get_process_delta_time(); if args.has("fx"): fxl = int(args.fx)
	var blur := PackedVector4Array(); var rads := PackedFloat32Array(); var vs := get_viewport().get_visible_rect().size
	for x in f:
		if not trails.has(x):
			var m := MeshInstance3D.new(); m.mesh = ImmediateMesh.new(); var q := ShaderMaterial.new(); q.shader = load("res://shaders/swoosh.gdshader"); m.material_override = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); trails[x] = [m, [], [], 0.0, q]
			q.set_shader_parameter("col", Color(x.D.color))
		var T: Array = trails[x]; var L: Array = T[1]; var A: Dictionary = Moves.ATK[x.atk] if x.st == "attack" else {}; var still := stop > 0
		T[4].set_shader_parameter("look", fxl)
		if not still: for q in L: q[2] += dt * slow
		var on: bool = A.has("limb") and A.limb in ["lhand", "rhand", "lfoot", "rfoot", "feet", "hands", "hammer", "relbow"] and A.hit[0] < 5 and x.t > A.hit[0] - .15 and x.t < A.hit[1] + .05 and x.rig.visible
		var big_: bool = on and A.dmg >= 11
		if on and not still:
			var t: Vector3 = x.tip(A.limb); var c: Vector3 = x.rig.at(0) if A.limb in ["lfoot", "rfoot", "feet"] else x.rig.at(3); var out := (t - c).normalized() * (.10 if not big_ else .15); t += out
			if L.size() > 0 and L[0][0].distance_to(t) > .95: L.clear()
			if L.size() == 0 or L[0][0].distance_to(t) > .012: 
				var inn_ := t.lerp(c, [.40, .46, .62][fxl] + (.08 if big_ else 0.0)); var w0: float = [.20, .24, .34][fxl] * (1.35 if big_ else 1.0)
				if L.size() > 0: # a straight punch flies along its own arm: give the stroke some width of its own
					var go_: Vector3 = t - (L[0][0] as Vector3); go_.z = 0; var pr := Vector3(-go_.y, go_.x, 0).normalized(); var wd := inn_ - t; var flat := absf(wd.dot(pr))
					if flat < w0: var mid := 1.0 - flat / w0; var sg := signf(wd.dot(pr)) if wd.dot(pr) != 0 else 1.0; inn_ = inn_.lerp(t + pr * sg * w0 * .55, mid); t = t.lerp(t - pr * sg * w0 * .45, mid)
				L.push_front([t, inn_, 0.0])
		var life: float = [.17, .20, .27][fxl]
		while L.size() > 0 and L[-1][2] > life: L.pop_back()
		# the ribbon, rounded off between the points
		var im: ImmediateMesh = T[0].mesh; im.clear_surfaces()
		if L.size() > 2:
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var n := (L.size() - 1) * 4
			for i in n + 1:
				var p := float(i) / 4.0; var a := mini(int(p), L.size() - 2); var w := p - a; var i0 := maxi(a - 1, 0); var i3 := mini(a + 2, L.size() - 1); var o: Vector3 = L[a][0].cubic_interpolate(L[a + 1][0], L[i0][0], L[i3][0], w); var inn: Vector3 = L[a][1].cubic_interpolate(L[a + 1][1], L[i0][1], L[i3][1], w); var u := float(i) / n; inn = inn.lerp(o, pow(u, 1.3) * .92); var ag := lerpf(L[a][2], L[a + 1][2], w) / life
				for k in 2: im.surface_set_uv(Vector2(u, k)); im.surface_set_color(Color(1, 1, 1, 1.0 - ag)); im.surface_add_vertex((o if k == 0 else inn) + Vector3(0, 0, .16))
			im.surface_end()
		# the picture itself smears where something moves fast
		var P: Array = T[2]; var bodyp: Vector3 = x.rig.at(1) if x.rig.visible else Vector3(0, -50, 0); var lp: Vector3 = L[0][0] if L.size() > 0 and L[0][2] < .05 else Vector3.INF
		if not still: P.push_front([bodyp, lp]); if P.size() > 4: P.resize(4)
		for k in 2:
			var v := Vector4.ZERO; var r := 0.0
			if P.size() > 3 and P[0][k] != Vector3.INF and P[3][k] != Vector3.INF and P[0][k].distance_to(P[3][k]) < 1.6:
				var s0 := cam.unproject_position(P[0][k]) / vs; var s1 := cam.unproject_position(P[3][k]) / vs; var d: Vector2 = (s0 - s1) * [[.55, .8], [.40, .55], [.95, 1.35]][fxl][k] * blur_k; var sp: float = d.length()
				if sp > (.022 if k == 0 else .012): v = Vector4(s0.x, s0.y, d.x, d.y); r = (.30 if k == 0 else .115) * smoothstep(.0, .05, sp)
			blur.append(v); rads.append(r)
		# lines in the air behind anybody in a hurry
		if not still and fxl > 0 and absf(x.vx) > 5.6 and x.rig.visible and Engine.get_process_frames() % (3 if fxl == 1 else 2) == 0 and live:
			var y := randf_range(.25, 1.65); _bit(Vector3(x.position.x - signf(x.vx) * randf_range(.3, .7), x.position.y + y, randf_range(-.1, .5)), Vector3(-signf(x.vx) * .8, 0, 0), Vector3(randf_range(.008, .018), randf_range(.35, .95), .008), Color(1.0, .98, .92), .16, 0, true)
	var pm := sheet.material as ShaderMaterial; pm.set_shader_parameter("mb", blur); pm.set_shader_parameter("mr", rads)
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
	help.text = "A D move   W jump   S crouch   F punch   G kick   H block   R special   E grab   C dance   M player cards%s\nTAB  %s     1-5 pick you (F2)     6-0 pick them (F8)     F3 slow motion%s     F4 hit areas     F9 plain grid     V look     ESC menu     F10 motion look     N music     - = volume     F7 the finish     F5 restart     F1 hide this" % ["        P2: arrows   J punch   K kick   L block   I special   U grab" if mode == 2 else "", SIDES[mode], " (on)" if slowmo else ""]
	if Input.get_connected_joypads().size() > 0 or args.has("joy"): help.text = "CONTROLLER   stick or D-pad move   A jump   X punch   B kick   Y special   RB or RT block   LB or LT grab   START menu   BACK %s   STICK CLICKS: change fighters\n" % SIDES[mode] + help.text.get_slice("\n", 1)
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
	if phase == "mom": return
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
		if x.D.has("weak"): # how close he is to getting his mother
			var y3 := y + h + 22 * S; var lb := "MOM IS BUSY" if called[i] else "CALLS TO MOM"; var lz := int(22 * S); var lw := heavy.get_string_size(lb, HORIZONTAL_ALIGNMENT_LEFT, -1, lz).x; var lx := inn + m * (118 if mode != 1 else 20) * S; _say(heavy, Vector2(lx if m > 0 else lx - lw, y3 + 20 * S), lb, lz, Color("#ff9ac8") if not called[i] else Color("#8a8590"))
			if not called[i]: for q in 2: var hp3 := Vector2(lx + m * (lw + (22 + q * 30) * S), y3 + 12 * S); _star(hp3, 13 * S, ink, 8); _star(hp3, 9 * S, Color("#ff5fa8") if x.mom > q else Color("#3a3742"), 8)
		if mode != 1: for q in 2: var p := Vector2(inn + m * (26 + q * 40) * S, y + h + 47 * S); _star(p, 19 * S, ink); _star(p, 13 * S, Color("#ffd23e") if wins[i] > q else Color("#3a3742"))
		if x.combo > 1: var a := clampf((1.1 - x.combo_t) * 4, 0, 1); var big_ := 1.0 + .5 * maxf(0, 1.0 - x.combo_t * 9.0); var z := int(84 * S * big_); var tx := "%d HITS" % x.combo; var tw := loud.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; _say(loud, Vector2(70 * S if i == 0 else W - 70 * S - tw, 400 * S), tx, z, Color(c.lightened(.3), a))
	var tt := "%d" % ceili(time) if mode != 1 else "TRAIN"; var tz := int((74 if mode != 1 else 34) * S); var tw := heavy.get_string_size(tt, HORIZONTAL_ALIGNMENT_LEFT, -1, tz).x; _star(Vector2(W * .5, 68 * S), 74 * S, ink, 12); _star(Vector2(W * .5, 68 * S), 64 * S, Color("#ffb21e") if time > 10 or mode == 1 else Color("#ff3a24"), 12); _say(heavy, Vector2(W * .5 - tw * .5, (95 if mode != 1 else 80) * S), tt, tz, Color.WHITE)
	if phase == "finish" and fin[0] != null and not (fin[0].st == "attack" and fin[0].atk == fin[0].D.finish) and fmod(pt, .5) < .34:
		var pr: String = "PRESS  " + ("Y" if fin[0].pad.joy >= 0 else ["R", "I"][fin[0].pad.side]); var pz := int(46 * S); var pw := heavy.get_string_size(pr, HORIZONTAL_ALIGNMENT_LEFT, -1, pz).x; _say(heavy, Vector2((W - pw) * .5, 1056 * S), pr, pz, Color.WHITE)
	if card > 0:
		hud.draw_rect(Rect2(Vector2.ZERO, hud.size), Color(0, 0, 0, .72)); var file: String = f[card - 1].D.file if f[card - 1].D.file != "mom" else "blackbloc"; var ch := hud.size.y * .93; var cw := ch / 1.4
		for q in 2: hud.draw_texture_rect(_pic("card_%s_%s" % [file, ["front", "back"][q]]), Rect2(W * .5 + (q - 1) * (cw + 16 * S) + 8 * S, hud.size.y * .035, cw, ch), false)
func _star(p: Vector2, rad: float, c: Color, n := 5) -> void:
	var a := PackedVector2Array(); for i in n * 2: var g := i * PI / n - PI * .5; a.append(p + Vector2(cos(g), sin(g)) * rad * (1.0 if i % 2 == 0 else (.5 if n == 5 else .84)))
	hud.draw_colored_polygon(a, c)
func _say(ft: Font, p: Vector2, s: String, z: int, c: Color) -> void: hud.draw_string_outline(ft, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, maxi(6, z / 4), Color(.03, .027, .04, c.a)); hud.draw_string(ft, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
func _txt(p: Vector2, s: String, z: int, c: Color) -> void: hud.draw_string_outline(ThemeDB.fallback_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, 10, Color(0, 0, 0, c.a)); hud.draw_string(ThemeDB.fallback_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)

