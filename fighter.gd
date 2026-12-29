class_name Fighter extends Node3D
## One fighter: walking, jumping, striking, being hit, going limp and getting up.
const GRAV := 25.0; static var WALL := 4.5
var G; var D: Dictionary; var rig := Rig.new(); var pad := Pad.new(); var foe: Fighter; var cpu := false; var dummy := false
var face := 1; var yaw := 90.0; var vx := 0.0; var vy := 0.0; var hp := 100.0; var st := "stand"; var t := 0.0; var atk := ""; var struck := false; var gone := 0; var key := -1; var stun := 0.0; var hurt := "HI"; var phase := 0.0; var wait := 0.0; var flash := 0.0; var combo := 0; var combo_t := 0.0; var ground_t := 0.0; var juggle := 0; var safe := 0.0; var clock := 0.0; var dash := 0.0; var last := Vector3.ZERO; var spun := false
var jumps := 0; var flip := Vector3.ZERO; var flip_t := 9.0; var held_t := 0.0; var toss := 1; var tum_to := Vector3.ZERO; var again := 0; var dropped := false; var hopped := false; var shake_t := 0.0; var last_move := ""
var said := 0; var waves := 0; var held := {}; var oops := {}; var cry_t := 0.0; var think := 0.0; var plan := {}

func setup(g, who: int, side: int) -> void: G = g; D = Moves.WHO[who]; add_child(rig); rig.setup(D); reset(side)
func reset(side: int) -> void:
	position = Vector3(-1.5 if side == 0 else 1.5, 0, 0); face = 1 if side == 0 else -1; yaw = 90.0 * face; rotation_degrees = Vector3(0, yaw, 0); bub = 0; vx = 0; vy = 0; hp = 100; st = "stand"; t = 0; atk = ""; wait = 0; stun = 0; combo = 0; safe = 0; gone = 0; juggle = 0; owies = 0; intro = 0; wear(D.has("mask"))
	jumps = 0; flip_t = 9; tum_to = Vector3.ZERO; rig.tum = Vector3.ZERO; rig.pins = {}; rig.scale = Vector3.ONE; rig.dance = -1.0; rig.limp = false; rig.from_t = 9; rig.stiff = 1; rig.sa.clear(); rig.tp = Vector3.INF; rig.snap(want("FOURS" if fours() else "STAND")); last = Vector3.ZERO
func want(n: String) -> PackedFloat32Array: return turned(Moves.own(D) if n == "STAND" else Moves.special(D, n) if D.has("poses") and D.poses.has(n) else Moves.pose(n))
func turned(p: PackedFloat32Array) -> PackedFloat32Array: return p.duplicate() if face > 0 else Rig.mirror(p)
func grounded() -> bool: return position.y <= 0.0
func down() -> bool: return st in ["limp", "rise", "held"]
func center() -> float: return rig.x[0].x if rig.limp else position.x
func go(s: String) -> void:
	if st == "win" and s != "win": rig.dance_stop()
	rig.visible = true; if s != "side": position.z = 0
	st = s; t = 0; rig.stiff = 1.0; rig.hot = []; rig.long_to = [1.0, 1.0, 1.0, 1.0]

func tick(dt: float) -> void:
	bub = maxf(0, bub - dt); t += dt; clock += dt; wait = maxf(0, wait - dt);  combo_t += dt; safe = maxf(0, safe - dt)
	if combo_t > 1.1: combo = 0
	if owies >= 2 and G.live and st == "stand" and grounded(): _flee()
	if G.live and not dummy:
		if cpu: _think(dt)
		else: pad.poll(dt)
	else: pad.feed({}, false, dt)
	if st == "limp": _limp(dt); rig.soften(dt); return
	if st == "flat": return # squashed
	if st == "held": rig.flop_step(dt, WALL + .2); rig.soften(dt); position.x = rig.x[0].x; return
	if st == "attack": t += dt * (float(D.quick) - 1.0)
	var ox := vx; var oy := vy
	match st:
		"stand": _stand(dt)
		"air": _air(dt)
		"attack": _attack(dt)
		"squat":
			rig.to = want("SQUAT"); vx = move_toward(vx, pad.x * D.speed, dt * 30)
			if t > .075: _leap()
		"dash":
			if dash > 0: rig.to = turned(Rig.take("run", clock * 1.28, true)); rig.to[30] = 1; rig.to[31] = 1; rig.to[6] += 10; vx = move_toward(vx, D.run * face, dt * 60)
			else: rig.to = want("BACK"); vx = move_toward(vx, 0, dt * 18)
			if dash < 0: _shuffle(dt)
			if _attacks("r" if dash > 0 else ""): pass
			elif pad.take("u"): go("squat")
			elif dash > 0 and (pad.x * face <= 0 or pad.down or pad.block) and t > .12: go("stand"); vx *= .6
			elif dash < 0 and t > .22: go("stand")
		"hold": _hold(dt)
		"side": # one step out of the line, away from the camera
			var k := clampf(t / .40, 0, 1); position.z = -sin(k * PI) * .85; safe = maxf(safe, .04); vx = face * 1.5; rig.to = want("BACK" if k < .5 else "STAND"); rig.to[8] += 22 * sin(k * PI) * face; rig.to[1] -= .10 * sin(k * PI)
			if k >= 1: go("stand")
		"locked": # frozen solid, exactly as they were
			vx = 0; if t > stun: go("stand" if grounded() else "air")
		"flee": # arms in the air, screaming for his mother
			rig.to = turned(Rig.take("run", clock * 1.75, true)); rig.to[6] -= 12; var wv := sin(clock * 30.0) * .16; var up := turned(Moves.pose("PANIC"))
			for q in range(12, 18): rig.to[q] = up[q]
			rig.to[13] += wv; rig.to[16] -= wv; vx = move_toward(vx, flee_d * 7.4, dt * 60)
			if not yelled: yelled = true; mom = mini(mom + 1, 3); G.fx_word(["MOOOM!", "MOOOOM!", "MOOOOOOM!"][mom - 1], position + Vector3(flee_d * .5, 2.15, .2), Color("#fff27a")); G.fx[-1][0].pixel_size = .0040; G.fx[-1][1] = Vector3(flee_d * 2.2, .4, 0); G.fx[-1][2] = 1.3
			if t > 1.35 or WALL - flee_d * position.x < .12 and t > .5: vx *= .2; go("stand")
		"ears": # hands over the ears, rattling
			vx = 0; rig.to = want("EARS"); var rz := 1.0 - clampf(t / maxf(stun, .1), 0, 1); rig.to[11] += sin(clock * 62.0) * 9.0 * rz; rig.to[8] += sin(clock * 55.0) * 4.0 * rz; rig.to[1] += sin(clock * 70.0) * .02 * rz
			if t > stun: go("stand" if grounded() else "air")
		"daze":
			vx = 0; if t > .3: rig.to = want("HI"); rig.to[3] += 10; rig.to[5] += sin(clock * 2.6) * 14; rig.to[8] += sin(clock * 2.6 + .5) * 14; rig.to[11] += sin(clock * 2.6 + 1.0) * 22; rig.to[6] += 34; rig.to[9] += 40; rig.to[13] -= .7; rig.to[16] -= .7; rig.to[14] -= .4; rig.to[17] -= .3; rig.to[0] += sin(clock * 2.6) * .05
		"throw":
			rig.to = want("HURL" if t < .22 else "STAND"); vx = 0; rig.stiff = 1.6 if t < .2 else 1.0
			if t > .36: go("stand")
		"hurt", "guard":
			rig.to = want(hurt) if st == "hurt" else want("CBLOCK" if pad.down else "BLOCK"); vx = move_toward(vx, 0, dt * 9.0)
			if t > stun: go("stand" if grounded() else "air")
		"rise":
			vx = 0; if t > .45: rig.to = want("STAND")
			if t > .72: safe = .4; juggle = 0; go("stand")
		"win": # everybody dances
			vx = move_toward(vx, 0, dt * 12); if rig.dance < 0: rig.dance_start()
			if G.live and (pad.x != 0 or pad.down or pad.block or pad.age.u < .1 or pad.age.p < .1 or pad.age.k < .1 or pad.age.s < .1 or pad.age.g < .1): go("stand")
	rig.low_ok = position.y > .02
	if not grounded() or vy > 0:
		var g := GRAV * (1.0 - .48 * Rig.phys)
		if vy < 1.0: g *= 1.35 # hangs a moment, then comes down hard
		elif st == "air" and not pad.up and vy > 3.5: g *= 2.0 # let go early for a short hop
		vy -= g * dt; position.y += vy * dt
		if position.y <= 0: _landed()
	ground_t += dt; position.x = clampf(position.x + vx * dt, -WALL, WALL)
	# turn to the rival, passing through facing the camera
	if st in ["stand", "rise", "guard", "win"]: var s := signf(foe.center() - position.x); if s != 0 and absf(foe.center() - position.x) > .12: face = int(s)
	yaw = move_toward(yaw, 90.0 * face if st != "win" else 12.0 * face, dt * (900 if st != "win" else 260)); rotation_degrees.y = yaw
	var dv := Vector3(vx - ox, vy - oy + (GRAV * dt if not grounded() else 0.0), 0); rig.inertia(global_transform.basis.inverse() * dv * .7)
	if st in ["stand", "guard", "air", "dash", "squat"]: rig.to[9] -= rad_to_deg(atan2(foe.rig.at(5).y - rig.at(5).y, maxf(.8, absf(foe.center() - position.x)))) * .65
	# flips and twirls
	if st == "air" and flip_t < 1.0:
		flip_t = minf(1.0, flip_t + dt / .46); rig.tum = flip * smoothstep(0.0, 1.0, flip_t)
	elif not (st == "attack" and Moves.ATK[atk].has("twirl")):
		for a in 3: rig.tum[a] = wrapf(rig.tum[a], -180.0, 180.0)
		rig.tum = rig.tum.lerp(tum_to if st == "attack" else Vector3.ZERO, 1 - exp(-26 * dt))
	rig.step(dt); rig.soften(dt)
