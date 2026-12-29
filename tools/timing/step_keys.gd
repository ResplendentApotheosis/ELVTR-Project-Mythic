# Prints every key of every step of one fuzz move: -- <level> <seed> <move>. Check: run with -s res://tools/timing/step_keys.gd -- 10 1 10.
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	for m in FP.run(int(a[0]), int(a[1]), int(a[2])):
		if int(m.move) != int(a[2]):
			continue
		for i in range(m.steps.size()):
			var s: Dictionary = m.steps[i]
			var parts: PackedStringArray = []
			for k in s:
				if ["moves", "grid", "before", "look", "pieces", "land", "stagger", "ease"].has(String(k)):
					continue
				parts.append("%s=%s" % [k, str(s[k])])
			print("#%d %s" % [i, " ".join(parts)])
	quit()
