# Prints the plan of "Rocket over Crane and Firecracker" (type, start, duration, key fields). Run: -s res://tools/timing/bounce_dump.gd
# Check: a table of steps with special_bounce rows.
extends SceneTree

const R3 := preload("res://tests/helpers/round3.gd")


func _initialize() -> void:
	var r: Dictionary = R3.play(R3.builder({"R-": [[2, 4]], "RC": [[6, 4]], "RF": [[4, 4]]}), R3.tap_move(Vector2i(2, 4)))
	var st: Array[float] = AnimationSteps.start_times(r.steps)
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		print("%2d %-16s %s %.3f +%.3f cell=%s" % [i, s.type, s.get("name", ""), st[i], float(s.get("duration", 0.0)), str(s.get("cell", ""))])
	var wo: Array[Dictionary] = AnimationSteps.without_bounce(r.steps)
	print("without: ", wo.size(), " of ", r.steps.size())
	quit()
