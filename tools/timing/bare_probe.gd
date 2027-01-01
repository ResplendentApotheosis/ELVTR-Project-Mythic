# Probe for the IR-352 / IR-382 bare gate: for one bot move prints every bare run of 0.5 s or more (cell, from, end) with the pictures near the cell in the middle of the run.
# Run: "$GODOT_BIN" --headless --path . -s res://tools/timing/bare_probe.gd -- <level> <seed> <move>. Throwaway save only. Check: prints BARE rows.
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")
const SAVE_PATH: String = "user://zf_bare_probe_save.json"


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
				var after: Dictionary = BoardSnapshot.piece_grid(session.board())
				if a.size() > 4:
					var cc: Vector2i = Vector2i(int(a[3]), int(a[4]))
					var tt: float = (float(a[6]) if a.size() > 6 else 0.0)
					while tt < (float(a[5]) if a.size() > 5 else 2.1):
						var s2: String = ""
						for p in PictureTimeline.all_pictures_at(steps, tt, before):
							if (p.cell as Vector2).distance_to(Vector2(cc)) < 1.0:
								s2 += " [%s %s %s %s y=%.2f h=%s]" % [p.kind, p.color, p.layer, p.id, (p.cell as Vector2).y, p.hidden]
						print("T %.2f%s" % [tt, s2])
						tt += (0.02 if a.size() > 6 else 0.1)
				if a.size() > 4:
					for rc in (AnimationSteps.piece_moves(steps) as Array):
						if int(rc.to.x) == int(a[3]):
							print("REC ", rc)
				var m: Dictionary = PB.measure(steps, before, after)
				for r in m.runs:
					if float(r.len) >= 0.45 or bool(r.get("neighbour", false)):
						var mid: float = (float(r.from) + float(r.end)) * 0.5
						print("BARE cell %s from %.3f end %.3f len %.2f %s" % [str(r.cell), float(r.from), float(r.end), float(r.len), str(r.get("why", ""))])
						for p in PictureTimeline.all_pictures_at(steps, mid, before):
							if (p.cell as Vector2).distance_to(Vector2(r.cell)) < 1.6:
								print("    pic %s %s at %s layer %s hidden %s vis %s fade %s" % [p.kind, p.color, str(p.cell), p.layer, p.hidden, p.visible, p.on_fade_layer])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	quit()
