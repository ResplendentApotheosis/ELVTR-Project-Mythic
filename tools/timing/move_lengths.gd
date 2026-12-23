# Plays real bot moves on real levels and reports the longest move (seconds, debris sparkle tail left out, like the tests) and the longest chain link.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/move_lengths.gd -- <first>-<last> <seeds>
# Check: ends with "LENGTHS DONE"; "over 3 s" counts normal moves (not the win finale, which keeps its own 6 s cap) longer than 3.0 s: it should be 0.
extends SceneTree

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var span: PackedStringArray = String(args[0]).split("-")
	var seeds: int = int(args[1])
	var longest: float = 0.0
	var longest_where: String = ""
	var worst_link: float = 0.0
	var worst_link_where: String = ""
	var longest_finale: float = 0.0
	var longest_finale_note: String = ""
	var over: int = 0
	var moves: int = 0
	var long_links: Dictionary = {}
	var path_save: String = "user://zf_move_lengths_save.json"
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
				moves += 1
				var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board(), 0)
				var fin: Dictionary = AnimationSteps.retime_finale(steps)
				var kept: Array[Dictionary] = AnimationSteps._without(steps, func(s: Dictionary) -> bool: return String(s.type) == "debris")
				var total: float = AnimationSteps.total_duration(kept)
				var where: String = "level %d seed %d move %d" % [level, seed_value, guard]
				if not fin.is_empty():
					if total > longest_finale:
						longest_finale = total
						var st: Array[float] = AnimationSteps.start_times(kept)
						var intro: int = -1
						for i in range(kept.size()):
							if String(kept[i].type) == "special" and bool(kept[i].get("finale", false)):
								if intro < 0:
									intro = i   # the first Rocket to appear
						longest_finale_note = "%s: the finale starts at %.2f s and the whole plan ends at %.2f s" % [where, st[intro] if intro >= 0 else -1.0, total]
					continue
				if total > longest:
					longest = total
					longest_where = where
				if total > 3.0005:
					over += 1
					print("OVER 3 s: %.3f %s" % [total, where])
				var starts: Array[float] = AnimationSteps.start_times(steps)
				for i in range(steps.size()):
					var j: int = int(steps[i].get("depends_on", -1))
					if j >= 0 and j < steps.size() and String(steps[i].type) != "wave" and String(steps[j].type) != "wave":
						var link: float = starts[i] - starts[j]
						if link > 0.4005:
							var key: String = "%s(%s) after %s(%s)" % [steps[i].type, steps[i].get("name", ""), steps[j].type, steps[j].get("name", "")]
							long_links[key] = int(long_links.get(key, 0)) + 1
						if link > worst_link:
							worst_link = link
							worst_link_where = where
			if session.state == LevelSession.OFFER:
				session.decline_offer()
	print("moves ", moves)
	print("longest move %.3f s (%s)" % [longest, longest_where])
	print("longest chain link %.3f s (%s)" % [worst_link, worst_link_where])
	print("longest win move plus finale %.3f s (%s)" % [longest_finale, longest_finale_note])
	print("moves over 3 s: ", over)
	print("links over 0.4 s by kind: ", long_links)
	print("LENGTHS DONE")
	quit(0)
