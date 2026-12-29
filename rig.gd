class_name Rig extends Node3D
## One body. It is posed from a short list of numbers (see SLOTS), every number rides on its own spring, and the soft parts hang on more springs.
## flop() lets go of the pose altogether: the body becomes a bag of weights joined by strings until rise_from() takes hold again.
## Facing: +Z is forward, +X is the body's own left. Positions are in metres.

# ------------------------------------------------------------ the numbers of a pose
# hip: where the hips are, in leg lengths from standing. pel, chest, head: turns in degrees (nod forward, turn left, lean). lh, rh: hands from the shoulder, in arm lengths.
# lf, rf: feet from the middle, in leg lengths. fp: toes up or down, left and right. fy: feet turned. el: elbows raised 0..1. fist: 0 open, 1 closed
const SLOTS := {"hip": 0, "pel": 3, "chest": 6, "head": 9, "lh": 12, "rh": 15, "lf": 18, "rf": 21, "fp": 24, "fy": 26, "el": 28, "fist": 30}
const N := 32
# how fast each follows, and how much it overshoots (1 = not at all)
const SPR := {"hip": [30.0, .62], "pel": [27.0, .52], "chest": [25.0, .38], "head": [19.0, .24], "lh": [26.0, .34], "rh": [26.0, .34], "lf": [54.0, 1.0], "rf": [54.0, 1.0], "fp": [46.0, 1.0], "fy": [38.0, 1.0], "el": [28.0, .6], "fist": [36.0, 1.0]}
const J := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]
const PAR := [-1, 0, 1, 2, 3, 4, 3, 6, 7, 8, 3, 10, 11, 12, 0, 14, 15, 16, 0, 18, 19, 20]
const HIPS := 0; const CHEST := 3; const NECK := 4; const HEAD := 5; const LARM := 7; const LHAND := 9; const RARM := 11; const RHAND := 13; const LLEG := 14; const LFOOT := 16; const RLEG := 18; const RFOOT := 20

var sk: Skeleton3D; var mesh: MeshInstance3D; var mat: ShaderMaterial; var ink: ShaderMaterial
var axf: Transform3D; var bone: Array[int] = []; var rest_b: Array[Basis] = []; var rest_p := PackedVector3Array(); var fingers := []
var Q: Array[Quaternion] = []; var P := PackedVector3Array(); var hip := Vector3.ZERO # every joint now: turn from rest, and place
var arm := .5; var leg := .8; var a1 := .25; var a2 := .25; var l1 := .4; var l2 := .4; var stand := 1.0
var v := PackedFloat32Array(); var vel := PackedFloat32Array(); var to := PackedFloat32Array() # the pose now, how fast it changes, and where it is going
var om := PackedFloat32Array(); var ze := PackedFloat32Array()
var hot := [] # the numbers that strike right now: these are exact, the rest of the body stays loose
var clock := 0.0
# nobody holds perfectly still: a slow drift on top of every pose
const DRIFT := {"hip": .012, "pel": 1.6, "chest": 2.4, "head": 3.2, "lh": .045, "rh": .045, "el": .05}
var dr := PackedFloat32Array()
var lens := PackedFloat32Array(); var long := [1.0, 1.0, 1.0, 1.0]; var long_v := [0.0, 0.0, 0.0, 0.0]; var long_to := [1.0, 1.0, 1.0, 1.0] # arms and legs stretch into a blow: left arm, right arm, left leg, right leg
var wrist := [Vector3.ZERO, Vector3.ZERO]; var wrist_v := [Vector3.ZERO, Vector3.ZERO]; var fore := [Quaternion.IDENTITY, Quaternion.IDENTITY]; var sho := [Vector3.ZERO, Vector3.ZERO]; var sho_v := [Vector3.ZERO, Vector3.ZERO]; var mid_q := Quaternion.IDENTITY; var dts := 0.0
var stiff := 1.0 # above 1 while striking, so a punch lands where it is aimed
var tum := Vector3.ZERO # the whole body turned over about the hips, in degrees: flips, rolls, twirls
var low_ok := false # true in the air: feet may be anywhere
var sq := 0.0; var sqv := 0.0 # squash and stretch
static var phys := 0.0 # 0 is the honest game, 1 is a bouncy castle
var limp := false; var from_q: Array[Quaternion] = []; var from_hip := Vector3.ZERO; var from_t := 9.0; var from_len := .5

func setup(who: Dictionary) -> void:
	var m: Node3D = load("res://assets/%s.fbx" % who.file).instantiate(); add_child(m); m.scale = Vector3.ONE * float(who.get("size", 1.0))
	for a in m.find_children("*", "AnimationPlayer", true, false): a.queue_free()
	mesh = m.find_children("*", "MeshInstance3D", true, false)[0]; sk = m.find_children("*", "Skeleton3D", true, false)[0]
	mesh.mesh = load("res://assets/%s_body.res" % who.file); mesh.extra_cull_margin = 3.0
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/fighter.gdshader"); mat.set_shader_parameter("skin", load("res://assets/%s.png" % who.file))
	mat.set_shader_parameter("raven", who.get("raven", 1.0 if who.has("tail") else 0.0)); gown = who.get("gown", []); mat.set_shader_parameter("gown", float(gown.size() > 0))
	if ResourceLoader.exists("res://assets/%s_n.png" % who.file): mat.set_shader_parameter("bumps", load("res://assets/%s_n.png" % who.file)); mat.set_shader_parameter("rm", load("res://assets/%s_rm.png" % who.file)); mat.set_shader_parameter("detail", 1.0)
	var tn: Color = who.get("tint", Color.WHITE); mat.set_shader_parameter("tint", Vector3(tn.r, tn.g, tn.b))
	ink = ShaderMaterial.new(); ink.shader = load("res://shaders/ink.gdshader"); ink.set_shader_parameter("gown", float(gown.size() > 0)); mat.next_pass = ink; mesh.material_override = mat
	axf = Transform3D.IDENTITY; var q: Node = sk
	while q != self: axf = (q as Node3D).transform * axf; q = q.get_parent()
	for n in J:
		var b := sk.find_bone("mixamorig_" + n); if b < 0: b = sk.find_bone("mixamorig:" + n)
		var g := axf * sk.get_bone_global_rest(b); bone.append(b); rest_b.append(g.basis.orthonormalized()); rest_p.append(g.origin); Q.append(Quaternion.IDENTITY)
	P = rest_p.duplicate(); hip = rest_p[0]
	for b in sk.get_bone_count():
		var n := sk.get_bone_name(b)
		if n.contains("HandThumb") and who.file == "vex": thumbs.append([b, 0 if n.contains("Left") else 1, sk.get_bone_rest(b).basis.get_rotation_quaternion()])
		for f in ["Index", "Middle", "Ring", "Pinky"]:
			if n.contains("Hand" + f) and not n.ends_with("4"): fingers.append([b, 0 if n.contains("Left") else 1, sk.get_bone_rest(b).basis.get_rotation_quaternion()])
	a1 = rest_p[7].distance_to(rest_p[8]); a2 = rest_p[8].distance_to(rest_p[9]); arm = a1 + a2; l1 = rest_p[14].distance_to(rest_p[15]); l2 = rest_p[15].distance_to(rest_p[16]); leg = l1 + l2; stand = rest_p[16].y + leg * .985 + rest_p[0].y - rest_p[14].y
	for x in [v, vel, to, om, ze, dr]: x.resize(N)
	lens.resize(22); lens.fill(1.0)
	for k in DRIFT: for i in (2 if k == "el" else 3): dr[SLOTS[k] + i] = DRIFT[k]
	for k in SPR:
		var c: int = 2 if k in ["fp", "fy", "el", "fist"] else 3
		for i in c: om[SLOTS[k] + i] = SPR[k][0]; ze[SLOTS[k] + i] = SPR[k][1]
	soft = who.soft; solid = who.solid; out_k = who.get("elbows", .4); tail = who.get("tail", []); if who.has("head"): rad[6] = who.head[2]; head_up = who.head[1]
	if who.has("gloves"): _gloves(who.gloves)
	_ragdoll_rest()

