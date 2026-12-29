extends SceneTree
## Pictures for checking: godot -s res://tools/film.gd -- --do=jab --who=0 --gap=.95 --at=2,6,10 --out=/tmp/x.png   (frames of 1/60 s after the move starts), put side by side
var m; var n := 0; var o := {}; var shots := []; var at := []; var t0 := -1; var air := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args(): var q := a.trim_prefix("--").split("="); o[q[0]] = q[1] if q.size() > 1 else "1"
	for a in o.get("at", "10").split(","): at.append(int(a))
	m = load("res://main.tscn").instantiate(); m.mode = 1; m.pair = int(o.get('pair', '0')); m.args = o; m.drawn = o.has('drawn'); root.add_child(m)
func _process(_d: float) -> bool:
	n += 1
	if n > 2: m.big.visible = o.has("big"); m.help.visible = o.has("list"); m.card = int(o.get("card", "0")); if o.has("bones"): m.show_bones = true
	if n == 40 and o.has('drawn'): m.drawn = true; m._look()
	if n == 50:
		var i := int(o.get("who", "0")); var a: Fighter = m.f[i]; var g := float(o.get("gap", "1.15")); m.f[0].position.x = -g / 2; m.f[1].position.x = g / 2
		if o.has("block"): a.foe.dummy = true
	if n == 60:
		t0 = n; var a: Fighter = m.f[int(o.get("who", "0"))]; var d: String = o.do
		if d == "walk" or d == "back": Input.action_release("ui_accept"); a.dummy = true
		elif d == "jumpkick": a.vy = 5.5; a.vx = 2 * a.face; a.position.y = .01; a.start("airkick")
		elif d == "fjump": a.vx = 0; a.pad.x = a.face; a._leap(); a.vx = 3.6 * a.face
		elif d == "djump": a._leap(); a.jumps = 1
		elif d.begins_with("air_"): a._leap(); a.vx = 2.2 * a.face; air = d.trim_prefix("air_")
		elif d == "run": a._dash(1)
		elif d == "jump": a.vy = a.D.jump; a.position.y = .01; a.go("air")
		elif d == "win": a.go("win")
		elif Moves.P.has(d): a.rig.snap(a.want(d)); a.go("hold")
		elif d == "intro": m.args = {}; m._round()
		elif d == "unmask": m.live = true; a.dummy = true; a.foe.dummy = true; a.foe.start("cross")
		elif d == "flee": m.live = true; m.f[1].dummy = true; a.owies = 2; a.dummy = true
		elif d == "finish": m.f[1].dazed(); m.finish(a, m.f[1])
		elif d != "idle": a.start(d)
	RenderingServer.render_loop_enabled = n < 4 or (t0 > 0 and range(n - t0, n - t0 + 4).any(func(q): return q in at)) # needs --fixed-fps
	if t0 > 0:
		if air != "" and n - t0 == 14: m.f[int(o.get('who', '0'))].start(air)
		if o.do == "finish" and n - t0 == 70: m.f[0].start(m.f[0].D.moves.s)
		if o.do == 'run': m.f[int(o.get('who', '0'))].pad.x = m.f[int(o.get('who', '0'))].face
		if o.do in ["walk", "back"]: var a: Fighter = m.f[int(o.get("who", "0"))]; a.vx = a.face * (2.4 if o.do == "walk" else -2.0); a.rig.to = a.want("STAND"); a.st = "walktest"; a._shuffle(1.0 / 60)
		if o.get("then", "") != "" and n - t0 == int(o.get("then_at", "14")): m.f[int(o.get("who", "0"))].start(o.then)
		if (n - t0) in at: shots.append(root.get_texture().get_image())
		if n - t0 > at[-1]:
			var w: int = shots[0].get_width(); var h: int = shots[0].get_height(); var cut := Rect2i(0, 0, w, h) if o.has('full') else Rect2i(int(w * .2), int(h * .16), int(w * .6), int(h * .80)); var c := int(o.get("cols", "4")); var rows := ceili(shots.size() / float(c)); var im := Image.create(cut.size.x * c, cut.size.y * rows, false, shots[0].get_format())
			for i in shots.size(): im.blit_rect(shots[i], cut, Vector2i(cut.size.x * (i % c), cut.size.y * (i / c)))
			im.save_png(o.get("out", "/tmp/film.png")); return true
	return false
