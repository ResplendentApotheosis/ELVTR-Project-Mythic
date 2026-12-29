# Prints the plan and any picture that moves up then down (outside a 0.12 cell bounce) for the first bot move of level L seed S: -s res://tools/timing/reversal_probe.gd -- 20 4
extends SceneTree


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var att: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(int(a[0])), {"seed": int(a[1])})
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(a[0]) * 100 + int(a[1])
	var move: Dictionary = LevelBot.choose_move(att, rng)
	var before: Dictionary = BoardSnapshot.piece_grid(att.board)
	var events: Array[BoardEvent] = MatchResolver.swap(att.board, move.from, move.to) if move.has("from") else MatchResolver.tap(att.board, move.cell)
	var tb: int = Time.get_ticks_usec()
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, att.board, 0)
	print("BUILD ms=", (Time.get_ticks_usec() - tb) / 1000.0)
	var st: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var extra: String = ""
		if s.has("moves"):
			extra += " mv=" + str((s.moves as Array).map(func(x: Dictionary) -> String: return "%s>%s" % [x["from"], x["to"]]))
		if s.has("from"):
			extra += " from=%s to=%s" % [str(s.from), str(s.get("to", ""))]
		print("#%-2d %-14s %.3f-%.3f with=%s off=%s%s" % [i, s.type, st[i], st[i] + float(s.get("duration", 0)), s.get("with", "-"), s.get("offset", "-"), extra])
	var tracks: Dictionary = {}
	var t: float = 0.0
	var total: float = AnimationSteps.total_duration(steps)
	while t <= total:
		for p in PictureTimeline.all_pictures_at(steps, t, before):
			(tracks.get_or_add(str(p.id), []) as Array).append([t, p.cell, p.layer])
		t += 1.0 / 60.0
	for p in (tracks.get("g4,8", []) as Array).slice(5, 16):
		print("  g4,8 ", p)
	for id in tracks:
		var pts: Array = tracks[id]
		var last: float = 0.0
		for k in range(1, pts.size()):
			var dy: float = float((pts[k][1] as Vector2).y) - float((pts[k - 1][1] as Vector2).y)
			if absf(dy) < 0.005:
				continue
			if last != 0.0 and signf(dy) != signf(last) and absf(float((pts[k][1] as Vector2).x) - float((pts[k - 1][1] as Vector2).x)) < 0.01:
				print("REVERSAL id=%s t=%.3f cell=%s layer=%s prev=%s" % [id, pts[k][0], str(pts[k][1]), pts[k][2], str(pts[k - 1][1])])
			last = dy
	quit()
