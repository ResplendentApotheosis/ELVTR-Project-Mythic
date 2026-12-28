# Times the logic resolve and the plan build of the forced frame-gate moves (crane_fill, rocket_sideways) on a level, headless.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/forced_cost_probe.gd -- <level> <kind>
# Check: prints resolve ms, build ms, events and steps.
extends SceneTree

const FG := preload("res://tests/helpers/frame_gate.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	for seed_value in range(1, 4):
		var p: Dictionary = FG.prepare_play(int(a[0]), 20, a[1], seed_value)
		if p.is_empty():
			print("no move"); continue
		var session: LevelSession = p.session
		var move: Dictionary = p.move
		var before: Dictionary = BoardSnapshot.piece_grid(session.board())
		var t0: int = Time.get_ticks_usec()
		var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
		var t1: int = Time.get_ticks_usec()
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board(), 0)
		AnimationSteps.retime_finale(steps)
		var t2: int = Time.get_ticks_usec()
		print("L%s %s seed %d: resolve %.1f ms, build %.1f ms, events %d, steps %d" % [a[0], a[1], seed_value, float(t1 - t0) / 1000.0, float(t2 - t1) / 1000.0, events.size(), steps.size()])
	quit()
