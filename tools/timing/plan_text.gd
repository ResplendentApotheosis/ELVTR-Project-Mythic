# Prints the whole plan of level 19 (seed 5) move 0 as text, one key per line, for a diff between two builds. Run: -s res://tools/timing/plan_text.gd. Check: prints P rows.
extends SceneTree


func _initialize() -> void:
	var att: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(19), {"seed": 5})
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 19 * 100 + 5
	att.board.moves = maxi(att.board.moves, 5)
	var move: Dictionary = LevelBot.choose_move(att, rng)
	var before: Dictionary = BoardSnapshot.piece_grid(att.board)
	var events: Array[BoardEvent] = MatchResolver.swap(att.board, move.from, move.to) if move.has("from") else MatchResolver.tap(att.board, move.cell)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, att.board)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var keys: Array = s.keys()
		keys.sort()
		for k in keys:
			if k == "grid" or k == "before" or k == "voids":
				continue
			print("P %d %s %s = %s" % [i, s.type, k, str(s[k])])
	quit()
