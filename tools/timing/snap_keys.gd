# Debug: prints timing keys of steps i..j of one bot move: -- <level> <seed> <move> <i> <j>. Check: -s res://tools/timing/snap_keys.gd -- 15 4 10 60 82
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	for m in FP.run(int(a[0]), int(a[1]), int(a[2])):
		if int(m.move) != int(a[2]):
			continue
		var st: Array[float] = AnimationSteps.start_times(m.steps)
		for i in range(int(a[3]), int(a[4]) + 1):
			var s: Dictionary = m.steps[i]
			var parts: String = ""
			for k in ["with", "offset", "lead", "at", "duration", "stage_f", "fall_time", "depends_on", "squash_early", "cause_done", "cells"]:
				if s.has(k):
					parts += " %s=%s" % [k, str(s[k]).substr(0, 40)]
			print("#%d %s start=%.3f%s" % [i, s.type, st[i], parts])
	quit()
