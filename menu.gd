class_name Menu extends Control
## Title, main menu, fighter select, settings and pause. Drawn by hand, driven by keyboard, mouse or any controller.
var m # the game
var screen := "title"; var sel := 0; var t := 0.0; var from := "main"; var hits := []; var turn := 0; var pickd := [0, 2]; var held := ""; var held_t := 0.0; var stick := ""; var kind := 0; var drag := false; var slide := {}
const RED := Color("#e2231a"); const YEL := Color("#ffd23e"); const INK := Color("#0b090d"); const PAPER := Color("#f3ead8")
const MAIN := [["FIGHT", "You against the computer"], ["2 PLAYERS", "One keyboard, two controllers, or one of each"], ["TRAINING", "Hit someone who won't hit back"], ["SETTINGS", "Physics, looks, sound"], ["QUIT", "Go outside"]]
const PAUSE := [["RESUME", ""], ["YOUR MOVES", ""], ["THEIR MOVES", ""], ["CHANGE FIGHTERS", ""], ["SETTINGS", ""], ["MAIN MENU", ""]]
var S := {"physics": 0, "supers": 1, "look": 0, "motion": 1, "blur": 5, "cpu": 1, "music": 7, "sound": 9, "voices": 10, "help": 0, "full": 0}
const ROWS := [["physics", "PHYSICS", 10], ["supers", "SUPER HITS", ["OFF", "SOMETIMES", "EVERY HIT"]], ["look", "LOOK", ["NORMAL", "COMIC", "ACID", "PIXEL"]], ["motion", "SWOOSHES", ["CLEAN", "INKED", "ALL OUT"]], ["blur", "MOTION BLUR", 10], ["cpu", "COMPUTER", ["EASY", "NORMAL", "HARD"]], ["music", "MUSIC", 10], ["sound", "SOUND", 10], ["voices", "VOICES", 10], ["help", "SHOW CONTROLS", ["OFF", "ON"]], ["full", "FULL SCREEN", ["OFF", "ON"]], ["", "BACK", 0]]
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; var c := ConfigFile.new()
	if c.load("user://settings.cfg") == OK: for k in S: S[k] = int(c.get_value("s", k, S[k]))
	use(false)
func use(keep := true) -> void: # the settings, into the game
	Rig.phys = S.physics / 10.0; m.supers = S.supers; m.fxl = S.motion; m.blur_k = S.blur / 5.0; m.smart = S.cpu; m.help.visible = S.help == 1
	for q in [["Music", S.music / 7.0], ["Fx", S.sound / 9.0], ["Voice", S.voices / 10.0]]: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(q[0]), linear_to_db(maxf(.0001, q[1] * q[1])) - (15.0 if q[0] == "Fx" and m.demo else 0.0))
	m.set_look(S.look)
	var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if keep and fs != (S.full == 1) or not keep and S.full == 1 and not fs: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if S.full == 1 else DisplayServer.WINDOW_MODE_WINDOWED)
	if keep:
		var c := ConfigFile.new()
		for k in S: c.set_value("s", k, S[k])
		c.save("user://settings.cfg")
func open() -> bool: return screen != ""
func go(s: String, at := 0) -> void: screen = s; sel = at; t = 0; m.ui.visible = not m.demo; queue_redraw()
func start_demo() -> void:
	m.demo = true; m.mode = 0; m.card = 0; m.pick = _two(); m._people(); use(false); go("main" if screen != "title" else "title")
func _two() -> Array:
	var a: int = m.CAST.pick_random(); var b: int = m.CAST.pick_random()
	while b == a: b = m.CAST.pick_random()
	return [a, b]
func fight() -> void:
	m.demo = false; m.mode = [0, 2, 1][kind]; m.pick = [pickd[0], pickd[1]]; if pickd[0] == 0 and pickd[1] == 0: m.pick[1] = 1
	screen = ""; m.ui.visible = true; use(false); m.card = 0; m._people(); m._help()
