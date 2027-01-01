# Probe for IR-382: for one bot move prints the rule-wait rows and, at the middle of each, whether a live picture also covers the cell (a "ghost" for the test).
# Run: "$GODOT_BIN" --headless --path . -s res://tools/timing/rw_probe.gd -- <level> <seed> <move>. Check: prints ROW lines, GHOST where a live picture covers a rule-wait cell.
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const SAVE_PATH: String = "user://zf_rw_probe_save.json"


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
				for r in RuleWaits.list(steps, before):
					var mid: float = float(r.from) + float(r.bare) * 0.5
					var d: Dictionary = PB.drawn_at(steps, mid, before)
					var ghost: bool = (d.live as Dictionary).has(r.cell)
					print("%s %s %s from %.3f bare %.3f step %s" % ["GHOST" if ghost else "ROW", r["class"], str(r.cell), float(r.from), float(r.bare), r.step])
					if ghost and r.cell == Vector2i(7, 2):
						for k in range(-3, 8):
							var tt: float = float(r.from) + float(k) / 60.0
							print("   t=%.4f floor=%s live=%s" % [tt, str(PictureTimeline.floor_cells_at(steps, tt, before).has(r.cell)), str((PB.drawn_at(steps, tt, before).live as Dictionary).has(r.cell))])
					if ghost:
						for p in PictureTimeline.all_pictures_at(steps, mid, before):
							if (p.cell as Vector2).distance_to(Vector2(r.cell)) < 1.2:
								print("    near: %s" % str(p))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	quit()
