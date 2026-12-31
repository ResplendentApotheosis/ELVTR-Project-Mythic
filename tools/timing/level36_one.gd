# Probe: one level 36 Rocket+Rocket case in detail. Usage: -s res://tools/timing/level36_one.gd -- seed ax ay tx ty
extends SceneTree
func _initialize() -> void:
	var u: PackedStringArray = OS.get_cmdline_user_args()
	var att: LevelAttempt = LevelLoader.load_file("res://levels/level_036.json", {"seed": int(u[0])})
	var b: BoardModel = att.board
	var a := Vector2i(int(u[1]), int(u[2])); var t := Vector2i(int(u[3]), int(u[4]))
	b.auto_shuffle = false
	b.set_piece(a.x, a.y, "rocket_row", "R"); b.set_piece(t.x, t.y, "rocket_col", "B")
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var ev: Array[BoardEvent] = MatchResolver.swap(b, a, t)
	var steps: Array[Dictionary] = AnimationSteps.build(ev, before, b)
	var st: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var ex: String = ""
		for k in ["name","cell","with","kind","hold_rule","delays"]:
			if s.has(k): ex += " %s=%s" % [k, str(s[k])]
		if s.has("moves"): ex += " mv=" + str((s.moves as Array).map(func(x: Dictionary) -> String: return "%s>%s" % [x["from"], x["to"]]))
		if s.has("cells"): ex += " cells=%d" % (s.cells as Array).size()
		print("#%-2d %-12s %.3f+%.3f%s" % [i, s.type, st[i], float(s.get("duration",0)), ex.substr(0,230)])
	for tt in [0.0,0.05,0.1,0.15,0.2,0.25,0.3,0.35,0.4]:
		var o: String = ""
		for pic in PictureTimeline.all_pictures_at(steps, tt, before):
			var c: Vector2 = pic.cell
			if (absf(c.y - t.y) < 0.6 or absf(c.x - t.x) < 0.6) and str(pic.get("kind","")).begins_with("rocket") or str(pic).find("rocket")>=0:
				o += " " + str(pic).substr(0,160)
		print("t=%.2f %s" % [tt, o])
	quit(0)