# ------------------------------------------------------------ gloves
var gloves := []; var thumbs := []
func _gloves(g: Array) -> void:
	var im := Image.create(96, 4, false, Image.FORMAT_RGB8)
	for x in 96: # bands from cuff to knuckles
		var c := Color(g[0]); if x < 25: c = Color(g[1])
		if x in [3, 4, 5, 20, 21, 22]: c = Color(g[2])
		for y in 4: im.set_pixel(x, y, c)
	var gm := ShaderMaterial.new(); gm.shader = mat.shader; gm.set_shader_parameter("skin", ImageTexture.create_from_image(im)); var gi := ShaderMaterial.new(); gi.shader = ink.shader; gi.set_shader_parameter("unit", 1.0); gm.next_pass = gi; glove_mat = gm
	for i in 2:
		var S := "Left" if i == 0 else "Right"; var h := LHAND if i == 0 else RHAND; var at := func(n: String) -> Vector3: var b := sk.find_bone("mixamorig_" + n); return (axf * sk.get_bone_global_rest(b if b >= 0 else sk.find_bone("mixamorig:" + n))).origin
		var y: Vector3 = ((at.call(S + "HandMiddle1") - rest_p[h]) as Vector3).normalized(); var x: Vector3 = at.call(S + "HandThumb2") - at.call(S + "HandPinky1"); x = (x - y * x.dot(y)).normalized()
		var z := x.cross(y) * (1.0 if i == 1 else -1.0); var back: Vector3 = rest_p[h] - rest_p[h]
		# mesh a has its thumb on +X, mesh b on -X, so both stay unmirrored turns
		var first := x.cross(y); var curl: Vector3 = at.call(S + "HandMiddle3") - at.call(S + "HandMiddle1"); curl -= y * curl.dot(y)
		var a_ok := i == 0; var m := MeshInstance3D.new(); m.mesh = load("res://assets/glove_%s.obj" % ("a" if a_ok else "b")); m.material_override = gm; add_child(m)
		var bas := Basis(x, y, x.cross(y)) if a_ok else Basis(-x, y, (-x).cross(y)); gloves.append([m, h, bas.scaled_local(Vector3.ONE * float(g[3]))])
var glove_mat: ShaderMaterial
func _gloves_on() -> void:
	for g in gloves: (g[0] as MeshInstance3D).transform = Transform3D(Basis(Q[g[1]]) * (g[2] as Basis), P[g[1]])

# ------------------------------------------------------------ poses
## the same pose seen in a mirror. Fighters who face left use this, so their chest is always turned to the camera
static func mirror(a: PackedFloat32Array) -> PackedFloat32Array:
	var o := a.duplicate()
	for k in ["pel", "chest", "head"]: o[SLOTS[k] + 1] *= -1; o[SLOTS[k] + 2] *= -1
	o[0] *= -1
	for pair in [[12, 15], [18, 21]]:
		for i in 3: var s := -1.0 if i == 0 else 1.0; o[pair[0] + i] = a[pair[1] + i] * s; o[pair[1] + i] = a[pair[0] + i] * s
	for i in [24, 26, 28, 30]: var s := -1.0 if i == 26 else 1.0; o[i] = a[i + 1] * s; o[i + 1] = a[i] * s
	return o
static func pack(base: PackedFloat32Array, d: Dictionary) -> PackedFloat32Array:
	var o := base.duplicate(); if o.is_empty(): o.resize(N)
	for k in d:
		var x = d[k]; var s: int = SLOTS[k]
		if x is Vector3: o[s] = x.x; o[s + 1] = x.y; o[s + 2] = x.z
		else: o[s] = x.x; o[s + 1] = x.y
	return o
func snap(t: PackedFloat32Array) -> void:
	to = t; v = t.duplicate(); vel.fill(0); swing = [0.0, 0.0]; wrist = [Vector3.ZERO, Vector3.ZERO]; wrist_v = [Vector3.ZERO, Vector3.ZERO]; sho = [Vector3.ZERO, Vector3.ZERO]; sho_v = [Vector3.ZERO, Vector3.ZERO]
	for i in 24: solve()
	fore = [Q[8], Q[12]]
