# Plays Level 11 with the bot's moves on several seeds and prints where every special went (TargetLog lines), then a table by row.
# Usage: "$GODOT_BIN" --headless -s res://tools/timing/target_report.gd -- <level> <seeds>   (default: 11 12)
# Check: ends with "TARGET REPORT DONE"; rows 0 to 2 are the top of the board. Targeting is only LOGGED here, never changed (IR-192, OQ-271).
extends SceneTree

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var level: int = int(args[0]) if args.size() > 0 else 11
	var seeds: int = int(args[1]) if args.size() > 1 else 12
	var path_save: String = "user://zf_target_report_save.json"
	var lines: Array[String] = []
	var specials_per_kind: Dictionary = {}
	var started: int = 0
	var total_moves: int = 0
	var last_error: String = ""
	for seed_value in range(1, seeds + 1):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path_save))
		var save: SaveService = SaveService.new(path_save, func() -> int: return int(Time.get_unix_time_from_system()))
		save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]})
		var session: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
		session.debug_jump_to_level(level)
		if not session.start({"pre_boosters": []}):
			last_error = session.last_error
			continue
		started += 1
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = seed_value * 1000 + level
		var guard: int = 0
		while session.state == LevelSession.PLAYING and guard < 80:
			guard += 1
			var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
			if move.is_empty():
				break
			var before_moves: int = session.board().moves
			var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
			if events.is_empty():
				break
			total_moves += 1
			var made: Array[String] = TargetLog.lines_for(session.board(), events, level, guard)
			for l in made:
				lines.append(l)
			if before_moves < 0:
				break
	var by_kind: Dictionary = {}   # kind -> {n, with_goal, with_top, hits, top_hits}
	for l in lines:
		var kind: String = _word(l, "kind=")
		var row: Dictionary = by_kind.get(kind, {"n": 0, "with_goal": 0, "with_top": 0, "hits": 0, "top_hits": 0})
		var hits: int = int(_word(l, "goal_hits="))
		var top: int = int(_word(l, "goal_hits_top3="))
		row.n += 1
		row.hits += hits
		row.top_hits += top
		if hits > 0:
			row.with_goal += 1
		if top > 0:
			row.with_top += 1
		by_kind[kind] = row
	print("")
	print("kind | specials | hit a goal | hit a goal in rows 0-2 | goal hits | of which rows 0-2")
	for kind in by_kind:
		var r: Dictionary = by_kind[kind]
		print("%s | %d | %d | %d | %d | %d" % [kind, r.n, r.with_goal, r.with_top, r.hits, r.top_hits])
	var rows_by_kind: Dictionary = {}   # kind -> 9 counts: how many cells of each row the specials' areas covered
	for l in lines:
		var kind2: String = _word(l, "kind=")
		var hist: Array = rows_by_kind.get(kind2, [0, 0, 0, 0, 0, 0, 0, 0, 0])
		var area: String = _word(l, "area=").trim_prefix("[").trim_suffix("]")
		for pair in area.split(";", false):
			var xy: PackedStringArray = pair.split(",")
			if xy.size() == 2 and int(xy[1]) >= 0 and int(xy[1]) < 9:
				hist[int(xy[1])] += 1
		rows_by_kind[kind2] = hist
	print("")
	print("cells covered per board row (row 0 = top), by kind:")
	for kind2 in rows_by_kind:
		print("%s: %s" % [kind2, rows_by_kind[kind2]])
	print("")
	print("Level %d: %d runs started of %d, %d moves played (%s)" % [level, started, seeds, total_moves, last_error])
	print(TargetLog.report(lines))
	print("TARGET REPORT DONE")
	quit(0)


func _word(line: String, key: String) -> String:
	var i: int = line.find(key)
	if i < 0:
		return "0"
	var j: int = line.find(" ", i + key.length())
	return line.substr(i + key.length(), (j if j >= 0 else line.length()) - i - key.length())
