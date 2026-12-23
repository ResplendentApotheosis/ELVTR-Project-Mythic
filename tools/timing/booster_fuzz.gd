# Uses every hero booster on every cell of several levels' boards (real BoosterService) and builds the animation plan of each use, timing it.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/booster_fuzz.gd -- <first>-<last>
# Check: prints the slowest plans and "BOOSTER FUZZ DONE"; a run that stops printing means a plan never finished.
extends SceneTree

func _initialize() -> void:
	var span: PackedStringArray = String(OS.get_cmdline_user_args()[0]).split("-")
	var worst: float = 0.0
	var count: int = 0
	var most_events: int = 0
	for level in range(int(span[0]), int(span[span.size() - 1]) + 1):
		for seed_value in range(1, 4):
			for booster in ["hoof_tap", "tail_slam", "peach_row", "peach_col", "peach_d1", "peach_d2"]:
				var probe: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(level), {"seed": seed_value})
				if probe == null:
					continue
				for y in range(probe.board.height):
					for x in range(probe.board.width):
						var attempt: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(level), {"seed": seed_value})
						var board: BoardModel = attempt.board
						if not board.is_playable(x, y):
							continue
						var before: Dictionary = BoardSnapshot.piece_grid(board)
						var events: Array[BoardEvent] = []
						match booster:
							"hoof_tap":
								events = BoosterService.hoof_tap(board, Vector2i(x, y))
							"tail_slam":
								events = BoosterService.tail_slam(board, Vector2i(x, y))
							_:
								var lines: Array = BoosterService.PEACH_LINES
								var idx: int = ["peach_row", "peach_col", "peach_d1", "peach_d2"].find(booster)
								events = BoosterService.peach_toss(board, Vector2i(x, y), lines[idx])
						if events.is_empty():
							continue
						count += 1
						most_events = maxi(most_events, events.size())
						print("BUILD level %d %s (%d,%d) events %d" % [level, booster, x, y, events.size()])
						var t0: int = Time.get_ticks_usec()
						var steps: Array[Dictionary] = AnimationSteps.build(events, before, board, 0)
						var fin: Dictionary = AnimationSteps.retime_finale(steps)
						AnimationSteps.needs_skip(steps)
						var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
						worst = maxf(worst, ms)
						if ms > 150.0:
							print("SLOW %.0f ms level %d %s (%d,%d) events %d steps %d plan %.2f s" % [ms, level, booster, x, y, events.size(), steps.size(), AnimationSteps.total_duration(steps)])
	print("uses built: %d, most events %d, slowest %.0f ms" % [count, most_events, worst])
	print("BOOSTER FUZZ DONE")
	quit(0)
