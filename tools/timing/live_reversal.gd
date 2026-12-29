# Plays the first bot move of level L seed S live (headless) and prints every picture that goes up then down: -s res://tools/timing/live_reversal.gd -- 20 4
# Check: no REVERSAL lines means the IR-179 T4d test would pass.
extends SceneTree

const R9 := preload("res://tests/helpers/round9.gd")


func _initialize() -> void:
	await process_frame
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var level: int = int(a[0])
	var seed_value: int = int(a[1])
	var att: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(level), {"seed": seed_value})
	var view: GreyboxBoardView = GreyboxBoardView.new()
	root.add_child(view)
	view.setup(att.board)
	var q: AnimationQueue = AnimationQueue.new()
	q.stage = view
	root.add_child(q)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = level * 100 + seed_value
	var move: Dictionary = LevelBot.choose_move(att, rng)
	var before: Dictionary = BoardSnapshot.piece_grid(att.board)
	var events: Array[BoardEvent] = MatchResolver.swap(att.board, move.from, move.to) if move.has("from") else MatchResolver.tap(att.board, move.cell)
	var tracks: Dictionary = {}
	q.play(events, before, att.board)
	var t0: int = Time.get_ticks_msec()
	var frame: int = 0
	while q.is_playing() and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
		frame += 1
		for p in view.get_tree().get_nodes_in_group(R9.GROUP):
			if view.is_ancestor_of(p) and not p.is_queued_for_deletion():
				(tracks.get_or_add(p.get_instance_id(), []) as Array).append([frame, (p as Node2D).position])
	print("frames=", frame, " tracks=", tracks.size(), " move=", move)
	var tol: float = 0.12 * view.cell_size
	for id in tracks:
		var pts: Array = tracks[id]
		var final_p: Vector2 = pts[pts.size() - 1][1]
		var last: float = 0.0
		for k in range(1, pts.size()):
			var dy: float = (pts[k][1] as Vector2).y - (pts[k - 1][1] as Vector2).y
			if absf(dy) < 0.5 or absf((pts[k][1] as Vector2).y - final_p.y) <= tol:
				continue
			if last != 0.0 and signf(dy) != signf(last) and absf((pts[k][1] as Vector2).x - final_p.x) < 0.5:
				print("REVERSAL node=%s sample=%d" % [id, k])
				print("   ", pts.slice(maxi(0, k - 5), k + 3))
			last = dy
	quit()
