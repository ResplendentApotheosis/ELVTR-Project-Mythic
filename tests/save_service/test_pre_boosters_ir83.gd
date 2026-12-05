# GUT tests for IR-83 (and IR-77's hand-off), REWRITTEN for the owner decision OQ-135 (4 Dec 2026): pre-level boosters
# unlock when level 16 is first started; three separate items (rocket, crane, firecracker), any mix, none free,
# 150 coins each paid when the attempt starts unless the item is owned (owned count spent first). start_attempt
# returns the `pre_specials` names for LevelLoader in the order rocket, crane, firecracker (IR-77), then the chest's.
# Owner decision, 5 Dec 2026 (OQ-136, Option A): the tests marked "OQ136" - a start request over the coins is refused whole with
# reason "not_enough_coins" (a), the same item twice is refused (b), pre_specials come back in the fixed order
# whatever order the caller listed the items (API choice, not stated in a rule).
# API: tests/API_CONTRACT.md 12.2 and 12.7. Check: run the GUT suite.
extends "res://tests/save_service/save_test_base.gd"

const LF := preload("res://tests/level_loader/level_fixtures.gd")


func test_ir83_not_available_before_level_16_is_started() -> void:
	var s: Variant = save_with({"next_level": 15, "coins": 1000})
	if s == null:
		return
	assert_false(s.pre_boosters_unlocked())
	for item in PRE_ITEMS:
		assert_false(started(start(s, 15, [item])), "no %s on level 15" % item)
	assert_false(started(start(s, 15, ["rocket", "crane", "firecracker"])))
	assert_eq(int(s.coins()), 1000)
	assert_false(s.pre_boosters_unlocked(), "a refused start unlocks nothing")


func test_ir83_level_16_first_attempt_each_item_alone_costs_150_no_free_use() -> void:
	for item in PRE_ITEMS:
		var s: Variant = save_with({"next_level": 16, "coins": 500})
		if s == null:
			return
		var d: Dictionary = start(s, 16, [item])
		assert_true(started(d), "%s: unlocked by this very start" % item)
		assert_true(s.pre_boosters_unlocked())
		assert_eq(pre_specials_of(d), [item])
		assert_eq(int(s.coins()), 350, "%s: 150 paid, nothing is free" % item)
		assert_eq(int(d.tracker.coins), 350, "the tracker starts with the paid-down coins")
		for other in PRE_ITEMS:
			assert_eq(owned(s, other), 0, "owned counts stay 0")


