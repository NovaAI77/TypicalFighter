extends SceneTree
## Prepares a fighter's mesh: smooth normals, floating scraps removed, and "how floppy is this spot" painted into the vertex colours.
## red = hair, green = chest, blue = belly, alpha = behind. UV2 = where the spot is on the resting body (sideways, height), for the skin ripples.
## godot --headless -s res://tools/bake.gd
var TALL := 1.9
func _initialize() -> void:
	for w in ["redditmod", "blackbloc", "maga", "magawoman", "bluesky", "christian", "furry", "mom"]: if OS.get_cmdline_user_args().is_empty() or w in OS.get_cmdline_user_args(): bake(w)
	quit()
func ramp(a: float, b: float, x: float) -> float: return smoothstep(a, b, x)
func bake(w: String) -> void:
	var s: Node = load("res://assets/%s.fbx" % w).instantiate()
	var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	var A := mi.mesh.surface_get_arrays(0); var v: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = A[Mesh.ARRAY_INDEX]; var uv: PackedVector2Array = A[Mesh.ARRAY_TEX_UV]
	var im := Image.load_from_file("res://assets/%s.png" % w)
	# weld by position
	var ids := {}; var W := PackedInt32Array(); W.resize(v.size())
	for i in v.size():
		var k := v[i].snapped(Vector3.ONE * 1e-6)
		if not ids.has(k): ids[k] = ids.size()
		W[i] = ids[k]
	# loose pieces
	var up := PackedInt32Array(range(ids.size()))
	var find := func(a: int) -> int:
		while up[a] != a: up[a] = up[up[a]]; a = up[a]
		return a
	for i in range(0, ix.size(), 3):
		for k in [1, 2]:
			var a: int = find.call(W[ix[i]]); var b: int = find.call(W[ix[i + k]])
			if a != b: up[a] = b
	var box := {}; var tris := {}
	for i in range(0, ix.size(), 3):
		var r: int = find.call(W[ix[i]]); tris[r] = tris.get(r, 0) + 1
		for k in 3:
			var p := v[ix[i + k]] / (TALL * .01)
			box[r] = box[r].expand(p) if box.has(r) else AABB(p, Vector3.ZERO)
	var drop := {}
	for r in tris:
		var c: Vector3 = box[r].get_center()
		if w == "candy" and tris[r] < 30 and (absf(c.x) > .1 or c.z > .8): drop[r] = true # drops of sweat hanging in the air
		if w == "zara" and tris[r] < 130 and c.z > .78 and c.z < .83 and absf(c.x) < .05: drop[r] = true # two loose hoops by her chin
		if w == "zara" and tris[r] < 300 and absf(c.x) > .17 and c.z > .47 and c.z < .56: drop[r] = true # beads and band: the gloves sit there now
		if w == "redditmod" and tris[r] < 40 and (c.z < .33 or absf(c.x) > .2): drop[r] = true
	if w == "zara": for r in tris: if tris[r] < 600: print("   small piece ", tris[r], " ", box[r].get_center().snapped(Vector3.ONE * .001), " size ", box[r].size.snapped(Vector3.ONE * .001))
	print(w, " pieces ", tris.size(), " dropped ", drop.size())
	var keep := PackedInt32Array(); var n := PackedVector3Array(); n.resize(ids.size())
	for i in range(0, ix.size(), 3):
		if drop.has(find.call(W[ix[i]])): continue
		var a := v[ix[i]]; var b := v[ix[i + 1]]; var c := v[ix[i + 2]]; var f := (c - a).cross(b - a) * 1e6
		for k in 3: keep.append(ix[i + k]); n[W[ix[i + k]]] += f
	var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); N.resize(v.size()); C.resize(v.size()); U.resize(v.size())
	var tail := {}; var gown := {}
	for i in v.size():
		N[i] = n[W[i]].normalized() if n[W[i]].length() > 0 else Vector3.UP
		var x := absf(v[i].x) / (TALL * .01); var h := v[i].z / (TALL * .01); var z := -v[i].y / (TALL * .01)
		U[i] = Vector2(v[i].x / (TALL * .01), h)
		var q := Vector2i((uv[i] * Vector2(im.get_size())).clamp(Vector2.ZERO, Vector2(im.get_size()) - Vector2.ONE)); var c := im.get_pixelv(q)
		var o := Color(0, 0, 0, 0)
		if w == "brenda":
			var hair := h > .64 and c.r > .6 and c.g < .5 and c.b < .35 and c.r - c.g > .3 and z < .02 and (h > .77 or z < -.095)
			if hair: o.r = ramp(.90, .70, h) * ramp(.02, -.06, z)
			o.g = ramp(.055, .13, z) * ramp(.575, .65, h) * ramp(.79, .715, h) * ramp(.15, .09, x)
			o.b = ramp(.02, .09, z) * ramp(.42, .50, h) * ramp(.62, .55, h) * ramp(.17, .10, x)
			o.a = ramp(-.01, -.08, z) * ramp(.38, .46, h) * ramp(.63, .54, h) * ramp(.19, .15, x)
		elif w == "dahgger":
			var mz := z * TALL; var mh := h * TALL # in metres
			if c.v < .16 and mh > .80 and (mz < -.04 or mh > 1.60): o.r = maxf(.02, ramp(1.56, .98, mh)); tail[i] = true
			o.g = ramp(.085, .145, z) * ramp(.555, .61, h) * ramp(.725, .67, h) * ramp(.115, .08, x)
			o.b = ramp(.05, .10, z) * ramp(.45, .49, h) * ramp(.58, .54, h) * ramp(.12, .07, x) * .6
			o.a = ramp(-.012, -.055, z) * ramp(.33, .385, h) * ramp(.535, .48, h) * ramp(.155, .12, x)
		elif w in ["vivian", "scarlett"]:
			if w == "scarlett" and h > .775 and c.r > .15 and c.g < c.r * .42 and c.b < c.r * .5 and (z < .06 or h > .90): o.r = maxf(.02, ramp(.90, .80, h) * ramp(.05, -.05, z)); tail[i] = true
			if w == "vivian" and h > .84 and c.r > .5 and c.r - c.b > .3 and c.g < .62 and z < -.02: o.r = maxf(.02, ramp(-.05, -.12, z) * .6); tail[i] = true
			o.g = ramp(.06, .115, z) * ramp(.625, .66, h) * ramp(.755, .72, h) * ramp(.125, .085, x)
			o.b = ramp(.03, .08, z) * ramp(.50, .54, h) * ramp(.63, .59, h) * ramp(.12, .07, x) * .5
			o.a = ramp(-.02, -.065, z) * ramp(.42, .475, h) * ramp(.60, .55, h) * ramp(.16, .13, x)
			if w == "scarlett" and h < .515 and c.g > c.r * 1.25 and c.g > .12: gown[i] = (1.0 if z > -.01 else -1.0) * maxf(.004, ramp(.505, .43, h)) # the long panels: plus is the front one
		elif w == "maga":
			o.g = ramp(.06, .12, z) * ramp(.60, .65, h) * ramp(.76, .71, h) * ramp(.14, .09, x) * .35 # the chest dances
		elif w == "magawoman": # her height is 1.51 of the 1.9 that h counts in
			if h > .62 and c.r > .55 and c.g > .42 and c.b < c.r * .78 and z < -.035: o.r = maxf(.02, ramp(.775, .66, h)); tail[i] = true
			o.g = ramp(.03, .075, z) * ramp(.525, .555, h) * ramp(.635, .605, h) * ramp(.085, .055, x) * .75
			o.a = ramp(-.02, -.055, z) * ramp(.36, .39, h) * ramp(.475, .445, h) * ramp(.10, .08, x) * .7
		elif w == "bluesky": # 1.44 of 1.9
			if h > .60 and c.b > c.r * 1.35 and c.b > .22: o.r = maxf(.02, ramp(.74, .62, h) * .45)
			o.g = ramp(.05, .11, z) * ramp(.42, .455, h) * ramp(.585, .545, h) * ramp(.13, .09, x) * .8
			o.b = ramp(.04, .10, z) * ramp(.225, .28, h) * ramp(.45, .41, h) * ramp(.20, .13, x)
			o.a = ramp(-.02, -.08, z) * ramp(.26, .30, h) * ramp(.43, .385, h) * ramp(.18, .14, x)
		elif w == "furry":
			var fy := z * TALL; var fh := h * TALL; var fx := x * TALL # metres
			if fh < 1.0 and (fy < -.10 or fy < -.04 and fx < .10 and fh > .30 and fh < .93): tail[i] = true; o.a = ramp(-.08, -.46, fy)
			o.b = ramp(.16, .34, fy) * ramp(.86, .98, fh) * ramp(1.42, 1.26, fh) * ramp(.30, .20, fx)
		elif w == "mom": # 1.9 tall with the bun
			o.g = ramp(.075, .125, z) * ramp(.60, .64, h) * ramp(.765, .71, h) * ramp(.17, .13, x) * .9
			o.b = ramp(.075, .15, z) * ramp(.40, .46, h) * ramp(.62, .57, h) * ramp(.19, .14, x)
			o.a = ramp(-.065, -.135, z) * ramp(.33, .38, h) * ramp(.54, .47, h) * ramp(.19, .15, x)
		elif w == "christian":
			o.b = ramp(.05, .105, z) * ramp(.505, .55, h) * ramp(.69, .63, h) * ramp(.16, .11, x) * .8 # the dad belly
		elif w == "blackbloc":
			o.r = ramp(-.05, -.11, z) * ramp(.80, .86, h) * .55 # only the hood is loose
		elif w == "vex":
			if A[Mesh.ARRAY_COLOR][i].r > .5: o.r = maxf(.02, ramp(.90, .70, h)); tail[i] = true
			o.g = ramp(.055, .115, z) * ramp(.655, .69, h) * ramp(.80, .755, h) * ramp(.105, .075, x)
			o.b = ramp(.04, .07, z) * ramp(.53, .57, h) * ramp(.67, .62, h) * ramp(.10, .06, x) * .5
			o.a = ramp(-.02, -.06, z) * ramp(.41, .46, h) * ramp(.60, .55, h) * ramp(.15, .12, x)
		elif w == "cookie":
			if h > .875 and z < .03 and c.r > .75: o.r = maxf(.02, ramp(.885, .94, h) * .9)
			o.g = ramp(.07, .13, z) * ramp(.555, .59, h) * ramp(.70, .655, h) * ramp(.145, .10, x)
			o.b = ramp(.03, .11, z) * ramp(.44, .485, h) * ramp(.59, .555, h) * ramp(.17, .11, x)
			o.a = ramp(-.02, -.09, z) * ramp(.33, .385, h) * ramp(.56, .50, h) * ramp(.20, .16, x)
		elif w == "zara":
			if h > .895 and c.v < .35: o.r = maxf(.02, ramp(.905, .955, h) * .8)
			o.g = ramp(.045, .09, z) * ramp(.615, .65, h) * ramp(.745, .71, h) * ramp(.10, .07, x)
			o.b = ramp(.02, .06, z) * ramp(.49, .53, h) * ramp(.63, .59, h) * ramp(.10, .06, x) * .6
			o.a = ramp(-.02, -.07, z) * ramp(.39, .44, h) * ramp(.59, .54, h) * ramp(.16, .13, x)
		elif w == "toon":
			if h > .50 and c.r > .75 and c.g > .6 and c.b < .62 and c.r - c.b > .35: o.r = maxf(.02, ramp(.82, .58, h) * ramp(.08, -.06, z)); tail[i] = true
			o.g = ramp(.045, .085, z) * ramp(.485, .515, h) * ramp(.585, .55, h) * ramp(.085, .055, x)
			o.b = 0.0
			o.a = ramp(.045, .015, z) * ramp(.35, .38, h) * ramp(.455, .42, h) * ramp(.11, .085, x)
		elif w == "candy":
			if h > .66 and c.r > .75 and c.g > .55 and c.b < .55 and c.r - c.b > .4: o.r = maxf(.02, ramp(.87, .72, h) * ramp(.03, -.06, z)); tail[i] = true
			o.g = ramp(.065, .125, z) * ramp(.58, .63, h) * ramp(.75, .69, h) * ramp(.13, .09, x)
			o.b = ramp(.03, .08, z) * ramp(.48, .52, h) * ramp(.61, .56, h) * ramp(.11, .07, x) * .6
			o.a = ramp(-.005, -.045, z) * ramp(.385, .43, h) * ramp(.565, .51, h) * ramp(.17, .13, x)
		else:
			var hair := h > .62 and h < .88 and z < .03 and c.v < .62 and c.r > c.b + .02 and (x < .125 or h > .745)
			if hair: o.r = ramp(.86, .68, h)
			o.g = ramp(.05, .11, z) * ramp(.60, .66, h) * ramp(.75, .70, h) * ramp(.15, .09, x) * .6
			o.b = ramp(-.02, .10, z) * ramp(.36, .46, h) * ramp(.68, .56, h) * ramp(.20, .13, x)
			o.a = ramp(-.04, -.10, z) * ramp(.32, .38, h) * ramp(.52, .45, h) * ramp(.19, .15, x)
		C[i] = o
	# the same spot on two texture seams must move together
	var most := {}
	for i in v.size():
		var o: Color = most.get(W[i], Color(0, 0, 0, 0)); most[W[i]] = Color(maxf(o.r, C[i].r), maxf(o.g, C[i].g), maxf(o.b, C[i].b), maxf(o.a, C[i].a))
	# hair hangs together in big patches; a red square on the shirt is a small one, and doesn't count
	var isl := PackedInt32Array(range(ids.size())); var root_ := func(q: int) -> int:
		while isl[q] != q: isl[q] = isl[isl[q]]; q = isl[q]
		return q
	var near := {}
	for i in range(0, keep.size(), 3):
		for k in 3:
			var p: int = W[keep[i + k]]; var q: int = W[keep[i + (k + 1) % 3]]
			if not near.has(p): near[p] = {}
			if not near.has(q): near[q] = {}
			near[p][q] = 1; near[q][p] = 1
			if most[p].r > .01 and most[q].r > .01: var r1: int = root_.call(p); var r2: int = root_.call(q); if r1 != r2: isl[r1] = r2
	var size := {}
	for p in most: if most[p].r > .01: var r: int = root_.call(p); size[r] = size.get(r, 0) + 1
	var sizes := size.values(); sizes.sort(); sizes.reverse(); print("   hair patches ", sizes.slice(0, 8))
	for p in most: if most[p].r > .01 and size[root_.call(p)] < ({"redditmod": 12, "blackbloc": 60, "maga": 20, "magawoman": 20, "bluesky": 20}.get(w, 300)): most[p].r = 0
	for turn in 3: # soft edges, so nothing tears
		var nx := {}
		for p in most:
			var c: Color = most[p]; if near.has(p):
				var m := Color(0, 0, 0, 0); for q in near[p]: m += most[q]
				c = c.lerp(m / near[p].size(), .6)
			nx[p] = c
		most = nx
	for i in v.size(): C[i] = most[W[i]]
	if w == "cookie": # two dark smudges on her top: painted over in the top's own pink
		var pinks := []; var todo := []
		for i in range(0, ix.size(), 3):
			var m3 := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0 * 100.0; var p3 := Vector3(m3.x, m3.z, -m3.y)
			if p3.z < .12 or p3.y < 1.08 or p3.y > 1.27: continue
			var uvm := (uv[ix[i]] + uv[ix[i + 1]] + uv[ix[i + 2]]) / 3.0; var c := im.get_pixelv(Vector2i((uvm * Vector2(im.get_size())).clamp(Vector2.ZERO, Vector2(im.get_size()) - Vector2.ONE)))
			if c.r > .8 and c.b > .6 and c.b > c.g: pinks.append(c)
			if absf(absf(p3.x) - .165) < .085 and p3.y > 1.10 and p3.y < 1.235: todo.append(i)
		pinks.sort_custom(func(a, b): return a.v + a.g < b.v + b.g); var pink: Color = pinks[int(pinks.size() * .6)]
		# under her arms the model was never painted properly: the band of the top goes round, plain skin above and below it
		var bo9 = A[Mesh.ARRAY_BONES]; var we9 = A[Mesh.ARRAY_WEIGHTS]; var K9: int = bo9.size() / v.size(); var sk9: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]; var side9 := {}; var skins := []
		for i in range(0, ix.size(), 3):
			var m9 := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0 * 100.0; var p9 := Vector3(m9.x, m9.z, -m9.y); var body := 0.0
			for q in K9:
				var b9: int = bo9[ix[i] * K9 + q]; var nm9 := String(mi.skin.get_bind_name(b9)) if mi.skin.get_bind_name(b9) != &"" else sk9.get_bone_name(mi.skin.get_bind_bone(b9))
				if nm9.contains("Spine") or nm9.ends_with("Hips"): body += we9[ix[i] * K9 + q]
			if body < .5 or p9.y < .98 or p9.y > 1.27: continue
			var c9 := im.get_pixelv(Vector2i((((uv[ix[i]] + uv[ix[i + 1]] + uv[ix[i + 2]]) / 3.0) * Vector2(im.get_size())).clamp(Vector2.ZERO, Vector2(im.get_size()) - Vector2.ONE)))
			if absf(p9.x) < .12 and p9.y < 1.08 and p9.z > .1: skins.append(c9)
			if absf(p9.x) > .165 and p9.z > -.15 and p9.z < .125 and p9.y > 1.075: side9[i] = p9.y > 1.115 and p9.y < 1.180
		skins.sort_custom(func(a, b): return a.v + a.g < b.v + b.g); var skin9: Color = skins[int(skins.size() * .5)]; print("   sides ", side9.size(), " skin ", skin9)
		for i in side9: todo.append(i)
		for i in todo:
			var a := uv[ix[i]] * Vector2(im.get_size()); var b := uv[ix[i + 1]] * Vector2(im.get_size()); var c2 := uv[ix[i + 2]] * Vector2(im.get_size()); var lo := a.min(b).min(c2).floor() - Vector2.ONE; var hi := a.max(b).max(c2).ceil() + Vector2.ONE
			for yy in range(int(lo.y), int(hi.y) + 1):
				for xx in range(int(lo.x), int(hi.x) + 1):
					if xx < 0 or yy < 0 or xx >= im.get_width() or yy >= im.get_height(): continue
					var q := Geometry2D.get_closest_point_to_segment(Vector2(xx, yy), a, b); if not Geometry2D.point_is_inside_triangle(Vector2(xx, yy), a, b, c2) and q.distance_to(Vector2(xx, yy)) > 1.5: continue
					var o := im.get_pixel(xx, yy); if side9.has(i): im.set_pixel(xx, yy, pink if side9[i] else skin9)
					elif o.r > .7 and o.b > .5 and o.b > o.g - .02: im.set_pixel(xx, yy, pink)
		im.save_png("res://assets/cookie.png"); print("   top painted, triangles ", todo.size(), " colour ", pink)
	var B := []; B.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]: B[k] = A[k]
	if w in ["dahgger", "candy", "toon", "scarlett"]: # the ponytail was half stuck to her back: all of it hangs from the head now
		var hd := -1; var K: int = A[Mesh.ARRAY_BONES].size() / v.size(); var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
		for q in mi.skin.get_bind_count(): if (String(mi.skin.get_bind_name(q)) if mi.skin.get_bind_name(q) != &"" else sk.get_bone_name(mi.skin.get_bind_bone(q))).ends_with("Head"): hd = q
		var bo = B[Mesh.ARRAY_BONES]; var we = B[Mesh.ARRAY_WEIGHTS]; var cnt := 0
		for i in tail:
			if most[W[i]].r <= .001: continue
			cnt += 1
			for q in K: bo[i * K + q] = hd; we[i * K + q] = 1.0 if q == 0 else 0.0
		var cut := PackedInt32Array(); var gone := 0; var lost := {} # the model grew the ponytail and the arm together: cut it loose below the head
		for i in range(0, keep.size(), 3):
			var on := 0; var hi := 0.0
			for q in 3: on += int(tail.has(keep[i + q]) and most[W[keep[i + q]]].r > .001); hi = maxf(hi, v[keep[i + q]].z * 100)
			if on in [1, 2] and hi < {"dahgger": 1.45, "candy": 1.40, "toon": 1.12, "scarlett": 1.50}[w]: 
				gone += 1; for q in 3: lost[Vector2i(W[keep[i + (q + 1) % 3]], W[keep[i + q]])] = 1
				continue
			for q in 3: cut.append(keep[i + q])
		keep = cut; print("   join cut, triangles: ", gone)
		# close the holes the cut leaves, on her back and under the hair, each in one plain colour picked from its own rim
		var rim := []; var grp := {}
		for i in range(0, keep.size(), 3):
			for q in 3:
				var p0: int = keep[i + q]; var p1: int = keep[i + (q + 1) % 3]
				if lost.has(Vector2i(W[p0], W[p1])): rim.append([p0, p1])
		var isl2 := {}; var root2 := func(q: int) -> int:
			while isl2.get(q, q) != q: q = isl2[q]
			return q
		for e in rim: var r1: int = root2.call(W[e[0]]); var r2: int = root2.call(W[e[1]]); if r1 != r2: isl2[r1] = r2
		for e in rim: var r: int = root2.call(W[e[0]]); if not grp.has(r): grp[r] = []
		for e in rim: grp[root2.call(W[e[0]])].append(e)
		for r in grp:
			var mid := Vector3.ZERO; var best := Vector2.ZERO; var bc := 1e9; var hairy: bool = tail.has(grp[r][0][0]) and tail.has(grp[r][0][1]); var nm := Vector3.ZERO
			for e in grp[r]: mid += v[e[0]] / grp[r].size(); nm += N[e[0]]
			for i in N.size(): # the nearest spot with the right colour
				if N[i].dot(nm.normalized()) < .3: continue
				var c := im.get_pixelv(Vector2i((uv[i] * Vector2(im.get_size())).clamp(Vector2.ZERO, Vector2(im.get_size()) - Vector2.ONE))); var good := c.r > .7 and c.g > .55 and c.b < .5 if hairy else c.r > .68 and c.g > .35 and c.g < .62 and c.b > .22 and c.b < .55 and c.r - c.g > .2
				if w == "dahgger" and hairy: good = c.v < .12
				if good and v[i].distance_to(mid) < bc: bc = v[i].distance_to(mid); best = uv[i]
			var K2: int = bo.size() / v.size(); var near_i: int = grp[r][0][0]; var add := []
			for e in grp[r]:
				if v[e[0]].distance_to(mid) < v[near_i].distance_to(mid): near_i = e[0]
			for e in grp[r]:
				var t3 := [[e[1], v[e[1]]], [e[0], v[e[0]]], [near_i, mid]] # always facing out, or the ink line paints it black
				if ((t3[2][1] - t3[0][1]) as Vector3).cross(t3[1][1] - t3[0][1]).dot(nm) < 0: t3 = [t3[1], t3[0], t3[2]]
				add.append_array(t3)
			for a in add:
				keep.append(v.size()); v.append(a[1]); uv.append(best); N.append(nm.normalized().lerp(N[a[0]], .5).normalized()); C.append(C[a[0]]); U.append(U[a[0]])
				for q in K2: bo.append(bo[a[0] * K2 + q]); we.append(we[a[0] * K2 + q])
			print("   patched ", grp[r].size(), " edges ", "hair" if hairy else "skin", " at ", (mid * 100).snapped(Vector3.ONE * .01), " colour from ", snappedf(bc * 100, .01))
		B[Mesh.ARRAY_VERTEX] = v; B[Mesh.ARRAY_TEX_UV] = uv
		B[Mesh.ARRAY_BONES] = bo; B[Mesh.ARRAY_WEIGHTS] = we; print("   ponytail points ", cnt, " on ", hd)
	if w == "magawoman": # the ponytail swings from the head
		var K8: int = A[Mesh.ARRAY_BONES].size() / v.size(); var bo8 = B[Mesh.ARRAY_BONES]; var we8 = B[Mesh.ARRAY_WEIGHTS]; var h8 := _bind(mi, s, "Head")
		for i in tail: for q in K8: bo8[i * K8 + q] = h8; we8[i * K8 + q] = 1.0 if q == 0 else 0.0
		B[Mesh.ARRAY_BONES] = bo8; B[Mesh.ARRAY_WEIGHTS] = we8
	if w == "furry": # the tail hangs from his hips, not from both legs
		var K9b: int = A[Mesh.ARRAY_BONES].size() / v.size(); var bo8 = B[Mesh.ARRAY_BONES]; var we8 = B[Mesh.ARRAY_WEIGHTS]; var h8 := _bind(mi, s, "Hips"); print("   tail points ", tail.size())
		for i in tail: for q in K9b: bo8[i * K9b + q] = h8; we8[i * K9b + q] = 1.0 if q == 0 else 0.0
		B[Mesh.ARRAY_BONES] = bo8; B[Mesh.ARRAY_WEIGHTS] = we8
	if w == "vex": # her hair is already cut loose: the game swings it from the head
		var K6: int = A[Mesh.ARRAY_BONES].size() / v.size(); var bo6 = B[Mesh.ARRAY_BONES]; var we6 = B[Mesh.ARRAY_WEIGHTS]; var h6 := _bind(mi, s, "Head")
		for i in tail: for q in K6: bo6[i * K6 + q] = h6; we6[i * K6 + q] = 1.0 if q == 0 else 0.0
		B[Mesh.ARRAY_BONES] = bo6; B[Mesh.ARRAY_WEIGHTS] = we6
	elif w in ["zara", "cookie"]: # gloves go over these hands: everything past the wrist is taken off so nothing pokes through
		var K7: int = A[Mesh.ARRAY_BONES].size() / W.size(); var bo7 = B[Mesh.ARRAY_BONES]; var we7 = B[Mesh.ARRAY_WEIGHTS]; var hb := {}
		var sk7: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
		for q in mi.skin.get_bind_count():
			var nm := String(mi.skin.get_bind_name(q)) if mi.skin.get_bind_name(q) != &"" else sk7.get_bone_name(mi.skin.get_bind_bone(q))
			if nm.contains("Hand"): hb[q] = true
		var cut7 := PackedInt32Array(); var n7 := 0
		for i in range(0, keep.size(), 3):
			var on := 0.0
			for q in 3: for r in K7: if hb.has(bo7[keep[i + q] * K7 + r]): on += we7[keep[i + q] * K7 + r]
			if on > 2.9: n7 += 1; continue
			for q in 3: cut7.append(keep[i + q])
		keep = cut7; print("   hands off, triangles ", n7)
	var cu := PackedFloat32Array()
	if gown.size() > 0: # the gown was glued to both legs: it hangs from the hips now, and rig.gd swings it
		var hp := -1; var K3: int = A[Mesh.ARRAY_BONES].size() / W.size(); var sk3: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
		for q in mi.skin.get_bind_count(): if (String(mi.skin.get_bind_name(q)) if mi.skin.get_bind_name(q) != &"" else sk3.get_bone_name(mi.skin.get_bind_bone(q))).ends_with("Hips"): hp = q
		var side := {} # welded points agree
		for i in gown: if not side.has(W[i]) or absf(gown[i]) > absf(side[W[i]]): side[W[i]] = gown[i]
		for turn in 5: # dark hems and seams belong to the cloth when most of what is around them does
			var add := {}
			for p in near:
				if side.has(p) or not near.has(p): continue
				var k5 := 0; var sum5 := 0.0
				for q in near[p]: if side.has(q): k5 += 1; sum5 += side[q]
				if k5 * 2 >= near[p].size(): add[p] = sum5 / k5
			for p in add: side[p] = add[p]
		var bo3 = B[Mesh.ARRAY_BONES]; var we3 = B[Mesh.ARRAY_WEIGHTS]
		for i in W.size():
			if not side.has(W[i]): continue
			var t: float = ramp(.004, .35, absf(side[W[i]])); var lo := 0
			for q in K3: if we3[i * K3 + q] < we3[i * K3 + lo]: lo = q
			for q in K3: we3[i * K3 + q] *= 1.0 - t
			bo3[i * K3 + lo] = hp; we3[i * K3 + lo] = t
		B[Mesh.ARRAY_BONES] = bo3; B[Mesh.ARRAY_WEIGHTS] = we3
		var cut3 := PackedInt32Array(); var n3 := 0
		for i in range(0, keep.size(), 3):
			var on := 0; var lowest := 9.0
			for q in 3:
				if keep[i + q] < W.size(): on += int(side.has(W[keep[i + q]]) and absf(side[W[keep[i + q]]]) > .3)
				lowest = minf(lowest, v[keep[i + q]].z / (TALL * .01))
			if on in [1, 2] and lowest < .42: n3 += 1; continue # cloth stuck to a stocking
			for q in 3: cut3.append(keep[i + q])
		keep = cut3
		# what is left in tiny scraps goes
		var u5 := {}; var r5 := func(q: int) -> int:
			while u5.get(q, q) != q: q = u5[q]
			return q
		var wk := func(i: int) -> int: return W[i] if i < W.size() else 1000000 + i
		for i in range(0, keep.size(), 3):
			for q in [1, 2]: var a5: int = r5.call(wk.call(keep[i])); var b5: int = r5.call(wk.call(keep[i + q])); if a5 != b5: u5[a5] = b5
		var n5 := {}; for i in range(0, keep.size(), 3): var a5: int = r5.call(wk.call(keep[i])); n5[a5] = n5.get(a5, 0) + 1
		var cut5 := PackedInt32Array(); var gone5 := 0
		for i in range(0, keep.size(), 3):
			if n5[r5.call(wk.call(keep[i]))] < 90 and v[keep[i]].z / (TALL * .01) < .5: gone5 += 1; continue
			for q in 3: cut5.append(keep[i + q])
		keep = cut5; print("   scraps gone ", gone5)
		cu.resize(v.size()); for i in W.size(): cu[i] = side.get(W[i], 0.0)
		print("   gown points ", gown.size(), "  unstuck ", n3)
	B[Mesh.ARRAY_NORMAL] = N; B[Mesh.ARRAY_COLOR] = C; B[Mesh.ARRAY_TEX_UV2] = U; B[Mesh.ARRAY_INDEX] = keep
	var cf := 0; if cu.size() > 0: B[Mesh.ARRAY_CUSTOM0] = cu; cf = Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, B, [], {}, (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if B[Mesh.ARRAY_WEIGHTS].size() == B[Mesh.ARRAY_VERTEX].size() * 8 else 0) | cf)
	print("  saved ", ResourceSaver.save(m, "res://assets/%s_body.res" % w, ResourceSaver.FLAG_COMPRESS), " tris ", keep.size() / 3); s.free()

func _bind(mi: MeshInstance3D, s: Node, n: String) -> int:
	var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
	for q in mi.skin.get_bind_count(): if (String(mi.skin.get_bind_name(q)) if mi.skin.get_bind_name(q) != &"" else sk.get_bone_name(mi.skin.get_bind_bone(q))).ends_with(n): return q
	return -1
