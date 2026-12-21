# GUT tests for IR-101 (using Feather Fan in a level) through LevelSession: ONE tap on the button is the use (no arming),
# 100 coins, unlock at level 36, 3 stored uses on unlock (IR-116 to IR-120). Written BEFORE the code.
# NEW API (tests/API_CONTRACT.md section 26):
#   LevelSession.use_feather_fan() -> Dictionary   {"ok": bool, "reason": String, "events": Array[BoardEvent]}
#   LevelSession.hero_booster_state("feather_fan") (same 5 keys as the other three; price 100, "stored" count, no "free" key)
#   LevelSession.arm_hero_booster("feather_fan") returns false and arms nothing (the Fan has no target).
# Provisional readings are in the function names: OQ170 = one tap, no arming/confirmation (also the disarm default (a));
# OQ171 = no arrangement gives a possible move -> refused; OQ172 = the Fan moves plain pieces and uncovered specials.
# The board is NOT frozen here (the Fan needs a real board with colours, otherwise it has no arrangement, OQ-171).
extends GutTest

const FIXTURE: String = "res://tests/level_loader/fixtures/level_fixture_012.json"
const BAD: String = "res://tests/greybox/fixtures/level_fixture_bad_012.json"
const BB = preload("res://tests/helpers/board_builder.gd")
const LF = preload("res://tests/level_loader/level_fixtures.gd")
const ALL_UNLOCKED: Array = ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]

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
	_file = "user://zf_fan_save_%d.json" % Time.get_ticks_usec()
	_scratch = []
	_save = SaveService.new(_file, Callable(_clock, "read"))


func after_each() -> void:
	var files: Array[String] = [_file, _file + ".tmp", _file + ".bak"]
	files.append_array(_scratch)
	for f in files:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


# ---------------------------------------------------------------- helpers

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
	var path: String = "user://zf_fan_level_%d_%d.json" % [id, Time.get_ticks_usec()]
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	_scratch.append(path)
	return path


## A started session on `level` with `coins`, the Fan and the other boosters unlocked; the board is the real seeded one.
func _playing(level: int, coins: int, path: String = "", seed_value: int = 7, save: SaveService = null) -> Variant:
	var sv: SaveService = _save if save == null else save
	sv.debug_set({"next_level": level, "coins": coins, "lives": 5, "hero_unlocked": ALL_UNLOCKED})
	var s: Variant = LevelSession.new(path if path != "" else _level_file(level), sv)
	assert_true(s.start({"seed": seed_value}), "start works: " + s.last_error)
	return s


## Level 36, first attempt: the save has not unlocked the Fan yet; starting level 36 does (IR-82).
func _playing_36(coins: int, path: String = "") -> Variant:
	_save.debug_set({"next_level": 36, "coins": coins, "lives": 5, "hero_unlocked": ["hoof_tap", "tail_slam", "peach_toss"]})
	var s: Variant = LevelSession.new(path if path != "" else _level_file(36), _save)
	assert_true(s.start({"seed": 7}), "start works: " + s.last_error)
	return s


func _snap(s: LevelSession) -> String:
	return str(BoardSnapshot.piece_grid(s.board())) + str(BoardSnapshot.obstacle_grid(s.board()))


func _obstacles(s: LevelSession) -> String:
	return str(BoardSnapshot.obstacle_grid(s.board()))


func _fan(s: Variant) -> Dictionary:
	return s.use_feather_fan()


func _count(events: Array, type: String) -> int:
	var n: int = 0
	for e in events:
		if (e as BoardEvent).type == type:
			n += 1
	return n


func _fail_offer(s: LevelSession) -> void:
	s.attempt.board.moves = 0
	s.attempt.tracker.moves_ran_out(s.attempt.board)
	s.state = LevelSession.OFFER
	s.decline_offer()


func _no_match_and_a_move(board: BoardModel) -> bool:
	return not BB.has_match(board) and MatchResolver.has_possible_move(board)


# ---------------------------------------------------------------- 1 button states

