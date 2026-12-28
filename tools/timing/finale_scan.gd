# Plans the winning move plus finale of the bot's first win with 2+ leftover moves on each level of the playtest list, and prints:
# leftover Rockets, first appearance, first fire, total seconds, staged falls, the longest empty cell (IR-233 measure). Check: prints one line per level.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/finale_scan.gd -- [levels separated by commas]
extends SceneTree

const FG := preload("res://tests/helpers/frame_gate.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var levels: Array = FG.FINALE_LEVELS
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() > 0:
		levels = []
		for p in a[0].split(","):
			levels.append(int(p))
	for level in levels:
		var win: Dictionary = FG.find_win(int(level))
		if win.is_empty():
			print("L%d no win with leftover moves" % level)
			continue
		var session: LevelSession = FG.session_before_win(int(level), win)
		var move: Dictionary = (win.moves as Array)[(win.moves as Array).size() - 1]
		var before: Dictionary = BoardSnapshot.piece_grid(session.board())
		var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board(), 0)
		AnimationSteps.retime_finale(steps)
		var st: Array[float] = AnimationSteps.start_times(steps)
		var first_app: float = -1.0
		var first_fire: float = -1.0
		var falls: int = 0
		for i in range(steps.size()):
			if steps[i].type == "special" and bool(steps[i].get("finale", false)) and first_app < 0.0:
				first_app = st[i]
			if steps[i].type == "fire" and steps[i].has("finale_index") and first_fire < 0.0:
				first_fire = st[i]
			if steps[i].type == "fall" and first_fire >= 0.0:
				falls += 1
		var m: Dictionary = FP.measure(steps, before, BoardSnapshot.piece_grid(session.board()))
		print("L%d left=%d app=%.2f fire=%.2f total=%.2f falls=%d empty=%.3f at %s" % [level, int(win.left), first_app, first_fire, AnimationSteps.total_duration(steps), falls, float(m.empty), str(m.empty_cell)])
	quit()
