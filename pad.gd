class_name Pad
## One person's buttons: a half of the keyboard and, if there is one, a controller.
const KEYS := [{"l": [KEY_A], "r": [KEY_D], "u": [KEY_W], "d": [KEY_S], "p": [KEY_F], "k": [KEY_G], "b": [KEY_H], "s": [KEY_R], "g": [KEY_E]},
	{"l": [KEY_LEFT], "r": [KEY_RIGHT], "u": [KEY_UP], "d": [KEY_DOWN], "p": [KEY_J, KEY_KP_1], "k": [KEY_K, KEY_KP_2], "b": [KEY_L, KEY_KP_3], "s": [KEY_I, KEY_KP_5], "g": [KEY_U, KEY_KP_0]}]
const JOY := {"p": JOY_BUTTON_X, "k": JOY_BUTTON_B, "s": JOY_BUTTON_Y, "b": JOY_BUTTON_RIGHT_SHOULDER, "g": JOY_BUTTON_LEFT_SHOULDER, "u": JOY_BUTTON_A}
var side := 0; var joy := -1; var x := 0.0; var down := false; var block := false; var up := false; var age := {"p": 9.0, "k": 9.0, "s": 9.0, "g": 9.0, "u": 9.0, "ll": 9.0, "rr": 9.0, "dd": 9.0, "b": 9.0}; var was := {}; var tap := {"l": 9.0, "r": 9.0, "d": 9.0}
func _k(n: String) -> bool:
	for c in KEYS[side][n]: if Input.is_physical_key_pressed(c): return true
	return false
func poll(dt: float) -> void:
	var ax := Vector2.ZERO; var j := joy >= 0
	if j:
		ax = Vector2(Input.get_joy_axis(joy, JOY_AXIS_LEFT_X), Input.get_joy_axis(joy, JOY_AXIS_LEFT_Y))
		for q in [[JOY_BUTTON_DPAD_LEFT, Vector2(-1, 0)], [JOY_BUTTON_DPAD_RIGHT, Vector2(1, 0)], [JOY_BUTTON_DPAD_UP, Vector2(0, -1)], [JOY_BUTTON_DPAD_DOWN, Vector2(0, 1)]]: if Input.is_joy_button_pressed(joy, q[0]): ax += q[1]
	var now := {"l": _k("l") or ax.x < -.45, "r": _k("r") or ax.x > .45, "u": _k("u") or ax.y < -.65}
	for n in JOY: now[n] = now.get(n, false) or (_k(n) if n != "u" else false) or (j and Input.is_joy_button_pressed(joy, JOY[n]))
	if j: now.b = now.b or Input.get_joy_axis(joy, JOY_AXIS_TRIGGER_RIGHT) > .4; now.g = now.g or Input.get_joy_axis(joy, JOY_AXIS_TRIGGER_LEFT) > .4
	feed(now, _k("d") or ax.y > .5, dt)
## the computer player comes in here too
func feed(now: Dictionary, dn: bool, dt: float) -> void:
	for n in age: age[n] += dt
	for n in tap: tap[n] += dt
	now.d = dn
	for n in ["p", "k", "s", "g", "u", "b"]: if now.get(n, false) and not was.get(n, false): age[n] = 0
	for n in ["l", "r", "d"]:
		if now.get(n, false) and not was.get(n, false):
			if tap[n] < .24: age[n + n] = 0
			tap[n] = 0
	x = float(now.get("r", false)) - float(now.get("l", false)); down = dn; block = now.get("b", false); up = now.get("u", false); was = now
## pressed a moment ago, and not used yet
func take(n: String, within := .16) -> bool:
	if age[n] > within: return false
	age[n] = 9.0; return true
