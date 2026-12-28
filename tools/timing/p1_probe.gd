# Probe for plan P1 (specials, 26 Dec 2026): finds pictures that leave the screen with no visible cause (IR-221) on seeded random moves of levels 1 to 10,
# and prints the plan around the first one. Reads only (no window, no save file). Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/p1_probe.gd -- removals [limit]
# Check: prints "P1 PROBE DONE"; with the P1 code in place it reports 0 uncaused removals.
extends SceneTree


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var want: String = args[0] if not args.is_empty() else "removals"
	var limit: int = int(args[1]) if args.size() > 1 else 3
	await process_frame
	if want == "removals":
		_removals(limit)
	elif want == "board":
		_board(args[1] if args.size() > 1 else "rocket_orb")
	print("P1 PROBE DONE")
	quit(0)


func _random_move(board: BoardModel, rng: RandomNumberGenerator) -> Dictionary:
	var options: Array[Dictionary] = []
	for y in range(board.height):
		for x in range(board.width):
			var a: Vector2i = Vector2i(x, y)
			if board.is_special(x, y) and not board.is_locked(x, y):
				options.append({"tap": a})
			for b in [a + Vector2i.RIGHT, a + Vector2i.DOWN]:
				if b.x < board.width and b.y < board.height and board.is_playable(b.x, b.y) and MatchResolver.can_swap(board, a, b):
					options.append({"from": a, "to": b})
	if options.is_empty():
		return {}
	return options[rng.randi_range(0, options.size() - 1)]


func _removals(limit: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 221
	var found: int = 0
	var plans: int = 0
	for level in range(1, 11):
		var attempt: LevelAttempt = LevelLoader.load_file("res://levels/level_%03d.json" % level, {"seed": level})
		var board: BoardModel = attempt.board
		for n in range(19):
			board.moves = 30
			var m: Dictionary = _random_move(board, rng)
			if m.is_empty():
				break
			var before: Dictionary = BoardSnapshot.piece_grid(board)
			var events: Array[BoardEvent] = MatchResolver.tap(board, m.tap) if m.has("tap") else MatchResolver.swap(board, m.from, m.to)
			var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
			plans += 1
			var bad: Array[Dictionary] = []
			for rem in PictureTimeline.removals(steps, before):
				if String(rem.cause) == "":
					bad.append(rem)
			if not bad.is_empty():
				found += 1
				print("== level %d move %d: %s uncaused: %s" % [level, n, str(m), str(bad.slice(0, 4))])
				var starts: Array[float] = AnimationSteps.start_times(steps)
				for i in range(steps.size()):
					var s: Dictionary = steps[i]
					var text: String = "  #%d %s %s start %.3f dur %.3f" % [i, String(s.type), String(s.get("name", "")), starts[i], float(s.get("duration", 0.0))]
					for key in ["cell", "cells", "from", "to", "lifted", "delays", "glide_to", "moves", "pieces"]:
						if s.has(key):
							var shown: String = str(s[key])
							text += " %s=%s" % [key, shown.substr(0, 900)]
					print(text)
				if found >= limit:
					print("plans checked: %d" % plans)
					return
	print("plans checked: %d, plans with uncaused removals: %d" % [plans, found])


const MS := preload("res://tests/helpers/made_special.gd")


## One of the IR-217 / IR-221 boards: prints its plan, then every uncaused removal.
func _board(name: String) -> void:
	var board: BoardModel = null
	var a: Vector2i = Vector2i(2, 6)
	var b: Vector2i = Vector2i(2, 7)
	match name:
		"crane_orb":
			board = MS.crane_orb()
		"rocket_orb":
			board = MS.rocket_orb()
		"firecracker_rocket":
			board = MS.firecracker_rocket(true)
			a = Vector2i(3, 5)
			b = Vector2i(3, 4)
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, a, b)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var starts: Array[float] = AnimationSteps.start_times(steps)
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var text: String = "  #%d %s %s start %.3f dur %.3f" % [i, String(s.type), String(s.get("name", "")), starts[i], float(s.get("duration", 0.0))]
		for key in ["cell", "cells", "from", "to", "lifted", "delays", "glide_to", "moves", "lift", "arm"]:
			if s.has(key):
				text += " %s=%s" % [key, str(s[key]).substr(0, 300)]
		print(text)
	for rem in PictureTimeline.removals(steps, before):
		print("  removal %s" % str(rem))
	if OS.get_cmdline_user_args().size() > 2:   # optional third argument: print the pictures at that time
		var tt: float = float(OS.get_cmdline_user_args()[2])
		for pic in PictureTimeline.all_pictures_at(steps, tt, before):
			if String(pic.kind) != "plain":
				print("  pic t=%.3f %s %s cell=%s layer=%s" % [tt, pic.kind, pic.id, str(pic.cell), pic.layer])
		for c in [a, b]:
			print("  pictures_at %s = %d" % [str(c), PictureTimeline.pictures_at(steps, c, tt, before).size()])
