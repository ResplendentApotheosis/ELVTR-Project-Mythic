# Lists every bare run of 0.5 s or more over the IR-350 R03/R04 fuzz set (levels 11,14,20 seeds 1-2; level 35 seeds 1-10).
# Run: "$GODOT_BIN" --headless --path . -s res://tools/timing/bare_scan.gd. Check: prints BARE rows (none = clean).
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")
const PB := preload("res://tests/helpers/picture_bare.gd")


func _initialize() -> void:
	for cfg in [[[11, 14, 20], [1, 2]], [[35], [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]]]:
		for level in cfg[0]:
			for sd in cfg[1]:
				for m in FP.run(int(level), int(sd), 20):
					if bool(m.win):
						continue
					var pm: Dictionary = PB.measure(m.steps, m.before, BoardSnapshot.piece_grid(m.after_board))
					for run in pm.runs:
						if float(run.len) >= 0.5:
							print("BARE L%d s%d move %d cell %s len %.2f from %.2f exempt '%s'" % [level, sd, m.move, run.cell, run.len, run.from, run.exempt])
	print("SCAN DONE")
	quit()