func _landed() -> void:
	var hard := -vy; land_k = clampf(hard / 9.0, 0, 1); position.y = 0; vy = 0; ground_t = 0; jumps = 0; flip_t = 9; rig.sqv -= clampf(hard, 0, 14) * .34; rig.rip = 1.0; rig.slap(Vector3(0, -hard * .22, 0))
	if hard > 3: G.fx_dust(position, hard * .10); G.snd("land", position.x, -9.0 + hard * .6, 1.0 / float(D.weight))
	rig.shove("hip", Vector3(0, -hard * .30, 0)); rig.shove("chest", Vector3(hard * 16, 0, 0)); rig.shove("head", Vector3(hard * 26, 0, 0))
	if st == "attack" and Moves.ATK[atk].has("crash"): var n: float = Moves.ATK[atk].crash; if not ouch(n): tumble(face, 1.6, 1.2)
	if st == "limp": return
	if st == "air": go("stand")
	elif st == "attack":
		var A: Dictionary = Moves.ATK[atk]
		if A.has("land"):
			t = maxf(t, A.land); vx *= .25
			if A.has("thump"): G.shake = maxf(G.shake, .07 * A.thump); G.fx_ring(position, 1.3 * A.thump); G.fx_dust(position, 1.4 * A.thump); G.freeze(.05); rig.slap(Vector3(0, -4.5, 0)); rig.sqv -= 3.0
		elif A.has("air"): go("stand")
func _leap() -> void:
	G.snd("jump", position.x, -6); vy = D.jump * (1.0 + .10 * Rig.phys); vx = pad.x * D.speed * 1.12 if absf(vx) < 5 else vx; position.y = .001; go("air"); jumps = 1; G.fx_dust(position, .7); rig.sqv += 3.4; flip_t = 9
	if pad.x * face > 0 and absf(vx) < 5.5: _flip(Vector3(360, 0, 0))
	elif pad.x * face < 0: _flip(Vector3(-360, 0, 0))
func _flip(a: Vector3) -> void: flip = a; flip_t = 0

func _stand(dt: float) -> void:
	if _attacks(): return
	var guard: bool = pad.block; var low: bool = pad.down; var x: float = pad.x
	if pad.take("rr", .2) and not low: _dash(1); return
	if pad.take("ll", .2) and not low: _dash(-1); return
	if pad.take("dd", .16):
		if D.has("weak"): tumble(face, 2.0, 1.6); cry()
		else: go("side"); G.fx_dust(position, .5)
		return
	if pad.take("u"): go("squat"); return
	if low or guard: x = 0
	if intro == 1: x = face * .58
	vx = move_toward(vx, x * D.speed * (1.0 if x * face > 0 else .8), dt * 46)
	rig.to = want("CBLOCK" if guard and low else "BLOCK" if guard else "CROUCH" if low else ("FHOWL" if intro == 2 else "FOURS") if fours() else "STAND")
	if ground_t < .24 and land_k > 0 and not fours(): # knees take the weight, then come back up
		var l8 := want("LAND"); var w8 := land_k * (1.0 - smoothstep(.05, .24, ground_t)); for q in Rig.N: rig.to[q] = lerpf(rig.to[q], l8[q], w8)
	if intro == 2: rig.to[9] += sin(clock * 34.0) * 3.0
	if D.has("weak") and not low and not guard: # shakes, and shrinks away from anyone close
		var fear := smoothstep(2.3, 1.3, absf(foe.center() - position.x)) * (1.0 if not foe.down() else 0.0); var s := want("SCARED")
		for q in Rig.N: rig.to[q] = lerpf(rig.to[q], s[q], fear)
		var j := .35 + fear; rig.to[1] += sin(clock * 47.0) * .012 * j; rig.to[8] += sin(clock * 53.0) * 2.4 * j; rig.to[10] += sin(clock * 61.0) * 3.0 * j; rig.to[13] += sin(clock * 57.0) * .030 * j; rig.to[16] -= sin(clock * 51.0) * .030 * j
	if not low and not guard and ground_t > .1: _idle((.35 if fours() else 1.0) * (1.0 - clampf(absf(vx) / 1.5, 0, 1)))
	_shuffle(dt)
## everybody waits in their own way. k: how much, it fades out while walking. Numbers: see SLOTS in rig.gd
func _idle(k: float) -> void:
	var w := Rig.sway("idle", clock * D.get("tempo", 1.0)); if face < 0: w = Rig.mirror(w)
	var g: float = D.get("lively", 1.0) * k
	for q in 30: rig.to[q] += w[q] * g * (1.25 if q < 12 else 1.0)
	var b := sin(clock * TAU * 1.45 * D.get("tempo", 1.0)); rig.to[1] += b * .022 * k; rig.to[24] -= maxf(0, b) * 7 * k; rig.to[25] -= maxf(0, b) * 12 * k
