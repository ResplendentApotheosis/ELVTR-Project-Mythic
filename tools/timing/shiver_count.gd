# Counts shivers (a piece reversing direction outside a planned bounce) LIVE, per writer, over seeded bot moves on several levels, with the landing guard on or off.
# Run (headless is fine; it plays in real time, about 3 s a move): --headless --path . -s res://tools/timing/shiver_count.gd -- <guard 0|1> [moves per level] [levels, e.g. 3,8,12,20,22]
# Check: prints "shivers total N" and one line per writer, then the frames where two writers moved one piece, then stale writes the guard blocked.
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	DebugSwitches.LANDING_SETTLE_GUARD = a.size() > 0 and a[0] == "1"
	DebugSwitches.PIECE_PIXEL_SNAP = a.size() > 3 and a[3] == "1"
	var per_level: int = int(a[1]) if a.size() > 1 else 6
	var levels: PackedStringArray = (a[2] if a.size() > 2 else "3,8,12,20,22").split(",")
	DebugSwitches.LOG_SHIVERS = true
	ShiverLog.silent = true
	ShiverLog.reset()
	var moves_done: int = 0
	for lv in levels:
		var level: int = int(lv)
		var att: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(level), {"seed": 4})
		var view: GreyboxBoardView = GreyboxBoardView.new()
		root.add_child(view)
		view.setup(att.board)
		var q: AnimationQueue = AnimationQueue.new()
		q.stage = view
		root.add_child(q)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = level * 100 + 4
		for m in range(per_level):
			var move: Dictionary = LevelBot.choose_move(att, rng)
			if move.is_empty():
				break
			var before: Dictionary = BoardSnapshot.piece_grid(att.board)
			var events: Array[BoardEvent] = MatchResolver.swap(att.board, move.from, move.to) if move.has("from") else MatchResolver.tap(att.board, move.cell)
			q.play(events, before, att.board)
			var t0: int = Time.get_ticks_msec()
			while q.is_playing() and Time.get_ticks_msec() - t0 < 9000:
				await process_frame
			for i in range(8):
				await process_frame
			moves_done += 1
		q.queue_free()
		view.queue_free()
		await process_frame
	print("guard %s, pixel snap %s: moves %d, frames %d" % ["on" if DebugSwitches.LANDING_SETTLE_GUARD else "off", str(DebugSwitches.PIECE_PIXEL_SNAP), moves_done, ShiverLog.frames_seen])
	print("shivers total %d (outside plan)" % ShiverLog.total())
	for k in ShiverLog.counts:
		print("  writer %-28s %d" % [k, ShiverLog.counts[k]])
	for k in ShiverLog.planned_counts:
		print("  planned %-27s %d" % [k, ShiverLog.planned_counts[k]])
	for k in ShiverLog.double_writes:
		if k == "fall_end + land_offset":
			continue   # the same fall callback writes the target and then the dip in one frame: not two writers
		print("  two writers one piece %-30s %d frames" % [k, ShiverLog.double_writes[k]])
	for k in ShiverLog.blocked:
		print("  stale write (dropped only when guard on) %-18s %d" % [k, ShiverLog.blocked[k]])
	quit()
