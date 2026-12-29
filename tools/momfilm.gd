extends SceneTree
## The stairs scene in pictures: godot --fixed-fps 60 -s res://tools/momfilm.gd -- --at=20,60 --out=/tmp/x.png [--pair=0] [--who=1] [--end=1]
var m; var n := 0; var o := {}; var at := []; var shots := []; var t0 := 60
func _initialize() -> void:
	for a in OS.get_cmdline_user_args(): var q := a.trim_prefix("--").split("="); o[q[0]] = q[1] if q.size() > 1 else "1"
	for a in o.at.split(","): at.append(int(a))
	m = load("res://main.tscn").instantiate(); m.mode = 0; m.pair = int(o.get("pair", "0")); m.args = {"do": "1"}; root.add_child(m)
func _process(_d: float) -> bool:
	n += 1; m.help.visible = false; var w := int(o.get("who", "1"))
	if o.has("in") and n == t0 + 2: m.act.beat = 99; m.pt = 8.4; m.act.mom.visible = true; m.act.kid.position = m.TOP; m.act.kid.visible = true
	if n == t0: m.phase = "fight"; m.live = true; m.f[0].cpu = false; m.f[1].cpu = false; m.f[w].mom = 1; m.f[w].owies = 2
	if o.has("end") and n == t0 + 40: m.f[1 - w].dazed(); m.finish(m.f[w], m.f[1 - w])
	if o.has("end") and n == t0 + 90: m.f[w].start("fin_room")
	if o.has("do2") and n == t0 + 40: m.f[1 - w].dummy = true; m.f[w].position.x = -.55 if w == 1 and o.has("near") else m.f[w].position.x; m.f[w].start(o.do2)
	RenderingServer.render_loop_enabled = n < 4 or at.any(func(q): return n - t0 >= q - 1 and n - t0 <= q)
	if n - t0 in at: shots.append(root.get_texture().get_image())
	if n - t0 > at[-1]:
		var c := int(o.get("cols", "3")); var s := Vector2i(shots[0].get_width() / 2, shots[0].get_height() / 2); var im := Image.create(s.x * c, s.y * ceili(shots.size() / float(c)), false, Image.FORMAT_RGB8)
		for i in shots.size(): shots[i].resize(s.x, s.y, Image.INTERPOLATE_LANCZOS); shots[i].convert(Image.FORMAT_RGB8); im.blit_rect(shots[i], Rect2i(Vector2i.ZERO, s), Vector2i(i % c * s.x, i / c * s.y))
		im.save_png(o.out); print("saved ", m.f[0].D.name, " ", m.f[1].D.name, " ", m.phase); quit()
	return false