func _dash(d: int) -> void: dash = d * face; vx = d * D.speed * (1.7 if dash > 0 else 2.1); go("dash"); G.fx_dust(position, .5)
## feet that really step: one stays put while the other swings past
func _shuffle(dt: float) -> void:
	var k := clampf(absf(vx) / 1.2, 0, 1); if k < .02: phase = 0; return
	var s := (lerpf(.20, .38, k) if vx * face > 0 else lerpf(.18, .32, k)) if st != "dash" else .34; if fours(): s = .24
	var ph0 := phase; phase = fposmod(phase + vx * face * dt / (s * 4.0 * rig.leg), 1.0)
	if int(ph0 * 2.0) != int(phase * 2.0) and k > .4: G.snd("tap", position.x, -17.0, .62) # a shoe on concrete
	if not fours(): rig.to[1] -= .055 * k
	var lead := 18 if face > 0 else 21; var back := 21 if face > 0 else 18
	for f in [[lead, phase], [back, fposmod(phase + .5, 1.0)]]:
		var p: float = f[1]; var z := lerpf(s, -s, p * 2) if p < .5 else lerpf(-s, s, smoothstep(0, 1, p * 2 - 1)); rig.to[f[0] + 2] = lerpf(rig.to[f[0] + 2], rig.to[f[0] + 2] * .28 + z, k); rig.to[f[0] + 1] += (sin((p * 2 - 1) * PI) * (.17 if st != "dash" else .34) if p >= .5 else 0.0) * k
	for f in [[24 if face > 0 else 25, phase], [25 if face > 0 else 24, fposmod(phase + .5, 1.0)]]: var p: float = f[1]; if p > .38 and p < .80: rig.to[f[0]] -= sin((p - .38) / .42 * PI) * (38 if st != "dash" else 60) * k # pushes off with the toes
	var w := sin(phase * TAU); var c := cos(phase * TAU); var big := 1.0 if st != "dash" else 1.5; rig.to[5] += w * 8 * k * big; rig.to[8] -= w * 9 * k * big; rig.to[4] += c * 9 * k * big; rig.to[7] -= c * 12 * k * big; rig.to[1] += (absf(w) * .06 - .03) * k * big; rig.to[0] += w * .05 * k; rig.to[11] += w * 5 * k
	var arms := .16 if st != "dash" else .62; rig.to[14] -= c * arms * k; rig.to[17] += c * arms * k; rig.to[13] += absf(c) * arms * .4 * k; rig.to[16] += absf(c) * arms * .4 * k; rig.to[6] += clampf(vx * face, -4, 7) * 1.6
func _air(dt: float) -> void:
	var tuck := flip_t < .82 and flip.x != 0
	if tuck: rig.to = want("TUCK")
	else: # one long movement: reach up, hang, open out, get the legs ready
		var up := want("UP"); var top := want("TOP"); var dn := want("FALL"); var a1 := smoothstep(5.5, .8, vy); var a2 := smoothstep(.4, -5.5, vy); rig.to = up
		for q in Rig.N: rig.to[q] = lerpf(lerpf(up[q], top[q], a1), dn[q], a2)
		var go_ := clampf(vx * face / 4.0, -1, 1); rig.to[3] += go_ * 12.0; rig.to[6] += go_ * 16.0; rig.to[9] -= go_ * 6.0 # leans into it
		var lead := 18 if face > 0 else 21; var back := 21 if face > 0 else 18; var kn := sin(clampf(t / .55, 0, 1) * PI); rig.to[lead + 1] += kn * .26; rig.to[lead + 2] += kn * .16 + go_ * .08; rig.to[back + 2] -= kn * .20 # a knee comes up, the other leg trails
		var nr := smoothstep(.9, .15, position.y) * a2; rig.to[lead + 2] += nr * .10; rig.to[1] -= nr * .06
	if not tuck and vy <= -1.0: # arms go round on the way down
		var a := clock * 12.5; var w8 := smoothstep(-1.0, -5.0, vy); rig.to[13] += sin(a) * .20 * w8; rig.to[14] += cos(a) * .26 * w8; rig.to[16] += sin(a + 1.9) * .20 * w8; rig.to[17] += cos(a + 1.9) * .26 * w8
	vx = move_toward(vx, pad.x * D.speed * 1.15, dt * 9.0)
	var w := "ad" if pad.down else "a"
	for b in ["s", "p", "k"]:
		if pad.age[b] < .16 and (b != "s" or wait <= 0): pad.take(b); start(D.moves.get(w + b, D.moves["a" + b])); return
	if jumps < 2 and t > .12 and pad.take("u"):
		jumps = 2; vy = D.jump * .92; vx = pad.x * D.speed * 1.2; t = 0; rig.sqv += 3.0; G.fx_ring(position, .5); _flip(Vector3(0, -360 * face, 0) if pad.x == 0 else Vector3(360 if pad.x * face > 0 else -360, 0, 0))

func _attacks(pre := "") -> bool:
	if pad.take("g"): start("grab"); return true
	var w := pre if pre != "" else "d" if pad.down else "f" if pad.x * face > 0 else "b" if pad.x * face < 0 else ""
	for b in ["s", "p", "k"]:
		if pad.age[b] < .16 and (b != "s" or wait <= 0): pad.take(b); start(D.moves.get(w + b, D.moves[b])); return true
	return false
func oof(db := -2.0) -> void: # everybody has a voice, of sorts
	var hi := D.has("her"); G.snd("oof_pat" if D.has("weak") else "oof_hi" if hi else "oof_lo", position.x, db, {"bluesky": .80, "maga": .84, "christian": 1.12, "furry": .95, "mom": .86}.get(D.file, 1.0), .09)
var ugh_t := -9.0
func ugh(k: float) -> void: # the wind goes out of them, once per landing
	if clock - ugh_t < .7: return
	ugh_t = clock; G.snd("ugh_pat" if D.has("weak") else "ugh_hi" if D.has("her") else "ugh_lo", position.x, clampf(-3.0 + k * .8, -3, 3), {"bluesky": .84, "maga": .86, "christian": 1.08, "furry": .96, "mom": .88}.get(D.file, 1.0), .07)
func start(a: String) -> void:
	if G.phase == "finish" and G.fin[0] == self and D.has("finish") and a in [D.moves.s, D.moves.fs, D.moves.bs, D.moves.ds, D.moves.get("rs", "")]: a = D.finish
	if a == "airkick" and absf(vx) < 1.2: vx = face * 2.0 # straight up still goes somewhere
	atk = a; said = 0; waves = 0; oops = {}; go("attack"); struck = false; key = -1; gone = 0; spun = false; again = 0; dropped = false; hopped = false; tum_to = Vector3.ZERO; last_move = D.get("names", {}).get(a, Moves.ATK[a].get("name", a.to_upper())); var s := signf(foe.center() - position.x); if s != 0 and grounded(): face = int(s)
	if Moves.ATK[a].has("wait"): wait = Moves.ATK[a].wait
	if Moves.ATK[a].has("hold") and Moves.ATK[a].hold[0] == "gun": G.snd("draw", position.x, 0)
	if Moves.ATK[a].has("name") or D.get("names", {}).has(a): G.move_tag(self, last_move)
