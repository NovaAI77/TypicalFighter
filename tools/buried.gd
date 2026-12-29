extends SceneTree
## how deep the arms go into the body, in every pose and attack
var m; var n := 0
func _initialize() -> void: m = load("res://main.tscn").instantiate(); root.add_child(m)
func _process(_d: float) -> bool:
	n += 1; if n < 3: return false
	for x in m.f:
		var l := []
		for fc in [1, -1]:
			x.face = fc
			for p in Moves.P.keys() + ["STAND"]: x.rig.snap(x.want(p)); l.append([snappedf(x.rig.buried(), .001), p])
			for a in Moves.ATK: for i in Moves.keys(a).size(): x.rig.snap(x.turned(Moves.keys(a)[i][1])); l.append([snappedf(x.rig.buried(), .001), a + str(i)])
		l.sort(); l.reverse(); print(x.D.name, " ", l.slice(0, 14))
	return true
