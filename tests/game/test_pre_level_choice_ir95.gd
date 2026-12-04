# GUT tests for IR-95 (the level-start choice: Rocket, Crane and Firecracker, each on or off), REWRITTEN for the
# owner decision OQ-135 (4 Dec 2026), through the pure-logic module PreLevelChoice (src/game/pre_level_choice.gd),
# which the grey-box start screen is a thin view over.
# Supporting rules: IR-83 (150 coins per item unless owned, none free), IR-80 (no purchase with too few coins).
# Owner decision, 5 Dec 2026: tests marked "OQ133" (label text, a refused pick is a message on tap and not greyed out,
# nothing preselected on every open, retries included) follow OQ-133 Option A; tests marked "OQ136" (refusal message
# number N = the total the pick would reach) follow OQ-136 (d) Option A. OQ-134 (the booster choice is the one pop-up
# before Play; story cards play after Play, on the board) has no test here.
# API: tests/API_CONTRACT.md section 18. Check: run the GUT suite.
extends GutTest

const MODULE: String = "res://src/game/pre_level_choice.gd"
const PRICE: int = 150   # IR-83: one place for the tests (MetaRules.PRE_BOOSTER_PRICE in the code)
const ITEMS: Array = ["rocket", "crane", "firecracker"]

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


func _opts(level: int, selected: Array = []) -> Array:
	return _plc.call("options", _save, level, selected)


func _opt(level: int, name: String, selected: Array = []) -> Dictionary:
	for o in _opts(level, selected):
		if String((o as Dictionary).get("name", "")) == name:
			return o
	fail_test("no option named %s at level %d" % [name, level])
	return {}


func _names(level: int) -> Array:
	var out: Array = []
	for o in _opts(level):
		out.append(String((o as Dictionary).get("name", "")))
	return out


func _toggle(level: int, selected: Array, name: String) -> Dictionary:
	return _plc.call("toggle", _save, level, selected, name)


func _state(level: int, coins: int, owned_rocket: int = 0, owned_crane: int = 0, owned_firecracker: int = 0, unlocked: bool = true) -> void:
	_save.debug_set({"next_level": level, "coins": coins, "pre_unlocked": unlocked,
		"pre_owned": {"rocket": owned_rocket, "crane": owned_crane, "firecracker": owned_firecracker}})


func _msg(n: int) -> String:
	return "you have less than %d coins" % n


# ---------------------------------------------------------------- IR-95 what is offered

func test_IR95_nothing_is_offered_before_level_16() -> void:
	if not _have():
		return
	for level in [1, 11, 15]:
		_state(level, 500, 0, 0, 0, false)
		assert_eq(_opts(level), [], "level %d: no choice" % level)
		assert_false(bool(_plc.call("is_offered", level)))
		var r: Dictionary = _toggle(level, [], "rocket")
		assert_false(bool(r.ok), "level %d: no item can be switched on" % level)
		assert_eq(r.selected, [])


func test_IR95_from_level_16_three_items_in_order_on_every_level() -> void:
	if not _have():
		return
	for level in [16, 17, 25, 33, 50]:   # hard levels and the finales 25 and 50 too
		_state(level, 500)
		assert_eq(_names(level), ITEMS, "level %d" % level)
		assert_true(bool(_plc.call("is_offered", level)))


func test_IR95_level_16_first_attempt_is_offered_before_the_save_has_unlocked_anything() -> void:
	if not _have():
		return
	_state(16, 500, 0, 0, 0, false)   # level 16 not started yet
	assert_eq(_names(16), ITEMS)
	for item in ITEMS:
		assert_eq(int(_opt(16, item).price), PRICE, "%s: no free first use" % item)
		assert_false(bool(_opt(16, item).refused))


func test_IR95_entry_shape_nothing_selected_at_first() -> void:
	if not _have():
		return
	_state(18, 500)
	for item in ITEMS:
		var o: Dictionary = _opt(18, item)
		assert_eq(int(o.owned), 0)
		assert_eq(int(o.price), PRICE)
		assert_false(bool(o.selected))
		assert_eq(int(o.total), 0, "the running total of the empty choice")
		assert_true(o.has("price_label") and o.has("refused") and o.has("tappable"))


# ---------------------------------------------------------------- IR-95 / IR-83 price, running total, owned

func test_IR95_running_total_is_150_per_item_not_owned() -> void:
	if not _have():
		return
	_state(18, 1000)
	assert_eq(int(_opt(18, "rocket", ["rocket"]).total), 150)
	assert_eq(int(_opt(18, "rocket", ["rocket", "crane"]).total), 300)
	assert_eq(int(_opt(18, "rocket", ["rocket", "crane", "firecracker"]).total), 450)
	assert_true(bool(_opt(18, "crane", ["rocket", "crane"]).selected))
	assert_false(bool(_opt(18, "firecracker", ["rocket", "crane"]).selected))