func snap_to(t: PackedFloat32Array) -> void: to = t; for i in N: vel[i] += (t[i] - v[i]) * 14.0
func shove(k: String, a: Vector3) -> void: for i in 3: vel[SLOTS[k] + i] += a[i]
## one step: every number is pulled to where it should be. Hips lead, the chest is dragged along, the head and arms come last
func step(dt: float) -> void:
	clock += dt; var was := vel.duplicate()
	for i in N:
		var h: bool = i in hot; var w := om[i] * (stiff if h else lerpf(1.0, stiff, .42)); var z := lerpf(ze[i], .85, clampf((stiff - 1.0) * 1.4, 0, 1)) if h else ze[i]; w = minf(w, 76.0)
		var t := to[i] + dr[i] * (sin(clock * (1.5 + (i % 7) * .31) + i * 2.1) + .5 * sin(clock * (3.7 + (i % 5) * .43) + i))
		vel[i] += (w * w * (t - v[i]) - 2.0 * z * w * vel[i]) * dt
	for i in 3:
		vel[6 + i] -= (vel[3 + i] - was[3 + i]) * .34; vel[9 + i] -= (vel[6 + i] - was[6 + i]) * .30
	for i in N: v[i] += vel[i] * dt
	for i in 4: long_v[i] += ((long_to[i] - long[i]) * 1500.0 - long_v[i] * 40.0) * dt; long[i] = clampf(long[i] + long_v[i] * dt, .9, 1.4 + phys * 1.1)
	for p in [[8, 0], [9, 0], [12, 1], [13, 1], [15, 2], [16, 2], [19, 3], [20, 3]]: lens[p[0]] = long[p[1]]
	from_t += dt; if dance >= 0: dance += dt
	dts = dt; solve(); dts = 0.0
	# arms trail behind the shoulders, then whip through
	for s in 2:
		var p := P[7 + s * 4]; var u: Vector3 = (p - sho[s]) / dt if sho[s] != Vector3.ZERO and p.distance_to(sho[s]) < .3 else Vector3.ZERO; var a := ((u - sho_v[s]) as Vector3).limit_length(4.0); sho[s] = p; sho_v[s] = u; var k := 12 + s * 3; var m := .10 if k in hot else .62
		for i in 3: vel[k + i] -= a[i] / arm * m
	sqv += (-sq * 520.0 - sqv * 19.0) * dt; sq = clampf(sq + sqv * dt, -.16, .16); scale = Vector3(1 - sq * .5, 1 + sq, 1 - sq * .5)
static func _rot(a: Vector3) -> Quaternion: var l := a.length(); return Quaternion(a / l, l) if l > 1e-4 else Quaternion.IDENTITY
## hands are weights on the wrists: they lag, flick and settle
func _wrist(s: int, j: int, hit: bool) -> Quaternion:
	if dts > 0:
		var d: Quaternion = (Q[j] * (fore[s] as Quaternion).inverse()).normalized(); if d.w < 0: d = -d
		var l := Vector3(d.x, d.y, d.z); var ang := 2.0 * atan2(l.length(), d.w); var om3 := l.normalized() * minf(ang, .3) if l.length() > 1e-5 else Vector3.ZERO
		wrist[s] -= om3 * (.12 if hit else .80); wrist_v[s] += (-wrist[s] * 520.0 - wrist_v[s] * 20.0) * dts; wrist[s] = (wrist[s] + wrist_v[s] * dts).limit_length(.85)
	fore[s] = Q[j]; return _rot(wrist[s]) * Q[j]
## the body jerked: loose ends stay behind. a = how the speed just changed, in body space
func inertia(a: Vector3) -> void:
	var h := a.limit_length(9.0) / arm
	for k in [12, 15]: vel[k] -= h.x * .5; vel[k + 1] -= h.y * .55; vel[k + 2] -= h.z * .5
	vel[6] -= h.z * 9.0; vel[9] -= h.z * 16.0 - h.y * 14.0; vel[8] += h.x * 9.0

func _v3(i: int) -> Vector3: return Vector3(v[i], v[i + 1], v[i + 2])
func _turn(i: int) -> Quaternion: return Basis.from_euler(Vector3(deg_to_rad(v[i]), deg_to_rad(v[i + 1]), deg_to_rad(v[i + 2]))).get_rotation_quaternion()
static func frame(y: Vector3, z: Vector3) -> Basis:
	y = y.normalized(); z = z - y * z.dot(y)
	if z.length() < 1e-5: z = y.cross(Vector3.RIGHT) if absf(y.x) < .9 else y.cross(Vector3.UP)
	z = z.normalized(); return Basis(y.cross(z), y, z)
func _seg(a: int, b: int, pole: Vector3) -> Basis: return frame(rest_p[b] - rest_p[a], pole)
## turn so that a bone resting along a..b points along dir, with its bend toward pole
func _aim(a: int, b: int, rest_pole: Vector3, dir: Vector3, pole: Vector3) -> Quaternion: return (frame(dir, pole) * _seg(a, b, rest_pole).inverse()).get_rotation_quaternion()

