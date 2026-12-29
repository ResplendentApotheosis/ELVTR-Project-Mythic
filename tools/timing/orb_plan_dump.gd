# Prints the plan (type, name, start, duration, cells) of one combo. Run: -s res://tools/timing/orb_plan_dump.gd -- orb_rocket
# Check: a table of steps.
extends SceneTree

const JM := preload("res://tests/helpers/juice_moves.gd")


func _initialize() -> void:
	var id: String = OS.get_cmdline_user_args()[0]
	var board: BoardModel = JM.board_for(id, 1)
	var r: Dictionary = JM.play(id, board)
	var st: Array[float] = AnimationSteps.start_times(r.steps)
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		var extra: String = ""
		for k in (OS.get_cmdline_user_args()[1].split(",") if OS.get_cmdline_user_args().size() > 1 else ["name", "cell", "cells", "kind", "kinds"]):
			if s.has(k):
				extra += " %s=%s" % [k, str(s[k]).substr(0, 400)]
		print("%2d %-18s %.3f +%.3f%s" % [i, s.type, st[i], float(s.get("duration", 0.0)), extra])
	quit()