func test_IR95_an_owned_item_costs_0_and_is_not_in_the_total() -> void:
	if not _have():
		return
	_state(18, 1000, 0, 1, 0)
	var crane: Dictionary = _opt(18, "crane")
	assert_eq(int(crane.owned), 1)
	assert_eq(int(crane.price), 0, "an owned item costs no coins")
	assert_eq(int(_opt(18, "rocket").price), PRICE)
	assert_eq(int(_opt(18, "rocket", ["rocket", "crane", "firecracker"]).total), 300, "2 items not owned")


func test_IR95_toggle_on_adds_off_removes_and_keeps_the_fixed_order() -> void:
	if not _have():
		return
	_state(18, 500)
	var r1: Dictionary = _toggle(18, [], "firecracker")
	assert_true(bool(r1.ok))
	assert_eq(r1.selected, ["firecracker"])
	assert_eq(int(r1.total), 150)
	var r2: Dictionary = _toggle(18, r1.selected, "rocket")
	assert_true(bool(r2.ok))
	assert_eq(r2.selected, ["rocket", "firecracker"], "always in the order rocket, crane, firecracker (IR-77)")
	assert_eq(int(r2.total), 300)
	var r3: Dictionary = _toggle(18, r2.selected, "firecracker")
	assert_true(bool(r3.ok), "switching an item off is always allowed")
	assert_eq(r3.selected, ["rocket"])
	assert_eq(int(r3.total), 150)
	var r4: Dictionary = _toggle(18, r3.selected, "rocket")
	assert_eq(r4.selected, [])
	assert_eq(int(r4.total), 0)
	assert_eq(r4.pre_boosters, [])
	assert_eq(String(r4.message), "")


func test_IR95_pre_boosters_is_the_array_LevelSession_start_takes() -> void:
	if not _have():
		return
	_state(18, 500)
	var r: Dictionary = _toggle(18, ["rocket"], "crane")
	assert_true(bool(r.ok))
	assert_eq(r.pre_boosters, ["rocket", "crane"])
	assert_eq(r.pre_boosters, r.selected)
	assert_eq(_save.coins(), 500, "toggling charges nothing: the attempt start does (IR-83)")
	assert_eq(int(_save.call("pre_owned", "rocket")) if _save.has_method("pre_owned") else 0, 0, "and spends nothing")


func test_IR95_all_three_with_450_coins_are_allowed() -> void:
	if not _have():
		return
	_state(18, 450)
	var sel: Array = []
	for item in ITEMS:
		var r: Dictionary = _toggle(18, sel, item)
		assert_true(bool(r.ok), "%s: total %d <= 450" % [item, int(r.total)])
		sel = r.selected
	assert_eq(sel, ITEMS)


func test_IR95_third_item_with_449_coins_is_refused_and_the_rest_is_unchanged() -> void:
	if not _have():
		return
	_state(18, 449)
	var r: Dictionary = _toggle(18, ["rocket", "crane"], "firecracker")
	assert_false(bool(r.ok), "450 > 449")
	assert_eq(r.selected, ["rocket", "crane"], "other picks unchanged")
	assert_eq(r.pre_boosters, ["rocket", "crane"])
	assert_eq(int(r.total), 300)
	assert_eq(_save.coins(), 449, "coins unchanged")


func test_IR95_second_item_with_200_coins_is_refused() -> void:
	if not _have():
		return
	_state(18, 200)
	var first: Dictionary = _toggle(18, [], "rocket")
	assert_true(bool(first.ok), "150 <= 200")
	var second: Dictionary = _toggle(18, first.selected, "crane")
	assert_false(bool(second.ok), "300 > 200")
	assert_eq(second.selected, ["rocket"])


func test_IR95_first_item_with_149_coins_is_refused_and_150_is_enough() -> void:
	if not _have():
		return
	_state(18, 149)
	var r: Dictionary = _toggle(18, [], "rocket")
	assert_false(bool(r.ok))
	assert_eq(r.selected, [])
	assert_eq(r.pre_boosters, [])
	_state(18, 150)
	assert_true(bool(_toggle(18, [], "rocket").ok), "exactly 150 is enough")


func test_IR95_owned_crane_is_allowed_with_0_coins_but_a_paid_item_is_not() -> void:
	if not _have():
		return
	_state(18, 0, 0, 1, 0)
	assert_true(bool(_toggle(18, [], "crane").ok), "owned: cost 0")
	assert_false(bool(_toggle(18, [], "rocket").ok), "150 > 0")
	assert_false(bool(_opt(18, "crane").refused))
	assert_true(bool(_opt(18, "rocket").refused))


