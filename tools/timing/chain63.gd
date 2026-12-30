# Dumps the plan of R8.fuzz_case(seed) with each dependent step's cause_done gap (test_chain_start_ir189 T4). Run: -s res://tools/timing/chain63.gd -- 63
extends SceneTree
const R3 := preload("res://tests/helpers/round3.gd")
const R8 := preload("res://tests/helpers/round8.gd")

func _initialize() -> void:
	var c: Dictionary = R8.fuzz_case(int(OS.get_cmdline_user_args()[0]))
	var r: Dictionary = R3.play(c.build, c.move)
	var st: Array[float] = R3.starts(r.steps)
	for i in range(r.steps.size()):
		if i in [15, 16, 17, 18]: print("FULL ", i, " ", str(r.steps[i]).substr(0, 700))
		var s: Dictionary = r.steps[i]
		var ex: String = ""
		for k in ["name", "with", "at", "depends_on", "cause_done", "hold_rule", "cells"]:
			if s.has(k): ex += " %s=%s" % [k, str(s[k]).substr(0, 80)]
		if s.has("moves"): ex += " nmoves=%d" % (s.moves as Array).size()
		print("#%-2d %-12s %.3f-%.3f%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), ex])
	quit(0)
