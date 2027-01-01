# Probe for IR-380 / IR-381: for the given levels/seed, prints every cleared cell whose picture is gone BEFORE its own pop start, or still drawn 3 frames after it (same checks as test_flow_ir380_382).
# Run: "$GODOT_BIN" --headless --path . -s res://tools/timing/flow_probe.gd -- <level,level,...> <seed> <moves>. Throwaway save only. Check: prints EARLY-GONE / STILL-THERE rows, then "done".
extends SceneTree

const FRAME: float = 1.0 / 60.0
const SAVE_PATH: String = "user://zf_flow_probe_save.json"


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var sd: int = int(a[1])
	var moves: int = int(a[2])
	for ls in a[0].split(","):
		var level: int = int(ls)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
		var save: SaveService = SaveService.new(SAVE_PATH, func() -> int: return 1000000)
		save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]})
		var session: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
		session.debug_jump_to_level(level)
		if not session.start({"pre_boosters": [], "seed": sd * 7919 + level}):
			continue
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = sd * 1000 + level
		var n: int = 0
		while session.state == LevelSession.PLAYING and n < moves:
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
			_check("L%d seed %d move %d" % [level, sd, n], steps, before)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	print("done")
	quit()


func _check(tag: String, steps: Array[Dictionary], before: Dictionary) -> void:
	var st: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if String(s.type) != "clear" or s.has("glide_to") or bool(s.get("skip_pop", false)):
			continue
		var delays: Array = s.get("delays", [])
		for k in range(s.cells.size()):
			var c: Vector2i = s.cells[k]
			if (s.get("fired", []) as Array).has(c) or (s.get("lifted", []) as Array).has(c):
				continue
			var wait: float = float(delays[k]) if k < delays.size() else 0.0
			var t_pop: float = st[i] + wait
			var old: Array[Dictionary] = PictureTimeline.pictures_at(steps, c, maxf(t_pop - FRAME, 0.0), before)
			var later: Array[Dictionary] = PictureTimeline.pictures_at(steps, c, t_pop + 2.0 * FRAME + 0.001, before)
			if old.is_empty() and wait > FRAME * 2.0:
				print("EARLY-GONE %s clear#%d cell %s pop %.3f wait %.3f" % [tag, i, str(c), t_pop, wait])
			elif not old.is_empty():
				for p in later:
					if not bool(p.get("hidden", false)) and String(p.kind) == String(old[0].kind) and String(p.color) == String(old[0].color):
						print("STILL-THERE %s clear#%d cell %s pop %.3f wait %.3f pic %s" % [tag, i, str(c), t_pop, wait, str(p)])
