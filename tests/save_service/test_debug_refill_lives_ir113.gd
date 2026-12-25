# GUT tests for IR-113 (debug-only "Refill lives"): lives 5, countdown cleared, free, saved; refused when debug is off.
# New API (tests/API_CONTRACT.md, section "IR-108 to IR-115"): LevelSession.debug_refill_lives() -> bool (false and nothing changed
# when debug_enabled is false) which calls SaveService.debug_refill_lives() -> void (the unguarded save-side change).
# Check: run the GUT suite on res://tests/save_service.
extends GutTest

const FIXTURE: String = "res://tests/level_loader/fixtures/level_fixture_012.json"
const T0: int = 1700000000


class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _clock: FakeClock
var _file: String = ""
var _save: SaveService


func before_each() -> void:
	_clock = FakeClock.new()
	_file = "user://zf_refill_%d.json" % Time.get_ticks_usec()
	_save = SaveService.new(_file, Callable(_clock, "read"))


func after_each() -> void:
	for f in [_file, _file + ".tmp", _file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _session(debug: bool) -> LevelSession:
	var s: LevelSession = LevelSession.new(FIXTURE, _save)
	s.debug_enabled = debug
	return s


func _call(s: LevelSession) -> bool:
	if not s.has_method("debug_refill_lives"):
		fail_test("missing API: LevelSession.debug_refill_lives()")
		return false
	return bool(s.call("debug_refill_lives"))


func test_IR113_debug_on_lives_to_5_countdown_cleared_coins_unchanged_and_saved() -> void:
	_save.debug_set({"lives": 1, "coins": 500, "next_level": 14})
	assert_gt(_save.seconds_to_next_life(), 0, "a countdown is running")
	assert_true(_call(_session(true)))
	assert_eq(_save.lives(), 5)
	assert_eq(_save.seconds_to_next_life(), 0, "no countdown")
	assert_eq(_save.coins(), 500, "not 350: no 150 charge")
	assert_eq(_save.next_level(), 14)
	var again: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	assert_eq(again.lives(), 5, "a new SaveService reads lives 5")
	assert_eq(again.seconds_to_next_life(), 0)
	assert_eq(again.life_log().size(), 0, "no purchase is logged")


func test_IR113_other_state_is_untouched() -> void:
	_save.debug_set({"lives": 2, "coins": 321, "streak": 3, "next_level": 20, "unlimited_until": T0 + 5000, "seen_beats": [1, 4]})
	_call(_session(true))
	assert_eq(_save.streak(), 3)
	assert_eq(_save.next_level(), 20)
	assert_eq(_save.coins(), 321)
	assert_true(_save.unlimited_lives_active(), "the unlimited-lives end time stays (provisional, OQ-217)")
	assert_eq(_save.seen_story_beats(), [1, 4])


func test_IR113_already_5_lives_changes_nothing_and_does_not_fail() -> void:
	_save.debug_set({"coins": 400})
	assert_eq(_save.lives(), 5)
	_call(_session(true))
	assert_eq(_save.lives(), 5)
	assert_eq(_save.coins(), 400)


func test_IR113_release_build_refuses_and_changes_nothing() -> void:
	_save.debug_set({"lives": 1, "coins": 500})
	var secs: int = _save.seconds_to_next_life()
	assert_false(_call(_session(false)), "refused")
	assert_eq(_save.lives(), 1)
	assert_eq(_save.coins(), 500)
	assert_eq(_save.seconds_to_next_life(), secs, "the countdown is still running")


func test_IR113_save_side_function_exists_and_is_free() -> void:
	if not _save.has_method("debug_refill_lives"):
		fail_test("missing API: SaveService.debug_refill_lives()")
		return
	_save.debug_set({"lives": 0, "coins": 90})
	_save.call("debug_refill_lives")
	assert_eq(_save.lives(), 5)
	assert_eq(_save.coins(), 90, "free even with fewer than 150 coins")


func test_IR113_lives_0_then_refill_lets_play_start_the_next_level() -> void:
	_save.debug_set({"lives": 0, "next_level": 14})
	assert_false(HomeScreen.play_target(_save).allowed, "no lives: Play is refused")
	_call(_session(true))
	var t: Dictionary = HomeScreen.play_target(_save)
	assert_true(bool(t.allowed))
	assert_eq(int(t.level), 14)