func pause() -> void: if screen == "" and not m.demo: m.snd("page"); go("pause")
# ------------------------------------------------------------ what was pressed
func _process(dt: float) -> void:
	visible = open(); if not visible: return
	t += dt; queue_redraw()
	var ax := Vector2.ZERO
	for j in Input.get_connected_joypads(): ax += Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), Input.get_joy_axis(j, JOY_AXIS_LEFT_Y))
	var s := "" if ax.length() < .55 else ("left" if ax.x < 0 else "right") if absf(ax.x) > absf(ax.y) else ("up" if ax.y < 0 else "down")
	if s != stick:
		stick = s; if s != "": act(s); held = s; held_t = -.35
	elif s != "": held_t += dt; if held_t > .11: held_t = 0; act(s)
func _input(ev: InputEvent) -> void:
	if not open(): return
	if ev is InputEventMouseMotion:
		for h in hits: if (h[0] as Rect2).has_point(ev.position) and h[1] != sel and not drag and screen != "select": sel = h[1]; m.snd("tick", 0, -8)
		if screen == "select": for h in hits: if (h[0] as Rect2).has_point(ev.position) and h[1] != sel: sel = h[1]; m.snd("tick", 0, -8)
		if drag: _slide(ev.position.x)
		return
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if not ev.pressed: drag = false; return
			if screen == "title": act("ok")
			for h in hits:
				if (h[0] as Rect2).has_point(ev.position):
					sel = h[1]
					if screen == "settings" and slide.has(sel) and (slide[sel] as Rect2).grow(16).has_point(ev.position): drag = true; _slide(ev.position.x)
					else: act("ok")
					break
		elif ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed: act("back")
		get_viewport().set_input_as_handled(); return
	var a := ""
	if ev is InputEventKey and ev.pressed:
		a = {KEY_UP: "up", KEY_W: "up", KEY_DOWN: "down", KEY_S: "down", KEY_LEFT: "left", KEY_A: "left", KEY_RIGHT: "right", KEY_D: "right", KEY_ENTER: "ok", KEY_KP_ENTER: "ok", KEY_SPACE: "ok", KEY_F: "ok", KEY_ESCAPE: "back", KEY_BACKSPACE: "back"}.get(ev.physical_keycode, ""); if ev.echo and a in ["ok", "back"]: a = ""
		if ev.physical_keycode == KEY_F11: S.full = 1 - S.full; use()
	elif ev is InputEventJoypadButton and ev.pressed:
		a = {JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_DPAD_DOWN: "down", JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right", JOY_BUTTON_A: "ok", JOY_BUTTON_START: "ok", JOY_BUTTON_B: "back"}.get(ev.button_index, "")
	else: return
	if screen == "title" and a == "": a = "ok"
	if a != "": act(a)
	get_viewport().set_input_as_handled()
func _slide(x: float) -> void:
	var r: Rect2 = slide.get(sel, Rect2()); if r.size.x <= 0: return
	var v := clampi(roundi((x - r.position.x) / r.size.x * 10.0), 0, 10); var k: String = ROWS[sel][0]; if S[k] != v: S[k] = v; use(); m.snd("tick", 0, -4, .8 + v * .05)
func act(a: String) -> void:
	if screen == "title":
		if t > .6 and a in ["ok", "back"]: m.snd("stamp"); go("main")
		return
	var n := _count(); if a == "back": _back(); return
	if screen == "select":
		if a in ["left", "right"]: sel = posmod(sel + (1 if a == "right" else -1), n); m.snd("tick", 0, -4)
		elif a == "ok": _choose()
		return
	if a in ["up", "down"]: sel = posmod(sel + (1 if a == "down" else -1), n); m.snd("tick", 0, -4); return
	if screen == "settings": tweak(a); return
	if a != "ok": return
	m.snd("stamp", 0, -4)
	if screen == "main":
		if sel < 3: kind = sel; turn = 0; go("select", _slot(pickd[0]))
		elif sel == 3: from = "main"; go("settings")
		else: get_tree().quit()
	elif screen == "pause":
		match sel:
			0: screen = ""; visible = false
			1, 2: m.card = sel; screen = "card"; t = 0
			3: turn = 0; go("select", _slot(pickd[0]))
			4: from = "pause"; go("settings")
			5: start_demo(); go("main")
	elif screen == "card": m.card = 0; go("pause", 1)
func _slot(w: int) -> int: return maxi(0, m.CAST.find(w))
func _count() -> int: return {"main": MAIN.size(), "pause": PAUSE.size(), "settings": ROWS.size(), "select": m.CAST.size() + 1}.get(screen, 1)
func _back() -> void:
	m.snd("page")
	match screen:
		"settings": go(from, 3 if from == "main" else 4)
		"select":
			if turn == 1: turn = 0; sel = _slot(pickd[0]); t = 0
			elif m.demo: go("main", kind)
			else: go("pause", 3)
		"pause": screen = ""; visible = false
		"card": m.card = 0; go("pause", 1)
		"main": sel = MAIN.size() - 1
func _choose() -> void:
	var w: int = m.CAST[sel] if sel < m.CAST.size() else m.CAST.pick_random(); pickd[turn] = w; m.snd("heavy", 0, -2); m.speak(Moves.WHO[w].name)
	if turn == 0: turn = 1; sel = _slot(pickd[1]) if pickd[1] != w else posmod(_slot(w) + 1, m.CAST.size()); t = 0
	else: fight()
func tweak(a: String) -> void:
	var r: Array = ROWS[sel]
	if r[0] == "" and a == "ok": _back()
	if r[0] == "" or a == "back": return
	var d := -1 if a == "left" else 1
	if r[2] is Array: S[r[0]] = posmod(S[r[0]] + d, r[2].size())
	elif a != "ok": S[r[0]] = clampi(S[r[0]] + d, 0, 10)
	use(); m.snd("tick" if r[0] != "sound" else "punch", 0, -2)
	if r[0] == "supers" and S.supers > 0: m.snd("thunder", 0, -8)
# ------------------------------------------------------------ and what it looks like
func _txt(f: Font, p: Vector2, s: String, z: float, c: Color, edge := 0.0) -> void:
	if edge > 0: draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(z), int(edge), INK)
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(z), c)
func _slab(r: Rect2, c: Color, lean := 22.0) -> void: draw_colored_polygon(PackedVector2Array([r.position + Vector2(lean, 0), r.position + Vector2(r.size.x + lean, 0), r.end - Vector2(lean, 0) + Vector2(lean * .0, 0), r.position + Vector2(-lean * .0, r.size.y)]), c)
func _wide(f: Font, s: String, z: float) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(z)).x
func _logo(at: Vector2, w: float, k := 1.0, a := 1.0) -> void:
	var tx: Texture2D = m._pic("title"); var sz := Vector2(w, w * tx.get_height() / tx.get_width()) * k; draw_texture_rect(tx, Rect2(at - sz * .5, sz), false, Color(1, 1, 1, a))