func test_ir83_a_later_attempt_with_rocket_alone_pays_again() -> void:
	var s: Variant = save_with({"next_level": 16, "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, 16, ["rocket"])))
	assert_eq(int(s.coins()), 350)
	s.end_attempt("fail")
	assert_true(started(start(s, 16, ["rocket"])))
	assert_eq(int(s.coins()), 200, "no free use, ever")


func test_ir83_all_three_items_cost_450() -> void:
	var s: Variant = save_with(pre_state(18, 500))
	if s == null:
		return
	var d: Dictionary = start(s, 18, ["rocket", "crane", "firecracker"])
	assert_true(started(d), "450 <= 500: any mix, no limit of one")
	assert_eq(pre_specials_of(d), ["rocket", "crane", "firecracker"])
	assert_eq(int(s.coins()), 50)


func test_ir83_two_items_cost_300_and_leave_the_third_out() -> void:
	var s: Variant = save_with(pre_state(18, 500))
	if s == null:
		return
	var d: Dictionary = start(s, 18, ["rocket", "firecracker"])
	assert_true(started(d))
	assert_eq(pre_specials_of(d), ["rocket", "firecracker"], "no Crane")
	assert_eq(int(s.coins()), 200)
	s.end_attempt("fail")
	var d2: Dictionary = start(s, 18, ["crane", "firecracker"])
	assert_false(started(d2), "200 coins can't pay 300")
	var d3: Dictionary = start(s, 18, ["crane"])
	assert_true(started(d3))
	assert_eq(pre_specials_of(d3), ["crane"])
	assert_eq(int(s.coins()), 50)


func test_ir83_449_coins_rocket_and_crane_start_and_leave_149() -> void:
	var s: Variant = save_with(pre_state(18, 449))
	if s == null:
		return
	assert_false(started(start(s, 18, ["rocket", "crane", "firecracker"])), "450 > 449")
	assert_true(started(start(s, 18, ["rocket", "crane"])))
	assert_eq(int(s.coins()), 149)


func test_ir83_owned_crane_is_spent_before_coins() -> void:
	var s: Variant = save_with(pre_state(18, 500, 0, 1, 0))
	if s == null:
		return
	var d: Dictionary = start(s, 18, ["rocket", "crane", "firecracker"])
	assert_true(started(d))
	assert_eq(owned(s, "crane"), 0, "the owned Crane was spent")
	assert_eq(int(s.coins()), 200, "only Rocket and Firecracker paid: 300")
	assert_eq(pre_specials_of(d), ["rocket", "crane", "firecracker"])
	var s2: Variant = save_with(pre_state(18, 500, 0, 1, 0))
	var d2: Dictionary = start(s2, 18, ["crane"])
	assert_true(started(d2))
	assert_eq(owned(s2, "crane"), 0)
	assert_eq(int(s2.coins()), 500, "no coins charged for an owned item")
	assert_eq(pre_specials_of(d2), ["crane"])


func test_ir83_owned_item_can_be_used_with_0_coins() -> void:
	var s: Variant = save_with(pre_state(18, 0, 1, 0, 0))
	if s == null:
		return
	var d: Dictionary = start(s, 18, ["rocket"])
	assert_true(started(d), "an owned item costs no coins")
	assert_eq(owned(s, "rocket"), 0)
	assert_eq(int(s.coins()), 0)


func test_ir83_retry_needs_the_item_again_retry_with_nothing_is_free() -> void:
	var s: Variant = save_with(pre_state(18, 500))
	if s == null:
		return
	assert_true(started(start(s, 18, ["firecracker"])))
	assert_eq(int(s.coins()), 350)
	s.end_attempt("fail")
	assert_true(started(start(s, 18, ["firecracker"])))
	assert_eq(int(s.coins()), 200, "a retry with a Firecracker pays 150 again")
	s.end_attempt("fail")
	var d3: Dictionary = start(s, 18)
	assert_true(started(d3))
	assert_eq(int(s.coins()), 200, "a retry with nothing: coins unchanged")
	assert_eq(pre_specials_of(d3), [], "no Firecracker on the board")


func test_ir83_owned_rocket_2_lasts_two_attempts_then_coins() -> void:
	var s: Variant = save_with(pre_state(18, 500, 2, 0, 0))
	if s == null:
		return
	assert_true(started(start(s, 18, ["rocket"])))
	assert_eq(owned(s, "rocket"), 1)
	assert_eq(int(s.coins()), 500)
	s.end_attempt("fail")
	assert_true(started(start(s, 18, ["rocket"])))
	assert_eq(owned(s, "rocket"), 0)
	assert_eq(int(s.coins()), 500)
	s.end_attempt("fail")
	assert_true(started(start(s, 18, ["rocket"])))
	assert_eq(int(s.coins()), 350, "third attempt pays")


func test_ir83_spent_even_if_the_attempt_is_killed() -> void:
	var s: Variant = save_with(pre_state(18, 500, 0, 0, 1))
	if s == null:
		return
	assert_true(started(start(s, 18, ["firecracker", "rocket"])))
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_eq(owned(s2, "firecracker"), 0, "stays spent")
	assert_eq(int(s2.coins()), 350, "the Rocket's 150 stays paid")


func test_ir83_unknown_name_and_the_old_bundle_name_are_refused() -> void:
	var s: Variant = save_with(pre_state(18, 500))
	if s == null:
		return
	assert_false(started(start(s, 18, ["banana"])))
	assert_false(started(start(s, 18, ["rocket_crane"])), "the bundle 'rocket_crane' no longer exists (OQ-135)")
	assert_eq(int(s.coins()), 500)
	assert_true(started(start(s, 18)), "no attempt was left open: a plain start works")


func test_ir83_OQ136_a_start_over_the_coins_is_refused_whole_nothing_changes() -> void:
	# Owner decision, 5 Dec 2026 (OQ-136 a, Option A)
	var s: Variant = save_with(pre_state(18, 449, 0, 0, 0))
	if s == null:
		return
	var d: Dictionary = start(s, 18, ["rocket", "crane", "firecracker"])
	assert_false(started(d))
	assert_eq(refusal_reason(d), "not_enough_coins")
	assert_eq(int(s.coins()), 449)
	for item in PRE_ITEMS:
		assert_eq(owned(s, item), 0)
	assert_eq(s.attempt_log().size(), 0)
	var plain: Dictionary = start(s, 18)
	assert_true(started(plain), "nothing left open: the attempt can start without items")
	assert_eq(int(s.coins()), 449)


func test_ir83_OQ136_owned_items_count_in_the_total_check() -> void:
	# Owner decision, 5 Dec 2026 (OQ-136 a): total = 150 x items not owned, checked against the coins.
	var s: Variant = save_with(pre_state(18, 300, 0, 1, 0))
	if s == null:
		return
	assert_true(started(start(s, 18, ["rocket", "crane", "firecracker"])), "2 not owned = 300 <= 300")
	assert_eq(int(s.coins()), 0)
	var s2: Variant = save_with(pre_state(18, 299, 0, 1, 0))
	var d2: Dictionary = start(s2, 18, ["rocket", "crane", "firecracker"])
	assert_false(started(d2))
	assert_eq(refusal_reason(d2), "not_enough_coins")
	assert_eq(owned(s2, "crane"), 1, "the owned Crane is not spent by a refused start")
	assert_eq(int(s2.coins()), 299)


func test_ir83_level_16_refused_start_over_the_coins_unlocks_nothing() -> void:
	var s: Variant = save_with({"next_level": 16, "coins": 140})
	if s == null:
		return
	var d: Dictionary = start(s, 16, ["rocket"])
	assert_false(started(d))
	assert_eq(refusal_reason(d), "not_enough_coins")
	assert_false(s.pre_boosters_unlocked())
	assert_eq(int(s.coins()), 140)


func test_ir83_OQ136_the_same_item_twice_is_refused_as_a_bad_request() -> void:
	# Owner decision, 5 Dec 2026 (OQ-136 b, Option A)
	var s: Variant = save_with(pre_state(18, 500, 1, 0, 0))
	if s == null:
		return
	assert_false(started(start(s, 18, ["rocket", "rocket"])))
	assert_false(started(start(s, 18, ["crane", "firecracker", "crane"])))
	assert_eq(int(s.coins()), 500)
	assert_eq(owned(s, "rocket"), 1, "nothing spent")
	assert_true(started(start(s, 18)), "no attempt was left open")


func test_ir83_OQ136_pre_specials_come_back_in_the_fixed_order_whatever_the_caller_listed() -> void:
	# API choice (not stated in a rule; OQ-136, owner decision, 5 Dec 2026): IR-77 fixes the placement order rocket, crane, firecracker.
	var s: Variant = save_with(pre_state(18, 500))
	if s == null:
		return
	var d: Dictionary = start(s, 18, ["firecracker", "crane", "rocket"])
	assert_true(started(d))
	assert_eq(pre_specials_of(d), ["rocket", "crane", "firecracker"])


func test_ir83_pre_specials_names_load_in_level_loader() -> void:
	# IR-77 hand-off: the names SaveService returns are the ones LevelLoader accepts
	var s: Variant = save_with(pre_state(22, 1000))
	if s == null:
		return
	s.debug_set({"chest_waiting": true})
	var d: Dictionary = start(s, 22, ["rocket", "crane", "firecracker"])
	assert_true(started(d))
	assert_eq(pre_specials_of(d).size(), 5)
	var loader: Variant = load("res://src/game/level_loader.gd")
	var attempt: Variant = loader.load_level(LF.valid(22), {"seed": 1234, "pre_specials": pre_specials_of(d)})
	assert_not_null(attempt, "LevelLoader accepts the pre_specials from SaveService; errors: %s" % [loader.last_errors])


func test_ir83_pre_booster_on_a_chest_board_is_allowed_firecracker_first_then_chest() -> void:
	var st: Dictionary = pre_state(22, 500)
	st["streak"] = 0
	st["chest_waiting"] = true
	var s: Variant = save_with(st)
	if s == null:
		return
	var d: Dictionary = start(s, 22, ["firecracker"])
	assert_true(started(d), "allowed on the chest board")
	assert_eq(pre_specials_of(d), ["firecracker", "rocket", "crane"], "booster's special first, then the chest's")
	assert_eq(int(s.coins()), 350, "the Firecracker costs 150; the chest costs nothing")
	assert_false(s.chest_waiting(), "chest used up")


func test_ir83_rocket_and_crane_on_a_chest_board_give_four_specials_booster_first() -> void:
	var st: Dictionary = pre_state(22, 500)
	st["chest_waiting"] = true
	var s: Variant = save_with(st)
	if s == null:
		return
	var d: Dictionary = start(s, 22, ["rocket", "crane"])
	assert_true(started(d))
	assert_eq(pre_specials_of(d), ["rocket", "crane", "rocket", "crane"])
	assert_eq(int(s.coins()), 200, "300 for the two items; the chest is free")


func test_ir83_all_three_items_and_the_chest_give_five_specials_coins_fall_by_450_only() -> void:
	var st: Dictionary = pre_state(22, 500)
	st["chest_waiting"] = true
	var s: Variant = save_with(st)
	if s == null:
		return
	var d: Dictionary = start(s, 22, ["rocket", "crane", "firecracker"])
	assert_true(started(d))
	assert_eq(pre_specials_of(d), ["rocket", "crane", "firecracker", "rocket", "crane"])
	assert_eq(int(s.coins()), 50)
	for item in PRE_ITEMS:
		assert_eq(owned(s, item), 0, "the chest spends no owned count")
	assert_false(s.chest_waiting())