func _attack(dt: float) -> void:
	var A: Dictionary = Moves.ATK[atk]; var K := Moves.keys(atk)
	while key + 1 < K.size() and t >= K[key + 1][0]: key += 1; rig.to = turned(K[key][1]); tum_to = K[key][2] * Vector3(1, face, face)
	if A.has("clip"): # a real one, recorded
		var ct: float = A.at + t * A.rate; var last: float = float(Rig.cap_i[A.clip].n) / 60.0 if Rig.cap_i.size() > 0 else 1.0; var p := Rig.take(A.clip, ct); var out := smoothstep(last - .16, last, ct); var st0 := Moves.own(D)
		for q in Rig.N: p[q] = lerpf(p[q], st0[q], out)
		p[30] = 1.0; p[31] = 1.0; rig.to = turned(p)
	if A.hit[0] < 5 and not oops.has("w") and t >= A.hit[0] - .07 and not A.limb in ["noise", "gun", "ground"]: oops.w = 1; G.snd("swing" if A.dmg >= 12 else "whoosh", position.x, -5.0 if A.dmg >= 12 else -8.0)
	var end: float = K[-1][0]; rig.stiff = lerpf(2.9, 1.0, smoothstep(end - .12, end + .06, t))
	if t >= end and A.has("spin") and not spun: # a full turn later it is the same pose again
		spun = true
	while A.has("say") and said < A.say.size() and t >= A.say[said][0]: G.fx_word(A.say[said][1], position + Vector3(0, 2.15, 0), Color.WHITE); said += 1
	while A.has("wave") and waves < A.wave.size() and t >= A.wave[waves]:
		if waves == 0: G.snd({"whistle": "whistle", "mega": "mega"}.get(A.get("hold", [""])[0], "howl"), position.x)
		waves += 1; G.fx_wave(rig.at(5) + Vector3(face * (.80 if A.get("hold", [""])[0] == "mega" else .30), .04, .12), face, Color("#8fd6ff") if A.get("hold", [""])[0] == "mega" else Color("#ffd23e"), 1.0 if A.get("hold", [""])[0] == "mega" else 1.35); G.shake = maxf(G.shake, .025)
	if A.has("prop") and t >= A.prop[0] and not oops.has("p"): oops.p = 1; G.fx_prop(A.prop[1], tip("rhand") if A.prop[1] != "smoke" else position, face, self)
	if A.has("thump") and A.thump is Array and t >= A.thump[0] and not oops.has("t"): oops.t = 1; var h0 := tip("hammer"); G.fx_dust(Vector3(h0.x, 0, .1), A.thump[1]); G.fx_crack(Vector3(h0.x, 0, 0), 1.0); G.fx_rubble(Vector3(h0.x, 0, .1), Color("#6b7486"), 1.0); G.shake = maxf(G.shake, .11)
	if A.has("blink"):
		if t >= A.blink[0] and t < A.blink[1]:
			if rig.visible: G.fx_poof(position)
			rig.visible = false; safe = .08; vx = 0
		elif t >= A.blink[1] and not oops.has("b"): # back again, behind them
			oops.b = 1; rig.visible = true; var c := foe.center(); var side := signf(c - position.x); if side == 0: side = face
			var nx := c + side * .95; if absf(nx) > WALL - .1: nx = c - side * .95
			position.x = nx; face = int(signf(c - nx)); yaw = 90.0 * face; rotation_degrees.y = yaw; key = -1
			while key + 1 < K.size() and t >= K[key + 1][0]: key += 1
			rig.snap(turned(K[key][1])); rig.sa.clear(); rig.tp = Vector3.INF; G.fx_poof(position, -.55)
	if A.has("ouch") and t >= A.ouch[0] and not oops.has("o"): oops.o = 1; if ouch(A.ouch[1]): return
	if A.has("fall") and t >= A.fall[0]: tumble(A.fall[1] * face, A.fall[2], A.fall[3]); return
	if A.has("twirl"): var k := clampf((t - A.twirl[0]) / (A.twirl[1] - A.twirl[0]), 0, 1); rig.tum = (A.twirl[2] as Vector3) * Vector3(1, face, face) * (k if A.twirl[2].length() > 400 else smoothstep(0, 1, k))
	if grounded(): vx = move_toward(vx, 0, dt * 22 * A.get("slip", 1.0))
	if A.has("hop") and not hopped and t >= A.hop[0]: hopped = true; G.snd("jump", position.x, -4); vy = A.hop[1]; position.y = .001; rig.sqv += 3.0; G.fx_dust(position, .8)
	if A.has("drop") and not dropped and t >= A.drop[0] and not grounded(): dropped = true; vy = A.drop[1]
	if A.has("land") and not grounded(): t = minf(t, A.land - .01) # waits in the air until it lands
	if A.has("again") and again < A.again.size() and t >= A.again[again]: again += 1; struck = false
	while gone < A.go.size() and t >= A.go[gone][0]: vx = A.go[gone][1] * face * (1.0 if absf(foe.center() - position.x) > .85 else .35); gone += 1
	if not struck and t >= A.hit[0] and t <= A.hit[1]: _strike(A)
	if struck and A.type == "launch" and grounded() and foe.st == "limp" and pad.take("u"): _unspin(); go("squat"); return # after them!
	if t > A.chain and Moves.CHAIN.has(atk):
		for b in ["p", "k"]:
			if Moves.CHAIN[atk].has(b) and pad.age[b] < .3 and not pad.down: pad.take(b); start(Moves.CHAIN[atk][b]); return
		if pad.age.g < .2: pad.take("g"); start("grab"); return
		if struck and pad.age.s < .2 and wait <= 0: _attacks(); return
		if pad.down and pad.age.p < .3: pad.take("p"); start("uppercut"); return
		if pad.down and pad.age.k < .3: pad.take("k"); start("sweep"); return
	var lb: int = {"lhand": 0, "rhand": 1, "relbow": 1, "lfoot": 2, "rfoot": 3}.get(A.limb, -1)
	if lb >= 0 and face < 0: lb = lb ^ 1
	rig.hot = [range(12, 15), range(15, 18), range(18, 21), range(21, 24)][lb] if lb >= 0 else range(18, 24) if A.limb == "feet" else range(12, 18) if A.limb in ["hands", "grab"] else range(0, 9)
	if lb >= 0 and A.limb != "relbow": rig.long_to[lb] = A.get("long", 1.24) * (1.0 + Rig.phys * .85) if t > A.hit[0] - .05 and t < A.hit[1] and not (struck and t > A.hit[0] + .10) else 1.0
	if t > A.len:
		_unspin(); go("stand" if grounded() else "air")
## he does it to himself
func ouch(n: float) -> bool:
	hp = maxf(0, hp - n); flash = .5; if hp > 0 or not G.live: return false
	tumble(-face, 2.0, 3.0); G.ko(foe, self); return true
func tumble(dir: int, push: float, up: float) -> void:
	_unspin(); go("limp"); rig.flop(Vector3(dir * push, up, randf_range(-.3, .3)), Vector3(0, randf_range(-1, 1), -dir * 4.0), 6, Vector3(dir * 1.5, 0, 0)); atk = ""; vx = 0; vy = 0; position.y = 0
func cry() -> void:
	if D.has("cries") and clock > cry_t: cry_t = clock + 1.6; G.fx_word(D.cries.pick_random(), position + Vector3(0, 2.3, 0), Color.WHITE)
func _unspin() -> void:
	for i in [4, 7, 10, 26, 27]:
		while rig.v[i] < -240: rig.v[i] += 360
		while rig.v[i] > 240: rig.v[i] -= 360
## where the blow is right now
func tip(l: String) -> Vector3:
	match l:
		"lhand", "rhand": var j := Rig.LHAND if (l == "lhand") == (face > 0) else Rig.RHAND; return rig.at(j) + (rig.at(j) - rig.at(j - 1)).normalized() * .09
		"lfoot", "rfoot": var j := Rig.LFOOT if (l == "lfoot") == (face > 0) else Rig.RFOOT; return rig.at(j) + (rig.at(j) - rig.at(j - 1)).normalized() * .05
		"relbow": var j := (Rig.RARM if face > 0 else Rig.LARM) + 1; return rig.at(j)
		"feet": return (rig.at(Rig.LFOOT) + rig.at(Rig.RFOOT)) * .5
		"hands": var a := rig.at(Rig.LHAND); var b := rig.at(Rig.RHAND); return a if (a.x - b.x) * face > 0 else b
		"chest": return rig.at(3) + Vector3(face * .10, 0, 0)
		"hammer": var m := (rig.at(Rig.LHAND) + rig.at(Rig.RHAND)) * .5; return m + (m - rig.at(3)).normalized() * .68
		"body": return (rig.at(0) + rig.at(3)) * .5
		"grab": return (rig.at(Rig.LHAND) + rig.at(Rig.RHAND)) * .5
		"hip": return rig.at(0) + Vector3(face * .12, 0, 0)
	return rig.at(1) + Vector3(face * .12, 0, 0)