func _list(items: Array, x: float, y: float, u: float, z := 74.0) -> void:
	for i in items.size():
		var on := i == sel; var k := clampf((t - i * .045) * 7.0, 0, 1); k = 1.0 - pow(1.0 - k, 3); var o := x - (1.0 - k) * 500 * u + (26 * u if on else 0.0); var w := _wide(m.heavy, items[i][0], z * u) + 90 * u; var r := Rect2(o, y + i * 100 * u, w, 86 * u)
		_slab(Rect2(r.position + Vector2(9, 9) * u, r.size), Color(0, 0, 0, .55), 22 * u); _slab(r.grow(5 * u), INK, 22 * u); _slab(r, YEL if on else Color(.09, .075, .095, .94), 22 * u)
		if on: _slab(Rect2(r.position, Vector2(16 * u, r.size.y)), RED, 22 * u)
		_txt(m.heavy, Vector2(o + 48 * u, r.position.y + 69 * u), items[i][0], z * u, INK if on else PAPER); hits.append([r, i])
		if on and items[i][1] != "": _txt(m.heavy, Vector2(r.end.x + 34 * u, r.position.y + 58 * u), items[i][1], 34 * u, PAPER, 12 * u)
func _draw() -> void:
	hits = []; var W := size.x; var H := size.y; var u := H / 1080.0
	if screen == "" or screen == "card": return
	if screen == "title":
		draw_rect(Rect2(0, 0, W, H), Color(.02, .015, .03, .62)); var a := t - .12; if a <= 0: return
		var k := lerpf(2.8, 1.0, pow(clampf(a / .14, 0, 1), 2)); var j := maxf(0, 1.0 - (a - .14) * 4.0) * 16.0 * u * float(a > .14)
		_logo(Vector2(W * .5, H * .46) + Vector2(randf_range(-j, j), randf_range(-j, j)), minf(1400 * u, W * .9), k * (1.0 + sin(t * 1.6) * .006), clampf(a * 9, 0, 1))
		if t > 1.1 and fmod(t, 1.1) < .75: var s := "PRESS ANYTHING"; _txt(m.heavy, Vector2((W - _wide(m.heavy, s, 48 * u)) * .5, H * .965), s, 48 * u, YEL, 14 * u)
		return
	if screen == "main":
		for q in [[0.0, .30, .93, .84], [.30, .66, .84, 0.0]]: draw_polygon(PackedVector2Array([Vector2(W * q[0], 0), Vector2(W * q[1], 0), Vector2(W * q[1], H), Vector2(W * q[0], H)]), PackedColorArray([Color(.03, .02, .04, q[2]), Color(.03, .02, .04, q[3]), Color(.03, .02, .04, q[3]), Color(.03, .02, .04, q[2])]))
		_logo(Vector2(470 * u, 245 * u), 800 * u, 1.0 + sin(t * 1.4) * .005); _list(MAIN, 92 * u, 520 * u, u)
	elif screen == "pause":
		draw_rect(Rect2(0, 0, W, H), Color(.02, .015, .03, .72)); _txt(m.loud, Vector2(92 * u, 210 * u), "PAUSED", 170 * u, YEL, 44 * u); _list(PAUSE, 92 * u, 330 * u, u)
	elif screen == "select": _draw_select(W, H, u)
	elif screen == "settings": _draw_settings(W, H, u)
	var tip := "ARROWS / STICK  choose     ENTER / A  ok     ESC / B  back"; _txt(m.heavy, Vector2(W - _wide(m.heavy, tip, 26 * u) - 40 * u, H - 28 * u), tip, 26 * u, Color(1, 1, 1, .6), 8 * u)
