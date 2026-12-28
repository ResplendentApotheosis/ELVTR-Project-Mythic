# Regression tool: plays seeded moves (the level bot's, plus a forced special pair every 4th move so every combo runs) on levels 1-50
# and writes one line per move: level, seed, move number, a hash of the move's whole serialized event list. Run it before and after a
# speed change and diff the two files: any difference means the events changed. A final TOTAL line hashes all lines.
# Usage: "$GODOT_BIN" --headless --path . -s res://tools/timing/events_regression.gd -- <out_file> [seeds=2] [moves=25] [first=1] [last=50]
# Check: running it twice on the same code gives identical files; "diff before.txt after.txt" prints nothing.
extends SceneTree

const SAVE_PATH: String = "user://zf_events_regression_save.json"
const SPECIALS: Array[String] = ["rocket_row", "rocket_col", "firecracker", "crane", "orb"]


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var out_path: String = a[0]
	var seeds: int = int(a[1]) if a.size() > 1 else 2
	var max_moves: int = int(a[2]) if a.size() > 2 else 25
	var first: int = int(a[3]) if a.size() > 3 else 1
	var last: int = int(a[4]) if a.size() > 4 else 50
	var lines: PackedStringArray = PackedStringArray()
	var all_text: String = ""
	for level in range(first, last + 1):
		for seed_value in range(1, seeds + 1):
			for l in _play(level, seed_value, max_moves):
				lines.append(l)
				all_text += l + "\n"
	lines.append("TOTAL %d lines hash %d" % [lines.size(), all_text.hash()])
	var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("wrote ", out_path, ": ", lines[lines.size() - 1])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	quit()


func _play(level: int, seed_value: int, max_moves: int) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	var save: SaveService = SaveService.new(SAVE_PATH, func() -> int: return 1000000)
	save.debug_set({"next_level": level, "coins": 1000, "lives": 5, "booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]})
	var session: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
	session.debug_enabled = false   # no TARGET log lines
	session.debug_jump_to_level(level)
	if not session.start({"pre_boosters": [], "seed": seed_value * 7919 + level}):
		return out
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value * 1000 + level
	var n: int = 0
	while session.state == LevelSession.PLAYING and n < max_moves:
		n += 1
		var move: Dictionary = {}
		if n % 4 == 0:
			move = _forced_pair(session.board(), rng)
		if move.is_empty():
			move = LevelBot.choose_move(session.attempt, rng)
		if move.is_empty():
			break
		var events: Array[BoardEvent] = session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to)
		out.append("L%d s%d m%d %s events %d hash %d" % [level, seed_value, n, str(move.get("kind", "bot")), events.size(), _serialize(events).hash()])
	return out


## Puts two random specials side by side on two plain cells and returns the swap that fires them.
func _forced_pair(board: BoardModel, rng: RandomNumberGenerator) -> Dictionary:
	for _try in range(40):
		var x: int = rng.randi_range(0, board.width - 2)
		var y: int = rng.randi_range(0, board.height - 1)
		var from: Vector2i = Vector2i(x, y)
		var to: Vector2i = Vector2i(x + 1, y)
		if board.get_kind(x, y) != "plain" or board.get_kind(x + 1, y) != "plain" or board.is_locked(x, y) or board.is_locked(x + 1, y):
			continue
		var k1: String = SPECIALS[rng.randi_range(0, SPECIALS.size() - 1)]
		var k2: String = SPECIALS[rng.randi_range(0, SPECIALS.size() - 1)]
		board.set_piece(x, y, k1, "")
		board.set_piece(x + 1, y, k2, "")
		return {"action": "swap", "from": from, "to": to, "kind": "%s+%s" % [k1, k2]}
	return {}


func _serialize(events: Array[BoardEvent]) -> String:
	var s: String = ""
	for e in events:
		s += "%s|%s|%s|%s|%s|%s|%s\n" % [e.type, var_to_str(e.cell), var_to_str(e.cells), e.color, e.kind, e.source, var_to_str(e.data)]
	return s
