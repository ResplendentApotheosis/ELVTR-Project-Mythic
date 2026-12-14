# Tests that the level bot swaps Crane + Rocket / Firecracker / Crane on purpose from level 5 (IR-27, IR-91, IR-93).
# Crane + Jade Orb (IR-94), Orb + special and Firecracker + Firecracker stay untaught (out of scope).
# Check: run with -gselect=test_bot_crane_combos; the tests use the real BoardModel and LevelBot.choose_move.
extends GutTest

const BB = preload("res://tests/helpers/board_builder.gd")
const BOT_PATH: String = "res://tools/level_bot/bot_runner.gd"


func _bot() -> GDScript:
	return load(BOT_PATH)


func _attempt(board: BoardModel, level_id: int) -> LevelAttempt:
	var a: LevelAttempt = LevelAttempt.new()
	a.level_id = level_id
	a.board = board
	a.tracker = GoalTracker.new([{"obstacle": "OB06", "count": 1}], level_id)
	board.goal_tracker = a.tracker
	a.tracker.attach(board)
	return a


## Two adjacent specials at (4,4) and (5,4) on an otherwise inert board.
func _pair(left: String, right: String) -> BoardModel:
	var board: BoardModel = BB.blank()
	BB.put(board, left, [[4, 4]])
	BB.put(board, right, [[5, 4]])
	return board


func _swap_move() -> Dictionary:
	return {"action": "swap", "from": Vector2i(4, 4), "to": Vector2i(5, 4)}


func _is_the_pair_swap(m: Dictionary) -> bool:
	if m.get("action") != "swap":
		return false
	var cells: Array = [m["from"], m["to"]]
	return cells.has(Vector2i(4, 4)) and cells.has(Vector2i(5, 4))


func test_IR27_IR91_IR93_combo_table_teaches_the_crane_combos_at_level_5() -> void:
	var table: Dictionary = _bot().get_script_constant_map()["COMBO_TAUGHT_AT"]
	for key in ["crane+rocket", "crane+firecracker", "crane+crane"]:
		assert_true(table.has(key), "COMBO_TAUGHT_AT has %s" % key)
		assert_eq(int(table.get(key, -1)), 5, "%s is taught at level 5" % key)
	assert_false(table.has("crane+orb"), "crane+orb stays untaught (IR-94)")
	assert_false(table.has("firecracker+firecracker"), "firecracker+firecracker stays untaught")
	assert_eq(int(table.get("rocket+rocket", -1)), 8, "existing rocket+rocket entry unchanged")
	assert_eq(int(table.get("firecracker+rocket", -1)), 12, "existing firecracker+rocket entry unchanged")


func test_IR93_crane_rocket_swap_is_taught_from_level_5_only() -> void:
	for rocket in ["Y-", "Y|"]:
		var board: BoardModel = _pair("RC", rocket)
		assert_false(_bot().call("_is_taught_move", board, _swap_move(), 4), "crane+%s at level 4" % rocket)
		assert_true(_bot().call("_is_taught_move", board, _swap_move(), 5), "crane+%s at level 5" % rocket)
		var rev: BoardModel = _pair(rocket, "RC")
		assert_true(_bot().call("_is_taught_move", rev, _swap_move(), 5), "%s+crane at level 5" % rocket)
		assert_false(_bot().call("_is_taught_move", rev, _swap_move(), 4), "%s+crane at level 4" % rocket)


func test_IR91_crane_firecracker_swap_is_taught_from_level_5_only() -> void:
	var board: BoardModel = _pair("RC", "YF")
	assert_false(_bot().call("_is_taught_move", board, _swap_move(), 4), "level 4")
	assert_true(_bot().call("_is_taught_move", board, _swap_move(), 5), "level 5")
	assert_true(_bot().call("_is_taught_move", board, _swap_move(), 30), "level 30")


func test_IR27_crane_crane_swap_is_taught_from_level_5_only() -> void:
	var board: BoardModel = _pair("RC", "YC")
	assert_false(_bot().call("_is_taught_move", board, _swap_move(), 4), "level 4")
	assert_true(_bot().call("_is_taught_move", board, _swap_move(), 5), "level 5")


func test_IR94_crane_orb_and_other_combos_stay_untaught() -> void:
	var cases: Array = [["RC", "O"], ["O", "Y-"], ["O", "YF"], ["YF", "RF"], ["O", "RC"]]
	for c in cases:
		var board: BoardModel = _pair(c[0], c[1])
		assert_false(_bot().call("_is_taught_move", board, _swap_move(), 30), "%s + %s at level 30" % [c[0], c[1]])


func _chosen_for(left: String, right: String, level_id: int, seed_value: int) -> Dictionary:
	var a: LevelAttempt = _attempt(_pair(left, right), level_id)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return _bot().call("choose_move", a, rng)


func test_IR93_bot_swaps_crane_with_rocket_at_level_5_not_at_level_4() -> void:
	for s in range(5):
		assert_true(_is_the_pair_swap(_chosen_for("RC", "Y-", 5, s)), "crane+rocket chosen at level 5, seed %d" % s)
		assert_false(_is_the_pair_swap(_chosen_for("RC", "Y-", 4, s)), "not chosen at level 4, seed %d" % s)


func test_IR91_bot_swaps_crane_with_firecracker_at_level_5_not_at_level_4() -> void:
	for s in range(5):
		assert_true(_is_the_pair_swap(_chosen_for("RC", "YF", 5, s)), "crane+firecracker chosen at level 5, seed %d" % s)
		assert_false(_is_the_pair_swap(_chosen_for("RC", "YF", 4, s)), "not chosen at level 4, seed %d" % s)


func test_IR27_bot_swaps_two_cranes_at_level_5_not_at_level_4() -> void:
	for s in range(5):
		assert_true(_is_the_pair_swap(_chosen_for("RC", "YC", 5, s)), "crane+crane chosen at level 5, seed %d" % s)
		assert_false(_is_the_pair_swap(_chosen_for("RC", "YC", 4, s)), "not chosen at level 4, seed %d" % s)