func _draw_select(W: float, H: float, u: float) -> void:
	draw_rect(Rect2(0, 0, W, H), Color(.03, .02, .045, .90)); var n: int = m.CAST.size() + 1; var c0 := W * .5
	for i in 14: var a := i / 14.0 * TAU + t * .05; draw_colored_polygon(PackedVector2Array([Vector2(c0, H * .4), Vector2(c0, H * .4) + Vector2(cos(a), sin(a)) * W, Vector2(c0, H * .4) + Vector2(cos(a + .22), sin(a + .22)) * W]), Color(RED.r, RED.g, RED.b, .10))
	var who_ := ["PICK YOUR FIGHTER", ["PICK WHO GETS HIT", "PLAYER 2, PICK YOUR FIGHTER", "PICK YOUR PUNCHING BAG"][kind]][turn] as String; if kind == 1 and turn == 0: who_ = "PLAYER 1, PICK YOUR FIGHTER"
	_txt(m.loud, Vector2((W - _wide(m.loud, who_, 84 * u)) * .5, 104 * u), who_, 84 * u, YEL, 26 * u)
	var ch := 640.0 * u; var cw := ch / 1.4
	for side in 2:
		var w := -1; if side < turn: w = pickd[side]
		elif side == turn and sel < m.CAST.size(): w = m.CAST[sel]
		var k := 1.0 if side != turn else 1.0 - pow(1.0 - clampf(t * 5.0, 0, 1), 3); var x := c0 + (-1 if side == 0 else 1) * (cw * .5 + 150 * u) - cw * .5 + (-1 if side == 0 else 1) * (1.0 - k) * 300 * u; var r := Rect2(x, 140 * u, cw, ch)
		if w >= 0:
			draw_texture_rect(m._pic("card_%s_front" % Moves.WHO[w].file), r, false, Color(1, 1, 1, k))
			if side == 1 - turn or true: var q := Rect2(x + (-cw * .74 - 16 * u if side == 0 else cw + 16 * u), 140 * u + ch * .13, cw * .74, ch * .74); if q.position.x > 0 and q.end.x < W: draw_texture_rect(m._pic("card_%s_back" % Moves.WHO[w].file), q, false, Color(1, 1, 1, k * (.95 if side == turn else .5)))
		else: _slab(r, Color(1, 1, 1, .06), 0); _txt(m.loud, r.get_center() + Vector2(-60, 70) * u, "?", 240 * u, Color(1, 1, 1, .55 if side == turn else .18), 0)
	_txt(m.loud, Vector2(c0 - _wide(m.loud, "VS", 150 * u) * .5, 520 * u), "VS", 150 * u, RED, 44 * u)
	var tw := minf(176 * u, (W - 80 * u) / n - 12 * u); var x0 := (W - n * (tw + 14 * u)) * .5
	for i in n:
		var on := i == sel; var r := Rect2(x0 + i * (tw + 14 * u), H - tw - 92 * u - (22 * u if on else 0.0), tw, tw); hits.append([r, i]); var col := Color(Moves.WHO[m.CAST[i]].color) if i < m.CAST.size() else Color("#8a8494")
		draw_rect(r.grow(9 * u), YEL if on else INK); draw_rect(r, col.darkened(.25))
		if i < m.CAST.size(): draw_texture_rect(m._pic("face_" + Moves.WHO[m.CAST[i]].file), r, false, Color.WHITE if on else Color(.72, .70, .74))
		else: _txt(m.loud, r.get_center() + Vector2(-34, 46) * u, "?", 130 * u, PAPER, 22 * u)
		if turn == 1 and i < m.CAST.size() and m.CAST[i] == pickd[0]: _txt(m.heavy, r.position + Vector2(8, 34) * u, "P1", 34 * u, YEL, 12 * u)
	var nm: String = Moves.WHO[m.CAST[sel]].name if sel < m.CAST.size() else "SURPRISE ME"; _txt(m.heavy, Vector2((W - _wide(m.heavy, nm, 40 * u)) * .5, H - 34 * u), nm, 40 * u, PAPER, 12 * u)
