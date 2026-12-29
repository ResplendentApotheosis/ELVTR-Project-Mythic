# Longest empty cell and whole-board stalls (strict standstill over 0.3 s) over the IR-232 fuzz moves. Check: run with -s res://tools/timing/stall_count.gd (about 2.5 minutes).
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var worst: float = 0.0
	var worst_tag: String = ""
	var stalls: int = 0
	var shown: int = 0
	var over: int = 0
	var total: int = 0
	for level in [2, 3, 6, 10, 15, 18, 20, 21, 25]:
		for seed_value in range(1, 9):
			for m in FP.run(level, seed_value, 60):
				total += 1
				var e: float = float(m.m.empty)
				if not bool(m.win) and e > worst:
					worst = e
					worst_tag = "L%d seed %d move %d at %s" % [level, seed_value, m.move, str(m.m.empty_cell)]
				if not bool(m.win) and e > 0.2905:
					over += 1
				if not bool(m.win) and float(m.m.still2) > 0.3:
					stalls += 1
					if shown < 8:
						shown += 1
						print("STALL L%d seed %d move %d still %.2f s" % [level, seed_value, m.move, float(m.m.still2)])
	print("RESULT moves %d, empty over 0.29: %d, longest empty %.2f s (%s), stalls over 0.3 s: %d" % [total, over, worst, worst_tag, stalls])
	quit()