func test_IR95_owned_crane_then_two_paid_items_with_300_coins() -> void:
	if not _have():
		return
	_state(18, 300, 0, 1, 0)
	var sel: Array = ["crane"]
	var r1: Dictionary = _toggle(18, sel, "rocket")
	assert_true(bool(r1.ok), "total 150")
	var r2: Dictionary = _toggle(18, r1.selected, "firecracker")
	assert_true(bool(r2.ok), "total 300 <= 300 (the Crane is owned)")
	assert_eq(r2.selected, ITEMS)
	assert_eq(int(r2.total), 300)
	_state(18, 299, 0, 1, 0)
	assert_false(bool(_toggle(18, ["rocket", "crane"], "firecracker").ok), "300 > 299")


func test_IR95_refused_flags_follow_the_running_total() -> void:
	if not _have():
		return
	_state(18, 340)
	var sel: Array = ["rocket", "crane"]
	assert_true(bool(_opt(18, "firecracker", sel).refused), "300 + 150 > 340")
	assert_false(bool(_opt(18, "rocket", sel).refused), "an item that is on is never refused")
	assert_false(bool(_opt(18, "crane", sel).refused))
	assert_false(bool(_opt(18, "firecracker", ["rocket"]).refused), "300 <= 340")


func test_IR95_turning_an_item_off_frees_its_cost() -> void:
	if not _have():
		return
	_state(18, 340)
	var sel: Array = ["rocket", "crane"]
	assert_false(bool(_toggle(18, sel, "firecracker").ok), "refused at 450")
	var off: Dictionary = _toggle(18, sel, "crane")
	assert_true(bool(off.ok))
	assert_eq(off.selected, ["rocket"])
	var on: Dictionary = _toggle(18, off.selected, "firecracker")
	assert_true(bool(on.ok), "300 <= 340 now")
	assert_eq(on.selected, ["rocket", "firecracker"])


func test_IR95_unknown_names_the_old_bundle_and_none_cannot_be_switched_on() -> void:
	if not _have():
		return
	_state(18, 500)
	for bad in ["rocket_crane", "none", "banana", ""]:
		var r: Dictionary = _toggle(18, ["rocket"], bad)
		assert_false(bool(r.ok), "'%s' is not an item" % bad)
		assert_eq(r.selected, ["rocket"], "selection unchanged")
		assert_eq(String(r.message), "")


func test_IR95_finale_and_hard_levels_offer_the_same_choice() -> void:
	if not _have():
		return
	for level in [25, 50, 33]:
		_state(level, 500)
		assert_true(bool(_toggle(level, [], "crane").ok), "level %d" % level)
		assert_eq(_names(level), ITEMS)


# ---------------------------------------------------------------- IR-83 retries are offered again (the module reads the save)

func test_IR83_after_an_attempt_the_choice_is_offered_again_and_costs_150_again() -> void:
	if not _have():
		return
	_state(16, 500, 0, 0, 0, false)
	var d: Dictionary = _save.start_attempt(16, null, ["rocket", "crane"])
	assert_true(bool(d.ok))
	_save.end_attempt("fail")
	assert_eq(_names(16), ITEMS, "offered again on the retry (IR-95)")
	assert_eq(int(_opt(16, "rocket").price), PRICE, "no free use appears")
	assert_eq(int(_opt(16, "rocket").owned), 0)
	assert_eq(_save.coins(), 200)
	assert_true(bool(_opt(16, "firecracker").refused) == false, "150 <= 200")
	assert_false(bool(_toggle(16, ["rocket"], "crane").ok), "300 > 200")


func test_IR83_an_owned_item_spent_by_an_attempt_reads_150_coins_on_the_retry() -> void:
	if not _have():
		return
	_state(16, 500, 1, 0, 0, false)
	assert_eq(int(_opt(16, "rocket").price), 0)
	var d: Dictionary = _save.start_attempt(16, null, ["rocket"])
	assert_true(bool(d.ok))
	_save.end_attempt("fail")
	assert_eq(int(_opt(16, "rocket").price), PRICE)
	assert_eq(int(_opt(16, "rocket").owned), 0)


# ---------------------------------------------------------------- OQ-133 Option A (owner decision, 5 Dec 2026)

func test_IR95_OQ133_labels_are_150_coins_in_the_MVP_and_Free_only_for_an_owned_item() -> void:
	if not _have():
		return
	_state(18, 500)
	for item in ITEMS:
		assert_eq(String(_opt(18, item).price_label), "150 coins", "%s: every label reads 150 coins when nothing is owned" % item)
	_state(18, 500, 0, 1, 0)
	assert_eq(String(_opt(18, "crane").price_label), "Free")
	assert_eq(String(_opt(18, "rocket").price_label), "150 coins")