## the places that can be hit: joint, thickness, high or low
const BODY := [[5, .20, 2], [4, .19, 2], [3, .27, 1], [1, .29, 1], [0, .28, 1], [15, .15, 0], [19, .15, 0], [16, .11, 0], [20, .11, 0]]
func muzzle() -> Vector3: return rig.at(Rig.RHAND) + rig.palm(1) + Vector3(face * .23, .08, .04)
func _bang(A: Dictionary) -> void: # it goes off whether or not anybody is in the way
	struck = true; var mz := muzzle(); var gap := (foe.center() - position.x) * face; var to := 9.0 - mz.x * face; var hit := gap > .1 and foe.safe <= 0 and not foe.st in ["rise", "held", "daze", "limp", "flat"] and not (foe.grounded() and foe.pad.down) and foe.position.y < .95
	for w in G.shots: if w.kind == "wall" and (w.n.position.x - position.x) * face > 0 and (w.n.position.x - position.x) * face < gap: hit = false; to = absf(w.n.position.x - mz.x); G.fx_hit(Vector3(w.n.position.x - face * .2, mz.y, .4), .6, Color("#ffb070"))
	if hit: to = maxf(.1, absf(foe.center() - mz.x))
	G.fx_shot(mz, face, to); vx -= face * 1.4
	if hit: foe.take(self, A.merged({"shot": true}), Vector3(foe.center() - face * .18, minf(mz.y, foe.rig.at(5).y - .1), .35))
func _strike(A: Dictionary) -> void:
	if A.limb == "gun": _bang(A); return
	if foe.safe > 0 or foe.st == "rise" or foe.st == "held": return
	if A.limb == "noise": # you can't block a noise, only stand further away
		var dd := (foe.center() - position.x) * face; if A.has("both"): dd = absf(dd)
		if dd > 0 and dd < A.reach and not foe.down() and foe.st != "daze" and foe.bub <= 0: struck = true; foe.deaf(self, A)
		return
	if A.limb == "ground":
		if foe.grounded() and foe.st != "limp" and absf(foe.position.x - position.x) < A.reach:
			struck = true
			if A.has("pin") and not foe.pad.block and foe.clock >= foe.cold and foe.hp > A.dmg * D.power and foe.st in ["stand", "hurt", "dash", "attack", "guard", "ears"]: foe.hurt_by(self, A.dmg); foe.lock(A.pin); G.snd("lock", foe.position.x, 2); G.fx_hit(foe.position + Vector3(0, 1.0, .4), .8, Color("#ff5fa8")); G.freeze(A.stop); foe.oof()
			else: foe.take(self, A, Vector3(foe.position.x, .15, .35))
		return
	if A.type == "grab" and (foe.st == "limp" or not foe.grounded()): return
	if foe.st == "limp" and (foe.juggle >= 4 or foe.rig.x[0].y < .5 or foe.hp <= 0): return
	var p := tip(A.limb); var best := 0.0; var where := Vector3.ZERO
	for b in BODY:
		var q := foe.rig.at(b[0]); if b[0] == 5: q.y += .13 if not foe.D.has("head") else foe.D.head[1]
		var d := Vector2(p.x - q.x, p.y - q.y).length(); var deep: float = (b[1] if b[0] != 5 or not foe.D.has("head") else foe.D.head[0]) + A.reach + foe.D.get("easy", 0.0) + (.55 if foe.fours() and foe.grounded() and foe.st in ["stand", "dash"] else 0.0) - d
		if deep > best: best = deep; where = p.lerp(q, .45)
	if best <= 0: return
	struck = true; where.z = .35
	if A.type == "grab" and D.has("weak"): start("w_back"); return
	if A.type == "grab": _seize(); return
	if A.has("luck") and randf() < (float(G.args.luck) if G.args.has("luck") else A.luck): # once in a hundred
		A = {"dmg": 500, "push": 13.0, "up": 8.0, "type": "throw", "stun": 1, "stop": .32, "limb": "rhand"}; G.fx_word("WAIT, WHAT?!", position + Vector3(0, 2.4, 0), Color("#ffd23e"))
	if A.has("sore"): if ouch(A.sore): return
	if A.has("last") and again >= A.again.size(): A = A.duplicate(); A.dmg = A.last; A.type = "throw"; A.push = 7.0; A.up = 4.8; A.stop = .13
	foe.take(self, A, where); if grounded() and not A.has("again"): vx *= .3 # the blow stops her
	if A.has("bounce"): vy = A.bounce; position.y = maxf(position.y, .02); go("air"); jumps = 1; _flip(Vector3(-360, 0, 0)) # springs off them


## grab: over the head, a shake, and away
func _seize() -> void: G.snd("grab", position.x, 0); go("hold"); vx = 0; held_t = 0; toss = 0; foe.go("limp"); foe.rig.flop(Vector3(0, 1.5, 0), Vector3.ZERO); foe.st = "held"; foe.atk = ""; foe.vx = 0; foe.vy = 0; foe.position.y = 0; G.freeze(.05); G.move_tag(self, "GOTCHA!")
func _hold(dt: float) -> void:
	if foe.st != "held": go("stand"); return
	held_t += dt; vx = 0
	if pad.x * face < 0 and held_t < .62: toss = -1
	var r := foe.rig; var up := smoothstep(.0, .30, held_t); rig.stiff = 1.6
	rig.to = want("REACH" if held_t < .10 else "LIFT")
	var mid := (rig.at(Rig.LHAND) + rig.at(Rig.RHAND)) * .5; var wob := Vector3(0, sin(held_t * 34.0) * .05 * up, 0)
	if held_t < .62: # across the hands: hips on one side, shoulders on the other
		var hips := Vector3(position.x + face * lerpf(.70, .38, up), lerpf(.95, mid.y + .36, up), 0) + wob; var neck := Vector3(position.x + face * lerpf(.80, -.32, up), lerpf(1.40, mid.y + .40, up), 0) + wob; r.pins = {0: hips, 3: neck}
		if held_t > .30: rig.to[1] -= absf(sin(held_t * 17.0)) * .05
	else:
		var d := face * (toss if toss != 0 else 1); if d != face: face = d; yaw = 90.0 * face; rotation_degrees.y = yaw
		rig.snap_to(want("HURL")); foe.st = "limp"; foe.t = 0; r.fling(Vector3(d * 8.6, 3.0, 0) / foe.D.weight, Vector3(0, 0, -d * 7.0)); foe.juggle = 1; foe.hurt_by(self, 16); G.shake = maxf(G.shake, .08); G.freeze(.06); st = "throw"; t = 0; mid = mid
## the wolf head: the first clean hit takes it off
func fours() -> bool: return masked and D.has("mask") # a wolf, as far as he is concerned
var intro := 0 # 1: walks on, 2: howls
var mask: Node3D; var masked := false; var mv := Vector3.ZERO; var mw := Vector3.ZERO
func wear(on: bool) -> void:
	masked = on
	if on and mask == null: mask = G.make("wolf"); G.add_child(mask)
	if mask: mask.visible = on
