# Dumps the plan of one bot move: every step (type, start, duration) and the piece records of AnimationSteps.piece_moves.
# Check: godot --headless --path . -s res://tools/timing/fall_records_dump.gd -- 25 4 3   (level, seed, move)
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var level: int = int(a[0])
	var seed_value: int = int(a[1])
	var move: int = int(a[2])
	FallFlow.debug_print = true
	var moves: Array[Dictionary] = FP.run(level, seed_value, move)
	FallFlow.debug_print = false
	var m: Dictionary = moves[move - 1]
	var starts: Array[float] = AnimationSteps.start_times(m.steps)
	for i in range(m.steps.size()):
		var s: Dictionary = m.steps[i]
		var extra: String = ""
		if String(s.type) == "clear":
			extra = " cells %s delays %s" % [str(s.cells), str(s.get("delays", []))]
		print("%2d %-10s start %.3f dur %.3f%s" % [i, s.type, starts[i], float(s.get("duration", 0.0)), extra])
	for r in AnimationSteps.piece_moves(m.steps):
		print("stage %d step %d %s %s>%s start %.3f end %.3f legs %s" % [r.stage, r.step, "refill" if r.refill else "piece ", str(r.from), str(r.to), r.start, r.end, str(r.legs)])
	print("empty %.3f at %s ; by_cell %s" % [float(m.m.empty), str(m.m.empty_cell), str(m.m.by_cell)])
	quit()