func test_IR101_button_locked_before_36_then_3_stored_on_36_then_the_price_at_0() -> void:
	_save.debug_set({"next_level": 35, "coins": 500, "lives": 5, "hero_unlocked": ["hoof_tap", "tail_slam", "peach_toss"]})
	var s35: Variant = LevelSession.new(_level_file(35), _save)
	assert_true(s35.start({"seed": 7}), s35.last_error)
	var st: Dictionary = s35.hero_booster_state("feather_fan")
	assert_false(bool(st.get("unlocked", true)), "locked on level 35")
	assert_false(bool(st.get("usable", true)))
	var before: String = _snap(s35)
	var r: Dictionary = _fan(s35)
	assert_false(bool(r.get("ok", true)), "a tap does nothing")
	assert_eq((r.get("events", [1]) as Array).size(), 0)
	assert_eq(_snap(s35), before)
	assert_eq(s35.coins(), 500)
	_save.end_attempt("fail")
	var s36: Variant = _playing_36(500)
	st = s36.hero_booster_state("feather_fan")
	assert_true(bool(st.get("unlocked", false)), "starting level 36 unlocks it (IR-82)")
	assert_eq(int(st.get("stored", -1)), 3, "first attempt: x3")
	assert_eq(int(st.get("price", -1)), 100)
	assert_eq(st.keys().size(), 5)
	assert_false(st.has("free"))
	assert_true(bool(_fan(s36).get("ok", false)))
	st = s36.hero_booster_state("feather_fan")
	assert_eq(int(st.get("stored", -1)), 2, "after one use: x2")
	_save.end_attempt("fail")
	var s37: Variant = _playing(37, 500)
	st = s37.hero_booster_state("feather_fan")
	assert_eq(int(st.get("stored", -1)), 0, "debug-unlocked with none stored: the price shows")
	assert_eq(int(st.get("price", -1)), 100)


# ---------------------------------------------------------------- 2 one tap

func test_IR101_OQ170_one_tap_is_one_use_booster_then_shuffle_no_arming_no_move() -> void:
	var s: Variant = _playing(37, 500, _level_file(37, 10))
	var r: Dictionary = _fan(s)
	assert_true(bool(r.get("ok", false)), str(r))
	var events: Array = r.get("events", [])
	assert_eq((events[0] as BoardEvent).type, "booster")
	assert_eq(String((events[0] as BoardEvent).data.get("name", "")), "feather_fan")
	assert_eq(_count(events, "shuffle"), 1, "one shuffle event")
	assert_eq(s.coins(), 400)
	assert_eq(_save.coins(), 400)
	assert_eq(s.moves_left(), 10)
	assert_eq(s.armed_hero_booster(), "", "not armed afterwards")
	assert_true(bool(_fan(s).get("ok", false)), "a second tap is a second use")
	assert_eq(s.coins(), 300)


func test_IR101_OQ170_arming_the_fan_is_refused_there_is_no_arming() -> void:
	var s: Variant = _playing(37, 500)
	assert_false(s.arm_hero_booster("feather_fan"))
	assert_eq(s.armed_hero_booster(), "")
	assert_eq(s.coins(), 500)


# ---------------------------------------------------------------- 3 free on 36

func test_IR101_level_36_three_stored_uses_then_100() -> void:
	var s: Variant = _playing_36(500)
	for i in range(3):
		var r: Dictionary = _fan(s)
		assert_true(bool(r.get("ok", false)))
		assert_eq(String(r.get("paid_with", "")), "stored")
		assert_eq(s.coins(), 500, "stored use %d" % (i + 1))
	var r4: Dictionary = _fan(s)
	assert_true(bool(r4.get("ok", false)))
	assert_eq(String(r4.get("paid_with", "")), "coins")
	assert_eq(s.coins(), 400)


func test_IR101_level_36_with_0_coins_three_stored_go_through_then_refused() -> void:
	var s: Variant = _playing_36(0)
	for i in range(3):
		assert_true(bool(_fan(s).get("ok", false)), "a stored use is not refused for lack of coins")
	assert_eq(s.coins(), 0)
	var r: Dictionary = _fan(s)
	assert_false(bool(r.get("ok", true)))
	assert_eq(r.get("reason", ""), "not_enough_coins")
	assert_eq(s.coins(), 0)


func test_IR101_level_36_unused_fail_retry_still_3_one_spent_fail_retry_2() -> void:
	var s: Variant = _playing_36(500)
	_fail_offer(s)
	assert_eq(s.state, LevelSession.RETRY)
	assert_true(s.retry({"seed": 8}), s.last_error)
	assert_eq(int(s.hero_booster_state("feather_fan").get("stored", -1)), 3, "unused: still 3, not 6")
	assert_true(bool(_fan(s).get("ok", false)))
	assert_eq(s.coins(), 500)
	_fail_offer(s)
	assert_true(s.retry({"seed": 9}), s.last_error)
	assert_eq(int(s.hero_booster_state("feather_fan").get("stored", -1)), 2, "a spent use does not come back")
	assert_true(bool(_fan(s).get("ok", false)))
	assert_eq(s.coins(), 500)


# ---------------------------------------------------------------- 4 coins short