func unmask(dir: int) -> void:
	G.snd("pop", position.x, 4, .6); G.snd("fur", position.x, 1); masked = false; mask.visible = true; mv = Vector3(dir * 3.4, 6.4, .9); mw = Vector3(3, 5, -dir * 11.0)
	G.fx_word(["MY HEAD!", "DON'T LOOK AT ME!", "MY FURSONA!"].pick_random(), rig.at(5) + Vector3(-dir * .5, .75, .2), Color("#d9a6ff")); G.freeze(.12)
	for i in 12: G.puff(rig.at(5) + Vector3(randf_range(-.2, .2), randf_range(-.1, .3), .2), Vector3(dir * randf_range(-.4, 2.6), randf_range(-.2, 2.2), 0), randf_range(.04, .10), Color("#8b8f9c").lerp(Color.WHITE, randf() * .5), randf_range(.4, .9), .5)
func _mask(dt: float) -> void:
	if mask == null or not mask.visible: return
	if masked: mask.transform = Transform3D(rig.global_transform.basis.orthonormalized() * Basis(rig.Q[5]), rig.at(5)).scaled_local(Vector3.ONE * (1.0 if D.has("mask") else 1.16)); mask.visible = rig.visible; return
	var d: float = dt * G.slow; mv.y -= 17.0 * d; mask.position += mv * d; mask.rotation += mw * d
	if mask.position.y < .26 and mv.y < 0:
		mask.position.y = .26
		if absf(mv.y) > 1.2: G.snd("land", mask.position.x, -7, 1.5)
		mv = Vector3(mv.x * .55, absf(mv.y) * .36 if absf(mv.y) > 1.2 else 0.0, mv.z * .4); mw *= .45; if absf(mv.x) > .3: G.fx_dust(mask.position * Vector3(1, 0, 1), .5)
	if absf(mask.position.x) > WALL + .3: mask.position.x = signf(mask.position.x) * (WALL + .3); mv.x *= -.5
	if mask.position.z > .75: mv.z = 0
func hurt_by(by: Fighter, dmg: float) -> void:
	by.combo += 1; by.combo_t = 0; hp = maxf(0, hp - dmg * by.D.power); flash = .5; if hp <= 0: G.ko(by, self)

## a thread that can't be answered any more
func lock(secs: float) -> void:
	go("locked"); atk = ""; _unspin(); stun = secs; vx = 0; vy = minf(vy, 0); rig.to = rig.v.duplicate(); for i in Rig.N: rig.vel[i] = 0
	cold = clock + 4.0
func deaf(by: Fighter, A: Dictionary) -> void:
	by.combo += 1; by.combo_t = 0; hp = maxf(1, hp - A.dmg * by.D.power); flash = .5; G.freeze(A.stop); go("ears"); atk = ""; _unspin(); stun = A.stun * (.6 if clock < numb else 1.0); numb = clock + 5.0; vx = 0; cry()
	if A.has("words"): G.snd("sneeze", position.x, 1, .9 if not D.has("her") else 1.25)
	else: oof(-1)
	G.fx_word(A.get("words", ["MY EARS!", "STOP IT!", "AAAGH!", "WHAT?!"]).pick_random(), position + Vector3(0, 2.15, 0), Color.WHITE, "_f" if D.has("her") else "")
var numb := 0.0
var land_k := 0.0
var owies := 0; var flee_d := 1 # two hits and that's it
func _flee() -> void:
	if mom >= 1 and G.can_call(self): owies = 0; mom = 2; _unspin(); atk = ""; G.mom_scene(self); return
	owies = 0; var away := signf(position.x - foe.center()); if away == 0: away = -face
	get_tree().create_timer(1.9).timeout.connect(_dad)
	flee_d = int(away) if WALL - away * position.x > 1.4 else -int(away) # cornered: straight past them
	go("flee"); atk = ""; _unspin(); face = flee_d; safe = 1.0; G.fx_dust(position, .9); yelled = false
var mom := 0
var yelled := false
func _tattle() -> void:
	if G.phase == "fight" and st != "limp": G.fx_word("SHE'S GONNA BE SO MAD AT YOU!", position + Vector3(0, 2.3, 0), Color.WHITE)
func _dad() -> void: # from the kitchen door, never seen
	var her := randf() < .65; var s_: String = (["WHAT?!", "WHO TOUCHED MY BABY?!", "I JUST MOPPED DOWN THERE!", "YOU ARE SO GROUNDED!", "GO TO YOUR ROOM!", "DINNER'S IN FIVE MINUTES!"] if her else ["GET A JOB!", "I'M NOT YOUR MOTHER!", "KEEP IT DOWN!", "PAY SOME RENT!", "IT'S 3 IN THE AFTERNOON!"]).pick_random()
	G.fx_word(s_, Vector3(3.6, 2.75, -3.2), Color("#ff8ac0") if her else Color("#ff8a3c"), "_mom" if s_ == "WHAT?!" else "")
	if s_ in ["WHAT?!", "WHO TOUCHED MY BABY?!"]: get_tree().create_timer(2.1).timeout.connect(_tattle)
	var l: Label3D = G.fx[-1][0]; l.pixel_size = .0052; G.fx[-1][1] = Vector3.ZERO; G.fx[-1][2] = 1.7; G.shake = maxf(G.shake, .05)
var cold := 0.0; var bub := 0.0; var ball: MeshInstance3D
func dazed() -> void: # one hit left in them
	hp = 1; _unspin(); atk = ""; vx = 0; vy = 0; position.y = 0
	if rig.limp:
		var old := global_transform; position = Vector3(clampf(rig.x[0].x, -WALL, WALL), 0, 0); var s := signf(foe.center() - position.x); face = int(s) if s != 0 else face; yaw = 90.0 * face; rotation_degrees.y = yaw; rig.rise_from(old, want("KNEEL"), .5)
	go("daze")
