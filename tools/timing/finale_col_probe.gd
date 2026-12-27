# Prints the staged events of the first winning finale of a level for one column (arg 2): clear cells and fall/refill moves in that column. Check: prints lines.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/finale_col_probe.gd -- <level> <column>
extends SceneTree

const FG := preload("res://tests/helpers/frame_gate.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var level: int = int(a[0])
	var col: int = int(a[1])
	var win: Dictionary = FG.find_win(level)
	var session: LevelSession = FG.session_before_win(level, win)
	var move: Dictionary = (win.moves as Array)[(win.moves as Array).size() - 1]
	var before: Dictionary = BoardSnapshot.piece_grid(session.board())
	var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
	var staged: Array[BoardEvent] = FinaleStages.stage(events, before, session.board().width, session.board().height)
	for e in staged:
		var line: String = ""
		match e.type:
			"clear":
				for c in e.cells:
					if c.x == col:
						line += " %s" % str(c)
			"fall":
				for m in e.data.moves:
					if m["from"].x == col:
						line += " %s>%s" % [str(m["from"]), str(m["to"])]
			"refill":
				for c in e.cells:
					if c.x == col:
						line += " %s" % str(c)
			"rocket_fire", "blast":
				line = " cell=%s" % str(e.cell)
		print(e.type, line)
	quit()
