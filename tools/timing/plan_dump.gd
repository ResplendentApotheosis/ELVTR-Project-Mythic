# Prints the plan of ONE bot move as a table (index, type, name, start, end, cells, at/with/hold keys) and the stillness gaps, for IR-391 work.
# Run: "$GODOT_BIN" --headless --path . -s res://tools/timing/plan_dump.gd -- <level> <seed> <move>. Throwaway save only. Check: prints "PLAN L.. seed .. move .." then rows.
extends SceneTree

const SAVE_PATH: String = "user://zf_plan_dump_save.json"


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
				_dump(steps, level, sd, n)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	quit()


func _dump(steps: Array[Dictionary], level: int, sd: int, n: int) -> void:
	var st: Array[float] = AnimationSteps.start_times(steps)
	var probe: Array[Dictionary] = steps.duplicate(true)
	var st0: Array[float] = AnimationSteps.start_times(probe)
	var gp: Array = StillGaps._first_gap(probe, st0, 0.0)
	print("DEBUG first gap ", gp, " still_from ", StillGaps._still_from(probe, float(gp[0]), float(gp[1])) if not gp.is_empty() else -1.0, " closed now: ", StillGaps.close(probe))
	print("PLAN L%d seed %d move %d steps %d total %.2f open %.2f" % [level, sd, n, steps.size(), AnimationSteps.total_duration(steps), AnimationSteps.input_open_time(steps)])
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var d: float = float(s.get("duration", 0.0))
		var extra: String = ""
		for k in ["at", "with", "hold", "hold_rule", "blocks", "set_off_by", "finale", "cause", "depends_on", "link_flight", "combo", "wait_for", "lead", "offset"]:
			if s.has(k):
				extra += " %s=%s" % [k, str(s[k])]
		var cells: String = ""
		if s.has("cell"):
			cells += " cell=%s" % str(s.cell)
		if s.has("cells"):
			cells += " cells=%d:%s" % [(s.cells as Array).size(), str((s.cells as Array).slice(0, 3))]
		if s.has("from"):
			cells += " from=%s" % str(s["from"])
		if s.has("to"):
			cells += " to=%s" % str(s["to"])
		if s.has("moves") and not (s.moves is int):
			var mv: String = ""
			for m in (s.moves as Array).slice(0, 12):
				mv += " %s>%s" % [str(m["from"]), str(m["to"])]
			extra += " moves:" + mv
		if s.has("pieces"):
			var pc: String = ""
			for p in (s.pieces as Array).slice(0, 8):
				pc += " %s" % str(p.cell)
			extra += " pieces:" + pc
		print("%3d %-16s %-14s %6.3f -> %6.3f (%.3f)%s%s" % [i, String(s.type), String(s.get("name", "")), st[i], st[i] + d, d, cells, extra])
