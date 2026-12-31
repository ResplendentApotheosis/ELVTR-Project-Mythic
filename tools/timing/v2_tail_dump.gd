# Prints the steps of one fuzz move that end after the last landing (fall / spawn / swap): type, start, end. Usage: godot --headless --path . -s res://tools/timing/v2_tail_dump.gd -- <level> <seed> <move>
# Check: a list of "TAIL" rows and the plan end.
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	for m in FP.run(int(a[0]), int(a[1]), int(a[2])):
		if int(m.move) != int(a[2]):
			continue
		var steps: Array[Dictionary] = m.steps
		var st: Array[float] = AnimationSteps.start_times(steps)
		var land: float = 0.0
		for i in range(steps.size()):
			if ["fall", "spawn", "swap", "invalid_swap", "shuffle"].has(String(steps[i].type)):
				land = maxf(land, st[i] + float(steps[i].get("duration", 0.0)))
		print("LAND_END %.3f STILL %.3f" % [land, AnimationSteps.still_time(steps)])
		for i in range(steps.size()):
			var e: float = st[i] + float(steps[i].get("duration", 0.0))
			if e > land - 0.2:
				print("TAIL %s start %.3f end %.3f cell %s" % [steps[i].type, st[i], e, str(steps[i].get("cell", steps[i].get("cells", "")))])
	quit()
