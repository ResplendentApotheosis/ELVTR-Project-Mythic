# Counts direction reversals (shivers) per picture, frame by frame, in the plan of one swap that makes two 4-matches (two Rockets) at once, and prints the plan.
# Run: -s res://tools/timing/shiver_probe.gd. Check: the table of steps, then one line per picture that reversed.
extends SceneTree

const R3 := preload("res://tests/helpers/round3.gd")
const FRAME: float = 1.0 / 60.0


func _initialize() -> void:
	var tokens: Dictionary = {"R": [[1, 2], [2, 2], [3, 2], [4, 3]], "B": [[1, 3], [2, 3], [3, 3], [4, 2]]}
	var r: Dictionary = R3.play(R3.builder(tokens), R3.swap_move(Vector2i(4, 2), Vector2i(4, 3)))
	var st: Array[float] = AnimationSteps.start_times(r.steps)
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		print("%2d %-14s %s %.3f +%.3f cell=%s" % [i, s.type, s.get("name", ""), st[i], float(s.get("duration", 0.0)), str(s.get("cell", s.get("cells", "")))])
	var prev: Dictionary = {}
	var dir: Dictionary = {}
	var rev: Dictionary = {}
	var t: float = 0.0
	var end: float = AnimationSteps.total_duration(r.steps)
	while t <= end + FRAME:
		for p in PictureTimeline.all_pictures_at(r.steps, t, r.before):
			var id: String = str(p.id)
			var c: Vector2 = p.cell
			var sc: float = float(p.scale)
			if prev.has(id):
				var d: Vector2 = c - prev[id].c
				var ds: float = sc - float(prev[id].s)
				for axis in ["x", "y", "s"]:
					var v: float = d.x if axis == "x" else (d.y if axis == "y" else ds)
					if absf(v) > 0.0005:
						var key: String = id + axis
						if dir.has(key) and signf(v) != dir[key]:
							rev[key] = rev.get(key, []) + [snappedf(t, 0.001)]
						dir[key] = signf(v)
			prev[id] = {"c": c, "s": sc, "kind": p.kind, "layer": p.layer}
		t += FRAME
	for k in rev:
		print("reversal ", k, " at ", rev[k])
	quit()
