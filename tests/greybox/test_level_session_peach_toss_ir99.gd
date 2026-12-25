# GUT tests for IR-99 (using Peach Toss in a level) through LevelSession: IR-90's flow, but the cell tap opens a pop-up
# of 4 lines through that cell and picking one is the use (150 coins, unlock at level 29, 3 stored uses on unlock, IR-116 to IR-120).
# Written BEFORE the code: LevelSession.line_choice_cell / line_choices / pick_line, and arm / use / state accepting
# "peach_toss" (API: tests/API_CONTRACT.md section 24). Rules-keeper defaults (a) to (e) of IR-99 are tested as "default".
extends GutTest

const FIXTURE: String = "res://tests/level_loader/fixtures/level_fixture_012.json"
const BAD: String = "res://tests/greybox/fixtures/level_fixture_bad_012.json"
const BB = preload("res://tests/helpers/board_builder.gd")
const BA = preload("res://tests/helpers/booster_api.gd")
const LINES: Array = ["row", "col", "diag_down_right", "diag_down_left"]
const NO_CELL: Vector2i = Vector2i(-1, -1)
const TAP: Vector2i = Vector2i(2, 3)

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
	_file = "user://zf_dash_save_%d.json" % Time.get_ticks_usec()
	_scratch = []
	_save = SaveService.new(_file, Callable(_clock, "read"))


func after_each() -> void:
	var files: Array[String] = [_file, _file + ".tmp", _file + ".bak"]
	files.append_array(_scratch)
	for f in files:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


# ---------------------------------------------------------------- helpers

## A scratch level file from the fixture: id, moves, fully playable 9x9, objects and goals as given.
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
	var path: String = "user://zf_dash_level_%d_%d.json" % [id, Time.get_ticks_usec()]
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	_scratch.append(path)
	return path


## A started session on `level` with `coins`; all three in-level hero boosters unlocked unless overridden.
func _playing(level: int, coins: int, path: String = "", unlocked: Array = ["hoof_tap", "tail_slam", "peach_toss"]) -> Variant:
	_save.debug_set({"next_level": level, "coins": coins, "lives": 5, "hero_unlocked": unlocked})
	var s: Variant = LevelSession.new(path if path != "" else _level_file(level), _save)
	assert_true(s.start({"seed": 7}), "start works: " + s.last_error)
	_freeze(s)
	return s


## Level 29, first attempt: the save has not unlocked Peach Toss yet; starting level 29 does (IR-82).
func _playing_29(coins: int) -> Variant:
	return _playing(29, coins, "", ["hoof_tap", "tail_slam"])


func _freeze(s: LevelSession) -> void:
	var b: BoardModel = s.board()
	for y in range(b.height):
		for x in range(b.width):
			if b.is_playable(x, y) and b.get_content(x, y) == null:
				b.set_piece(x, y, "plain", BB.filler_color(x, y))
	b.auto_shuffle = false


func _snap(s: LevelSession) -> String:
	return str(BoardSnapshot.piece_grid(s.board())) + str(BoardSnapshot.obstacle_grid(s.board()))


## Fails the test (with the API section) when LevelSession lacks the IR-99 pop-up methods.
func _has_popup_api(s: Variant) -> bool:
	for m in ["line_choice_cell", "line_choices", "pick_line"]:
		if not s.has_method(m):
			fail_test("LevelSession.%s() is missing (IR-99, API_CONTRACT.md 24)" % m)
			return false
	return true


## Arm Peach Toss and tap `cell`: the pop-up opens, nothing is spent. Returns false (and fails) if it did not.
func _open(s: Variant, cell: Vector2i) -> bool:
	if not _has_popup_api(s):
		return false
	if not s.arm_hero_booster("peach_toss"):
		fail_test("Peach Toss could not be armed (HERO_BOOSTERS_IN_LEVEL must include it)")
		return false
	var r: Dictionary = s.use_hero_booster(cell)
	assert_false(bool(r.get("ok", true)), "a cell tap is not a use")
	assert_eq(String(r.get("reason", "")), "line_choice", "the cell tap opens the pop-up")
	assert_eq((r.get("events", [1]) as Array).size(), 0, "no events at the cell tap")
	assert_eq(s.line_choice_cell(), cell, "pop-up open over the tapped cell")
	return s.line_choice_cell() == cell


