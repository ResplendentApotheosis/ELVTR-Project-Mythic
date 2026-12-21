# GUT tests for IR-97 (using Tail Slam in a level) through LevelSession: IR-90's flow with a 3x3 block centred on the
# tapped playable cell, 200 coins, 3 stored uses on unlock (IR-116 to IR-120, 21 Dec 2026; OQ-147 A).
# Written BEFORE the code: LevelSession.arm_hero_booster / use_hero_booster / hero_booster_state must accept "tail_slam"
# (API: tests/API_CONTRACT.md section 20). Case labels follow the order of the "Test cases" bullets in IR-97.
extends GutTest

const FIXTURE: String = "res://tests/level_loader/fixtures/level_fixture_012.json"
const BAD: String = "res://tests/greybox/fixtures/level_fixture_bad_012.json"
const BB = preload("res://tests/helpers/board_builder.gd")
const BA = preload("res://tests/helpers/booster_api.gd")

class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _clock: FakeClock
var _file: String = ""
var _scratch: Array[String] = []
var _save: SaveService


func before_each() -> void:
	_clock = FakeClock.new()
	_file = "user://zf_tail_save_%d.json" % Time.get_ticks_usec()
	_scratch = []
	_save = SaveService.new(_file, Callable(_clock, "read"))


func after_each() -> void:
	var files: Array[String] = [_file, _file + ".tmp", _file + ".bak"]
	files.append_array(_scratch)
	for f in files:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


# ---------------------------------------------------------------- helpers

## A scratch level file from the fixture: id, moves, fully playable 9x9 (no holes), objects and goals as given.
## Default object: one far bramble (8,8) and its goal, so no goal is finished by accident.
func _level_file(id: int, moves: int = 26, objects: Array = [], goals: Array = []) -> String:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	d["id"] = id
	d["moves"] = moves
	var rows: Array = []
	for y in range(9):
		rows.append("#########")
	d["cells"] = rows
	if objects.is_empty():
		objects = [{"type": "OB02", "x": 8, "y": 8, "hp": 1}]
		goals = [{"obstacle": "OB02", "count": 1}]
	d["objects"] = objects
	d["goals"] = goals
	var path: String = "user://zf_tail_level_%d_%d.json" % [id, Time.get_ticks_usec()]
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	_scratch.append(path)
	return path


## A started session on level `level` with `coins`; tail_slam and hoof_tap unlocked unless `unlocked` is overridden.
func _playing(level: int, coins: int, path: String = "", unlocked: Array = ["hoof_tap", "tail_slam"]) -> Variant:
	_save.debug_set({"next_level": level, "coins": coins, "lives": 5, "hero_unlocked": unlocked})
	var s: Variant = LevelSession.new(path if path != "" else _level_file(level), _save)
	assert_true(s.start({"seed": 7}), "start works: " + s.last_error)
	_freeze(s)
	return s


## Level 23, first attempt: the save has not unlocked Tail Slam yet; starting level 23 does (IR-82).
func _playing_23(coins: int) -> Variant:
	_save.debug_set({"next_level": 23, "coins": coins, "lives": 5, "hero_unlocked": ["hoof_tap"]})
	var s: Variant = LevelSession.new(_level_file(23), _save)
	assert_true(s.start({"seed": 7}), "start works: " + s.last_error)
	_freeze(s)
	return s


func _freeze(s: LevelSession) -> void:
	var b: BoardModel = s.board()
	for y in range(b.height):
		for x in range(b.width):
			if b.is_playable(x, y) and b.get_content(x, y) == null:
				b.set_piece(x, y, "plain", BB.filler_color(x, y))
	b.auto_shuffle = false


func _snap(s: LevelSession) -> String:
	return str(BoardSnapshot.piece_grid(s.board())) + str(BoardSnapshot.obstacle_grid(s.board()))


func _slam(s: Variant, cell: Vector2i) -> Dictionary:
	assert_true(s.arm_hero_booster("tail_slam"), "Tail Slam armed")
	return s.use_hero_booster(cell)


