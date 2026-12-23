# Plays many levels with the level bot through the real LevelSession and builds the animation plan of every move
# (AnimationSteps.build + retime_finale + needs_skip, like AnimationQueue does). Prints a line for any move whose plan is slow,
# and the move it was about to build BEFORE building it, so a frozen run shows which move froze.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/plan_fuzz.gd -- <first>-<last> <seeds> [slow_ms]
# Check: ends with "FUZZ DONE" and the slowest plans; no output after "BUILD ..." means that plan never finished.
extends SceneTree

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var span: PackedStringArray = String(args[0]).split("-")
	var seeds: int = int(args[1])
	var slow_ms: float = float(args[2]) if args.size() > 2 else 200.0
	var slowest: Array[String] = []
	var total_moves: int = 0
	var path_save: String = "user://zf_hang_probe_fuzz_save.json"
	for level in range(int(span[0]), int(span[span.size() - 1]) + 1):
		for seed_value in range(1, seeds + 1):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path_save))
			var save: SaveService = SaveService.new(path_save, func() -> int: return int(Time.get_unix_time_from_system()))
			var session: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
			session.debug_jump_to_level(level)
			if not session.start({"pre_boosters": []}):
				continue
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = seed_value * 1000 + level
			var guard: int = 0
			while session.state == LevelSession.PLAYING and guard < 80:
				guard += 1
				var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
				if move.is_empty():
					break
				var before: Dictionary = BoardSnapshot.piece_grid(session.board())
				var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
				if events.is_empty():
					break
				total_moves += 1
				print("BUILD level %d seed %d move %d events %d" % [level, seed_value, guard, events.size()])
				var t0: int = Time.get_ticks_usec()
				var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board(), 0)
				var t1: int = Time.get_ticks_usec()
				var fin: Dictionary = AnimationSteps.retime_finale(steps)
				var t2: int = Time.get_ticks_usec()
				var skip: bool = AnimationSteps.needs_skip(steps)
				var t3: int = Time.get_ticks_usec()
				var ms: float = float(t3 - t0) / 1000.0
				if ms > slow_ms:
					slowest.append("SLOW %.0f ms (build %.0f, retime %.0f, skip %.0f) level %d seed %d move %d events %d steps %d plan %.2f s finale %s" % [ms, float(t1 - t0) / 1000.0, float(t2 - t1) / 1000.0, float(t3 - t2) / 1000.0, level, seed_value, guard, events.size(), steps.size(), AnimationSteps.total_duration(steps), str(not fin.is_empty())])
					print(slowest.back())
			print("OBJECTS after level %d seed %d: %d" % [level, seed_value, int(Performance.get_monitor(Performance.OBJECT_COUNT))])
			if session.state == LevelSession.OFFER:
				session.decline_offer()
	print("moves built: ", total_moves)
	print("FUZZ DONE")
	quit(0)
