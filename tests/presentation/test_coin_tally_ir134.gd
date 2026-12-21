# GUT tests for IR-134 (juice pass): the result screen counts coins up in 1.2 s or less, a tap shows the final number at once,
# and the coins are saved when the result is decided. Presentation only; GoalTracker.win_coins is unchanged (20 + 5 each).
# New class (tests/API_CONTRACT.md, section 40.6): src/presentation/coin_tally.gd, class_name CoinTally, all static.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const PATH: String = "res://src/presentation/coin_tally.gd"
const EPS: float = 0.0001

class FakeClock:
	extends RefCounted
	func read() -> int:
		return 1700000000

var _clock: FakeClock = FakeClock.new()
var _file: String = ""


func before_each() -> void:
	_file = "user://zf_tally_save_%d.json" % Time.get_ticks_usec()


func after_each() -> void:
	for f in [_file, _file + ".tmp", _file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _value(coins: int, t: float) -> int:
	return int(NA.script(PATH).value_at(coins, t)) if NA.has_fn(PATH, "value_at") else -1


func test_IR134_four_moves_left_counts_from_0_to_40_within_1_2_seconds() -> void:
	assert_eq(GoalTracker.win_coins(4), 40, "the amount is what the rules already give")
	var d: Variant = NA.call_static(self, PATH, "duration", [40])
	if d == null:
		return
	assert_lte(float(d), 1.2 + EPS)
	assert_gt(float(d), 0.0)
	assert_eq(_value(40, 0.0), 0, "starts at 0")
	assert_eq(_value(40, float(d)), 40, "ends on exactly 40")
	assert_eq(_value(40, float(d) + 5.0), 40, "never passes 40")
	var prev: int = 0
	for k in range(0, 121):
		var v: int = _value(40, 0.01 * float(k))
		assert_gte(v, prev, "the number only rises")
		assert_lte(v, 40, "never above the final amount")
		prev = v


func test_IR134_big_win_320_coins_still_takes_at_most_1_2_seconds() -> void:
	assert_eq(GoalTracker.win_coins(60), 320)
	var d: Variant = NA.call_static(self, PATH, "duration", [320])
	if d == null:
		return
	assert_lte(float(d), 1.2 + EPS)
	assert_eq(_value(320, float(d)), 320)
	assert_eq(_value(320, 1.2), 320, "final at 1.2 s")


func test_IR134_a_tap_shows_the_final_number_and_changes_nothing_else() -> void:
	var r: Variant = NA.call_static(self, PATH, "tap", [40, 0.3])
	if not r is Dictionary:
		return
	assert_eq(int(r.value), 40, "40 shows at once")
	assert_true(bool(r.screen_open), "the result screen stays open")
	assert_false(bool(r.button_pressed), "no button is pressed")
	assert_eq(int(r.coins_change), 0, "the tap changes no coins")


func test_IR134_coins_are_saved_when_the_result_is_decided_not_when_the_count_ends() -> void:
	var save: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	save.debug_set({"coins": 500, "lives": 5, "next_level": 12})
	save.start_attempt(12)
	save.end_attempt("win", 4)
	assert_eq(save.coins(), 540, "saved at the decision, before any tally frame")
	# The tally runs and is tapped; the save does not move.
	var d: Variant = NA.call_static(self, PATH, "duration", [40])
	if d != null:
		NA.script(PATH).tap(40, 0.4)
	assert_eq(save.coins(), 540, "same with or without the tap")
	var reopened: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	assert_eq(reopened.coins(), 540, "app closed at 0.4 s of the tally: the full amount is saved")


func test_IR134_a_lost_level_shows_no_tally() -> void:
	var v: Variant = NA.call_static(self, PATH, "visible_for", ["fail"])
	if v != null:
		assert_false(bool(v))
		assert_true(bool(NA.script(PATH).visible_for("win")))


func test_IR134_a_small_amount_may_finish_quicker() -> void:
	var d: Variant = NA.call_static(self, PATH, "duration", [20])
	if d != null:
		assert_lte(float(d), 1.2 + EPS)
		assert_eq(_value(20, float(d)), 20)