func _type_index(events: Array, type: String) -> int:
	for i in range(events.size()):
		if (events[i] as BoardEvent).type == type:
			return i
	return -1


## The cells of the booster event (the block the use covered).
func _block(events: Array) -> Array:
	for e in events:
		var ev: BoardEvent = e
		if ev.type == "booster":
			assert_eq(String(ev.data.get("name", "")), "tail_slam")
			return ev.cells.duplicate()
	fail_test("no booster event")
	return []


func _rect(x0: int, y0: int, x1: int, y1: int, skip: Array = []) -> Array:
	var out: Array = []
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if not skip.has(Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out


func _same_cells(got: Array, want: Array, msg: String) -> void:
	assert_eq(got.size(), want.size(), msg + " (count)")
	for c in want:
		assert_true(got.has(c), "%s: %s covered" % [msg, str(c)])


func _fail_offer(s: LevelSession) -> void:
	s.attempt.board.moves = 0
	s.attempt.tracker.moves_ran_out(s.attempt.board)
	s.state = LevelSession.OFFER
	s.decline_offer()


# ---------------------------------------------------------------- button states

func test_IR97_button_locked_on_level_22_and_arms_nothing() -> void:
	_save.debug_set({"next_level": 22, "coins": 500, "lives": 5, "hero_unlocked": ["hoof_tap"]})
	var s: Variant = LevelSession.new(_level_file(22), _save)
	assert_true(s.start({"seed": 7}), s.last_error)
	var st: Dictionary = s.hero_booster_state("tail_slam")
	assert_false(bool(st.get("unlocked", true)), "locked")
	assert_false(bool(st.get("usable", true)))
	assert_false(s.arm_hero_booster("tail_slam"))
	assert_eq(s.armed_hero_booster(), "")


func test_IR97_button_shows_3_stored_on_level_23_then_200_coins_at_0_and_the_count_on_24() -> void:
	var s: Variant = _playing_23(500)
	var st: Dictionary = s.hero_booster_state("tail_slam")
	assert_true(bool(st.get("unlocked", false)), "starting level 23 unlocks it")
	assert_eq(int(st.get("stored", -1)), 3, "3 stored on unlock")
	assert_false(st.has("free"), "no 'free' key")
	assert_eq(int(st.get("price", -1)), 200)
	assert_true(bool(_slam(s, Vector2i(4, 4)).get("ok", false)))
	st = s.hero_booster_state("tail_slam")
	assert_eq(int(st.get("stored", -1)), 2, "one spent: x2")
	assert_eq(int(st.get("price", -1)), 200)
	_save.end_attempt("win", 0)   # close the level 23 attempt before the next start
	var s24: Variant = _playing(24, 500, "", ["hoof_tap", "tail_slam"])
	st = s24.hero_booster_state("tail_slam")
	assert_eq(int(st.get("stored", -1)), 0, "debug-unlocked with no stored uses: shows the price")
	assert_eq(int(st.get("price", -1)), 200)


func test_IR97_hoof_tap_keeps_its_own_count_on_level_23() -> void:
	var s: Variant = _playing_23(500)
	assert_eq(int(s.hero_booster_state("hoof_tap").get("stored", -1)), 0, "Hoof Tap was set up with none")
	assert_eq(int(s.hero_booster_state("tail_slam").get("stored", -1)), 3)
	assert_eq(int(s.hero_booster_state("hoof_tap").get("price", -1)), 100)


func test_IR97_cancelled_level_23_start_locks_tail_slam_again() -> void:
	_save.debug_set({"next_level": 23, "coins": 500, "lives": 5, "hero_unlocked": ["hoof_tap"]})
	var text: String = FileAccess.get_file_as_string(BAD).replace("\"id\": 12,", "\"id\": 23,")
	var bad: String = "user://zf_tail_bad_23_%d.json" % Time.get_ticks_usec()
	var f: FileAccess = FileAccess.open(bad, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	_scratch.append(bad)
	var s: Variant = LevelSession.new(bad, _save)
	assert_false(s.start({"seed": 7}), "board fails to build (IR-88)")
	var st: Dictionary = s.hero_booster_state("tail_slam")
	assert_false(bool(st.get("unlocked", true)), "locked again")
	assert_eq(int(st.get("stored", -1)), 0, "the grant is undone")


# ---------------------------------------------------------------- arming

func test_IR97_arming_is_free_button_again_disarms_hole_tap_cancels() -> void:
	var s: Variant = _playing(24, 500)
	var before: String = _snap(s)
	var moves: int = s.moves_left()
	assert_true(s.arm_hero_booster("tail_slam"))
	assert_eq(s.armed_hero_booster(), "tail_slam")
	assert_true(bool(s.hero_booster_state("tail_slam").armed))
	assert_eq(s.coins(), 500, "arming is free")
	s.cancel_hero_booster()
	assert_eq(s.armed_hero_booster(), "")
	assert_eq(s.coins(), 500)
	# a hole of the board shape as the centre
	s.board().set_playable(6, 6, false)
	var before_hole: String = _snap(s)
	assert_true(s.arm_hero_booster("tail_slam"))
	var r: Dictionary = s.use_hero_booster(Vector2i(6, 6))
	assert_false(bool(r.get("ok", true)))
	assert_eq(s.armed_hero_booster(), "", "OQ-104 A: a hole as centre cancels")
	assert_eq(s.coins(), 500)
	assert_eq(_snap(s), before_hole)
	assert_eq(s.moves_left(), moves)
	assert_ne(before, "")


# ---------------------------------------------------------------- which cells

func test_IR97_full_block_clears_nine_cells_coins_300_moves_unchanged() -> void:
	var s: Variant = _playing(24, 500)
	var moves: int = s.moves_left()
	var r: Dictionary = _slam(s, Vector2i(4, 4))
	assert_true(bool(r.get("ok", false)), str(r))
	_same_cells(_block(r.events), _rect(3, 3, 5, 5), "3x3 around (4,4)")
	assert_eq(s.board().get_color(7, 7), "f7_7", "a cell outside the block and its columns is untouched")
	assert_eq(s.coins(), 300)
	assert_eq(_save.coins(), 300)
	assert_eq(s.moves_left(), moves)
	assert_eq(s.armed_hero_booster(), "", "one tap, one use")


func test_IR97_corner_covers_four_cells_edge_covers_six() -> void:
	var s: Variant = _playing(24, 500)
	s.board().add_content("OB02", 2, 2, 2)
	var r: Dictionary = _slam(s, Vector2i(0, 0))
	assert_true(bool(r.get("ok", false)), str(r))
	_same_cells(_block(r.events), _rect(0, 0, 1, 1), "corner")
	assert_eq(s.board().content_hp(2, 2), 2, "the bramble at (2,2) is outside the block")
	assert_eq(s.coins(), 300)
	_save.end_attempt("fail")
	var s2: Variant = _playing(24, 500)
	var r2: Dictionary = _slam(s2, Vector2i(4, 0))
	_same_cells(_block(r2.events), _rect(3, 0, 5, 1), "top edge")
	assert_eq(s2.coins(), 300)


func test_IR97_next_to_a_hole_it_is_skipped_and_gets_no_hit_or_event() -> void:
	var s: Variant = _playing(24, 500)
	s.board().set_playable(5, 4, false)
	s.board().add_content("OB02", 6, 4, 1)
	var r: Dictionary = _slam(s, Vector2i(4, 4))
	assert_true(bool(r.get("ok", false)), str(r))
	_same_cells(_block(r.events), _rect(3, 3, 5, 5, [Vector2i(5, 4)]), "8 cells")
	for e in r.events:
		var ev: BoardEvent = e
		assert_false(ev.cell == Vector2i(5, 4) and ev.type != "fall" and ev.type != "refill", "no event for the hole (%s)" % ev.type)
		if ev.type == "clear" or ev.type == "hit":
			assert_false(ev.cells.has(Vector2i(5, 4)), "hole not in %s" % ev.type)
	assert_eq(s.board().content_hp(6, 4), 1, "the bramble outside the 3x3 is untouched")
	assert_eq(s.coins(), 300)


# ---------------------------------------------------------------- refused, stored uses on 23, no move, win

func test_IR97_refused_with_150_coins_changes_nothing_and_stays_armed() -> void:
	var s: Variant = _playing(24, 150)
	var before: String = _snap(s)
	var moves: int = s.moves_left()
	var r: Dictionary = _slam(s, Vector2i(4, 4))
	assert_false(bool(r.get("ok", true)))
	assert_eq(r.get("reason", ""), "not_enough_coins")
	assert_eq((r.get("events", []) as Array).size(), 0)
	assert_eq(s.coins(), 150)
	assert_eq(_snap(s), before)
	assert_eq(s.moves_left(), moves)
	assert_eq(s.armed_hero_booster(), "tail_slam", "OQ-103 A: stays armed")


func test_IR97_level_23_three_stored_uses_then_200() -> void:
	var s: Variant = _playing_23(500)
	for i in range(3):
		var r: Dictionary = _slam(s, Vector2i(2 + 2 * i, 2 + 2 * i))
		assert_true(bool(r.get("ok", false)))
		assert_eq(String(r.get("paid_with", "")), "stored")
		assert_eq(s.coins(), 500, "stored use %d" % (i + 1))
	var r4: Dictionary = _slam(s, Vector2i(6, 6))
	assert_true(bool(r4.get("ok", false)))
	assert_eq(String(r4.get("paid_with", "")), "coins")
	assert_eq(s.coins(), 300)
	assert_eq(int(s.hero_booster_state("tail_slam").get("price", -1)), 200)
	assert_eq(int(s.hero_booster_state("tail_slam").get("stored", -1)), 0)


func test_IR97_level_23_with_150_coins_stored_goes_through_then_a_paid_one_is_refused() -> void:
	var s: Variant = _playing_23(150)
	for i in range(3):
		assert_true(bool(_slam(s, Vector2i(2 + 2 * i, 2 + 2 * i)).get("ok", false)), "stored: not refused for lack of coins")
	assert_eq(s.coins(), 150)
	var r: Dictionary = _slam(s, Vector2i(6, 6))
	assert_false(bool(r.get("ok", true)))
	assert_eq(r.get("reason", ""), "not_enough_coins")
	assert_eq(s.coins(), 150)


func test_IR97_a_spent_stored_use_does_not_come_back_after_a_fail() -> void:
	var s: Variant = _playing_23(500)
	assert_true(bool(_slam(s, Vector2i(2, 2)).get("ok", false)))
	_fail_offer(s)
	assert_eq(s.state, LevelSession.RETRY)
	assert_true(s.retry({"seed": 8}), s.last_error)
	_freeze(s)
	assert_eq(int(s.hero_booster_state("tail_slam").get("stored", -1)), 2, "2 left at the retry, not 3")
	assert_true(bool(_slam(s, Vector2i(2, 2)).get("ok", false)))
	assert_eq(s.coins(), 500, "still a stored use")


func test_IR97_no_move_used_no_fail_no_offer() -> void:
	var objs: Array = [{"type": "OB02", "x": 0, "y": 8, "hp": 1}, {"type": "OB02", "x": 8, "y": 8, "hp": 1},
		{"type": "OB02", "x": 8, "y": 0, "hp": 1}]
	var s: Variant = _playing(24, 500, _level_file(24, 1, objs, [{"obstacle": "OB02", "count": 3}]))
	assert_eq(s.moves_left(), 1)
	var r: Dictionary = _slam(s, Vector2i(4, 4))
	assert_true(bool(r.get("ok", false)))
	assert_eq(s.moves_left(), 1)
	assert_eq(_type_index(r.events, "fail"), -1)
	assert_eq(s.state, LevelSession.PLAYING)
	assert_eq(s.offer_price(), 0)


func test_IR97_can_win_with_goal_done_and_finale_rockets() -> void:
	var objs: Array = [{"type": "OB02", "x": 3, "y": 3, "hp": 1}, {"type": "OB02", "x": 5, "y": 5, "hp": 1}]
	var s: Variant = LevelSession.new(_level_file(24, 10, objs, [{"obstacle": "OB02", "count": 2}]), _save)
	_save.debug_set({"next_level": 24, "coins": 500, "lives": 5, "hero_unlocked": ["hoof_tap", "tail_slam"]})
	assert_true(s.start({"seed": 7}), s.last_error)
	_freeze(s)
	var r: Dictionary = _slam(s, Vector2i(4, 4))
	assert_true(bool(r.get("ok", false)), str(r))
	var i_goal: int = _type_index(r.events, "goal_done")
	assert_gte(i_goal, 0)
	assert_gt(_type_index(r.events, "win"), i_goal)
	assert_eq(s.state, LevelSession.WON)
	assert_eq(s.moves_left(), 10)
	assert_eq(s.finale_rockets, 10)
	assert_eq(s.coins(), 370, "500 - 200 + 20 + 5 x 10")
	assert_eq(_save.coins(), 370)


## A 5x5, all-playable scratch level with a dew goal (count 25) and no objects (IR-36 Tail Slam dew test, 17 Dec 2026).
func _dew_5x5_file(id: int, moves: int) -> String:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	d["id"] = id
	d["moves"] = moves
	d["width"] = 5
	d["height"] = 5
	d["cells"] = ["#####", "#####", "#####", "#####", "#####"]
	d["underlay"] = [".....", ".....", ".....", ".....", "....."]
	d["objects"] = []
	d["goals"] = [{"obstacle": "OB04", "count": 25}]
	var path: String = "user://zf_tail_dew_%d_%d.json" % [id, Time.get_ticks_usec()]
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	_scratch.append(path)
	return path


func test_IR36_IR97_tail_slam_on_dew_finishes_a_5x5_dew_goal_and_wins() -> void:
	# IR-36 test (rewritten 17 Dec 2026). Moves 5; level 30 (not Tail Slam's tutorial level, so a paid use); 5x5, all
	# 25 cells playable; only goal OB04 count 25; the harness gives dew to 17 cells: (2,2) and the 16 cells outside
	# x 1-3, y 1-3 (17/25); coins 500. Tail Slam centred on (2,2) -> the 3x3 gets dew (8 new) -> 25/25; a win once the
	# board settles; moves still 5 (IR-62); 500 - 200 = 300 before the win, then + 20 + 5 x 5 finale Rockets.
	var s: Variant = _playing(30, 500, _dew_5x5_file(30, 5))
	var b: BoardModel = s.board()
	for y in range(5):
		for x in range(5):
			var inner: bool = x >= 1 and x <= 3 and y >= 1 and y <= 3
			if not inner or Vector2i(x, y) == Vector2i(2, 2):
				BB.set_dew(b, x, y)
	assert_eq(BB.dew_cells(b).size(), 17, "precondition: 17 cells have dew")
	var r: Dictionary = _slam(s, Vector2i(2, 2))
	assert_true(bool(r.get("ok", false)), str(r))
	assert_eq(BB.dew_cells(b).size(), 25, "all 25 cells have dew")
	assert_gte(_type_index(r.events, "goal_done"), 0, "goal done")
	assert_gt(_type_index(r.events, "win"), _type_index(r.events, "goal_done"), "a win once the board settles")
	assert_eq(s.state, LevelSession.WON)
	assert_eq(s.moves_left(), 5, "moves unchanged")
	assert_eq(s.finale_rockets, 5)
	assert_eq(s.coins(), 345, "500 - 200 + 20 + 5 x 5")


# ---------------------------------------------------------------- specials, multi-cell, collect

func test_IR97_sets_off_a_rocket_in_the_block_event_order() -> void:
	var s: Variant = _playing(24, 500)
	s.board().set_piece(5, 5, "rocket_row", "R")
	var moves: int = s.moves_left()
	var r: Dictionary = _slam(s, Vector2i(4, 4))
	assert_true(bool(r.get("ok", false)), str(r))
	var i_booster: int = _type_index(r.events, "booster")
	var i_fire: int = _type_index(r.events, "rocket_fire")
	assert_gte(i_booster, 0)
	assert_gt(i_fire, i_booster, "booster clear first, then the Rocket fires")
	assert_gt(_type_index(r.events, "fall"), i_booster)
	assert_eq(s.moves_left(), moves)
	assert_eq(s.coins(), 300)


func test_IR97_multicell_pillar_takes_one_hit_and_hatchling_is_collected() -> void:
	var s: Variant = _playing(24, 500)
	s.board().add_content("OB06", 2, 2, 3, 2, 2)
	s.board().set_drop_item(0, 2, "OB11")
	var r: Dictionary = _slam(s, Vector2i(1, 1))
	assert_true(bool(r.get("ok", false)), str(r))
	assert_eq(s.board().content_hp(2, 2), 2, "pillar hp 3 -> 2: one hit although only (2,2) is inside")
	assert_gte(_type_index(r.events, "collected"), 0, "hatchling at (0,2) collected (IR-34)")
	assert_eq(s.coins(), 300)


# ---------------------------------------------------------------- not usable

func test_IR97_not_usable_on_win_retry_offer_or_while_busy() -> void:
	var objs: Array = [{"type": "OB02", "x": 4, "y": 4, "hp": 1}]
	var s: Variant = _playing(24, 500, _level_file(24, 10, objs, [{"obstacle": "OB02", "count": 1}]))
	# busy
	assert_true(s.arm_hero_booster("tail_slam"))
	s.set_busy(true)
	assert_eq(s.armed_hero_booster(), "")
	assert_false(bool(s.use_hero_booster(Vector2i(4, 4)).get("ok", true)))
	assert_false(s.arm_hero_booster("tail_slam"), "can't arm while busy")
	s.set_busy(false)
	assert_eq(s.coins(), 500)
	# win screen
	assert_true(bool(_slam(s, Vector2i(4, 4)).get("ok", false)))
	assert_eq(s.state, LevelSession.WON)
	var coins: int = s.coins()
	assert_false(s.arm_hero_booster("tail_slam"))
	assert_eq(s.use_hero_booster(Vector2i(4, 4)).get("reason", ""), "not_playing")
	assert_eq(s.coins(), coins)
	# offer (the won attempt is over; a new session starts on level 24)
	var s2: Variant = _playing(24, 500)
	s2.attempt.board.moves = 0
	s2.attempt.tracker.moves_ran_out(s2.attempt.board)
	s2.state = LevelSession.OFFER
	assert_false(s2.arm_hero_booster("tail_slam"))
	assert_eq(s2.use_hero_booster(Vector2i(4, 4)).get("reason", ""), "not_playing")
	s2.decline_offer()
	assert_false(s2.arm_hero_booster("tail_slam"), "retry screen")
	assert_eq(s2.coins(), 500)


# ---------------------------------------------------------------- default (a): one armed booster at a time

func test_IR97_default_a_arming_tail_slam_disarms_hoof_tap_and_back() -> void:
	var s: Variant = _playing(24, 500)
	assert_true(s.arm_hero_booster("hoof_tap"))
	assert_true(s.arm_hero_booster("tail_slam"))
	assert_eq(s.armed_hero_booster(), "tail_slam")
	assert_false(bool(s.hero_booster_state("hoof_tap").armed))
	assert_eq(s.coins(), 500, "nothing spent by switching")
	var r: Dictionary = s.use_hero_booster(Vector2i(4, 4))
	assert_true(bool(r.get("ok", false)))
	assert_eq(s.coins(), 300, "one Tail Slam use, no Hoof Tap")
	_same_cells(_block(r.events), _rect(3, 3, 5, 5), "block")
	assert_true(s.arm_hero_booster("tail_slam"))
	assert_true(s.arm_hero_booster("hoof_tap"))
	assert_eq(s.armed_hero_booster(), "hoof_tap")
	assert_false(bool(s.hero_booster_state("tail_slam").armed))
