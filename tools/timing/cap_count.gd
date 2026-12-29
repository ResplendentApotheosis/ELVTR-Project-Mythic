# Lists the bot moves (fuzz levels x seeds of test_acceptance_fuzz_ir232) with a cell empty for 0.50 s or more. Run: -s res://tools/timing/cap_count.gd [-- level...]
# Check: the last line prints the count; the test needs 0.
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var levels: Array = [2, 3, 6, 10, 15, 18, 20, 21, 25]
	if a.size() > 0:
		levels = []
		for x in a:
			levels.append(int(x))
	var bad: int = 0
	var total: int = 0
	var worst: float = 0.0
	for level in levels:
		for seed_value in range(1, 9):
			for m in FP.run(level, seed_value, 60):
				total += 1
				if bool(m.win):
					continue
				var e: float = float(m.m.empty)
				worst = maxf(worst, e)
				if e >= AnimationSteps.EMPTY_CELL_MAX - 0.0005:
					bad += 1
					print("L%d s%d m%d empty %.3f at %s popstart/detail %s" % [level, seed_value, m.move, e, str(m.m.empty_cell), str((m.m.detail as Array).slice(0, 2))])
	print("TOTAL moves %d, over %d, worst %.3f" % [total, bad, worst])
	quit()
