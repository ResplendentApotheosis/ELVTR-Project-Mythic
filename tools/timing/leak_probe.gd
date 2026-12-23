# Counts engine objects before and after pure-logic work (no window), to tell a leak in the game rules from one in the screen code.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/leak_probe.gd -- 20
# Check: prints objects after each batch; a number that keeps climbing by the same amount is a leak (a reference cycle).
extends SceneTree

func _initialize() -> void:
	var path: String = LevelLoader.level_path(int(OS.get_cmdline_user_args()[0]))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var base: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	print("base objects ", base)
	for batch in range(5):
		var attempt: LevelAttempt = LevelLoader.load_file(path, {"seed": batch + 1})
		var after_load: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
		var copies: int = 0
		for i in range(20):
			var c: BoardModel = attempt.board.copy()
			copies += 1
		var after_copy: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
		var move: Dictionary = LevelBot.choose_move(attempt, rng)
		var after_choose: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
		var events: Array[BoardEvent] = MatchResolver.swap(attempt.board, move.get("from", Vector2i.ZERO), move.get("to", Vector2i.ZERO)) if move.has("from") else MatchResolver.tap(attempt.board, move.cell)
		var after_move: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
		events = []
		attempt = null
		var after_free: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
		print("batch %d: loaded +%d, 20 copies +%d, choose_move +%d, one move +%d, after dropping attempt %+d vs base" % [batch, after_load - base, after_copy - after_load, after_choose - after_copy, after_move - after_choose, after_free - base])
	quit(0)
