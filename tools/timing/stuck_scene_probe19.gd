# Probe for test_stuck_board_ir176 T5: plays the bot moves of level 17 (seed 5) through the real view at 8x and, when a tile is still off its cell at the finished signal, prints it and the plan steps.
# Run: -s res://tools/timing/stuck_scene_probe.gd (throwaway scene, no save). Check: prints PROBLEM rows.
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.time_scale = 8.0
	var att: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(19), {"seed": 5})
	var view: GreyboxBoardView = GreyboxBoardView.new()
	root.add_child(view)
	view.setup(att.board)
	var q: AnimationQueue = AnimationQueue.new()
	q.stage = view
	q.slow_motion = 1.0 / 8.0
	root.add_child(q)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 19 * 100 + 5
	for i in range(8):
		att.board.moves = maxi(att.board.moves, 5)
		var move: Dictionary = LevelBot.choose_move(att, rng)
		if move.is_empty():
			break
		var before: Dictionary = BoardSnapshot.piece_grid(att.board)
		var events: Array[BoardEvent] = MatchResolver.swap(att.board, move.from, move.to) if move.has("from") else MatchResolver.tap(att.board, move.cell)
		print("PLAY at ", Time.get_ticks_msec())
		q.play(events, before, att.board)
		var t0: int = Time.get_ticks_msec()
		while q.is_playing() and Time.get_ticks_msec() - t0 < 8000:
			await process_frame
		var real_ms: int = Time.get_ticks_msec() - t0
		var plan: Array[Dictionary] = q.current_plan
		var total: float = AnimationSteps.total_duration(plan)
		var bad: Array = []
		for cell in view._tiles:
			var tl: Node2D = view._tiles[cell]
			var want: Vector2 = view._center(cell)
			if tl.position.distance_to(want) > 0.01:
				bad.append("%s %.1f px" % [cell, tl.position.distance_to(want)])
		print("MOVE %d real %d ms plan total %.3f (x1/8 = %.0f ms) problems %s" % [i, real_ms, total, total * 125.0, bad])
		if not bad.is_empty() or i == 0:
			for _w in range(60):
				await process_frame
			var later: Array = []
			for cell in view._tiles:
				if (view._tiles[cell] as Node2D).position.distance_to(view._center(cell)) > 0.01:
					later.append(cell)
			print("   after 60 more frames still off: ", later)
			for c0 in later:
				var tt: GreyboxPieceTile = view._tiles[c0]
				print("   TILE ", c0, " pos ", tt.position, " want ", view._center(c0), " tween ", tt.move_tween, " valid ", tt.move_tween != null and tt.move_tween.is_valid(), " visible ", tt.visible, " meta gen ", tt.get_meta(&"move_gen", -1), " lastw ", tt.get_meta(&"lastw", "none"), " now ", Time.get_ticks_msec())
			var st: Array[float] = AnimationSteps.start_times(plan)
			for k in range(plan.size()):
				var s: Dictionary = plan[k]
				if ["fall", "spawn", "squash", "sync", "clear", "fire"].has(String(s.type)):
					print("   STEP %d %s t=%.3f dur=%.3f with=%s off=%s at=%s" % [k, s.type, st[k], float(s.get("duration", 0)), s.get("with", "-"), s.get("offset", "-"), s.get("at", "-")])
	quit()
