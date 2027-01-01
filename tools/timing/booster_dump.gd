# Prints the plan (type, start, duration, lead, with, offset) of one booster move on a blank board. Run: -s res://tools/timing/booster_dump.gd -- tail_slam|hoof_tap|peach_toss|feather_fan
extends SceneTree

const R3 := preload("res://tests/helpers/round3.gd")
const P := preload("res://tests/helpers/p2p4.gd")


func _initialize() -> void:
	var name: String = OS.get_cmdline_user_args()[0]
	var r: Dictionary = R3.play(R3.builder({}), P.booster_move(name))
	var st: Array[float] = R3.starts(r.steps)
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		print("%2d %-14s t=%.3f dur=%.3f lead=%s with=%s off=%s at=%s blocks=%s cells=%d" % [i, s.type, st[i], float(s.get("duration", 0)), s.get("lead", "-"), s.get("with", "-"), s.get("offset", "-"), s.get("at", "-"), s.get("blocks", "-"), (s.get("cells", []) as Array).size()])
	quit()
