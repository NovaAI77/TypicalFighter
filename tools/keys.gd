extends SceneTree
## Presses the real keys for every move and says what came out: godot --headless --fixed-fps 60 -s res://tools/keys.gd
const T := [["jab", 1.2, "F"], ["cross", 1.2, "F . . . . . . . . . F"], ["haymaker", 1.2, "F . . . . . . . . . F . . . . . . . . . . . . . . F"], ["elbow", 1.3, "D DF"], ["backfist", 1.3, "A AF"], ["uppercut", 1.2, "S SF"], ["kick", 1.3, "G"], ["spinkick", 1.2, "G . . . . . . . . . . . . G"], ["boot", 1.3, "D DG"], ["donkey", 1.2, "A AG"], ["sweep", 1.3, "S SG"], ["shoulder", 3.0, "D . D D D D D D DF"], ["slide", 3.0, "D . D D D D D D DG"], ["hipcheck", 1.5, "R"], ["roll", 1.8, "D DR"], ["tornado", 1.4, "A AR"], ["quake", 1.5, "S SR"], ["grab", 1.3, "E"], ["runspecial", 3.0, "D . D D D D D D DR"], ["lock far", 4.0, "D DR"], ["vote far", 4.5, "S SR"], ["sidestep", 1.6, "S . S"], ["airpunch", 2.6, "WD WD WD WD WD D D D D D D D D D DF D D D"], ["airkick", 2.8, "WD WD WD WD WD D D D D D D D D D DG D D D"], ["x", 1.3, "W W W W W W W W W W W W W W W W W W W W F"], ["airkick", 1.6, "W W W W W W W W W W W W W W W W W W W W G"], ["stomp", 1.2, "DW DW DW DW DW DW DW DW DW DW DW DW DW DW SG S"], ["splash", 1.4, "W W W W W W W W W W W W W W W W R"], ["run", 5.0, "D . D D D D D D D D D D D D D D D D D D D D D D D D"], ["double jump", 3.0, "W W W W W W W W W W . . W W W W"]]
var m; var n := 0; var i := 0; var k := -1; var keys := {}; var got := {}; var hp0 := 0.0; var topy := 0.0; var x0 := 0.0; var far := 0.0
func _initialize() -> void: m = load("res://main.tscn").instantiate(); m.pair = int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else 0; root.add_child(m)
func press(s: String) -> void:
	for c in "ADWSFGHRE":
		var on := s.contains(c)
		if on != keys.get(c, false): var e := InputEventKey.new(); e.physical_keycode = OS.find_keycode_from_string(c); e.pressed = on; Input.parse_input_event(e); keys[c] = on
func _process(_d: float) -> bool:
	n += 1; if n < 60: return false
	if k < 0: m._round(); m.phase = "fight"; m.live = true; m.f[0].position.x = -T[i][1] / 2; m.f[1].position.x = T[i][1] / 2; m.f[0].last_move = ""; got = {}; hp0 = 100; topy = 0; x0 = m.f[0].position.x; far = 0
	k += 1; var seq: PackedStringArray = T[i][2].split(" "); press(seq[k] if k < seq.size() else "")
	var a: Fighter = m.f[0]; if a.st == "attack": got[a.atk] = 1
	got["~" + a.st] = 1; hp0 = minf(hp0, m.f[1].hp); topy = maxf(topy, a.position.y); far = maxf(far, a.position.x - x0)
	if k > 110:
		var hit := snappedf(100 - hp0, .1); print(T[i][0].rpad(12), " moves ", got.keys().filter(func(q): return not q.begins_with("~")), "  damage ", hit, "  height ", snappedf(topy, .01), "  went ", snappedf(far, .1), "  ", got.keys().filter(func(q): return q.begins_with("~"))); k = -1; i += 1
	return i >= T.size()
