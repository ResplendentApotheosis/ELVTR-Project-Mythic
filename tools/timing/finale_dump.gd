# Prints the plan of a finale: three row Rockets on a blank 9x9 board, or the real win of a level (arg: level number).
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/finale_dump.gd -- [level]
# Check: prints one line per step (index, type, start-end, extras) and the plan's total.
extends SceneTree

const PA := preload("res://tests/helpers/picture_api.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const FG := preload("res://tests/helpers/frame_gate.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var steps: Array[Dictionary] = []
	if a.size() > 0:
		var level: int = int(a[0])
		var win: Dictionary = FG.find_win(level)
		var session: LevelSession = FG.session_before_win(level, win)
		var move: Dictionary = (win.moves as Array)[(win.moves as Array).size() - 1]
		var before: Dictionary = BoardSnapshot.piece_grid(session.board())
		var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
		steps = AnimationSteps.build(events, before, session.board(), 0)
		AnimationSteps.retime_finale(steps)
	else:
		var p: Dictionary = PA.finale_plan(func() -> BoardModel:
			var b: BoardModel = BB.blank(9, 9, 1)
			b.palette = BB.spread_palette()
			b.moves = 3
			return b, ["rocket_row", "rocket_row", "rocket_row"], [Vector2i(4, 6), Vector2i(4, 4), Vector2i(4, 2)])
		steps = p.steps
	var st: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var extra: String = ""
		if s.has("with"): extra += " with#%d+%.3f" % [int(s.with), float(s.get("offset", 0.0))]
		if s.has("at"): extra += " at %.3f" % float(s.at)
		if s.has("finale_index"): extra += " F%d" % int(s.finale_index)
		if s.has("name"): extra += " " + String(s.name)
		if s.has("fall_time"): extra += " ft=%.3f" % float(s.fall_time)
		if s.has("move_delays"):
			var mx: float = 0.0
			for k in s.move_delays:
				mx = maxf(mx, float(s.move_delays[k]))
			extra += " mdmax=%.3f md43=%s" % [mx, str((s.move_delays as Dictionary).get(Vector2i(4, 3), "-"))]
		if s.has("moves") and s.moves is Array: extra += " mv=%d" % (s.moves as Array).size()
		if s.has("cells") and (s.cells as Array).size() < 10: extra += " cells=" + str(s.cells)
		elif s.has("cells"): extra += " cells=%d" % (s.cells as Array).size()
		if s.has("cell"): extra += " cell=" + str(s.cell)
		print("#%-2d %-14s %.3f-%.3f %s%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), "" if s.get("blocks", true) else "nb", extra])
	print("TOTAL ", AnimationSteps.total_duration(steps))
	quit()
