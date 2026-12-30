# Finds the frames of the flicker test's moves (level, seed) where more live pictures exist than playable cells and prints the extra ones. Run: -s res://tools/timing/extra_pics.gd -- 5 2
# Check: prints max count, frame time and every picture of that frame.
extends SceneTree
func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var att: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(int(a[0])), {"seed": int(a[1])})
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(a[0]) * 100 + int(a[1])
	var playable: int = 0
	for y in range(att.board.height):
		for x in range(att.board.width):
			if att.board.is_playable(x, y):
				playable += 1
	var best: int = 0
	for n in range(8):
		att.board.moves = maxi(att.board.moves, 5)
		var move: Dictionary = LevelBot.choose_move(att, rng)
		if move.is_empty():
			break
		var before: Dictionary = BoardSnapshot.piece_grid(att.board)
		var events: Array[BoardEvent] = MatchResolver.swap(att.board, move.from, move.to) if move.has("from") else MatchResolver.tap(att.board, move.cell)
		if events.is_empty():
			continue
		var steps: Array[Dictionary] = AnimationSteps.build(events, before, att.board, 0)
		var total: float = AnimationSteps.total_duration(steps)
		var k: int = 0
		while float(k) / 60.0 <= total + 1.0 / 60.0:
			var t: float = float(k) / 60.0
			var pics: Array[Dictionary] = []
			for p in PictureTimeline.all_pictures_at(steps, t, before):
				if bool(p.get("hidden", false)) or bool(p.get("on_fade_layer", false)) or String(p.get("layer", "")) == "fading" or not bool(p.get("visible", true)) or float(p.scale) <= 0.5:
					continue
				pics.append(p)
			if pics.size() > best:
				best = pics.size()
				print("move %d t=%.3f count %d playable %d" % [n + 1, t, pics.size(), playable])
				if pics.size() > playable:
					for p in pics:
						if (p.cell as Vector2).y < 0.0 or str(p.id).begins_with("mark") or String(p.layer) != "standing":
							print("   ", str(p).substr(0, 170))
			k += 1
	quit(0)