func solve() -> void:
	if limp: return
	if dance >= 0: _dance(); _settle(); return
	hip = Vector3(v[0] * leg, stand + v[1] * leg, v[2] * leg); var pel := _turn(3); var ch := _turn(6); var hd := _turn(9)
	Q[0] = pel; mid_q = mid_q.slerp(pel.slerp(ch, .5), 1 - exp(-16.0 * dts)) if dts > 0 else pel.slerp(ch, .5) # the waist bends, it doesn't just turn
	Q[1] = pel.slerp(mid_q, .75); Q[2] = mid_q.slerp(ch, .45); Q[3] = ch; Q[4] = ch.slerp(hd, .5); Q[5] = hd
	_fk(0, 6)
	for s in 2:
		var keep := [a1, a2, arm]; a1 *= long[s]; a2 *= long[s]; arm *= long[s]
		var sh := 6 if s == 0 else 10; var sg := 1.0 if s == 0 else -1.0; var h := _v3(12 + s * 3)
		var base := ch * (rest_p[sh + 1] - rest_p[3]) + P[3]; var tgt := base + h * arm
		Q[sh] = (Quaternion((ch * Vector3(sg, 0, 0)).normalized(), ((ch * Vector3(sg, 0, 0)) + h * .34).normalized())) * ch; _fk(sh, sh + 2) # the shoulder reaches along
		var up := clampf(v[28 + s], 0, 1); var pole := ch * Vector3(sg * lerpf(.55, 1.0, up), lerpf(-1.0, .25, up), -.45)
		_arm(s, sh + 1, tgt, pole); Q[sh + 3] = _wrist(s, sh + 2, (12 + s * 3) in hot); _fk(sh + 1, sh + 4); a1 = keep[0]; a2 = keep[1]; arm = keep[2]
	for s in 2:
		var u := 14 + s * 4; var sg := 1.0 if s == 0 else -1.0; _fk(u, u + 1); var f := _v3(18 + s * 3); var fy := deg_to_rad(v[26 + s]); var fp := deg_to_rad(v[24 + s])
		var tgt := Vector3(f.x * leg, rest_p[16].y + f.y * leg, f.z * leg); var out := Basis(Vector3.UP, fy) * Vector3(sg * .12, 0, 1); var lk: float = long[2 + s]; if lk > 1.0: tgt = P[u] + (tgt - P[u]) * lk
		_limb(u, tgt, l1 * lk, l2 * lk, out + pel * Vector3(0, 0, .8), Vector3(0, 0, 1))
		Q[u + 2] = Basis.from_euler(Vector3(-fp, fy, 0)).get_rotation_quaternion(); Q[u + 3] = Q[u + 2]; _fk(u, u + 4)
		var hi := smoothstep(.07, .22, f.y) # off the floor an ankle only turns so far from the shin
		if hi > 0:
			var e := Basis(Q[u + 1].inverse() * Q[u + 2]).get_euler(); var lim := Basis.from_euler(Vector3(clampf(e.x, -.30, .72), clampf(e.y, -.22, .22), clampf(e.z, -.16, .16))).get_rotation_quaternion()
			Q[u + 2] = Q[u + 2].slerp((Q[u + 1] * lim).normalized(), hi); Q[u + 3] = Q[u + 2]
			_fk(u, u + 4)
		if fp < 0 and hi < 1.0: # heel up: the toes stay flat on the floor, or point when off it
			Q[u + 3] = Q[u + 2].slerp(Basis(Vector3.UP, fy).get_rotation_quaternion(), smoothstep(.22, .06, f.y) * .9)
	if tum.length_squared() > .5:
		var R := Basis.from_euler(tum * PI / 180.0).get_rotation_quaternion(); var c := hip
		for i in 22: Q[i] = R * Q[i]; P[i] = c + R * (P[i] - c)
		if not low_ok: # rolling on the ground: the lowest part touches it
			var under := 9.0
			for q in [[5, .30], [3, .24], [0, .27], [9, .07], [13, .07], [16, .11], [20, .11]]: under = minf(under, P[q[0]].y - q[1])
			hip.y -= under; for i in 22: P[i].y -= under
	_settle()
func _settle() -> void:
	if from_t < from_len: # getting hold of itself after lying about
		var k := smoothstep(0, 1, from_t / from_len)
		for i in 22: Q[i] = from_q[i].slerp(Q[i], k)
		hip = from_hip.lerp(hip, k); _fk(0, 22); var low := 0.0
		for u in [7, 11]: # getting up, too, the arms stay outside
			var el := P[u + 1]; var ha := P[u + 2]
			for n in 3: el += _out(el, .07); ha += _out(ha, .07); var o := _out((el + ha) * .5, .07); el += o; ha += o
			_limb(u, ha, a1, a2, el - (P[u] + ha) * .5 + Q[CHEST] * Vector3(0, 0, -.02), Vector3(0, 0, -1)); Q[u + 2] = Q[u + 1]; _fk(u, u + 3)
		for i in [5, 9, 13, 16, 20]: low = maxf(low, (.1 if i != 5 else .22) - P[i].y)
		low = minf(low, .3); hip.y += low; for i in 22: P[i].y += low
func _fk(a: int, b: int) -> void:
	for i in range(a, b): P[i] = hip if i == 0 else P[PAR[i]] + Q[PAR[i]] * ((rest_p[i] - rest_p[PAR[i]]) * lens[i])
func _limb(u: int, tgt: Vector3, x1: float, x2: float, pole: Vector3, rp: Vector3) -> void:
	var d := tgt - P[u]; var L := clampf(d.length(), absf(x1 - x2) + .04, (x1 + x2) * .995); var n := d.normalized() if d.length() > .001 else Vector3.DOWN
	pole = (pole - n * pole.dot(n)); pole = pole.normalized() if pole.length() > .01 else Vector3.FORWARD
	var c := clampf((x1 * x1 + L * L - x2 * x2) / (2 * x1 * L), -1, 1); var mid := n * (x1 * c) + pole * (x1 * sqrt(1 - c * c))
	Q[u] = _aim(u, u + 1, rp, mid, pole); Q[u + 1] = _aim(u + 1, u + 2, rp, n * L - mid, pole)

# ------------------------------------------------------------ recorded fighters (CMU motion capture, turned into our pose numbers by tools/mocap/conv.py)
static var cap: PackedFloat32Array; static var cap_i := {}; static var cap_mean := {}; const CW := 33
static func caps() -> void:
	if cap_i.is_empty(): cap_i = JSON.parse_string(FileAccess.get_file_as_string("res://assets/mocap.json")); cap = FileAccess.get_file_as_bytes("res://assets/mocap.bin").to_float32_array()
static func take(c: String, time: float, loop := false) -> PackedFloat32Array:
	caps(); var m: Dictionary = cap_i[c]; var n := int(m.n); var f := time * 60.0; f = fposmod(f, n) if loop else clampf(f, 0, n - 1.001); var i := int(f); var k := f - i; var a := (int(m.off) + i) * CW; var b := (int(m.off) + (i + 1) % n) * CW; var o := PackedFloat32Array(); o.resize(N)
	for q in N: o[q] = lerpf(cap[a + q], cap[b + q], k)
	return o
## only what moves in a clip, without the stance it was recorded in
static func sway(c: String, time: float) -> PackedFloat32Array:
	caps()
	if not cap_mean.has(c):
		var s := PackedFloat32Array(); s.resize(N); var n := int(cap_i[c].n)
		for f in n: for q in N: s[q] += cap[(int(cap_i[c].off) + f) * CW + q] / n
		cap_mean[c] = s
	var o := take(c, time, true); for q in N: o[q] -= cap_mean[c][q]
	return o

