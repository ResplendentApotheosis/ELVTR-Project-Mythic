# Prints one bot move's snapped steps and plan length: -- <level> <seed> <move>. Check: run with -s res://tools/timing/snap_one.gd -- 15 4 10
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	for m in FP.run(int(a[0]), int(a[1]), int(a[2])):
		if int(m.move) != int(a[2]):
			continue
		var st: Array[float] = AnimationSteps.start_times(m.steps)
		print("WHY ", FallFlow.why_not)
		print("total=%.3f snaps=%d empty=%.3f %s" % [float(m.m.total), int(m.m.snaps), float(m.m.empty), str(m.m.snap_kinds)])
		for i in range(m.steps.size()):
			var s: Dictionary = m.steps[i]
			var extra: String = ""
			for k in ["cell", "cells", "fall_time"]:
				if s.has(k):
					extra += " %s=%s" % [k, str(s[k])]
			print("#%-2d %-14s %.3f-%.3f%s%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), " SNAP" if bool(s.get("snap", false)) else "", extra])
	quit()