func test_IR95_OQ133_OQ136_a_refused_item_is_still_tappable_and_gives_the_message_with_the_total() -> void:
	if not _have():
		return
	# level 18, coins 140: all three show "150 coins"; tapping Rocket is refused (OQ-133 example).
	_state(18, 140)
	for item in ITEMS:
		assert_eq(String(_opt(18, item).price_label), "150 coins")
		assert_true(bool(_opt(18, item).refused), "%s would be refused" % item)
		assert_true(bool(_opt(18, item).tappable), "but it is not greyed out (OQ-133 A)")
	var r: Dictionary = _toggle(18, [], "rocket")
	assert_false(bool(r.ok))
	assert_eq(String(r.message), _msg(150))
	assert_eq(r.selected, [], "nothing is chosen")
	# coins 340: Rocket and Crane can both be chosen (300), the Firecracker is refused (450 > 340).
	_state(18, 340)
	var r2: Dictionary = _toggle(18, ["rocket", "crane"], "firecracker")
	assert_false(bool(r2.ok))
	assert_eq(String(r2.message), _msg(450), "OQ-136 (d) A: N is the total the pick would reach")
	assert_eq(r2.selected, ["rocket", "crane"])
	_state(18, 200)
	assert_eq(String(_toggle(18, ["rocket"], "crane").message), _msg(300), "OQ-136 (d) A: 300 for a second item")


func test_IR95_OQ133_a_successful_toggle_has_an_empty_message() -> void:
	if not _have():
		return
	_state(18, 500)
	assert_eq(String(_toggle(18, [], "rocket").message), "")


func test_IR95_OQ133_nothing_is_preselected_every_time_even_on_a_retry() -> void:
	if not _have():
		return
	assert_eq(_plc.call("preselected", _save, 18), [])
	_state(16, 500, 0, 0, 0, false)
	var d: Dictionary = _save.start_attempt(16, null, ["firecracker"])
	assert_true(bool(d.ok))
	_save.end_attempt("fail")
	assert_eq(_plc.call("preselected", _save, 16), [], "a retry never repeats the last choice (Option A)")


# ---------------------------------------------------------------- the choice and the save agree

func test_IR95_IR83_a_choice_the_module_accepts_is_one_the_save_starts_and_the_total_is_what_is_paid() -> void:
	if not _have():
		return
	_state(18, 500, 0, 1, 0)
	var sel: Array = []
	for item in ITEMS:
		sel = _toggle(18, sel, item).selected
	var total: int = int(_opt(18, "rocket", sel).total)
	var d: Dictionary = _save.start_attempt(18, null, sel)
	assert_true(bool(d.ok), "the save accepts what the choice accepted")
	assert_eq(_save.coins(), 500 - total)
	assert_eq(total, 300)


func test_IR95_spec_case_200_coins_swap_the_one_item_that_fits() -> void:
	if not _have():
		return
	_state(18, 200)
	var r1: Dictionary = _toggle(18, [], "rocket")
	assert_true(bool(r1.ok), "150 <= 200")
	var r2: Dictionary = _toggle(18, r1.selected, "crane")
	assert_false(bool(r2.ok))
	assert_eq(r2.selected, ["rocket"], "Rocket still on")
	assert_false(bool(_toggle(18, r1.selected, "firecracker").ok), "Firecracker refused too")
	var off: Dictionary = _toggle(18, r1.selected, "rocket")
	var on: Dictionary = _toggle(18, off.selected, "crane")
	assert_true(bool(on.ok), "Rocket off, Crane on: 150")
	assert_eq(on.selected, ["crane"])
	assert_eq(_save.coins(), 200, "coins unchanged by all of this")


func test_IR95_spec_case_owned_crane_150_coins_start_with_crane_and_rocket() -> void:
	if not _have():
		return
	_state(18, 150, 0, 1, 0)
	var sel: Array = []
	sel = _toggle(18, sel, "crane").selected
	assert_eq(sel, ["crane"], "Crane on at no cost")
	var r: Dictionary = _toggle(18, sel, "rocket")
	assert_true(bool(r.ok), "150 <= 150")
	assert_false(bool(_toggle(18, r.selected, "firecracker").ok), "300 > 150")
	var d: Dictionary = _save.start_attempt(18, null, r.selected)
	assert_true(bool(d.ok))
	assert_eq(_save.coins(), 0)
	if _save.has_method("pre_owned"):
		assert_eq(int(_save.call("pre_owned", "crane")), 0, "owned Crane spent")
	else:
		fail_test("SaveService.pre_owned(item) is missing (API_CONTRACT.md 12.7)")