# ------------------------------------------------------------ dancing: a recorded Mixamo clip, bent to fit whoever does it (tools/dance.gd makes the file)
static var clip: PackedFloat32Array; const LB := [7, 8, 11, 12, 14, 15, 18, 19]; const FW := 139 # floats per frame, 30 a second
var dance := -1.0
func _grab() -> void: from_q = Q.duplicate(); from_hip = hip; from_t = 0; from_len = .4
func dance_start() -> void:
	if clip.is_empty(): clip = FileAccess.get_file_as_bytes("res://assets/dance.bin").to_float32_array()
	_grab(); dance = 0.0
func dance_stop() -> void: _grab(); from_len = .25; dance = -1.0
func _dance() -> void:
	var n := clip.size() / FW; var fl := pingpong(dance * 30.0, n - 1.001); var i := int(fl); var k := fl - i; var a := i * FW; var b := mini(i + 1, n - 1) * FW; var q: Array[Quaternion] = []
	for j in 22: q.append(Quaternion(clip[a + j * 4], clip[a + j * 4 + 1], clip[a + j * 4 + 2], clip[a + j * 4 + 3]).slerp(Quaternion(clip[b + j * 4], clip[b + j * 4 + 1], clip[b + j * 4 + 2], clip[b + j * 4 + 3]), k))
	Q = q.duplicate()
	for m in 8:
		var j: int = LB[m]; var o := 88 + m * 6; var d := Vector3(clip[a + o], clip[a + o + 1], clip[a + o + 2]).lerp(Vector3(clip[b + o], clip[b + o + 1], clip[b + o + 2]), k); var p := Vector3(clip[a + o + 3], clip[a + o + 4], clip[a + o + 5]).lerp(Vector3(clip[b + o + 3], clip[b + o + 4], clip[b + o + 5]), k)
		Q[j] = _aim(j, j + 1, Vector3(0, 0, -1 if j < 14 else 1), d, p)
	for j in [9, 13]: Q[j] = q[j] * q[j - 1].inverse() * Q[j - 1] if absf(q[j].dot(q[j - 1])) > .5 else Q[j - 1]
	var h := Vector3(clip[a + 136], clip[a + 137], clip[a + 138]).lerp(Vector3(clip[b + 136], clip[b + 137], clip[b + 138]), k) * leg; hip = Vector3(h.x, stand + h.y, h.z); _fk(0, 22)
	for u in [7, 11]: # big bodies: arms still go round
		var el := P[u + 1]; var ha := P[u + 2]
		for z in 3: el += _out(el, .06); ha += _out(ha, .06)
		_limb(u, ha, a1, a2, el - (P[u] + ha) * .5 + Q[CHEST] * Vector3(0, 0, -.02), Vector3(0, 0, -1)); Q[u + 2] = Q[u + 1]; _fk(u, u + 3)
	var low := minf(P[16].y, P[20].y) - rest_p[16].y; hip.y -= low; for z in 22: P[z].y -= low # one foot is always on the floor

# ------------------------------------------------------------ arms go round the body, not through it
var solid := [] # egg shapes: joint, middle on the resting body, half sizes. The chest, the belly with the hips, and the head
var out_k := .4 # how hard elbows are kept out to the side: only the biggest bodies need it
var swing := [0.0, 0.0] # how far each elbow has moved round, in radians, to stay clear
## how deep a ball of size r at p sits in the body, and the way out (body space)
func _out(p: Vector3, r: float) -> Vector3:
	var o := Vector3.ZERO
	for e in solid:
		var j: int = e[0]; var c: Vector3 = (Q[j].inverse() * (p + o - P[j]) + rest_p[j] - e[1]) / (e[2] + Vector3.ONE * r); var l := c.length()
		if l < 1.0: # straight out along the shape's own slope, preferring sideways and forward to up and down
			if l < .05: c = Vector3(0, 0, .05); l = .05
			var full: Vector3 = c / l * (1.0 - l) * (e[2] + Vector3.ONE * r); o += Q[j] * full
	return o
func _elbow(u: int, tgt: Vector3, pole: Vector3) -> Vector3:
	var d := tgt - P[u]; var L := clampf(d.length(), absf(a1 - a2) + .04, arm * .995); var n := d.normalized(); pole = (pole - n * pole.dot(n)).normalized()
	var c := clampf((a1 * a1 + L * L - a2 * a2) / (2 * a1 * L), -1, 1); return P[u] + n * (a1 * c) + pole * (a1 * sqrt(1 - c * c))
func _deep(u: int, tgt: Vector3, el: Vector3) -> float: return _out(el, .075).length() * 1.3 + _out(el.lerp(tgt, .35), .075).length() + _out(el.lerp(tgt, .7), .065).length() + _out(P[u].lerp(el, .65), .06).length() * .5
func _arm(s: int, u: int, tgt: Vector3, pole: Vector3) -> void:
	for k in 2: tgt += _out(tgt, .075)
	var n := (tgt - P[u]).normalized(); pole = (pole - n * pole.dot(n)); pole = pole.normalized() if pole.length() > .02 else Q[CHEST] * Vector3(0, 0, -1)
	var side := Q[CHEST] * Vector3(1.0 if s == 0 else -1.0, 0, 0) # elbows stay on their own side
	# the elbow feels its way round to where it is free, and eases back when nothing is in the way
	var now: float = swing[s]; var best := now; var low := 1e9
	for g in [0.0, -.09, .09, -.4, .4, -1.0, 1.0]:
		var a := clampf(now + g, -2.6, 2.6); var cost := _deep(u, tgt, _elbow(u, tgt, pole.rotated(n, a))) * 40.0 + absf(a) * .35 + absf(g) * .02 + maxf(0.0, .34 * minf(1.0, out_k) - (_elbow(u, tgt, pole.rotated(n, a)) - P[u]).dot(side) / a1) * out_k
		if cost < low: low = cost; best = a
	swing[s] = move_toward(now, best, .09); pole = pole.rotated(n, swing[s])
	for k in 3: # whatever is still inside pushes the whole forearm out
		var el := _elbow(u, tgt, pole); var o := _out(el.lerp(tgt, .5), .07); var o2 := _out(el, .07); if o2.length() > o.length(): o = o2
		if o.length() < .004: break
		tgt += o * 1.3; tgt = P[u] + (tgt - P[u]).limit_length(arm * .99); tgt += _out(tgt, .07)
	_limb(u, tgt, a1, a2, pole, Vector3(0, 0, -1))
