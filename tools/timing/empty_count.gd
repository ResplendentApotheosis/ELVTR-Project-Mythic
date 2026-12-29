# Counts the bot moves (levels 2,3,6,10,15,18,20,21,25 x seeds 1-8) whose longest empty cell is over 0.29 s; prints the worst. Check: -s res://tools/timing/empty_count.gd [-- level...].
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
	var lamps: int = 0
	for level in levels:
		var lb: int = 0
		for seed_value in range(1, 9):
			for m in FP.run(level, seed_value, 60):
				total += 1
				var lamp: bool = false
				for s0 in m.steps:
					if String(s0.type) == "light_up":
						lamp = true
				if lamp:
					lamps += 1
					continue
				if not bool(m.win) and float(m.m.empty) > 0.2905:
					bad += 1
					lb += 1
					if a.size() > 0:
						print("L%d s%d m%d empty %.2f at %s" % [level, seed_value, m.move, float(m.m.empty), str(m.m.empty_cell)])
		print("level %d: %d over" % [level, lb])
	print("TOTAL moves %d over %d (lantern moves skipped: %d)" % [total, bad, lamps])
	quit()
