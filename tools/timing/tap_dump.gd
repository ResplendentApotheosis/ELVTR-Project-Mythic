# Prints the plan of tapping a row Rocket on a blank 9x9 board (for comparing with the finale). Check: prints one line per step.
extends SceneTree

const BB := preload("res://tests/helpers/board_builder.gd")


func _initialize() -> void:
	var b: BoardModel = BB.blank(9, 9, 1)
	b.palette = BB.spread_palette()
	b.moves = 5
	b.set_piece(4, 6, "rocket_row", "")
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var ev: Array[BoardEvent] = MatchResolver.tap(b, Vector2i(4, 6))
	var steps: Array[Dictionary] = AnimationSteps.build(ev, before, b)
	var st: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var extra: String = ""
		for k in ["with", "at", "offset", "lead", "move_delays", "column_delays", "delays", "fall_time"]:
			if s.has(k):
				extra += " %s=%s" % [k, str(s[k]).substr(0, 120)]
		print("#%-2d %-10s %.3f-%.3f%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), extra])
	quit()