func _draw_settings(W: float, H: float, u: float) -> void:
	draw_rect(Rect2(0, 0, W, H), Color(.03, .02, .045, .86)); _txt(m.loud, Vector2(92 * u, 128 * u), "SETTINGS", 118 * u, YEL, 34 * u); slide = {}
	var x := 92 * u; var h := 60 * u; var full := minf(1240 * u, W - 184 * u); var y := 172 * u
	for i in ROWS.size():
		var r: Array = ROWS[i]; var on := i == sel; var b := Rect2(x + (14 * u if on else 0.0), y + i * 65 * u, full if r[0] != "" else 250 * u, h); hits.append([b, i])
		_slab(b.grow(4 * u), INK, 14 * u); _slab(b, YEL if on else Color(.10, .085, .11, .95), 14 * u); var ink := INK if on else PAPER; _txt(m.heavy, b.position + Vector2(38, 46) * u, r[1], 42 * u, ink)
		if r[0] == "": continue
		var v: int = S[r[0]]; var rx := b.position.x + 520 * u
		if r[2] is Array:
			var s: String = r[2][v]; var w := _wide(m.heavy, s, 42 * u); var cx := rx + 330 * u; _txt(m.heavy, Vector2(cx - w * .5, b.position.y + 46 * u), s, 42 * u, RED if on else YEL); _txt(m.heavy, Vector2(rx, b.position.y + 45 * u), "<", 42 * u, ink); _txt(m.heavy, Vector2(rx + 640 * u, b.position.y + 45 * u), ">", 42 * u, ink)
		else:
			var tr := Rect2(rx, b.position.y + 23 * u, 440 * u, 15 * u); slide[i] = tr; draw_rect(tr.grow(3 * u), INK); draw_rect(tr, Color(.34, .30, .34)); draw_rect(Rect2(tr.position, Vector2(tr.size.x * v / 10.0, tr.size.y)), RED); var kx := tr.position.x + tr.size.x * v / 10.0; draw_rect(Rect2(kx - 13 * u, tr.position.y - 14 * u, 26 * u, 43 * u), INK); draw_rect(Rect2(kx - 9 * u, tr.position.y - 10 * u, 18 * u, 35 * u), PAPER)
			var s: String = str(v) if r[0] != "physics" else ["NORMAL", "NORMAL-ISH", "BOUNCY", "BOUNCY", "FLOPPY", "FLOPPY", "WILD", "WILD", "STUPID", "STUPID", "MAD"][v]; _txt(m.heavy, Vector2(rx + 480 * u, b.position.y + 46 * u), s, 40 * u, ink)