## for the checks: how deep the forearms sit in the body, in metres
func buried() -> float:
	var w := 0.0
	for j in [8, 12]: for k in [0.0, .3, .6, 1.0]: w = maxf(w, _out(P[j].lerp(P[j + 1], k), .0).length())
	return w

## puts the joints onto the real skeleton. Once a drawn frame is enough
func draw(dt: float) -> void:
	var g: Array[Basis] = []
	for i in 22:
		g.append(Basis(Q[i]) * rest_b[i])
		if i == 0: sk.set_bone_pose_rotation(bone[0], (axf.basis.orthonormalized().inverse() * g[0]).get_rotation_quaternion()); sk.set_bone_pose_position(bone[0], axf.affine_inverse() * hip)
		else: sk.set_bone_pose_rotation(bone[i], (g[PAR[i]].inverse() * g[i]).orthonormalized().get_rotation_quaternion())
	for i in [8, 9, 12, 13, 15, 16, 19, 20]: sk.set_bone_pose_position(bone[i], sk.get_bone_rest(bone[i]).origin * lens[i])
	_gloves_on()
	for f in thumbs: sk.set_bone_pose_rotation(f[0], f[2] * Quaternion(Vector3.RIGHT, clampf(v[30 + f[1]], 0, 1) * .55))
	for f in fingers: sk.set_bone_pose_rotation(f[0], f[2] * Quaternion(Vector3.RIGHT, clampf(v[30 + f[1]], 0, 1) * 1.6 + .1))
	var l := mesh.global_transform.basis.inverse(); rip_t = fposmod(rip_t + dt * 27.0, TAU)
	for m in [mat, ink]:
		if tail.size() > 0:
			var ax := l * Vector3(tq.x, tq.y, tq.z); var sn := sqrt(maxf(0, 1 - tq.w * tq.w)); ax = ax.normalized() * sn; m.set_shader_parameter("tail_q", Vector4(ax.x, ax.y, ax.z, tq.w)); m.set_shader_parameter("tail_p", mesh.global_transform.affine_inverse() * ta)
		if gown.size() > 0:
			var ax2 := (l * (global_transform.basis.orthonormalized() * (Q[0] * Vector3.RIGHT))).normalized(); var back := mesh.global_transform.affine_inverse()
			for i in 2: var c2: Vector3 = back * (global_transform * (P[0] + Q[0] * ((gown[i] as Vector3) - rest_p[0]))); var h2: float = -fl[i] * .5; m.set_shader_parameter(["flap_f", "flap_b"][i], Vector4(ax2.x * sin(h2), ax2.y * sin(h2), ax2.z * sin(h2), cos(h2))); m.set_shader_parameter(["flap_fp", "flap_bp"][i], c2)
		for i in 6: m.set_shader_parameter(ZONE[i][0], l * so[i])
		m.set_shader_parameter("ripple", l.x.length() * rip * .014); m.set_shader_parameter("ripple_t", rip_t)
func palm(s: int) -> Vector3: var h := 9 + s * 4; return global_transform.basis.orthonormalized() * (Q[h] * ((rest_p[h] - rest_p[h - 1]).normalized() * .085)) # from the wrist to the middle of the hand
func at(j: int) -> Vector3: return global_transform * P[j]

# ------------------------------------------------------------ soft parts
# what it is, the joint it hangs from, where on the resting body (height and front, in metres), how stiff, how quickly it calms down, how far it may swing
const ZONE := [["s_hair", 5, Vector3(0, 1.38, -.25), 95.0, 3.4, .20], ["s_chest", 3, Vector3(.10, 1.28, .2), 262.0, 4.6, .11], ["s_belly", 1, Vector3(0, 1.0, .2), 190.0, 4.0, .13], ["s_behind", 0, Vector3(.12, .95, -.2), 215.0, 3.9, .12], ["s_chest_r", 3, Vector3(-.10, 1.28, .2), 232.0, 4.7, .11], ["s_behind_r", 0, Vector3(-.12, .95, -.2), 246.0, 4.1, .12]]
const SOFT := [0, 1, 2, 3, 1, 3] # which softness each one uses
var soft := [1.0, 1.0, 1.0, 1.0]; var so := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]; var sv := so.duplicate(); var sa := []; var sav := so.duplicate(); var rip := 0.0; var rip_t := 0.0
func soften(dt: float) -> void:
	var first := sa.is_empty()
	for i in 6:
		var j: int = ZONE[i][1]; var w := global_transform * (P[j] + Q[j] * ((ZONE[i][2] as Vector3) - rest_p[j]))
		if first or w.distance_to(sa[i]) > 1.0:
			if first: sa.append(w)
			sa[i] = w; sav[i] = Vector3.ZERO; continue
		var u: Vector3 = (w - sa[i]) / dt; var kick: Vector3 = u - sav[i]; sa[i] = w; sav[i] = u; if i == 2: rip = maxf(rip, clampf((kick.length() - .7) / 4.0, 0, 1))
		sv[i] += -kick * .62 * (1.0 + phys * 1.8) * soft[SOFT[i]] - (so[i] * ZONE[i][3] + sv[i] * ZONE[i][4]) * dt; so[i] += sv[i] * dt; var far: float = ZONE[i][5] * minf(soft[SOFT[i]], 1.5)
		if so[i].length() > far: so[i] = so[i].normalized() * far; sv[i] *= .7
	if tail.size() > 0: _tail(dt)
	if gown.size() > 0: _gown(dt)
	rip *= exp(-3.2 * dt)