func test_IR101_OQ170_99_coins_refused_changes_nothing_100_coins_one_use_then_refused() -> void:
	var s: Variant = _playing(37, 99)
	var before: String = _snap(s)
	var moves: int = s.moves_left()
	var goals: Array = s.goal_rows()
	var r: Dictionary = _fan(s)
	assert_false(bool(r.get("ok", true)))
	assert_eq(r.get("reason", ""), "not_enough_coins")
	assert_eq((r.get("events", [1]) as Array).size(), 0, "no board events")
	assert_eq(s.coins(), 99)
	assert_eq(_snap(s), before, "every cell unchanged")
	assert_eq(s.moves_left(), moves)
	assert_eq(s.goal_rows(), goals)
	_save.end_attempt("fail")
	var s2: Variant = _playing(37, 100)
	assert_true(bool(_fan(s2).get("ok", false)))
	assert_eq(s2.coins(), 0)
	assert_false(bool(_fan(s2).get("ok", true)), "a further tap is refused")


# ---------------------------------------------------------------- 5 cancelled attempt

func test_IR101_cancelled_level_36_start_locks_the_fan_again_next_attempt_unlocks_with_3_stored() -> void:
	_save.debug_set({"next_level": 36, "coins": 500, "lives": 5, "hero_unlocked": ["hoof_tap", "tail_slam", "peach_toss"]})
	var text: String = FileAccess.get_file_as_string(BAD).replace("\"id\": 12,", "\"id\": 36,")
	var bad: String = "user://zf_fan_bad_36_%d.json" % Time.get_ticks_usec()
	var f: FileAccess = FileAccess.open(bad, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	_scratch.append(bad)
	var s: Variant = LevelSession.new(bad, _save)
	assert_false(s.start({"seed": 7}), "board fails to build (IR-88)")
	var st: Dictionary = s.hero_booster_state("feather_fan")
	assert_false(bool(st.get("unlocked", true)), "locked again")
	assert_eq(int(st.get("stored", -1)), 0, "the grant is undone")
	var good: Variant = LevelSession.new(_level_file(36), _save)
	assert_true(good.start({"seed": 7}), good.last_error)
	st = good.hero_booster_state("feather_fan")
	assert_true(bool(st.get("unlocked", false)))
	assert_eq(int(st.get("stored", -1)), 3, "3 again on the next attempt that builds")


# ---------------------------------------------------------------- 6 coins source

func test_IR101_OQ170_price_is_taken_from_the_trackers_coins_first() -> void:
	var s: Variant = _playing(37, 500)
	s.attempt.tracker.coins = 200   # a continue accepted earlier, not yet synced to the save
	assert_true(bool(_fan(s).get("ok", false)))
	assert_eq(_save.coins(), 100, "200 - 100, not 500 - 100")
	assert_eq(s.attempt.tracker.coins, 100)


# ---------------------------------------------------------------- 7 no move used

func test_IR101_OQ170_no_move_used_no_fail_no_offer_on_the_last_move() -> void:
	var objs: Array = [{"type": "OB02", "x": 0, "y": 8, "hp": 1}, {"type": "OB02", "x": 8, "y": 8, "hp": 1},
		{"type": "OB02", "x": 8, "y": 0, "hp": 1}]
	var s: Variant = _playing(37, 500, _level_file(37, 1, objs, [{"obstacle": "OB02", "count": 3}]))
	assert_eq(s.moves_left(), 1)
	var r: Dictionary = _fan(s)
	assert_true(bool(r.get("ok", false)), str(r))
	assert_eq(s.moves_left(), 1)
	assert_eq(_count(r.events, "fail"), 0)
	assert_eq(s.state, LevelSession.PLAYING)
	assert_eq(s.offer_price(), 0)


# ---------------------------------------------------------------- 8 hits nothing

func test_IR101_OQ170_hits_nothing_obstacles_hp_dew_goals_and_covered_piece_unchanged() -> void:
	var objs: Array = [
		{"type": "OB02", "x": 2, "y": 2, "hp": 2},
		{"type": "OB03", "x": 3, "y": 6, "hp": 1},
		{"type": "OB07", "x": 5, "y": 5, "hp": 1},
		{"type": "OB10", "x": 6, "y": 6, "hp": 1}]
	var goals: Array = [{"obstacle": "OB02", "count": 1}, {"obstacle": "OB03", "count": 1}]
	var s: Variant = _playing(37, 500, _level_file(37, 20, objs, goals))
	var b: BoardModel = s.board()
	b.give_dew(4, 4)
	b.give_dew(2, 2)
	var covered_color: String = b.get_color(3, 6)
	var obstacles: String = _obstacles(s)
	var goal_rows: Array = s.goal_rows()
	var r: Dictionary = _fan(s)
	assert_true(bool(r.get("ok", false)), str(r))
	assert_eq(_obstacles(s), obstacles, "every obstacle and hp unchanged")
	assert_eq(s.goal_rows(), goal_rows, "no goal progress")
	assert_true(b.has_dew(4, 4) and b.has_dew(2, 2), "dew kept")
	assert_eq(b.get_color(3, 6), covered_color, "the piece under the moss stays (IR-33)")
	for y in range(9):
		for x in range(9):
			if b.has_dew(x, y):
				assert_true((x == 4 and y == 4) or (x == 2 and y == 2), "no new dew at (%d,%d) (IR-36)" % [x, y])
	assert_eq(_count(r.events, "hit"), 0)


# ---------------------------------------------------------------- 9 fragments and drop items stay

func test_IR101_OQ170_fragment_item_and_hatchling_stay_the_rest_moves_no_match_a_move_exists() -> void:
	var s: Variant = _playing(37, 500)
	var b: BoardModel = s.board()
	b.set_drop_item(2, 3, "fragment")
	b.set_drop_item(6, 1, "OB11")
	var before: PackedStringArray = b.color_grid().duplicate()
	var r: Dictionary = _fan(s)
	assert_true(bool(r.get("ok", false)), str(r))
	assert_eq(b.get_drop_item(2, 3), "fragment")
	assert_eq(b.get_drop_item(6, 1), "OB11")
	var after: PackedStringArray = b.color_grid()
	var changed: int = 0
	for i in range(before.size()):
		if before[i] != after[i]:
			changed += 1
	assert_gt(changed, 0, "with this seed at least one plain piece is in a new cell")
	assert_true(_no_match_and_a_move(b), "no match and at least one possible move")


# ---------------------------------------------------------------- 10 same seed

func test_IR101_same_seed_same_swaps_then_a_fan_gives_the_same_board() -> void:
	var snaps: Array = []
	for run in range(2):
		var sv: SaveService = SaveService.new(_file + "_%d" % run, Callable(_clock, "read"))
		_scratch.append(_file + "_%d" % run)
		var s: Variant = _playing(37, 500, _level_file(37, 20), 1234, sv)
		for k in range(3):
			var pair: Array = LF.first_matching_swap(s.board())
			if pair.is_empty():
				fail_test("no matching swap found")
				return
			s.swap(pair[0], pair[1])
		assert_true(bool(_fan(s).get("ok", false)))
		snaps.append(_snap(s))
	assert_eq(snaps[0], snaps[1], "the shuffle uses the attempt's seeded generator (IR-72)")


# ---------------------------------------------------------------- 11 free auto-shuffle stays separate

func test_IR101_free_auto_shuffle_after_a_move_is_free_and_a_fan_tap_gives_one_shuffle_event() -> void:
	var s: Variant = _playing(37, 500, _level_file(37, 8))
	var b: BoardModel = s.board()
	# every piece a unique filler, except one swap that makes a row of R and leaves nothing that can ever match
	for y in range(9):
		for x in range(9):
			if b.is_playable(x, y) and b.get_content(x, y) == null:
				b.set_piece(x, y, "plain", BB.filler_color(x, y))
	BB.put(b, "R", [[0, 8], [1, 8], [2, 7]])
	b.auto_shuffle = true
	var ev: Array[BoardEvent] = s.swap(Vector2i(2, 7), Vector2i(2, 8))
	assert_eq(_count(ev, "invalid_swap"), 0, "precondition: accepted")
	assert_gte(_count(ev, "shuffle"), 1, "the board had no possible move: free shuffle")
	assert_eq(s.moves_left(), 7)
	assert_eq(s.coins(), 500, "nothing charged")
	# a Fan tap on a board that has possible moves: one shuffle event, no second one follows
	var s2: Variant = _playing(37, 500, _level_file(37, 8), 7, SaveService.new(_file + "_b", Callable(_clock, "read")))
	_scratch.append(_file + "_b")
	assert_true(MatchResolver.has_possible_move(s2.board()), "precondition")
	var r: Dictionary = _fan(s2)
	assert_eq(_count(r.events, "shuffle"), 1, "exactly one shuffle event")
	assert_eq(s2.coins(), 400)


# ---------------------------------------------------------------- 12 no arrangement

func test_IR101_OQ171_no_arrangement_gives_a_possible_move_tap_refused_nothing_spent_stored_uses_kept() -> void:
	var s: Variant = _playing_36(500)
	var b: BoardModel = s.board()
	for y in range(9):
		for x in range(9):
			if (x == 0 and y == 0) or (x == 1 and y == 0):
				b.set_piece(x, y, "plain", "R" if x == 0 else "Y")
			else:
				b.add_content("OB02", x, y, 3)
	var before: String = _snap(s)
	var r: Dictionary = _fan(s)
	assert_false(bool(r.get("ok", true)), "refused: 2 movable pieces cannot form a possible move")
	assert_eq((r.get("events", [1]) as Array).size(), 0, "no event")
	assert_eq(s.coins(), 500)
	assert_eq(_snap(s), before)
	assert_eq(int(s.hero_booster_state("feather_fan").get("stored", -1)), 3, "the stored uses are kept")


# ---------------------------------------------------------------- 13 not usable

func test_IR101_not_usable_while_busy_on_win_on_the_offer_or_on_the_retry_screen() -> void:
	var objs: Array = [{"type": "OB02", "x": 4, "y": 4, "hp": 1}]
	var s: Variant = _playing(37, 500, _level_file(37, 10, objs, [{"obstacle": "OB02", "count": 1}]))
	s.set_busy(true)
	var r: Dictionary = _fan(s)
	assert_false(bool(r.get("ok", true)))
	assert_eq(r.get("reason", ""), "busy")
	assert_eq(s.coins(), 500)
	s.set_busy(false)
	assert_true(s.arm_hero_booster("hoof_tap"))
	assert_true(bool(s.use_hero_booster(Vector2i(4, 4)).get("ok", false)), "the win")
	assert_eq(s.state, LevelSession.WON)
	var coins: int = s.coins()
	assert_eq(_fan(s).get("reason", ""), "not_playing")
	assert_eq(s.coins(), coins)
	var s2: Variant = _playing(37, 500, "", 7, SaveService.new(_file + "_c", Callable(_clock, "read")))
	_scratch.append(_file + "_c")
	s2.attempt.board.moves = 0
	s2.attempt.tracker.moves_ran_out(s2.attempt.board)
	s2.state = LevelSession.OFFER
	assert_eq(_fan(s2).get("reason", ""), "not_playing", "continue offer")
	s2.decline_offer()
	assert_eq(_fan(s2).get("reason", ""), "not_playing", "retry screen")
	assert_eq(s2.coins(), 500)


# ---------------------------------------------------------------- 14 default (a)

func test_IR101_OQ170_default_a_fan_tap_disarms_hoof_tap_and_closes_the_peach_pop_up() -> void:
	var s: Variant = _playing(37, 500)
	assert_true(s.arm_hero_booster("hoof_tap"))
	var r: Dictionary = _fan(s)
	assert_true(bool(r.get("ok", false)))
	assert_eq(s.armed_hero_booster(), "", "Hoof Tap disarmed")
	assert_eq(s.coins(), 400, "one Fan use, no Hoof Tap use")
	assert_eq(String(s.use_hero_booster(Vector2i(4, 4)).get("reason", "")), "not_armed")
	assert_eq(s.coins(), 400)
	assert_true(s.arm_hero_booster("peach_toss"))
	assert_eq(String(s.use_hero_booster(Vector2i(4, 4)).get("reason", "")), "line_choice")
	assert_eq(s.line_choice_cell(), Vector2i(4, 4))
	assert_true(bool(_fan(s).get("ok", false)))
	assert_eq(s.line_choice_cell(), Vector2i(-1, -1), "pop-up closed")
	assert_eq(s.armed_hero_booster(), "")
	assert_eq(s.coins(), 300, "one more Fan use")


# ---------------------------------------------------------------- 15 specials move

func test_IR101_OQ172_specials_move_an_uncovered_rocket_may_change_cell_one_under_moss_stays() -> void:
	var objs: Array = [{"type": "OB03", "x": 2, "y": 6, "hp": 1}, {"type": "OB02", "x": 8, "y": 8, "hp": 1}]
	var s: Variant = _playing(37, 5000, _level_file(37, 20, objs, [{"obstacle": "OB02", "count": 1}]))
	var b: BoardModel = s.board()
	b.set_piece(3, 3, "rocket_row", "")
	b.set_piece(2, 6, "rocket_row", "")
	var moved: bool = false
	for i in range(6):
		assert_true(bool(_fan(s).get("ok", false)), "use %d" % i)
		assert_eq(b.get_kind(2, 6), "rocket_row", "the Rocket under the moss never moves")
		assert_gt(b.overlay_hp(2, 6), 0)
		if b.get_kind(3, 3) != "rocket_row":
			moved = true
		assert_eq(BB.find_kind(b, "rocket_row").size(), 2, "no special lost or made")
	assert_true(moved, "an uncovered special is shuffled with the plain pieces")
