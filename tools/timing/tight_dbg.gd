# Debug: why does a squeezed plan keep over its cap. Check: -s res://tools/timing/tight_dbg.gd -- 15 4 10
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	for m in FP.run(int(a[0]), int(a[1]), int(a[2])):
		if int(m.move) != int(a[2]):
			continue
		print("planned total %.3f" % AnimationSteps.total_duration(m.steps))
	quit()
