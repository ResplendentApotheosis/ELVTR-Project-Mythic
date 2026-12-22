# GUT tests for IR-160 (22 Dec 2026, OQ-244 (e)): the level bot (and the validator) never bump: every bot swap is a soft swap
# (no flag), and every bot report says "bump setting: soft". Replaces the retired IR-96 bot test (OQ-143).
# Coordinates are (x, y). API: tests/API_CONTRACT.md section 43. The CLI test runs only when GODOT_BIN is set.
# Check: run the GUT suite on res://tests/level_bot.
extends "res://tests/helpers/bump_test_base.gd"

const BOT_PATH: String = "res://tools/level_bot/bot_runner.gd"
const CLI_PATH: String = "res://tools/level_bot/level_bot.gd"
const FIXTURE: String = "res://tests/level_loader/fixtures/level_fixture_012.json"

var _scratch: Array[String] = []


func after_each() -> void:
	for f in _scratch:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_scratch.clear()


## The IR-158 test 1 board: Cranes A (1,4), B (2,4), plain Y (3,4), Crane C (4,4), plus Cranes round (4,4) so the bot has Crane swaps to pick.
func _crane_board() -> BoardModel:
	var board: BoardModel = make_board(10, [Vector2i(8, 8)])
	BB.put(board, "RC", [[1, 4]])
	BB.put(board, "YC", [[2, 4]])
	BB.put(board, "Y", [[3, 4]])
	BB.put(board, "BC", [[4, 4], [5, 5], [5, 3]])
	return board


func _attempt(board: BoardModel) -> LevelAttempt:
	var a: LevelAttempt = LevelAttempt.new()
	a.level_id = 12
	a.board = board
	a.tracker = GoalTracker.new([obstacle_goal("OB02", 1)], 12)
	board.goal_tracker = a.tracker
	a.tracker.attach(board)
	return a


func test_IR160_the_bots_swaps_carry_no_flag_and_never_bump() -> void:
	if not ResourceLoader.exists(BOT_PATH):
		fail_test("LevelBot missing: " + BOT_PATH)
		return
	var bot: GDScript = load(BOT_PATH)
	if not bot.has_script_method("choose_move"):
		fail_test("LevelBot.choose_move is missing")
		return
	var swaps: int = 0
	for seed_value in range(12):
		var board: BoardModel = _crane_board()
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = seed_value
		var move: Dictionary = bot.call("choose_move", _attempt(board), rng)
		if move.get("action", "") != "swap":
			continue
		swaps += 1
		assert_false(bool(move.get("bump", false)), "seed %d: the bot's move carries no bump flag" % seed_value)
		var as_played: BoardModel = board.copy()
		var events: Array[BoardEvent] = MatchResolver.swap(as_played, move["from"], move["to"])   # how the bot plays it
		assert_eq(EV.count(events, "bump"), 0, "seed %d: no bump event" % seed_value)
		var explicit: BoardModel = board.copy()
		var with_false: Array[BoardEvent] = BumpApi.swap(explicit, move["from"], move["to"], false)
		assert_eq(events.map(func(e): return [e.type, e.cell]), with_false.map(func(e): return [e.type, e.cell]),
			"seed %d: events equal the same swap with the flag passed as false" % seed_value)
	assert_gt(swaps, 0, "the bot chose at least one swap on this board")


func test_IR160_a_swap_with_no_flag_next_to_a_crane_is_soft() -> void:
	var board: BoardModel = make_board(10, [Vector2i(0, 8), Vector2i(8, 0), Vector2i(8, 8)])
	BB.put(board, "RC", [[1, 4]])
	BB.put(board, "YC", [[2, 4]])
	BB.put(board, "Y", [[3, 4]])
	BB.put(board, "BC", [[4, 4]])
	var events: Array[BoardEvent] = soft(board, Vector2i(4, 4), Vector2i(3, 4))
	assert_eq(EV.count(events, "bump"), 0)
	assert_eq(takeoffs(events), [Vector2i(3, 4)], "only C flies")
	assert_eq(board.get_kind(2, 4), "crane", "B stays")
	assert_eq(board.get_kind(1, 4), "crane", "A stays")


func test_IR160_no_bot_or_validator_script_passes_a_true_flag() -> void:
	var regex: RegEx = RegEx.new()
	regex.compile("swap\\([^\\n]*,\\s*true\\s*\\)")
	for dir in ["res://tools/level_bot", "res://tools/validate_level"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var text: String = FileAccess.get_file_as_string(dir + "/" + f)
				assert_null(regex.search(text), "%s/%s never swaps with the bump flag on" % [dir, f])
				assert_false(text.contains("bump = true") or text.contains("bump: true") or text.contains("\"bump\": true"), "%s/%s sets no bump" % [dir, f])


func test_IR160_the_report_says_bump_setting_soft() -> void:
	var godot: String = OS.get_environment("GODOT_BIN")
	if godot == "" or not FileAccess.file_exists(CLI_PATH):
		pending("GODOT_BIN not set or CLI missing")
		return
	var out_path: String = "user://zf_bot_bump_%d.json" % Time.get_ticks_usec()
	_scratch.append(out_path)
	var output: Array = []
	var args: PackedStringArray = [
		"--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", CLI_PATH, "--",
		ProjectSettings.globalize_path(FIXTURE), "--runs", "2", "--seed", "5", "--out", ProjectSettings.globalize_path(out_path),
	]
	assert_eq(OS.execute(godot, args, output, true), 0)
	assert_true("\n".join(output).contains("bump setting: soft"), "the printed report has the line 'bump setting: soft'")
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(out_path))
	assert_true(d is Dictionary)
	assert_eq(String((d as Dictionary).get("bump_setting", "")), "soft", "the written report has bump_setting 'soft'")
