# GUT tests for IR-95 (the level-start choice: nothing, Rocket + Crane or Firecracker) through the pure-logic module
# PreLevelChoice (src/game/pre_level_choice.gd), which the grey-box start screen is a thin view over.
# Supporting rules: IR-83 (1 free each, then 150), IR-80 (no purchase with too few coins).
# PROVISIONAL: the rows marked "OQ133" (label text, a refused pick is a message on tap and not greyed out,
# "none" preselected on every open, retries included) wait on OQ-133 Option A; the pop-up limit (OQ-134) has no
# test. If the owner picks B or C the OQ133 tests change, the rest stay.
# API: tests/API_CONTRACT.md section 18. Check: run the GUT suite.
extends GutTest

const MODULE: String = "res://src/game/pre_level_choice.gd"
const MESSAGE: String = "you have less than 150 coins"

class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _clock: FakeClock
var _file: String = ""
var _save: SaveService
var _plc: Variant = null


func before_each() -> void:
	_clock = FakeClock.new()
	_file = "user://zf_prelevel_%d.json" % Time.get_ticks_usec()
	_save = SaveService.new(_file, Callable(_clock, "read"))
	_plc = load(MODULE) if ResourceLoader.exists(MODULE) else null


func after_each() -> void:
	for f in [_file, _file + ".tmp", _file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _have() -> bool:
	if _plc == null:
		fail_test("src/game/pre_level_choice.gd is missing (API_CONTRACT.md section 18)")
		return false
	return true


func _opts(level: int) -> Array:
	return _plc.call("options", _save, level)


func _opt(level: int, name: String) -> Dictionary:
	for o in _opts(level):
		if String((o as Dictionary).get("name", "")) == name:
			return o
	fail_test("no option named %s at level %d" % [name, level])
	return {}


func _names(level: int) -> Array:
	var out: Array = []
	for o in _opts(level):
		out.append(String((o as Dictionary).get("name", "")))
	return out


func _state(level: int, coins: int, rc: int, fc: int, unlocked: bool = true) -> void:
	_save.debug_set({"next_level": level, "coins": coins, "pre_unlocked": unlocked,
		"pre_free": {"rocket_crane": rc, "firecracker": fc}})


# ---------------------------------------------------------------- IR-95 what is offered

func test_IR95_nothing_is_offered_before_level_16() -> void:
	if not _have():
		return
	for level in [1, 11, 15]:
		_state(level, 500, 0, 0, false)
		assert_eq(_opts(level), [], "level %d: no choice" % level)
		assert_false(bool(_plc.call("is_offered", level)))


func test_IR95_from_level_16_three_options_in_order_on_every_level() -> void:
	if not _have():
		return
	for level in [16, 17, 25, 33, 50]:   # hard levels and the finales 25 and 50 too
		_state(level, 500, 1, 1)
		assert_eq(_names(level), ["none", "rocket_crane", "firecracker"], "level %d" % level)
		assert_true(bool(_plc.call("is_offered", level)))


func test_IR95_level_16_first_attempt_is_offered_before_the_save_has_unlocked_anything() -> void:
	if not _have():
		return
	_state(16, 500, 0, 0, false)   # level 16 not started yet: pre_free_uses() reads 0 until the first start
	assert_eq(_names(16), ["none", "rocket_crane", "firecracker"])
	assert_true(bool(_opt(16, "rocket_crane").free), "the first start gives the 1 free use (IR-83)")
	assert_true(bool(_opt(16, "firecracker").free))
	assert_false(bool(_opt(16, "rocket_crane").refused))


# ---------------------------------------------------------------- IR-95 / IR-83 / IR-80 price and refusal

func test_IR95_each_option_has_its_own_free_use_then_150() -> void:
	if not _have():
		return
	_state(18, 500, 0, 1)
	var rc: Dictionary = _opt(18, "rocket_crane")
	var fc: Dictionary = _opt(18, "firecracker")
	assert_false(bool(rc.free))
	assert_eq(int(rc.price), 150)
	assert_true(bool(fc.free))
	assert_eq(int(fc.price), 0)
	var none: Dictionary = _opt(18, "none")
	assert_eq(int(none.price), 0, "taking nothing always costs nothing")
	assert_false(bool(none.refused))


func test_IR95_refused_only_with_no_free_use_and_fewer_than_150_coins() -> void:
	if not _have():
		return
	_state(18, 140, 0, 1)
	assert_true(bool(_opt(18, "rocket_crane").refused), "no free use, 140 coins")
	assert_false(bool(_opt(18, "firecracker").refused), "free use: never refused")
	assert_false(bool(_opt(18, "none").refused), "nothing is always allowed")
	_state(18, 150, 0, 0)
	assert_false(bool(_opt(18, "rocket_crane").refused), "exactly 150 coins is enough")
	assert_false(bool(_opt(18, "firecracker").refused))
	_state(18, 0, 1, 1)
	assert_false(bool(_opt(18, "rocket_crane").refused), "free with 0 coins")


func test_IR95_pick_of_a_free_option_gives_the_start_options() -> void:
	if not _have():
		return
	_state(18, 500, 0, 1)
	var r: Dictionary = _plc.call("pick", _save, 18, "firecracker")
	assert_true(bool(r.ok))
	assert_eq(r.selected, "firecracker")
	assert_eq(r.pre_boosters, ["firecracker"], "the array LevelSession.start() takes")
	assert_eq(String(r.message), "")
	assert_eq(_save.coins(), 500, "picking charges nothing: the attempt start does (IR-83)")
	assert_eq(int(_save.pre_free_uses("firecracker")), 1, "and spends nothing yet")


func test_IR95_pick_none_is_always_ok_with_an_empty_array() -> void:
	if not _have():
		return
	_state(18, 0, 0, 0)
	var r: Dictionary = _plc.call("pick", _save, 18, "none")
	assert_true(bool(r.ok))
	assert_eq(r.selected, "none")
	assert_eq(r.pre_boosters, [])


func test_IR95_pick_of_an_affordable_paid_option_is_ok() -> void:
	if not _have():
		return
	_state(18, 150, 0, 0)
	var r: Dictionary = _plc.call("pick", _save, 18, "rocket_crane")
	assert_true(bool(r.ok))
	assert_eq(r.pre_boosters, ["rocket_crane"])


func test_IR95_refused_pick_changes_nothing_and_the_other_option_still_works() -> void:
	if not _have():
		return
	_state(18, 140, 0, 1)
	var r: Dictionary = _plc.call("pick", _save, 18, "rocket_crane")
	assert_false(bool(r.ok))
	assert_eq(r.pre_boosters, [], "nothing placed")
	assert_eq(_save.coins(), 140)
	assert_eq(int(_save.pre_free_uses("rocket_crane")), 0)
	assert_eq(int(_save.pre_free_uses("firecracker")), 1)
	var other: Dictionary = _plc.call("pick", _save, 18, "firecracker")
	assert_true(bool(other.ok), "the other option is free")


func test_IR95_pick_before_level_16_is_refused_and_none_is_still_fine() -> void:
	if not _have():
		return
	_state(15, 500, 0, 0, false)
	var r: Dictionary = _plc.call("pick", _save, 15, "firecracker")
	assert_false(bool(r.ok))
	assert_eq(r.pre_boosters, [])
	var n: Dictionary = _plc.call("pick", _save, 15, "none")
	assert_true(bool(n.ok))
	assert_eq(n.pre_boosters, [])


func test_IR95_unknown_option_name_is_refused() -> void:
	if not _have():
		return
	_state(18, 500, 1, 1)
	var r: Dictionary = _plc.call("pick", _save, 18, "rocket")
	assert_false(bool(r.ok))
	assert_eq(r.pre_boosters, [])


# ---------------------------------------------------------------- IR-83 retries are offered again (the module reads the save)

func test_IR83_after_a_free_use_is_spent_the_option_reads_150_coins() -> void:
	if not _have():
		return
	_state(16, 500, 1, 1, false)
	assert_true(bool(_opt(16, "rocket_crane").free))
	var d: Dictionary = _save.start_attempt(16, null, ["rocket_crane"])
	assert_true(bool(d.ok))
	_save.end_attempt("fail")
	assert_eq(_names(16), ["none", "rocket_crane", "firecracker"], "offered again on the retry (IR-95)")
	assert_false(bool(_opt(16, "rocket_crane").free), "its one free use is spent")
	assert_eq(int(_opt(16, "rocket_crane").price), 150)
	assert_true(bool(_opt(16, "firecracker").free), "the other option still has its own")


# ---------------------------------------------------------------- OQ-133 Option A (PROVISIONAL, waits on the owner)

func test_IR95_OQ133_labels_are_Free_or_150_coins() -> void:
	if not _have():
		return
	_state(18, 140, 0, 1)
	assert_eq(String(_opt(18, "firecracker").price_label), "Free")
	assert_eq(String(_opt(18, "rocket_crane").price_label), "150 coins")
	assert_eq(String(_opt(18, "none").price_label), "")


func test_IR95_OQ133_a_refused_option_is_still_tappable_and_gives_the_message() -> void:
	if not _have():
		return
	_state(18, 140, 0, 1)
	var o: Dictionary = _opt(18, "rocket_crane")
	assert_true(bool(o.refused), "the view tells it will be refused ...")
	assert_true(bool(o.tappable), "... but it is not greyed out (Option A)")
	var r: Dictionary = _plc.call("pick", _save, 18, "rocket_crane")
	assert_eq(String(r.message), MESSAGE)
	assert_eq(r.selected, "none", "the selection stays on nothing")


func test_IR95_OQ133_nothing_is_preselected_every_time_even_on_a_retry() -> void:
	if not _have():
		return
	assert_eq(_plc.call("preselected", _save, 18), "none")
	_state(16, 500, 1, 1, false)
	var d: Dictionary = _save.start_attempt(16, null, ["firecracker"])
	assert_true(bool(d.ok))
	_save.end_attempt("fail")
	assert_eq(_plc.call("preselected", _save, 16), "none", "a retry never repeats the last choice (Option A)")
