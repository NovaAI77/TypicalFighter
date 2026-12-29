extends SceneTree
# fakes a pad: godot -s
var m; var n := 0; var i := 0; var k := -1; var got := {}
var B := [["X", JOY_BUTTON_X], ["A", JOY_BUTTON_A], ["B", JOY_BUTTON_B], ["Y", JOY_BUTTON_Y], ["LB", JOY_BUTTON_LEFT_SHOULDER], ["RB", JOY_BUTTON_RIGHT_SHOULDER], ["DP up", JOY_BUTTON_DPAD_UP], ["DP right", JOY_BUTTON_DPAD_RIGHT], ["START", JOY_BUTTON_START], ["BACK", JOY_BUTTON_BACK]]
func _initialize() -> void: m = load("res://main.tscn").instantiate(); m.args = {"joy": "1"}; root.add_child(m)
func btn(b: int, on: bool) -> void: var e := InputEventJoypadButton.new(); e.device = 0; e.button_index = b; e.pressed = on; e.pressure = 1.0 if on else 0.0; Input.parse_input_event(e)
func axis(a: int, v: float) -> void: var e := InputEventJoypadMotion.new(); e.device = 0; e.axis = a; e.axis_value = v; Input.parse_input_event(e)
var ax := [["stick right", JOY_AXIS_LEFT_X, 1.0], ["stick up", JOY_AXIS_LEFT_Y, -1.0], ["stick down", JOY_AXIS_LEFT_Y, 1.0], ["RT", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["LT", JOY_AXIS_TRIGGER_LEFT, 1.0]]
func _process(_d: float) -> bool:
	n += 1; if n < 120: return false
	var t := B.size() + ax.size()
	if k < 0: m._round(); m.phase = "fight"; m.live = true; got = {}
	m.f[0].pad.joy = 0; k += 1
	if k == 4 and i < B.size(): btn(B[i][1], true)
	if k == 12 and i < B.size(): btn(B[i][1], false)
	if k == 40 and i >= B.size(): axis(ax[i - B.size()][1], 0)
	if k == 4 and i >= B.size(): axis(ax[i - B.size()][1], ax[i - B.size()][2])
	var a = m.f[0]; got[a.st + (":" + a.atk if a.st == "attack" else "") + (" block" if a.pad.block else "") + (" low" if a.pad.down else "") + (" x" if a.pad.x != 0 else "")] = 1
	if k > 60: print(m.mode, " list ", m.card, "  ", (B[i][0] if i < B.size() else ax[i - B.size()][0]).rpad(14), got.keys()); k = -1; i += 1
	return i >= t
