# Times AnimationSteps.build of one bot move, 4 times. Run: -s res://tools/timing/build_prof.gd -- <level> <seed> <move>
# Check: prints BUILD ms per run.
extends SceneTree
const FP := preload("res://tests/helpers/fuzz_plan.gd")

func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var moves: Array[Dictionary] = FP.run(int(a[0]), int(a[1]), int(a[2]))
	var m: Dictionary = moves[int(a[2]) - 1]
	for k in range(4):
		var t0: int = Time.get_ticks_usec()
		AnimationSteps.build(m.events, m.before, m.after_board, 0)
		print("BUILD %.1f ms" % (float(Time.get_ticks_usec() - t0) / 1000.0))
	quit(0)
