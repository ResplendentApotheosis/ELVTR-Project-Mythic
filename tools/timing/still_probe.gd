# Replays the bot on a level/seed up to a move, prints that move's plan (finale laid out) and every stretch with nothing moving over 0.1 s (IR-391 debugging).
# Usage: -s res://tools/timing/still_probe.gd -- 24 1 16   (level seed move). Check: prints step lines and STILL lines.
extends SceneTree

const SAVE_PATH: String = "user://still_probe_save.json"


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var level: int = int(a[0])
	var sd: int = int(a[1])
	var want: int = int(a[2])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	var save: SaveService = SaveService.new(SAVE_PATH, func() -> int: return 1000000)
	save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]})
	var session: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
	session.debug_jump_to_level(level)
	if session.start({"pre_boosters": [], "seed": sd * 7919 + level}):
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = sd * 1000 + level
		var n: int = 0
		while session.state == LevelSession.PLAYING and n < want:
			n += 1
			var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
			if move.is_empty():
				break
			var before: Dictionary = BoardSnapshot.piece_grid(session.board())
			var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
			if events.is_empty():
				break
			var steps: Array[Dictionary] = AnimationSteps.build(events, before, session.board(), 0)
			AnimationSteps.retime_finale(steps)
			if n == want:
				var st: Array[float] = AnimationSteps.start_times(steps)
				for i in range(steps.size()):
					var s: Dictionary = steps[i]
					print("#%-3d %-15s %.3f-%.3f %s %s with=%s off=%s at=%s blocks=%s lead=%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0.0)), s.get("name", ""), s.get("cell", ""), s.get("with", "-"), s.get("offset", "-"), s.get("at", "-"), s.get("blocks", true), s.get("lead", "-")])
				var total: float = AnimationSteps.total_duration(steps)
				var run: float = -1.0
				var t: float = 0.0
				while t < total:
					var mv: bool = not PictureTimeline.moving_at(steps, t, before).is_empty() or not PictureTimeline.lantern_floats_at(steps, t).is_empty()
					if mv:
						if run >= 0.0 and t - run > 0.1:
							print("STILL from %.3f to %.3f (%.3f s)" % [run, t, t - run])
						run = -1.0
					elif run < 0.0:
						run = t
					t += 1.0 / 60.0
				if run >= 0.0 and total - run > 0.1:
					print("STILL tail from %.3f to %.3f" % [run, total])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	quit()