## Arm, tap `cell`, pick `line`. Returns the pick's result ({} if the pop-up did not open).
func _dash(s: Variant, cell: Vector2i, line: String) -> Dictionary:
	if not _open(s, cell):
		return {}
	return s.pick_line(line)


func _type_index(events: Array, type: String) -> int:
	for i in range(events.size()):
		if (events[i] as BoardEvent).type == type:
			return i
	return -1


## The covered cells named by the booster event (default (e)).
func _line(r: Dictionary, line: String = "") -> Array:
	for e in r.get("events", []):
		var ev: BoardEvent = e
		if ev.type == "booster":
			assert_eq(String(ev.data.get("name", "")), "peach_toss")
			if line != "":
				assert_eq(String(ev.data.get("line", "")), line)
			return ev.cells.duplicate()
	fail_test("no booster event in %s" % str(r))
	return []


func _cells(list: Array) -> Array:
	var out: Array = []
	for p in list:
		out.append(Vector2i(int(p[0]), int(p[1])))
	return out


func _row(y: int) -> Array:
	var out: Array = []
	for x in range(9):
		out.append(Vector2i(x, y))
	return out


func _col(x: int) -> Array:
	var out: Array = []
	for y in range(9):
		out.append(Vector2i(x, y))
	return out


func _same_cells(got: Array, want: Array, msg: String) -> void:
	assert_eq(got.size(), want.size(), msg + " (count): got " + str(got))
	for c in want:
		assert_true(got.has(c), "%s: %s covered" % [msg, str(c)])


func _closed(s: Variant, msg: String) -> void:
	if not s.has_method("line_choice_cell"):
		fail_test("LevelSession.line_choice_cell() is missing (IR-99, API_CONTRACT.md 24)")
		return
	assert_eq(s.line_choice_cell(), NO_CELL, msg + ": pop-up closed")
	assert_eq((s.line_choices() as Array).size(), 0, msg + ": no choices")


func _fail_offer(s: LevelSession) -> void:
	s.attempt.board.moves = 0
	s.attempt.tracker.moves_ran_out(s.attempt.board)
	s.state = LevelSession.OFFER
	s.decline_offer()


# ---------------------------------------------------------------- button states

func test_IR99_button_locked_on_level_28_and_arms_nothing() -> void:
	var s: Variant = _playing(28, 500, "", ["hoof_tap", "tail_slam"])
	var st: Dictionary = s.hero_booster_state("peach_toss")
	assert_false(bool(st.get("unlocked", true)), "locked")
	assert_false(bool(st.get("usable", true)))
	assert_false(s.arm_hero_booster("peach_toss"))
	assert_eq(s.armed_hero_booster(), "")


func test_IR99_button_shows_3_stored_on_level_29_then_150_at_0_and_the_price_on_30() -> void:
	var s: Variant = _playing_29(500)
	var st: Dictionary = s.hero_booster_state("peach_toss")
	assert_true(bool(st.get("unlocked", false)), "starting level 29 unlocks it")
	assert_eq(int(st.get("stored", -1)), 3, "3 stored on unlock")
	assert_eq(int(st.get("price", -1)), 150)
	assert_eq(st.keys().size(), 5, "same 5 keys as Hoof Tap")
	assert_false(st.has("free"))
	assert_true(bool(_dash(s, TAP, "col").get("ok", false)))
	st = s.hero_booster_state("peach_toss")
	assert_eq(int(st.get("stored", -1)), 2, "one spent: x2")
	_save.end_attempt("fail")
	var s30: Variant = _playing(30, 500)
	st = s30.hero_booster_state("peach_toss")
	assert_eq(int(st.get("stored", -1)), 0, "debug-unlocked with none stored: shows the price")
	assert_eq(int(st.get("price", -1)), 150)


