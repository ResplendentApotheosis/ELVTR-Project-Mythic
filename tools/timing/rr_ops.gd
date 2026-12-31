# Probe: prints the picture-timeline operations (time, kind, cell) of a Rocket + Rocket plan that touch cell (4,3) or (3,3).
# Usage: -s res://tools/timing/rr_ops.gd -- [plain|l36] [seed]
extends SceneTree

const RC := preload("res://tests/helpers/rr_cases.gd")

func _initialize() -> void:
	var c: Dictionary = RC.plain_rr(1, Vector2i(3, 3), Vector2i(4, 3))
	var typed: Array[Dictionary] = []
	for s in c.steps:
		typed.append(s)
	for s in typed:
		if String(s.type) in ["fall", "spawn", "clear"]:
			var r: Dictionary = {}
			for k in s:
				if k != "moves" and k != "pieces" and k != "grid" and k != "before":
					r[k] = s[k]
			print("STEP ", str(r).substr(0, 900))
	for o in PictureTimeline._step_ops(typed):
		var d: String = str(o).substr(0, 220)
		if float(o.t) < 0.45 and (d.find("(4, 3)") >= 0 or d.find("(3, 3)") >= 0):
			print("%.3f %s" % [float(o.t), d])
	quit(0)