# a long gown: two flaps that hang straight down, lag behind, and are pushed aside by whatever leg is under them
var gown := [] # hinge of the front and of the back panel, on the resting body
var fl := [0.0, 0.0]; var flv := [0.0, 0.0]; var gp := Vector3.INF; var gv := Vector3.ZERO
func _gown(dt: float) -> void:
	var qi := Q[0].inverse(); var down := qi * (global_transform.basis.orthonormalized().inverse() * Vector3.DOWN); var hang := atan2(down.z, -down.y); var at0 := at(0); var u := (at0 - gp) / dt if gp != Vector3.INF and gp.distance_to(at0) < .6 else Vector3.ZERO; var push := qi * (global_transform.basis.orthonormalized().inverse() * (u - gv).limit_length(3.0)); gp = at0; gv = u
	var lim := [-9.0, 9.0]
	for j in [15, 16, 19, 20]: # knees and ankles, seen from the hinge
		for k in ([1.0] if j in [16, 20] else [.55, 1.0]):
			var p := P[j - 1].lerp(P[j], k); var d := qi * (p - P[0]) + rest_p[0]
			for i in 2:
				var h: Vector3 = d - gown[i]; var a := atan2(h.z, -h.y); var room := .10 / maxf(.15, Vector2(h.y, h.z).length())
				if h.y > .25 and absf(a) > 2.0: continue
				if i == 0: lim[0] = maxf(lim[0], a + room)
				else: lim[1] = minf(lim[1], a - room)
	lim[0] = minf(lim[0], .55); lim[1] = maxf(lim[1], -.55) # a leg that goes higher comes out through the slit
	for i in 2:
		flv[i] += (wrapf(hang - fl[i], -PI, PI) * 75.0 - flv[i] * 7.0) * dt - push.z * 1.1; fl[i] += flv[i] * dt; var was: float = fl[i]
		fl[i] = maxf(fl[i], lim[0]) if i == 0 else minf(fl[i], lim[1])
		fl[i] = clampf(fl[i], -.25 if i == 0 else -1.5, 1.5 if i == 0 else .25)
		if fl[i] != was: flv[i] *= .4
# a ponytail: a weight on a string, kept off her back
var tail := [] # where it is tied and where it ends, on the resting body
var tp := Vector3.INF; var tpv := Vector3.ZERO; var tq := Quaternion.IDENTITY; var ta := Vector3.ZERO
func _tail(dt: float) -> void:
	var xf := Transform3D(global_transform.basis.orthonormalized(), global_transform.origin); ta = xf * (P[5] + Q[5] * ((tail[0] as Vector3) - rest_p[5])); var still := xf * (P[5] + Q[5] * ((tail[1] as Vector3) - rest_p[5])); var L := ta.distance_to(still)
	if tp == Vector3.INF or tp.distance_to(ta) > L * 2.5: tp = still; tpv = Vector3.ZERO
	var was := tp; tpv += (Vector3(0, -21, 0) + (still - tp) * 26.0) * dt; tpv *= exp(-1.7 * dt); tp += tpv * dt
	tp = ta + (tp - ta).normalized() * L
	var inv := xf.affine_inverse()
	for k in 2:
		for f in [1.0, .6]: # neither the end nor the middle goes through her
			var o := xf.basis * _out(inv * ta.lerp(tp, f), .09); tp += o / f
	if tp.y < .07: tp.y = .07
	tp = ta + (tp - ta).normalized() * L; tpv = ((tp - was) / dt).limit_length(14.0)
	tq = Quaternion((still - ta).normalized(), (tp - ta).normalized())
func slap(p: Vector3) -> void: # a blow sends a wave through everything soft
	for i in 6: sv[i] += p * soft[SOFT[i]] * .35 * (1.0 + phys * 1.8) * (1.0 if i < 4 else .8)
	rip = 1.0

# ------------------------------------------------------------ limp
const PT := [0, 14, 18, 4, 7, 11, 5, 8, 9, 12, 13, 15, 16, 19, 20] # hips, both hip joints, neck, shoulders, head, elbow and hand twice, knee and foot twice
const RAD := [.25, .19, .19, .20, .16, .16, .20, .08, .08, .08, .08, .10, .09, .10, .09]
const HEFT := [3.0, 2.2, 2.2, 2.4, 1.8, 1.8, 1.5, .7, .5, .7, .5, 1.0, .7, 1.0, .7] # what each point weighs
const LIMB := [[4, 7, 8, 7, -1.0], [5, 9, 10, 11, -1.0], [1, 11, 12, 14, 1.0], [2, 13, 14, 18, 1.0]] # points: root, bend, end. The first joint. Which way it bends
var rad := RAD.duplicate(); var x := PackedVector3Array(); var px := PackedVector3Array(); var links := []; var rf_pel: Basis; var rf_ch: Basis; var head_up := .16; var age := 0.0; var slam := 0.0; var bang := 0.0; var gravity := 21.0; var pins := {} # points somebody else is holding
func _ragdoll_rest() -> void:
	rf_pel = _tri(rest_p[0], rest_p[4], rest_p[14], rest_p[18]).inverse(); rf_ch = _tri(rest_p[0], rest_p[4], rest_p[7], rest_p[11]).inverse()
	var r := PackedVector3Array(); for i in PT: r.append(rest_p[i])
	r[6].y += head_up
	for a in 6:
		for b in range(a + 1, 6): links.append([a, b, r[a].distance_to(r[b]), 1.0 if (a < 3) == (b < 3) else .5, false])
	links.append([3, 6, r[3].distance_to(r[6]), 1.0, false])
	for s in [4, 5]: links.append([s, 6, r[s].distance_to(r[6]), .22, false])
	for l in LIMB: links.append([l[0], l[1], r[l[0]].distance_to(r[l[1]]), 1.0, false]); links.append([l[1], l[2], r[l[1]].distance_to(r[l[2]]), 1.0, false])
	for l in [[7, 0, .30], [9, 0, .30], [8, 0, .36], [10, 0, .36], [8, 3, .26], [10, 3, .26], [11, 3, .42], [13, 3, .42], [12, 0, .38], [14, 0, .38], [11, 13, .2], [12, 14, .2]]: links.append([l[0], l[1], l[2], .5, true]) # bellies are in the way
static func _tri(lo: Vector3, hi: Vector3, l: Vector3, r: Vector3) -> Basis: var y := (hi - lo).normalized(); return frame(y, (l - r).cross(y))
## let go. push = speed given to the whole body, spin = tumbling, about the hips
func flop(push: Vector3, spin: Vector3, where := -1, extra := Vector3.ZERO) -> void:
	limp = true; long = [1.0, 1.0, 1.0, 1.0]; long_to = long.duplicate(); long_v = [0.0, 0.0, 0.0, 0.0]; lens.fill(1.0); hot = []; pins = {}; scale = Vector3.ONE; sq = 0; sqv = 0; age = 0; x.clear(); px.clear()
	for i in PT: x.append(at(i))
	x[6] += global_transform.basis * (Q[5] * Vector3(0, head_up, 0))
	for i in x.size(): var u := push + spin.cross(x[i] - x[0]) + (extra if i == where else Vector3.ZERO); px.append(x[i] - u / 120.0)
