# Lists IR-337 start violations (FR.start_violations) of one bot move. Run: -s res://tools/timing/ir337_l25.gd -- 25 1 8 10 13
# Check: prints level/seed/move and each failing entry.
extends SceneTree
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const FR := preload("res://tests/helpers/fall_records.gd")

func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var moves: Array[Dictionary] = FP.run(int(a[0]), int(a[1]), 20)
	for i in range(2, a.size()):
		for m in moves:
			if int(m.move) == int(a[i]):
				var res: Dictionary = FR.start_violations(m.steps, m.before, FR.records(m.steps))
				print("MOVE L%s s%s m%s win=%s total=%.3f checked=%d bad=%d" % [a[0], a[1], a[i], m.win, float(m.m.total), res.checked, res.bad.size()])
				for line in res.bad:
					print("  BAD ", line)
	quit(0)