func test_IR99_cancelled_level_29_start_locks_peach_toss_again() -> void:
	_save.debug_set({"next_level": 29, "coins": 500, "lives": 5, "hero_unlocked": ["hoof_tap", "tail_slam"]})
	var text: String = FileAccess.get_file_as_string(BAD).replace("\"id\": 12,", "\"id\": 29,")
	var bad: String = "user://zf_dash_bad_29_%d.json" % Time.get_ticks_usec()
	var f: FileAccess = FileAccess.open(bad, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	_scratch.append(bad)
	var s: Variant = LevelSession.new(bad, _save)
	assert_false(s.start({"seed": 7}), "board fails to build (IR-88)")
	var st: Dictionary = s.hero_booster_state("peach_toss")
	assert_false(bool(st.get("unlocked", true)), "locked again")
	assert_eq(int(st.get("stored", -1)), 0, "the grant is undone")
	assert_false(s.arm_hero_booster("peach_toss"))


func test_IR99_IR88_a_stored_use_spent_in_a_cancelled_attempt_is_undone_with_the_grant() -> void:
	_save.debug_set({"next_level": 29, "coins": 500, "lives": 5, "hero_unlocked": ["hoof_tap", "tail_slam"]})
	assert_true(bool(_save.start_attempt(29).get("ok", false)), "level 29 attempt starts")
	assert_true(_save.use_hero_booster("peach_toss"), "a stored use")
	assert_eq(BA.stored(self, _save, "peach_toss"), 2)
	_save.cancel_attempt()
	assert_eq(BA.stored(self, _save, "peach_toss"), 0, "the grant is undone")
	assert_true(bool(_save.start_attempt(29).get("ok", false)))
	assert_eq(BA.stored(self, _save, "peach_toss"), 3, "3 again")
	assert_true(_save.use_hero_booster("peach_toss"))
	assert_eq(_save.coins(), 500, "a stored use")


# ---------------------------------------------------------------- pop-up: nothing spent at the cell tap

func test_IR99_cell_tap_opens_popup_with_4_choices_nothing_spent() -> void:
	var s: Variant = _playing(30, 500, _level_file(30, 10))
	var before: String = _snap(s)
	assert_true(s.arm_hero_booster("peach_toss"))
	assert_eq(s.coins(), 500, "arming is free")
	if not _open(s, TAP):
		return
	assert_eq(s.line_choices(), LINES, "exactly 4 choices, in this order")
	assert_eq(s.coins(), 500)
	assert_eq(_save.coins(), 500)
	assert_eq(_snap(s), before, "board unchanged")
	assert_eq(s.moves_left(), 10)
	assert_eq(s.armed_hero_booster(), "peach_toss", "still armed while the pop-up is open")


func test_IR99_pick_line_with_no_popup_open_does_nothing() -> void:
	var s: Variant = _playing(30, 500)
	if not _has_popup_api(s):
		return
	_closed(s, "before any tap")
	var r: Dictionary = s.pick_line("row")
	assert_false(bool(r.get("ok", true)))
	assert_eq(String(r.get("reason", "")), "no_line_choice")
	assert_eq(s.coins(), 500)
	assert_true(s.arm_hero_booster("peach_toss"))
	r = s.pick_line("row")
	assert_eq(String(r.get("reason", "")), "no_line_choice", "armed but no cell tapped yet")
	assert_eq(s.coins(), 500)


func test_IR99_unknown_line_value_is_refused_popup_stays_open() -> void:
	var s: Variant = _playing(30, 500)
	if not _open(s, TAP):
		return
	var before: String = _snap(s)
	var r: Dictionary = s.pick_line("diagonal")
	assert_false(bool(r.get("ok", true)))
	assert_eq(String(r.get("reason", "")), "bad_line")
	assert_eq((r.get("events", [1]) as Array).size(), 0)
	assert_eq(s.coins(), 500)
	assert_eq(_snap(s), before)
	assert_eq(s.line_choice_cell(), TAP, "still open")


# ---------------------------------------------------------------- which cells

func test_IR99_row_pick_clears_row_3_coins_350_moves_same_popup_closed() -> void:
	var s: Variant = _playing(30, 500, _level_file(30, 10))
	var r: Dictionary = _dash(s, TAP, "row")
	if r.is_empty():
		return
	assert_true(bool(r.get("ok", false)), str(r))
	assert_eq(String(r.get("reason", "?")), "")
	_same_cells(_line(r, "row"), _row(3), "row 3")
	assert_eq(s.board().get_color(4, 7), "f4_7", "a cell below the row is untouched")
	assert_eq(s.coins(), 350)
	assert_eq(_save.coins(), 350)
	assert_eq(s.moves_left(), 10)
	_closed(s, "after the pick")
	assert_eq(s.armed_hero_booster(), "", "one pick, one use")


func test_IR99_all_4_lines_from_2_3_each_a_use_of_150() -> void:
	var s: Variant = _playing(30, 1000)
	var want: Dictionary = {
		"row": _row(3),
		"col": _col(2),
		"diag_down_right": _cells([[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7], [7, 8]]),
		"diag_down_left": _cells([[5, 0], [4, 1], [3, 2], [2, 3], [1, 4], [0, 5]]),
	}
	var coins: int = 1000
	for line in LINES:
		var r: Dictionary = _dash(s, TAP, line)
		assert_true(bool(r.get("ok", false)), "%s: %s" % [line, str(r)])
		if r.is_empty():
			return
		_same_cells(_line(r, line), want[line], line)
		coins -= 150
		assert_eq(s.coins(), coins, line + ": 150 coins")


func test_IR99_edge_clipped_diagonals_from_6_1() -> void:
	var s: Variant = _playing(30, 500)
	var r: Dictionary = _dash(s, Vector2i(6, 1), "diag_down_right")
	if r.is_empty():
		return
	assert_true(bool(r.get("ok", false)), str(r))
	_same_cells(_line(r), _cells([[5, 0], [6, 1], [7, 2], [8, 3]]), "\\ through (6,1)")
	assert_eq(s.coins(), 350)
	r = _dash(s, Vector2i(6, 1), "diag_down_left")
	assert_true(bool(r.get("ok", false)), str(r))
	_same_cells(_line(r), _cells([[7, 0], [6, 1], [5, 2], [4, 3], [3, 4], [2, 5], [1, 6], [0, 7]]), "/ through (6,1)")
	assert_eq(s.coins(), 200)


func test_IR99_default_d_corner_offers_4_choices_one_cell_diagonal_is_a_full_use() -> void:
	var s: Variant = _playing(30, 500)
	if not _open(s, Vector2i(0, 8)):
		return
	assert_eq(s.line_choices(), LINES, "all 4 offered at a corner")
	var r: Dictionary = s.pick_line("diag_down_right")
	assert_true(bool(r.get("ok", false)), str(r))
	_same_cells(_line(r), [Vector2i(0, 8)], "only the corner")
	assert_eq(s.coins(), 350, "a full use")
	r = _dash(s, Vector2i(0, 8), "diag_down_left")
	_same_cells(_line(r), _cells([[0, 8], [1, 7], [2, 6], [3, 5], [4, 4], [5, 3], [6, 2], [7, 1], [8, 0]]), "/ through (0,8)")
	assert_eq(s.coins(), 200)


func test_IR99_holes_on_the_line_are_skipped_cells_beyond_covered() -> void:
	var s: Variant = _playing(30, 500)
	s.board().set_playable(4, 5, false)
	s.board().set_playable(5, 3, false)
	var r: Dictionary = _dash(s, TAP, "diag_down_right")
	if r.is_empty():
		return
	assert_true(bool(r.get("ok", false)), str(r))
	_same_cells(_line(r), _cells([[0, 1], [1, 2], [2, 3], [3, 4], [5, 6], [6, 7], [7, 8]]), "\\ with a hole at (4,5)")
	for e in r.get("events", []):
		var ev: BoardEvent = e
		if ev.type == "clear" or ev.type == "hit":
			assert_false(ev.cells.has(Vector2i(4, 5)), "no hit for the hole")
	assert_eq(s.coins(), 350)
	var want: Array = _row(3)
	want.erase(Vector2i(5, 3))
	r = _dash(s, TAP, "row")
	_same_cells(_line(r), want, "row 3 with a hole at (5,3)")
	assert_eq(s.coins(), 200)


func test_IR99_hole_or_off_board_tapped_opens_no_popup_and_disarms() -> void:
	var s: Variant = _playing(30, 500, _level_file(30, 10))
	if not _has_popup_api(s):
		return
	s.board().set_playable(4, 5, false)
	var before: String = _snap(s)
	for cell in [Vector2i(4, 5), Vector2i(-1, 3), Vector2i(9, 9)]:
		assert_true(s.arm_hero_booster("peach_toss"))
		var r: Dictionary = s.use_hero_booster(cell)
		assert_false(bool(r.get("ok", true)))
		assert_eq(String(r.get("reason", "")), "non_playable_cell", str(cell))
		_closed(s, "tap on %s" % str(cell))
		assert_eq(s.armed_hero_booster(), "", "OQ-104 A: disarmed")
	assert_eq(s.coins(), 500)
	assert_eq(_snap(s), before)
	assert_eq(s.moves_left(), 10)


# ---------------------------------------------------------------- multi-cell, specials, collect

func test_IR99_square_pillar_on_the_diagonal_takes_one_hit() -> void:
	var objs: Array = [{"type": "OB06", "x": 4, "y": 4, "w": 2, "h": 2, "hp": 3}, {"type": "OB02", "x": 8, "y": 0, "hp": 1}]
	var s: Variant = _playing(30, 500, _level_file(30, 10, objs, [{"obstacle": "OB02", "count": 1}]))
	var r: Dictionary = _dash(s, Vector2i(0, 0), "diag_down_right")
	if r.is_empty():
		return
	assert_true(bool(r.get("ok", false)), str(r))
	assert_eq(s.board().content_hp(4, 4), 2, "(4,4) and (5,5) on the line: one hit per use")


func test_IR99_diagonal_sets_off_a_rocket_event_order_no_move() -> void:
	var s: Variant = _playing(30, 500, _level_file(30, 10))
	s.board().set_piece(5, 6, "rocket_col", "")
	var r: Dictionary = _dash(s, TAP, "diag_down_right")
	if r.is_empty():
		return
	assert_true(bool(r.get("ok", false)), str(r))
	var i_booster: int = _type_index(r.get("events", []), "booster")
	var i_fire: int = _type_index(r.get("events", []), "rocket_fire")
	assert_gte(i_booster, 0)
	assert_gt(i_fire, i_booster, "booster clear first, then the Rocket fires")
	assert_gt(_type_index(r.get("events", []), "fall"), i_booster)
	assert_lt(_type_index(r.get("events", []), "fall"), i_fire, "fall and refill before the Rocket fires")
	assert_eq(s.moves_left(), 10)
	assert_eq(s.coins(), 350)


func test_IR99_hatchling_on_the_line_is_collected() -> void:
	var s: Variant = _playing(30, 500)
	s.board().set_drop_item(6, 7, "OB11")
	var r: Dictionary = _dash(s, TAP, "diag_down_right")
	if r.is_empty():
		return
	assert_true(bool(r.get("ok", false)), str(r))
	var i: int = _type_index(r.get("events", []), "collected")
	assert_gte(i, 0, "hatchling at (6,7) collected (IR-34)")
	if i >= 0:
		assert_eq((r.get("events", [])[i] as BoardEvent).cell, Vector2i(6, 7))


# ---------------------------------------------------------------- refused, free on 29, 150 on 30

func test_IR99_default_c_refused_pick_leaves_popup_open_and_armed_then_cancel() -> void:
	var s: Variant = _playing(30, 100, _level_file(30, 10))
	if not _open(s, TAP):
		return
	var before: String = _snap(s)
	var r: Dictionary = s.pick_line("row")
	assert_false(bool(r.get("ok", true)))
	assert_eq(String(r.get("reason", "")), "not_enough_coins")
	assert_eq((r.get("events", [1]) as Array).size(), 0)
	assert_eq(s.coins(), 100)
	assert_eq(_snap(s), before)
	assert_eq(s.moves_left(), 10)
	assert_eq(s.line_choice_cell(), TAP, "pop-up still open over (2,3)")
	assert_eq(s.line_choices(), LINES)
	assert_eq(s.armed_hero_booster(), "peach_toss", "still armed")
	s.cancel_hero_booster()   # the button tapped again
	_closed(s, "after the button")
	assert_eq(s.armed_hero_booster(), "")
	assert_eq(s.coins(), 100)


func test_IR99_level_29_stored_use_spent_at_the_pick_not_at_the_cell_tap() -> void:
	var s: Variant = _playing_29(500)
	if not _open(s, TAP):
		return
	assert_eq(int(s.hero_booster_state("peach_toss").get("stored", -1)), 3, "a cell tap is not a use: still 3")
	assert_eq(BA.stored(self, _save, "peach_toss"), 3)
	var r: Dictionary = s.pick_line("col")
	assert_true(bool(r.get("ok", false)), str(r))
	assert_eq(String(r.get("paid_with", "")), "stored")
	assert_eq(s.coins(), 500, "a stored use")
	assert_eq(int(s.hero_booster_state("peach_toss").get("stored", -1)), 2)
	assert_true(bool(_dash(s, Vector2i(6, 6), "row").get("ok", false)))
	assert_true(bool(_dash(s, Vector2i(7, 7), "row").get("ok", false)))
	assert_eq(s.coins(), 500, "three stored uses in all")
	assert_true(bool(_dash(s, Vector2i(5, 6), "row").get("ok", false)))
	assert_eq(s.coins(), 350, "the fourth costs 150")


func test_IR99_level_29_with_0_coins_three_stored_go_through_then_a_paid_one_is_refused() -> void:
	var s: Variant = _playing_29(0)
	for i in range(3):
		assert_true(bool(_dash(s, TAP, "row").get("ok", false)), "stored: not refused for lack of coins")
	assert_eq(s.coins(), 0)
	var r: Dictionary = _dash(s, TAP, "row")
	if r.is_empty():
		return
	assert_false(bool(r.get("ok", true)))
	assert_eq(String(r.get("reason", "")), "not_enough_coins")
	assert_eq(s.coins(), 0)


func test_IR99_level_29_a_spent_use_does_not_come_back_after_a_fail() -> void:
	var s: Variant = _playing_29(500)
	assert_true(bool(_dash(s, TAP, "row").get("ok", false)))
	_fail_offer(s)
	assert_eq(s.state, LevelSession.RETRY)
	assert_true(s.retry({"seed": 8}), s.last_error)
	_freeze(s)
	assert_eq(int(s.hero_booster_state("peach_toss").get("stored", -1)), 2, "2 at the retry, not 3")
	assert_true(bool(_dash(s, TAP, "row").get("ok", false)))
	assert_eq(s.coins(), 500)


func test_IR99_level_30_with_150_coins_one_use_then_refused() -> void:
	var s: Variant = _playing(30, 150)
	assert_true(bool(_dash(s, TAP, "row").get("ok", false)))
	assert_eq(s.coins(), 0)
	assert_eq(int(s.hero_booster_state("peach_toss").get("price", -1)), 150)
	assert_eq(int(s.hero_booster_state("peach_toss").get("stored", -1)), 0)
	assert_eq(String(_dash(s, TAP, "row").get("reason", "")), "not_enough_coins")


# ---------------------------------------------------------------- default (b): cancel paths from the pop-up

func test_IR99_default_b_button_again_closes_popup_nothing_spent_still_free() -> void:
	var s: Variant = _playing_29(500)
	var before: String = _snap(s)
	var moves: int = s.moves_left()
	if not _open(s, TAP):
		return
	s.cancel_hero_booster()
	_closed(s, "button again")
	assert_eq(s.armed_hero_booster(), "")
	assert_eq(s.coins(), 500)
	assert_eq(_snap(s), before)
	assert_eq(s.moves_left(), moves)
	assert_eq(int(s.hero_booster_state("peach_toss").get("stored", -1)), 3, "still 3 stored")


func test_IR99_default_b_tap_on_another_cell_closes_popup_and_does_nothing_else() -> void:
	var s: Variant = _playing_29(500)
	var before: String = _snap(s)
	var moves: int = s.moves_left()
	if not _open(s, TAP):
		return
	assert_eq((s.swap(Vector2i(6, 6), Vector2i(6, 7)) as Array).size(), 0, "no swap while the pop-up is open")
	assert_eq((s.tap(Vector2i(6, 6)) as Array).size(), 0, "no special tap while the pop-up is open")
	var r: Dictionary = s.use_hero_booster(Vector2i(6, 6))
	assert_false(bool(r.get("ok", true)))
	assert_eq(String(r.get("reason", "")), "line_choice_cancelled")
	assert_eq((r.get("events", [1]) as Array).size(), 0)
	_closed(s, "tap on (6,6): no new pop-up")
	assert_eq(s.armed_hero_booster(), "", "disarmed")
	assert_eq(s.coins(), 500)
	assert_eq(_snap(s), before)
	assert_eq(s.moves_left(), moves)
	assert_eq(int(s.hero_booster_state("peach_toss").get("stored", -1)), 3, "still 3 stored")
	# a following cell tap is not a booster tap until armed again
	assert_eq(String(s.use_hero_booster(Vector2i(6, 6)).get("reason", "")), "not_armed")


func test_IR99_default_b_tap_off_the_board_or_on_a_hole_closes_popup() -> void:
	var s: Variant = _playing_29(500)
	s.board().set_playable(7, 7, false)
	var before: String = _snap(s)
	for cell in [Vector2i(-1, -1), Vector2i(7, 7)]:
		if not _open(s, TAP):
			return
		var r: Dictionary = s.use_hero_booster(cell)
		assert_false(bool(r.get("ok", true)))
		_closed(s, "tap on %s" % str(cell))
		assert_eq(s.armed_hero_booster(), "")
	assert_eq(s.coins(), 500)
	assert_eq(_snap(s), before)
	assert_eq(int(s.hero_booster_state("peach_toss").get("stored", -1)), 3, "still 3 stored")


# ---------------------------------------------------------------- no move, can win

func test_IR99_no_move_used_no_fail_no_offer() -> void:
	var objs: Array = [{"type": "OB02", "x": 0, "y": 8, "hp": 1}, {"type": "OB02", "x": 8, "y": 8, "hp": 1},
		{"type": "OB02", "x": 8, "y": 0, "hp": 1}]
	var s: Variant = _playing(30, 500, _level_file(30, 1, objs, [{"obstacle": "OB02", "count": 3}]))
	assert_eq(s.moves_left(), 1)
	var r: Dictionary = _dash(s, TAP, "row")
	if r.is_empty():
		return
	assert_true(bool(r.get("ok", false)), str(r))
	assert_eq(s.moves_left(), 1)
	assert_eq(_type_index(r.get("events", []), "fail"), -1)
	assert_eq(s.state, LevelSession.PLAYING)
	assert_eq(s.offer_price(), 0)


func test_IR99_can_win_with_goal_done_and_finale_rockets() -> void:
	var objs: Array = [{"type": "OB02", "x": 0, "y": 1, "hp": 1}, {"type": "OB02", "x": 7, "y": 8, "hp": 1}]
	var s: Variant = _playing(30, 500, _level_file(30, 8, objs, [{"obstacle": "OB02", "count": 2}]))
	var r: Dictionary = _dash(s, TAP, "diag_down_right")
	if r.is_empty():
		return
	assert_true(bool(r.get("ok", false)), str(r))
	if r.is_empty():
		return
	var i_goal: int = _type_index(r.get("events", []), "goal_done")
	assert_gte(i_goal, 0)
	assert_gt(_type_index(r.get("events", []), "win"), i_goal)
	assert_eq(s.state, LevelSession.WON)
	assert_eq(s.moves_left(), 8)
	assert_eq(s.finale_rockets, 8)
	assert_eq(s.coins(), 410, "500 - 150 + 20 + 5 x 8")
	assert_eq(_save.coins(), 410)


# ---------------------------------------------------------------- not usable

func test_IR99_busy_closes_popup_and_blocks_arming() -> void:
	var s: Variant = _playing(30, 500)
	if not _open(s, TAP):
		return
	s.set_busy(true)
	_closed(s, "a move starts")
	assert_eq(s.armed_hero_booster(), "")
	assert_false(s.arm_hero_booster("peach_toss"), "can't arm while busy")
	assert_false(bool(s.pick_line("row").get("ok", true)))
	s.set_busy(false)
	assert_eq(s.coins(), 500)


func test_IR99_not_usable_on_win_offer_or_retry_and_pick_after_state_change_refused() -> void:
	var objs: Array = [{"type": "OB02", "x": 0, "y": 3, "hp": 1}]
	var s: Variant = _playing(30, 500, _level_file(30, 10, objs, [{"obstacle": "OB02", "count": 1}]))
	assert_true(bool(_dash(s, TAP, "row").get("ok", false)), "wins")
	assert_eq(s.state, LevelSession.WON)
	var coins: int = s.coins()
	assert_false(s.arm_hero_booster("peach_toss"), "win screen")
	assert_eq(s.coins(), coins)
	if s.state != LevelSession.WON:
		return   # the attempt is still open, so a second start would be refused
	# pop-up open, then the state changes (continue offer): the pick is refused, nothing spent
	var s2: Variant = _playing(30, 500)
	if not _open(s2, TAP):
		return
	s2.attempt.board.moves = 0
	s2.attempt.tracker.moves_ran_out(s2.attempt.board)
	s2.state = LevelSession.OFFER
	var r: Dictionary = s2.pick_line("row")
	assert_false(bool(r.get("ok", true)))
	assert_eq(String(r.get("reason", "")), "not_playing")
	_closed(s2, "offer")
	assert_false(s2.arm_hero_booster("peach_toss"), "offer")
	s2.decline_offer()
	assert_false(s2.arm_hero_booster("peach_toss"), "retry screen")
	assert_eq(s2.coins(), 500)


# ---------------------------------------------------------------- default (a): one armed booster at a time

func test_IR99_default_a_peach_disarms_hoof_tap_and_tail_slam_closes_popup() -> void:
	var s: Variant = _playing(30, 500)
	if not _has_popup_api(s):
		return
	assert_true(s.arm_hero_booster("hoof_tap"))
	assert_true(s.arm_hero_booster("peach_toss"))
	assert_eq(s.armed_hero_booster(), "peach_toss")
	assert_false(bool(s.hero_booster_state("hoof_tap").armed))
	var r: Dictionary = s.use_hero_booster(TAP)
	assert_eq(String(r.get("reason", "")), "line_choice", "a pop-up, not a Hoof Tap use")
	assert_eq(s.coins(), 500)
	assert_true(s.arm_hero_booster("tail_slam"))
	_closed(s, "Tail Slam armed")
	assert_eq(s.armed_hero_booster(), "tail_slam")
	assert_false(bool(s.hero_booster_state("peach_toss").armed))
	assert_eq(s.coins(), 500)
	assert_true(s.arm_hero_booster("peach_toss"))
	assert_true(s.arm_hero_booster("hoof_tap"))
	assert_eq(s.armed_hero_booster(), "hoof_tap")
