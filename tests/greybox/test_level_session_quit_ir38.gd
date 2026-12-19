# GUT tests for LevelSession.quit() (IR-38: quitting mid-level is a fail with no continue offer, a life lost except on
# finales and unlimited lives, streak reset, logged as a quit and the first try). Check: run the GUT suite.
# The killed-app cases (IR-38 cases 4 and 5) belong to SaveService, not LevelSession.
extends GutTest

const BB = preload("res://tests/helpers/board_builder.gd")
const FIXTURE: String = "res://tests/level_loader/fixtures/level_fixture_012.json"

class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _clock: FakeClock
var _file: String = ""
var _scratch: String = ""
var _save: SaveService


func before_each() -> void:
	_clock = FakeClock.new()
	_file = "user://zf_session_quit_%d.json" % Time.get_ticks_usec()
	_scratch = ""
	_save = SaveService.new(_file, Callable(_clock, "read"))


func after_each() -> void:
	for f in [_file, _file + ".tmp", _file + ".bak", _scratch]:
		if f != "" and FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


## A scratch copy of the fixture with the given level id. With `bramble`, the only goal is one bramble (OB02, hp 1)
## at (5,6), which the arranged move hits (a win); without it the fixture's own goals stay open (a fail on the last move).
func _level_file(id: int, bramble: bool = false) -> String:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	d["id"] = id
	if bramble:
		d["objects"] = [{"type": "OB02", "x": 5, "y": 6, "hp": 1}]
		d["goals"] = [{"obstacle": "OB02", "count": 1}]
	_scratch = "user://zf_session_quit_level_%d.json" % Time.get_ticks_usec()
	var f: FileAccess = FileAccess.open(_scratch, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	return _scratch


func _started(level: int, values: Dictionary, bramble: bool = false) -> LevelSession:
	var v: Dictionary = values.duplicate()
	v["next_level"] = level
	_save.debug_set(v)
	var s: LevelSession = LevelSession.new(_level_file(level, bramble), _save)
	assert_true(s.start({"seed": 7}), s.last_error)
	return s


## Fills the board with unique pieces and sets up one swap that makes R R R in row 7 (does not touch the bramble goal).
func _spend_move(s: LevelSession, moves: int) -> Array[BoardEvent]:
	var b: BoardModel = s.board()
	for y in range(b.height):
		for x in range(b.width):
			if b.is_playable(x, y) and b.get_content(x, y) == null:
				b.set_piece(x, y, "plain", BB.filler_color(x, y))
	b.set_piece(5, 7, "plain", "R")
	b.set_piece(6, 7, "plain", "R")
	b.set_piece(7, 8, "plain", "R")
	b.auto_shuffle = false
	b.moves = moves
	return s.swap(Vector2i(7, 7), Vector2i(7, 8))


func test_IR38_quit_after_moves_loses_a_life_and_logs_a_first_try_fail() -> void:
	var s: LevelSession = _started(12, {"lives": 5})
	for i in range(3):
		_spend_move(s, 10)
	assert_eq(s.state, LevelSession.PLAYING)
	assert_true(s.quit())
	assert_eq(_save.lives(), 4)
	var log: Array = _save.attempt_log()
	assert_eq(log.size(), 1)
	var e: Dictionary = log[0]
	assert_eq(int(e.level), 12)
	assert_false(bool(e.won), "logged as a fail")
	assert_true(bool(e.quit), "logged as a quit")
	assert_true(bool(e.first_try), "first try used")


func test_IR38_quit_goes_straight_to_retry_with_no_offer() -> void:
	var s: LevelSession = _started(12, {"lives": 5, "coins": 1000})
	_spend_move(s, 7)   # 6 moves left
	assert_true(s.quit())
	assert_eq(s.state, LevelSession.RETRY)
	assert_eq(s.offer_price(), 0, "no continue offer")
	assert_eq(_save.coins(), 1000, "no coins spent")
	assert_eq(_save.lives(), 4)


func test_IR38_quit_on_a_finale_costs_no_life() -> void:
	var s: LevelSession = _started(25, {"lives": 3})
	assert_true(s.quit())
	assert_eq(_save.lives(), 3)
	assert_eq(s.state, LevelSession.RETRY)
	var log: Array = _save.attempt_log()
	assert_eq(log.size(), 1)
	assert_false(bool((log[0] as Dictionary).won), "logged as a fail")
	assert_true(bool((log[0] as Dictionary).quit))


func test_IR38_quit_on_level_50_costs_no_life() -> void:
	var s: LevelSession = _started(50, {"lives": 3})
	assert_true(s.quit())
	assert_eq(_save.lives(), 3)


func test_IR38_quit_while_unlimited_lives_run_costs_no_life() -> void:
	var s: LevelSession = _started(12, {"lives": 5, "unlimited_until": _clock.now + 3600})
	assert_true(s.quit())
	assert_eq(_save.lives(), 5)
	assert_eq(_save.attempt_log().size(), 1)


func test_IR38_quit_resets_the_win_streak() -> void:
	var s: LevelSession = _started(12, {"lives": 5, "streak": 3})
	assert_true(s.quit())
	assert_eq(_save.streak(), 0)


func test_IR38_quit_keeps_coins_spent_and_next_level() -> void:
	var s: LevelSession = _started(12, {"lives": 5, "coins": 1000})
	assert_true(s.quit())
	assert_eq(_save.coins(), 1000)
	assert_eq(_save.next_level(), 12, "the level is not passed")


func test_IR38_quit_after_a_continue_keeps_the_coins_spent() -> void:
	var s: LevelSession = _started(12, {"lives": 5, "coins": 1000, "streak": 3})
	_spend_move(s, 1)
	assert_eq(s.state, LevelSession.OFFER)
	assert_true(s.accept_offer())
	assert_eq(s.state, LevelSession.PLAYING)
	assert_true(s.quit())
	assert_eq(_save.coins(), 700)
	assert_eq(_save.lives(), 4)
	assert_eq(_save.streak(), 0)
	assert_eq(_save.attempt_log().size(), 1)


func test_IR38_quit_leaves_no_open_attempt() -> void:
	var s: LevelSession = _started(12, {"lives": 5})
	assert_true(s.quit())
	var again: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	assert_eq(again.lives(), 4, "next launch does not lose a second life")
	assert_eq(again.attempt_log().size(), 1, "logged once")


func test_IR38_quit_then_retry_is_not_a_first_try() -> void:
	var s: LevelSession = _started(12, {"lives": 5})
	assert_true(s.quit())
	assert_true(s.retry({"seed": 8}), s.last_error)
	assert_true(s.quit())
	var log: Array = _save.attempt_log()
	assert_eq(log.size(), 2)
	assert_false(bool((log[1] as Dictionary).first_try))


func test_IR38_quit_refused_with_no_attempt() -> void:
	var s: LevelSession = LevelSession.new(FIXTURE, _save)
	assert_false(s.quit())
	assert_eq(s.state, LevelSession.NOT_STARTED)
	assert_eq(_save.attempt_log().size(), 0)


func test_IR38_quit_refused_during_the_continue_offer() -> void:
	var s: LevelSession = _started(12, {"lives": 5, "coins": 1000})
	_spend_move(s, 1)
	assert_eq(s.state, LevelSession.OFFER)
	assert_false(s.quit())
	assert_eq(s.state, LevelSession.OFFER)
	assert_eq(_save.attempt_log().size(), 0)
	assert_eq(_save.lives(), 5)


func test_IR38_quit_refused_after_a_win() -> void:
	var s: LevelSession = _started(12, {"lives": 5}, true)
	_spend_move(s, 5)   # row of R at x 5..7 touches the bramble at (5,6): goal done
	assert_eq(s.state, LevelSession.WON, "the arranged move wins")
	assert_false(s.quit())
	assert_eq(s.state, LevelSession.WON)
	assert_eq(_save.lives(), 5)


func test_IR38_quit_refused_after_a_quit() -> void:
	var s: LevelSession = _started(12, {"lives": 5})
	assert_true(s.quit())
	assert_false(s.quit(), "a second quit does nothing")
	assert_eq(_save.lives(), 4)
	assert_eq(_save.attempt_log().size(), 1)


func test_IR38_quit_refused_while_a_move_is_playing() -> void:
	var s: LevelSession = _started(12, {"lives": 5})
	s.set_busy(true)
	assert_false(s.quit())
	assert_eq(s.state, LevelSession.PLAYING)
	assert_eq(_save.lives(), 5)
	s.set_busy(false)
	assert_true(s.quit())


func test_IR38_quit_disarms_a_hero_booster() -> void:
	var s: LevelSession = _started(12, {"lives": 5})
	s.cancel_hero_booster()
	assert_true(s.quit())
	assert_eq(s.armed_hero_booster(), "")