func take(by: Fighter, A: Dictionary, where: Vector3) -> void:
	if st == "attack" and Moves.ATK[atk].has("counter") and t > Moves.ATK[atk].counter[0] and t < Moves.ATK[atk].counter[1] and A.type != "grab": # the other cheek is loaded
		G.fx_word("FORGIVE ME", position + Vector3(0, 2.2, 0), Color("#ffe08a")); G.fx_hit(where, .7, Color("#fff2c0")); G.freeze(.14)
		if not A.has("shot"): by.go("hurt"); by.hurt = "HI"; by.stun = .7; by.atk = ""; by.vx = -by.face * 3.0
		start("gun"); t = .16; safe = .3; return
	if bub > 0 and A.type != "grab": # nothing gets in there
		G.snd("bubble", position.x, 0, 1.3); var d1 := signf(position.x - by.position.x); G.fx_hit(where, .7, Color("#7fd0ff")); G.freeze(.05); bub = maxf(bub - .35, .05); pop = 1.0; if by.grounded() and not A.has("shot"): by.go("hurt"); by.hurt = "HI"; by.stun = .34; by.atk = ""; by.vx = -d1 * 7.0
		return
	if not D.has("weak") and pad.age.b < .13 and pad.block and st in ["stand", "guard"] and grounded() and by.grounded() and not A.has("shot") and not A.has("weak") and (not cpu or randf() < .3): # caught it
		G.snd("block", position.x, 2); G.snd("swing", position.x); G.move_tag(self, "APPEAL DENIED"); G.fx_hit(where, .9, Color("#9fd0ff")); G.freeze(.16); var d0 := by.face; rig.snap_to(want("HURL")); st = "throw"; t = 0; vx = 0
		by.go("limp"); by.atk = ""; by.vx = 0; by.vy = 0; by.position.y = 0; by.rig.flop(Vector3(d0 * 5.5, 5.0, 0) / by.D.weight, Vector3(0, 0, -d0 * 6.0)); by.juggle = 2; by.hurt_by(self, 12); return
	if st == "hold" and foe.st == "held": foe.go("limp"); foe.rig.pins = {}
	if A.has("weak"):
		G.snd("tap", position.x, 0); hp = maxf(1, hp - A.dmg); G.fx_hit(where, .32, Color.WHITE); G.fx_word(A.weak, where + Vector3(0, .25, 0), Color("#aab4c4")); return # didn't feel a thing
	cry()
	if A.has("mute"): wait = maxf(wait, A.mute); G.fx_stamp("stamp_b", rig.at(3) + Vector3(0, .1, .55), 1.05, 1.1)
	var dir := by.face; var low: bool = A.has("low"); var over: bool = A.has("air")
	var guards: bool = (st == "stand" or st == "guard") and pad.block and grounded() and not (low and not pad.down) and not (over and pad.down) and not D.has("weak")
	if guards:
		G.snd("block", position.x, 0)
		hp = maxf(1, hp - A.dmg * .1); stun = A.stun * .6; go("guard"); vx = dir * A.push * .8; by.vx -= dir * 1.2; rig.shove("lh", Vector3(0, 1, -3)); rig.shove("rh", Vector3(0, 1, -3)); rig.shove("chest", Vector3(-160, 0, 0)); rig.slap(Vector3(dir * .8, .3, 0))
		G.fx_hit(where, .55, Color("#9fd0ff")); G.freeze(.04); return
	if D.has("mask") and masked: unmask(dir)
	var sup: bool = G.supers > 0 and A.dmg >= 5 and A.dmg < 100 and not by.D.has("weak") and G.live and (G.supers == 2 or G.super_t > 2.2 and randf() < .20)
	if Rig.phys > 0 or sup: # the slider, and the lucky ones
		var k9: float = Rig.phys; A = A.duplicate(); var fly: bool = A.type in ["throw", "launch", "trip"]; A.dmg = A.dmg * (1.0 - .10 * k9) * (1.3 if sup else 1.0); A.push = A.push * (1.0 + 1.7 * k9) + (6.5 if sup else 0.0); A.up = float(A.get("up", 3.0)) * (1.0 + .9 * k9) + 1.6 * k9 + (3.4 if sup else 0.0)
		if sup or not fly and k9 > .3 and randf() < k9 * 1.1: A.type = "throw"
	if sup: G.super_hit(where, self)
	by.combo = by.combo + 1; by.combo_t = 0; var dmg: float = A.dmg * D.get("soak", 1.0) * by.D.power * maxf(.45, 1.0 - .12 * (by.combo - 1)); hp = maxf(0, hp - dmg); flash = .7; var ko := hp <= 0; if D.has("weak"): owies += 1
	if ko and G.can_finish(by): G.fx_hit(where, 1.4, Color("#ff7a2e")); G.freeze(.2); dazed(); G.finish(by, self); return
	var foot: bool = A.limb in ["lfoot", "rfoot", "feet", "lknee", "rknee"]
	var big: bool = A.type in ["throw", "launch", "trip"] or ko or st == "limp" or not grounded(); var k := 1.0 / float(D.weight)
	var hard: float = minf(A.dmg, 26.0)
	G.snd(A.get("sfx", "heavy" if big and A.dmg >= 9 else "kick" if foot else "punch"), position.x, -4.0 + hard * .22); if A.dmg >= 6: oof(-5.0 + hard * .15)
	G.fx_hit(where, .8 + hard * .06, Color("#ffd23e") if not big else Color("#ff7a2e")); G.freeze(A.stop * (1.6 if ko else 1.0)); G.shake = maxf(G.shake, hard * .006); rig.slap(Vector3(dir * (1.0 + hard * .12), .5 + hard * .05, 0))
	if big:
		var up: float = A.get("up", 3.0); var push: float = A.push; if st == "limp": juggle += 1; up *= .8
		if ko: push = maxf(push, 5.0) * 1.15; up = maxf(up, 4.2)
		var spin := Vector3(0, 0, 0); var at := -1; var extra := Vector3.ZERO
		match A.type:
			"trip": spin.z = -dir * -7.0; at = 12 if rig.at(16).x * dir < rig.at(20).x * dir else 14; extra = Vector3(dir * 5, 2.5, 0)
			"launch": spin.z = -dir * 3.0; at = 6; extra = Vector3(dir * 1.0, 4.5, 0)
			_: spin.z = -dir * (3.5 if A.limb != "belly" else 2.0); at = 6 if where.y > 1.25 else 0; extra = Vector3(dir * 3.0, 1.0, 0)
		spin.y = randf_range(-3, 3); go("limp"); rig.flop(Vector3(dir * push, up, randf_range(-.4, .4)) * k, spin, at, extra); atk = ""; vx = 0; vy = 0; position.y = 0
		if ko: G.ko(by, self)
		return
	hurt = "LO" if A.type == "lo" else "HI"; stun = A.stun; go("hurt"); atk = ""; vx = dir * A.push * k; _unspin()
	var f: float = A.dmg * .13 + .5; rig.shove("head", Vector3(-520 if hurt == "HI" else 420, dir * randf_range(-200, 200), randf_range(-160, 160)) * f); rig.shove("chest", Vector3(-230 if hurt == "HI" else 260, randf_range(-120, 120), 0) * f)
	rig.shove("lh", Vector3(1.5, 2, -4) * f); rig.shove("rh", Vector3(-1.5, 2, -4) * f); rig.shove("hip", Vector3(0, -.6, -1.4) * f)

func _limp(dt: float) -> void:
	rig.flop_step(dt, WALL + .2)
	if rig.bang > 3.0: ugh(5); G.snd("fall", rig.x[0].x, -8, 1.1); G.fx_hit(Vector3(rig.x[0].x + signf(rig.x[0].x) * .2, maxf(.4, rig.x[0].y), .2), .7, Color("#ffb02e")); G.shake = maxf(G.shake, rig.bang * .010); rig.slap(Vector3(-signf(rig.x[0].x) * rig.bang * .4, 0, 0))
	if rig.slam > 2.4: ugh(rig.slam); G.snd("fall", rig.x[0].x, clampf(-17.0 + rig.slam * 1.4, -17, -7), 1.0 / sqrt(float(D.weight))); G.fx_dust(Vector3(rig.x[0].x, 0, .2), rig.slam * .16); G.shake = maxf(G.shake, rig.slam * .008); rig.slap(Vector3(0, -rig.slam * .35, 0))
	if hp <= 0 or not (rig.age > .55 and rig.speed() < 1.9 and rig.x[0].y < .5 or rig.age > 2.6): return
	var old := global_transform; position = Vector3(clampf(rig.x[0].x, -WALL, WALL), 0, 0); var s := signf(foe.center() - position.x); face = int(s) if s != 0 else face; yaw = 90.0 * face; rotation_degrees.y = yaw
	rig.rise_from(old, want("KNEEL"), .5); go("rise"); vx = 0; vy = 0

