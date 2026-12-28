# Times how long building a move's plan takes (AnimationSteps.build + retime_finale + PlanTiming), per move of the bot's play, headless. It runs on the main thread when a move starts,
# so a slow one is a hitch at the move's first frame. Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/build_cost_probe.gd -- <level> <seed> <moves>
# Check: prints the five slowest moves (ms) with the number of events and whether it was a win.
extends SceneTree

const SAVE_PATH: String = "user://zf_build_cost_save.json"


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var level: int = int(a[0])
	var seed_value: int = int(a[1])
	var max_moves: int = int(a[2])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	var save: SaveService = SaveService.new(SAVE_PATH, func() -> int: return 1000000)
	save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]})
	var session: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
	session.debug_jump_to_level(level)
	session.start({"pre_boosters": [], "seed": seed_value * 7919 + level})
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value * 1000 + level
	var rows: Array[String] = []
	var n: int = 0
	while session.state == LevelSession.PLAYING and n < max_moves:
		n += 1
		var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
		if move.is_empty():
			break
		var before: Dictionary = BoardSnapshot.piece_grid(session.board())
		var tr0: int = Time.get_ticks_usec()
		var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
		if events.is_empty():
			break
		var resolve_ms: float = float(Time.get_ticks_usec() - tr0) / 1000.0
		var t0: int = Time.get_ticks_usec()
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board(), 0)
		var t1: int = Time.get_ticks_usec()
		AnimationSteps.retime_finale(steps)
		var t2: int = Time.get_ticks_usec()
		rows.append("%08.1f resolve %.1f ms build %.1f ms retime_finale %.1f ms events %d steps %d move %d win %s" % [float(t2 - t0) / 1000.0 + resolve_ms, resolve_ms, float(t1 - t0) / 1000.0, float(t2 - t1) / 1000.0, events.size(), steps.size(), n, str(session.state == LevelSession.WON)])
	rows.sort()
	rows.reverse()
	for r in rows.slice(0, 5):
		print("L%d s%d " % [level, seed_value], r)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	quit()
