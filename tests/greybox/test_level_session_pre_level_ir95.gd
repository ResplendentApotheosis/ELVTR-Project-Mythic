# GUT tests: the level-start choice through LevelSession.start({"pre_boosters": [...]}) and retry() (IR-95, IR-83,
# IR-77, IR-80, IR-84, IR-88, IR-79). REWRITTEN for OQ-135: three separate items (rocket, crane, firecracker), any
# mix, 150 coins each, none free. The choice list itself is tested in tests/game/test_pre_level_choice_ir95.gd.
# Owner decision, 5 Dec 2026: "retry starts with nothing unless items are passed" follows OQ-133 A; "a request over the coins is
# refused whole" follows OQ-136 (a) Option A; "the same item twice is refused" follows OQ-136 (b).
# API: API_CONTRACT.md sections 12.7, 16.2, 18. Check: run the GUT suite.
extends GutTest

const BB = preload("res://tests/helpers/board_builder.gd")
const GOOD: String = "res://tests/level_loader/fixtures/level_fixture_012.json"

class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _clock: FakeClock
var _file: String = ""
var _level_file: String = ""
var _save: SaveService


func before_each() -> void:
	_clock = FakeClock.new()
	_file = "user://zf_pre_session_%d.json" % Time.get_ticks_usec()
	_level_file = "user://zf_pre_level_%d.json" % Time.get_ticks_usec()
	_save = SaveService.new(_file, Callable(_clock, "read"))


func after_each() -> void:
	for f in [_file, _file + ".tmp", _file + ".bak", _level_file]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