func _process(dt: float) -> void:
	flash = maxf(0, flash - dt * 4.6)
	_mask(dt)
	if st == "flat": return
	rig.draw(dt); _hammer(); rig.mat.set_shader_parameter("cold", 1.0 if st == "locked" else 0.0); if padlock == null and st == "locked": padlock = G.make("lock"); G.add_child(padlock)
	if bub > 0 and ball == null: ball = MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 2.0; ball.mesh = sm; var bm := ShaderMaterial.new(); bm.shader = load("res://shaders/bubble.gdshader"); ball.material_override = bm; ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; G.add_child(ball)
	pop = move_toward(pop, 0, dt * 3.5); if ball: ball.visible = bub > 0; ball.position = Vector3(center(), .92, 0); ball.scale = Vector3.ONE * (1.12 + pop * .10 + sin(clock * 9.0) * .012) * smoothstep(0.0, .12, bub); (ball.material_override as ShaderMaterial).set_shader_parameter("pop", pop)
	if padlock: padlock.visible = st == "locked"; padlock.position = rig.at(3) + Vector3(0, -.02, .40); padlock.scale = Vector3.ONE * (1.0 + maxf(0, .25 - t) * 3.0)
	_flash()
	if under == null: under = MeshInstance3D.new(); var uq := PlaneMesh.new(); uq.size = Vector2(1.5, .62); under.mesh = uq; var um := ShaderMaterial.new(); um.shader = load("res://shaders/under.gdshader"); under.material_override = um; under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; G.add_child(under)
	var hh := maxf(0.0, minf(rig.at(Rig.LFOOT).y, rig.at(Rig.RFOOT).y) - .12); under.visible = rig.visible and visible; under.position = Vector3((rig.at(Rig.LFOOT).x + rig.at(Rig.RFOOT).x) * .5, .008, (rig.at(Rig.LFOOT).z + rig.at(Rig.RFOOT).z) * .5); (under.material_override as ShaderMaterial).set_shader_parameter("dark", .62 / (1.0 + hh * 2.2)); under.scale = Vector3.ONE * (1.0 + hh * .35)
var under: MeshInstance3D; var pop := 0.0; var padlock: Node3D; var ham: Node3D
func _exit_tree() -> void:
	for q in [padlock, ball, under] + held.values() + [mask]: if q: q.queue_free()
var carry := "" # something they walk around with
func _hammer() -> void: # whatever is in their hands
	var A: Dictionary = Moves.ATK[atk] if st == "attack" else {}; var what: String = A.hold[0] if A.has("hold") else "hammer" if A.has("hammer") else ""; var a0: float = A.hold[1] if A.has("hold") else A.hammer[0] if A.has("hammer") else 0.0; var a1: float = A.hold[2] if A.has("hold") else A.hammer[1] if A.has("hammer") else 0.0
	if t < a0 or t > a1: what = ""
	if carry != "" and st != "attack": what = carry; a0 = -1.0; a1 = 1e9
	if what != "" and not held.has(what): held[what] = G.make(what); G.add_child(held[what])
	for k in held: if k != "belt": held[k].visible = k == what and rig.visible
	if D.has("gun"): # tucked in, until it isn't
		if not held.has("belt"): held["belt"] = G.make("gun"); G.add_child(held["belt"])
		var hb := rig.at(0); var up := (rig.at(3) - hb).normalized(); var x := up.cross(Vector3(0, 0, 1)).normalized() * float(face); var bb := Basis(x, up, Vector3(0, 0, 1) if face > 0 else Vector3(0, 0, -1)).orthonormalized(); held["belt"].visible = what != "gun" and rig.visible
		held["belt"].transform = Transform3D((bb * Basis(Vector3(0, 0, 1), -1.25)).rotated(x * float(face), .55), hb + up * .21 + x * .10 + Vector3(0, 0, .205)).scaled_local(Vector3.ONE * .74)
	ham = held.get("hammer"); if what == "": return
	var n: Node3D = held[what]; var grow := Vector3.ONE * clampf(minf((t - a0) * 9.0, (a1 - t) * 9.0), .01, 1.0)
	if what in ["taste", "slipper"]: # in one hand: tasting it, or about to throw it
		var h1 := rig.at(Rig.RHAND if face > 0 else Rig.LHAND); var e1 := rig.at((Rig.RHAND if face > 0 else Rig.LHAND) - 1); var u1 := (h1 - e1).normalized().lerp(Vector3.UP, .8 if what == "taste" else .3).normalized(); var x1 := u1.cross(Vector3(0, 0, 1)).normalized()
		n.transform = Transform3D(Basis(x1, u1, x1.cross(u1)), h1 + rig.palm(1 if face > 0 else 0) + Vector3(0, 0, .05)).scaled_local(grow * (.62 if what == "taste" else 1.5)); return
	if what in ["hammer", "sign", "spoon"]:
		var m := (rig.at(Rig.LHAND) + rig.at(Rig.RHAND)) * .5; var up := (m - rig.at(3)).normalized(); var x := up.cross(Vector3(0, 0, 1)).normalized(); var b := Basis(x, up, x.cross(up))
		if what == "sign": b = b * Basis(Vector3.UP, -.55 * face) # so it can be read
		if what == "sign": m.z += .34 # in front of whoever it lands on
		n.transform = Transform3D(b, m).translated_local(Vector3(0, 0.0, 0)).scaled_local(grow); return
	if what == "gun":
		var rec := maxf(0.0, rig.at(Rig.RHAND).y - rig.at(3).y - .17) * 1.9; n.transform = Transform3D(Basis(Vector3.UP, 0.0 if face > 0 else PI).rotated(Vector3(0, 0, 1), clampf(rec, 0, .8) * face), rig.at(Rig.RHAND) + rig.palm(1) + Vector3(face * .004, -.018, -.040 if face > 0 else .022)).scaled_local(grow * .74); return
	var hd := rig.at(5); var mouth := hd + Vector3(face * .17, .03 * float(D.get("size", 1.0)), .10)
	if what == "mega": n.transform = Transform3D(Basis(Vector3.UP, 0.0 if face > 0 else PI).rotated(Vector3(0, 1, 0), 0.0).rotated(Vector3(0, 0, 1), .10 * face), mouth + Vector3(face * .27, -.11, .04)).scaled_local(grow * 1.25)
	else: n.transform = Transform3D(Basis(Vector3.UP, 0.0 if face > 0 else PI).rotated(Vector3(0, 1, 0), -.35 * face), mouth + Vector3(face * .12, -.03, .05)).scaled_local(grow * 1.15)
func _flash() -> void: rig.mat.set_shader_parameter("flash", flash * .8)

# ------------------------------------------------------------ the computer's turn
func _think(dt: float) -> void:
	think -= dt; var d := absf(foe.center() - position.x); var fw := "r" if face > 0 else "l"; var bk := "l" if face > 0 else "r"
	if think <= 0:
		think = randf_range(.12, .34) * [2.0, 1.0, .5][G.smart]; plan = {}; var r := randf()
		if foe.down(): plan = {bk: d < 1.6 and r < .6}
		elif foe.st == "attack" and d < 1.6 and r < [.12, .42, .72][G.smart]: plan = {"b": true}; think = .3
		elif d > 2.6: plan = {fw: true, "u": r < .10}
		elif d > 1.25: plan = {fw: r < .75, "k": r > .85, "s": r > .76 and r < .84, "u": r > .72 and r < .76}
		elif r < .03: plan = {}; pad.age.dd = 0
		else: plan = {"p": r < .45, "k": r > .4 and r < .72, "s": r > .90, "g": r > .86 and r < .90, bk: r > .78 and r < .9, "d": r > .3 and r < .42}
	if G.phase == "finish" and G.fin[0] == self:
		pad.feed({}, false, dt); plan = {}
		if G.pt > 1.3 and st == "stand": start(D.moves.s)
		return
	var go_on := {}
	if st == "attack" and struck: go_on = {"p": randf() < .06, "k": randf() < .03}
	var now := plan.duplicate(); for k in go_on: now[k] = go_on[k]
	if fposmod(clock, .1) < .02: now.p = false; now.k = false
	pad.feed(now, plan.get("d", false), dt)