func flop_step(dt: float, wall: float) -> void:
	age += dt; slam = 0.0; bang = 0.0
	for i in x.size():
		var u := (x[i] - px[i]) * (1.0 - .25 * dt); u.z *= 1.0 - 2.5 * dt; px[i] = x[i]; x[i] += u.limit_length(.2 + phys * .12) + Vector3(0, -gravity * (1.0 - .5 * phys) * dt * dt, -x[i].z * 6.0 * dt * dt)
	var ch := (x[3] - x[0]).normalized(); var fw := ((x[4] - x[5]) + (x[1] - x[2])).cross(ch).normalized()
	for it in 8:
		for l in links:
			var d := x[l[1]] - x[l[0]]; var L := d.length()
			if L < 1e-4 or (l[4] and L > l[2]): continue
			var wa: float = HEFT[l[0]]; var wb: float = HEFT[l[1]]; var c: Vector3 = d * ((L - l[2]) / L * l[3] / (wa + wb)); x[l[0]] += c * wb; x[l[1]] -= c * wa
		if it % 2 == 0:
			for l in LIMB: # knees and elbows only bend one way
				var out: float = (x[l[1]] - (x[l[0]] + x[l[2]]) * .5).dot(fw) * l[4]
				if out < .015: var f: Vector3 = fw * l[4] * (.015 - out) * .35; x[l[1]] += f; x[l[0]] -= f * .5; x[l[2]] -= f * .5
		if it % 3 == 2: # limp arms lie on the belly, not in it
			var inv := global_transform.affine_inverse()
			for l in [LIMB[0], LIMB[1]]:
				for k in [l[1], l[2]]: var o := global_transform.basis * _out(inv * x[k], .07); x[k] += o; px[k] += o * .9
				var o := global_transform.basis * _out(inv * ((x[l[1]] + x[l[2]]) * .5), .07); for k in [l[1], l[2]]: x[k] += o * .7; px[k] += o * .63
		for i in x.size():
			if x[i].y < rad[i]:
				if it == 0:
					var hit := (px[i].y - x[i].y) / dt; slam = maxf(slam, hit)
					var grip := .035 if i < 6 else .06; px[i].x += (x[i].x - px[i].x) * grip; px[i].z += (x[i].z - px[i].z) * .1
					px[i].y = rad[i] - (minf(hit, 11.0) * ((.42 if i < 6 else .22) + phys * .42) * dt if hit > 2.0 else 0.0) # big bodies bounce
				x[i].y = rad[i]
				if it > 0: px[i].y = minf(px[i].y, rad[i])
			if absf(x[i].x) > wall:
				var s := signf(x[i].x); var u := x[i].x - px[i].x; x[i].x = s * wall
				if u * s > 0: bang = maxf(bang, absf(u) / dt); px[i].x = x[i].x + u * (.55 + phys * .50)
		for i in pins: x[i] = x[i].lerp(pins[i], .75)
	for i in x.size(): # nobody leaves the arena
		if absf(x[i].z) > 1.3: x[i].z = signf(x[i].z) * 1.3; px[i].z = x[i].z
		if x[i].y > 6.0: x[i].y = 6.0; px[i].y = maxf(px[i].y, 6.0)
		if absf(x[i].x) > wall + .3: x[i].x = signf(x[i].x) * wall; px[i].x = x[i].x
	_from_points(dt)
func speed() -> float: return ((x[0] - px[0]) + (x[3] - px[3])).length() * 60.0
func _from_points(dt: float) -> void:
	tum = Vector3.ZERO
	var inv := global_transform.affine_inverse(); var p := PackedVector3Array(); for q in x: p.append(inv * q)
	var pel := (_tri(p[0], p[3], p[1], p[2]) * rf_pel).get_rotation_quaternion(); var ch := (_tri(p[0], p[3], p[4], p[5]) * rf_ch).get_rotation_quaternion(); var e := 1 - exp(-dt * (8.0 + age * 90.0)); var o := Q.duplicate()
	o[0] = pel; o[1] = pel.slerp(ch, .3); o[2] = pel.slerp(ch, .65); o[3] = ch; o[6] = ch; o[10] = ch; var up := (p[6] - p[3]).normalized()
	o[5] = Quaternion((ch * Vector3.UP).normalized(), up) * ch; o[4] = ch.slerp(o[5], .5)
	for l in LIMB:
		var j: int = l[3]; var a := p[l[1]] - p[l[0]]; var b := p[l[2]] - p[l[1]]; var rp := Vector3(0, 0, l[4]); var bend := a.normalized() - b.normalized(); var pole := bend + (ch if j < 14 else pel) * rp * .5
		o[j] = _aim(j, j + 1, rp, a, pole); o[j + 1] = _aim(j + 1, j + 2, rp, b, pole); o[j + 2] = o[j + 1]
		if j >= 14: o[j + 3] = o[j + 1]
	for i in 22: Q[i] = Q[i].slerp(o[i], e if not i in [9, 13] else 1 - exp(-dt * 14.0)) # hands flap a little late
	hip = (p[1] + p[2]) * .5 - Q[0] * ((rest_p[14] + rest_p[18]) * .5 - rest_p[0]); _fk(0, 22)
## thrown by somebody: everything gets this speed
func fling(push: Vector3, spin: Vector3) -> void:
	pins = {}; age = 0
	for i in x.size(): px[i] = x[i] - (push + spin.cross(x[i] - x[0])) / 120.0
## stand up from wherever it is lying. Call it after moving this node to its new place
func rise_from(old: Transform3D, pose: PackedFloat32Array, secs: float) -> void:
	var d := global_transform.affine_inverse() * old; var r := d.basis.get_rotation_quaternion(); from_q = []
	for i in 22: from_q.append(r * Q[i])
	from_hip = d * hip; limp = false; tum = Vector3.ZERO; from_t = 0; from_len = secs; snap(pose)