## A session on the good fixture, written out with this level id.
func _session(id: int) -> LevelSession:
	var text: String = FileAccess.get_file_as_string(GOOD).replace("\"id\": 12,", "\"id\": %d," % id)
	var f: FileAccess = FileAccess.open(_level_file, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	return LevelSession.new(_level_file, _save)


func _specials(s: LevelSession) -> Array[Vector2i]:
	return BB.find_kinds(s.board(), ["rocket_row", "rocket_col", "firecracker", "crane"])


func _count(s: LevelSession, kinds: Array) -> int:
	return BB.find_kinds(s.board(), kinds).size()


func _fail_attempt(s: LevelSession) -> void:
	s.attempt.board.moves = 0
	s.attempt.tracker.moves_ran_out(s.attempt.board)
	s.state = LevelSession.OFFER
	s.decline_offer()


## SaveService.pre_owned(item) is NEW API (API_CONTRACT.md 12.7); a missing method fails the test, not the whole file.
func _owned(item: String) -> int:
	if not _save.has_method("pre_owned"):
		fail_test("SaveService.pre_owned(item) is missing (API_CONTRACT.md 12.7)")
		return -1
	return int(_save.call("pre_owned", item))


func test_IR95_level_16_first_attempt_rocket_and_crane_cost_300_and_again_on_the_retry() -> void:
	_save.debug_set({"next_level": 16, "coins": 500, "lives": 5})
	var s: LevelSession = _session(16)
	assert_true(s.start({"seed": 7, "pre_boosters": ["rocket", "crane"]}), s.last_error)
	assert_eq(_save.coins(), 200, "150 per item, none free (OQ-135)")
	assert_eq(_count(s, ["rocket_row", "rocket_col"]), 1, "a Rocket")
	assert_eq(_count(s, ["crane"]), 1, "and a Crane")
	assert_eq(_count(s, ["firecracker"]), 0, "no Firecracker")
	assert_eq(_specials(s).size(), 2)
	assert_false(BB.has_match(s.board()), "no match on the starting board (IR-77)")
	_fail_attempt(s)
	assert_false(s.retry({"seed": 8, "pre_boosters": ["rocket", "crane"]}), "200 coins can't pay 300 again")
	assert_eq(_save.coins(), 200, "refused whole: coins unchanged (OQ-136 a)")
	assert_true(s.retry({"seed": 8, "pre_boosters": ["crane"]}), s.last_error)
	assert_eq(_save.coins(), 50, "a retry needs the item again: 150")
	assert_eq(_specials(s).size(), 1)


func test_IR95_all_three_items_give_three_specials_for_450() -> void:
	_save.debug_set({"next_level": 18, "coins": 500, "lives": 5, "pre_unlocked": true})
	var s: LevelSession = _session(18)
	assert_true(s.start({"seed": 7, "pre_boosters": ["rocket", "crane", "firecracker"]}), s.last_error)
	assert_eq(_save.coins(), 50)
	assert_eq(_count(s, ["rocket_row", "rocket_col"]), 1)
	assert_eq(_count(s, ["crane"]), 1)
	assert_eq(_count(s, ["firecracker"]), 1)
	assert_eq(_specials(s).size(), 3, "3 different cells")
	assert_false(BB.has_match(s.board()))
	assert_eq(s.coins(), 50, "the tracker shows the coins after the payment")


func test_IR95_retry_with_nothing_costs_nothing_and_places_nothing() -> void:
	_save.debug_set({"next_level": 16, "coins": 500, "lives": 5})
	var s: LevelSession = _session(16)
	assert_true(s.start({"seed": 7, "pre_boosters": ["firecracker"]}), s.last_error)
	assert_eq(_count(s, ["firecracker"]), 1)
	assert_eq(_save.coins(), 350)
	_fail_attempt(s)
	assert_true(s.retry({"seed": 8, "pre_boosters": []}), s.last_error)
	assert_eq(_save.coins(), 350)
	assert_eq(_specials(s).size(), 0, "taking nothing is always allowed")


func test_IR83_OQ136_the_old_bundle_name_and_a_repeated_item_are_refused_and_nothing_is_spent() -> void:
	# Owner decision, 5 Dec 2026 (OQ-136 b): the same item twice is a bad request. The bundle name is gone (OQ-135).
	_save.debug_set({"next_level": 16, "coins": 500, "lives": 5})
	var s: LevelSession = _session(16)
	assert_false(s.start({"seed": 7, "pre_boosters": ["rocket_crane"]}))
	assert_false(s.start({"seed": 7, "pre_boosters": ["rocket", "rocket"]}))
	assert_eq(_save.coins(), 500)
	assert_eq(_save.lives(), 5)
	assert_eq(_save.attempt_log().size(), 0)
	assert_false(_save.pre_boosters_unlocked(), "a refused start unlocks nothing")


func test_IR80_IR95_OQ136_request_over_the_coins_refused_whole_nothing_changes() -> void:
	# Owner decision, 5 Dec 2026 (OQ-136 a): 140 coins, Rocket asked: refused; owned counts and picks unchanged.
	_save.debug_set({"next_level": 18, "coins": 140, "lives": 5, "pre_unlocked": true,
		"pre_owned": {"rocket": 0, "crane": 0, "firecracker": 0}})
	var s: LevelSession = _session(18)
	assert_false(s.start({"seed": 7, "pre_boosters": ["rocket"]}))
	assert_eq(s.state, LevelSession.RETRY)
	assert_eq(_save.coins(), 140)
	assert_eq(_save.lives(), 5)
	assert_eq(_save.attempt_log().size(), 0)
	# the player can still start with nothing
	assert_true(s.retry({"seed": 8, "pre_boosters": []}), s.last_error)
	assert_eq(_specials(s).size(), 0)
	assert_eq(_save.coins(), 140)


func test_IR83_owned_item_is_used_before_coins() -> void:
	_save.debug_set({"next_level": 18, "coins": 500, "lives": 5, "pre_unlocked": true,
		"pre_owned": {"rocket": 0, "crane": 1, "firecracker": 0}})
	var s: LevelSession = _session(18)
	assert_true(s.start({"seed": 7, "pre_boosters": ["crane", "firecracker"]}), s.last_error)
	assert_eq(_save.coins(), 350, "only the Firecracker is paid")
	assert_eq(_owned("crane"), 0)
	assert_eq(_specials(s).size(), 2)


func test_IR83_level_15_pre_item_is_refused_and_unlocks_nothing() -> void:
	_save.debug_set({"next_level": 15, "coins": 500, "lives": 5})
	var s: LevelSession = _session(15)
	assert_false(s.start({"seed": 7, "pre_boosters": ["firecracker"]}))
	assert_eq(_save.coins(), 500)
	assert_false(_save.pre_boosters_unlocked())
	assert_eq(_save.attempt_log().size(), 0)
	assert_true(s.retry({"seed": 8}), "with nothing chosen level 15 starts")
	assert_eq(_specials(s).size(), 0)


func test_IR83_IR84_pre_item_and_streak_chest_share_the_board() -> void:
	_save.debug_set({"next_level": 22, "coins": 500, "lives": 5, "chest_waiting": true, "pre_unlocked": true,
		"pre_owned": {"rocket": 0, "crane": 0, "firecracker": 0}})
	var s: LevelSession = _session(22)
	assert_true(s.start({"seed": 7, "pre_boosters": ["firecracker"]}), s.last_error)
	assert_eq(_count(s, ["firecracker"]), 1)
	assert_eq(_count(s, ["rocket_row", "rocket_col"]), 1, "the chest's Rocket")
	assert_eq(_count(s, ["crane"]), 1, "and Crane")
	assert_eq(_specials(s).size(), 3)
	assert_false(_save.chest_waiting(), "the chest is used up")
	assert_eq(_save.coins(), 350, "the Firecracker costs 150; the chest nothing")
	assert_false(BB.has_match(s.board()), "no match on the starting board (IR-77)")


func test_IR83_IR84_all_three_items_and_the_chest_give_five_specials() -> void:
	_save.debug_set({"next_level": 22, "coins": 500, "lives": 5, "chest_waiting": true, "pre_unlocked": true,
		"pre_owned": {"rocket": 0, "crane": 0, "firecracker": 0}})
	var s: LevelSession = _session(22)
	assert_true(s.start({"seed": 7, "pre_boosters": ["rocket", "crane", "firecracker"]}), s.last_error)
	assert_eq(_specials(s).size(), 5, "5 specials in 5 different cells")
	assert_eq(_count(s, ["crane"]), 2)
	assert_eq(_count(s, ["rocket_row", "rocket_col"]), 2)
	assert_eq(_count(s, ["firecracker"]), 1)
	assert_eq(_save.coins(), 50, "coins fall by 450 only")
	assert_false(BB.has_match(s.board()))


func test_IR88_IR95_failed_build_gives_every_chosen_pre_item_back() -> void:
	_save.debug_set({"next_level": 17, "coins": 500, "lives": 5, "pre_unlocked": true,
		"pre_owned": {"rocket": 0, "crane": 0, "firecracker": 1}})
	var text: String = FileAccess.get_file_as_string("res://tests/greybox/fixtures/level_fixture_bad_012.json")
	text = text.replace("\"id\": 12,", "\"id\": 17,")
	var f: FileAccess = FileAccess.open(_level_file, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	var s: LevelSession = LevelSession.new(_level_file, _save)
	assert_false(s.start({"seed": 7, "pre_boosters": ["rocket", "crane", "firecracker"]}))
	assert_eq(_save.coins(), 500, "the 300 coins paid are back")
	assert_eq(_owned("firecracker"), 1, "the owned Firecracker is back")
	assert_eq(s.notice, "This level couldn't be loaded")


func test_IR79_IR95_after_a_win_no_retry_so_no_choice_is_possible() -> void:
	_save.debug_set({"next_level": 16, "coins": 500, "lives": 5})
	var s: LevelSession = _session(16)
	assert_true(s.start({"seed": 7}), s.last_error)
	s.state = LevelSession.WON
	_save.end_attempt("win", 0)
	assert_false(s.retry({"seed": 8, "pre_boosters": ["firecracker"]}), "won levels can't be played again")
	assert_eq(_save.next_level(), 17)
