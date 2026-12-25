# GUT tests for IR-82 (CHANGED 21 Dec 2026): hero boosters unlock when their level (one data value, IR-116) is first started,
# with 3 stored uses (IR-117); a use takes a stored use first, coins only at 0 (IR-118); counts are saved (IR-120).
# API: tests/API_CONTRACT.md section 38. Check: run the GUT suite.
extends "res://tests/save_service/save_test_base.gd"

const IDS: Array = ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]


## Sets the coins mid-attempt for both the save and the attempt's tracker (the save reads the tracker's coins first, 12.2).
func _coins(s: Variant, d: Dictionary, n: int) -> void:
	s.debug_set({"coins": n})
	d.tracker.coins = n


## Hoof Tap's price and unlocked-ness, other boosters as in the earlier levels (their unlocks from the level rule).
func _unlocked_before(id: String) -> Array:
	var out: Array = []
	for other in IDS:
		if lvl(other) < lvl(id):
			out.append(other)
	return out


func test_ir82_nothing_usable_before_the_first_unlock_level() -> void:
	var s: Variant = save_with({"next_level": lvl("hoof_tap") - 1, "coins": 1000})
	if s == null:
		return
	for bname in HERO:
		assert_false(s.hero_unlocked(bname), "%s not unlocked" % bname)
		assert_false(s.use_hero_booster(bname), "%s cannot be used" % bname)
		assert_eq(stored(s, bname), 0, "%s: no stored uses before the unlock" % bname)
	assert_eq(int(s.coins()), 1000)


func test_ir82_the_level_before_feather_fans_started_it_is_still_locked() -> void:
	var s: Variant = open_save()
	if s == null:
		return
	var fan: int = lvl("feather_fan")
	play_to(s, fan - 1)
	assert_true(started(start(s, fan - 1)))
	assert_false(s.hero_unlocked("feather_fan"), "Feather Fan unlocks at its own level")
	assert_false(s.use_hero_booster("feather_fan"))
	assert_eq(stored(s, "feather_fan"), 0)


func test_ir82_unlock_when_first_started_with_3_stored_uses() -> void:
	var s: Variant = open_save()
	if s == null:
		return
	for bname in IDS:
		play_to(s, lvl(bname))
		assert_false(s.hero_unlocked(bname), "%s: not unlocked before its level is started" % bname)
		assert_eq(stored(s, bname), 0, "%s: 0 stored before the start" % bname)
		assert_true(started(start(s, lvl(bname))))
		assert_true(s.hero_unlocked(bname), "%s unlocked when its level starts" % bname)
		assert_eq(stored(s, bname), 3, "%s: 3 stored on unlock" % bname)
		var before: int = int(s.coins())
		for expected_left in [2, 1, 0]:
			assert_true(s.use_hero_booster(bname))
			assert_eq(stored(s, bname), expected_left, "%s: one stored use spent" % bname)
			assert_eq(int(s.coins()), before, "%s: stored uses take no coins" % bname)
		assert_true(s.use_hero_booster(bname))
		assert_eq(int(s.coins()), before - int(HERO[bname].price), "%s: the fourth use costs its price" % bname)
		s.end_attempt("win", 0)


func test_ir82_first_booster_3_stored_then_coins_100_100() -> void:
	var s: Variant = save_with({"next_level": lvl("hoof_tap"), "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, lvl("hoof_tap"))))
	for i in range(3):
		assert_true(s.use_hero_booster("hoof_tap"))
		assert_eq(int(s.coins()), 500, "stored use %d" % (i + 1))
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(s.coins()), 400)
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(s.coins()), 300)


func test_ir82_stored_use_needs_no_coins_then_with_none_left_refused() -> void:
	var s: Variant = save_with({"next_level": lvl("hoof_tap"), "coins": 0})
	if s == null:
		return
	assert_true(started(start(s, lvl("hoof_tap"))))
	for i in range(3):
		assert_true(s.use_hero_booster("hoof_tap"), "a stored use is not refused for lack of coins")
	assert_eq(int(s.coins()), 0)
	assert_false(s.use_hero_booster("hoof_tap"), "stored 0 and coins 0: refused")
	assert_eq(int(s.coins()), 0)
	assert_eq(stored(s, "hoof_tap"), 0)


func test_ir82_retry_without_a_use_keeps_the_3_and_never_grants_again() -> void:
	var s: Variant = save_with({"next_level": lvl("hoof_tap"), "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, lvl("hoof_tap"))))
	s.end_attempt("fail")
	assert_true(started(start(s, lvl("hoof_tap"))), "retry")
	assert_eq(stored(s, "hoof_tap"), 3, "still 3 (not 6)")
	assert_true(s.use_hero_booster("hoof_tap"))
	s.end_attempt("fail")
	assert_true(started(start(s, lvl("hoof_tap"))))
	assert_eq(stored(s, "hoof_tap"), 2, "no give-back and no second grant")


func test_ir82_spent_use_stays_spent_after_fail_and_after_quit() -> void:
	for how in ["fail", "quit"]:
		var s: Variant = save_with({"next_level": lvl("hoof_tap"), "coins": 500})
		if s == null:
			return
		assert_true(started(start(s, lvl("hoof_tap"))))
		assert_true(s.use_hero_booster("hoof_tap"))
		assert_eq(int(s.coins()), 500)
		s.end_attempt(how)
		assert_true(started(start(s, lvl("hoof_tap"))), "retry after %s" % how)
		assert_eq(stored(s, "hoof_tap"), 2, "the spent use does not come back after a %s" % how)
		reset_clock_file()


func reset_clock_file() -> void:
	_file = "user://zf_test_save_%d.json" % Time.get_ticks_usec()


func test_ir82_unspent_stored_uses_carry_to_the_next_level_after_a_win() -> void:
	var s: Variant = save_with({"next_level": lvl("hoof_tap"), "coins": 500})
	if s == null:
		return
	win(s, lvl("hoof_tap"))
	var c: int = int(s.coins())
	assert_eq(stored(s, "hoof_tap"), 3, "a win keeps the stored uses")
	assert_true(started(start(s, lvl("hoof_tap") + 1)))
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(s.coins()), c, "the next level: a stored use, no coins")
	assert_eq(stored(s, "hoof_tap"), 2)


func test_ir82_a_later_unlock_leaves_the_earlier_booster_count_alone() -> void:
	var first: String = "hoof_tap"
	var second: String = "tail_slam"
	var s: Variant = save_with({"next_level": lvl(second), "coins": 500,
		"hero_unlocked": _unlocked_before(second), "booster_uses": {first: 1}})
	if s == null:
		return
	assert_true(started(start(s, lvl(second))))
	assert_true(s.hero_unlocked(second))
	assert_eq(stored(s, second), 3)
	assert_eq(stored(s, first), 1, "the earlier booster keeps its own count")
	assert_false(s.hero_unlocked("peach_toss"))
	assert_false(s.hero_unlocked("feather_fan"))
	assert_true(s.use_hero_booster(second))
	assert_eq(int(s.coins()), 500)
	assert_true(s.use_hero_booster(first))
	assert_eq(int(s.coins()), 500, "Hoof Tap's own stored use")
	assert_true(s.use_hero_booster(first))
	assert_eq(int(s.coins()), 400, "then 100 coins")


func test_ir82_with_no_stored_use_each_price_and_refusal_one_coin_short() -> void:
	for bname in HERO:
		var price: int = int(HERO[bname].price)
		var s: Variant = save_with({"next_level": 50, "coins": price - 1, "hero_unlocked": [bname], "booster_uses": {bname: 0}})
		if s == null:
			return
		var d50: Dictionary = start(s, 50)
		assert_true(started(d50))
		assert_false(s.use_hero_booster(bname), "%s refused with %d coins" % [bname, price - 1])
		assert_eq(int(s.coins()), price - 1, "%s: nothing charged" % bname)
		_coins(s, d50, price)
		assert_true(s.use_hero_booster(bname), "%s used with %d coins" % [bname, price])
		assert_eq(int(s.coins()), 0, "%s price" % bname)
		reset_clock_file()


func test_ir82_stored_count_survives_closing_the_game() -> void:
	var s: Variant = save_with({"next_level": lvl("hoof_tap"), "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, lvl("hoof_tap"))))
	assert_true(s.use_hero_booster("hoof_tap"))
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_true(s2.hero_unlocked("hoof_tap"))
	assert_eq(stored(s2, "hoof_tap"), 2, "the count is in the save")
	assert_eq(int(s2.coins()), 500)


func test_ir82_refused_use_spends_nothing_stored_or_paid() -> void:
	var s: Variant = save_with({"next_level": lvl("hoof_tap"), "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, lvl("hoof_tap"))))
	assert_false(s.use_hero_booster("tail_slam"), "locked")
	assert_eq(int(s.coins()), 500)
	assert_eq(stored(s, "hoof_tap"), 3)
	assert_eq(stored(s, "tail_slam"), 0)


func test_ir82_a_later_level_30ish_with_no_stored_uses_costs_the_price() -> void:
	var s: Variant = save_with({"next_level": 30, "coins": 150,
		"hero_unlocked": ["tail_slam", "peach_toss"], "booster_uses": {"tail_slam": 0, "peach_toss": 0}})
	if s == null:
		return
	var d30: Dictionary = start(s, 30)
	assert_true(started(d30))
	assert_false(s.use_hero_booster("tail_slam"))
	assert_eq(int(s.coins()), 150)
	_coins(s, d30, 200)
	assert_true(s.use_hero_booster("tail_slam"))
	assert_eq(int(s.coins()), 0)
	_coins(s, d30, 149)
	assert_false(s.use_hero_booster("peach_toss"))
	assert_eq(int(s.coins()), 149)
	_coins(s, d30, 150)
	assert_true(s.use_hero_booster("peach_toss"))
	assert_eq(int(s.coins()), 0)


func test_ir82_stored_use_is_taken_before_coins_in_a_later_level() -> void:
	var s: Variant = save_with({"next_level": 15, "coins": 500, "hero_unlocked": ["hoof_tap"], "booster_uses": {"hoof_tap": 2}})
	if s == null:
		return
	assert_true(started(start(s, 15)))
	assert_true(s.hero_unlocked("hoof_tap"))
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(s.coins()), 500, "two stored uses first")
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(s.coins()), 400, "then 100 a use")


func test_ir82_paid_use_during_an_attempt_keeps_continue_spend_and_tracker_in_step() -> void:
	var s: Variant = save_with({"next_level": 12, "coins": 1000, "hero_unlocked": ["hoof_tap"], "booster_uses": {"hoof_tap": 0}})
	if s == null:
		return
	var d: Dictionary = start(s, 12)
	var board: BoardModel = BB.blank()
	run_out(d.tracker, board)
	assert_true(d.tracker.accept_offer(board))
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(s.coins()), 600, "1000 - 300 (continue) - 100 (Hoof Tap)")
	assert_eq(int(d.tracker.coins), 600, "the tracker's coins follow")


func test_ir82_stored_use_leaves_tracker_coins_unchanged() -> void:
	var s: Variant = save_with({"next_level": lvl("hoof_tap"), "coins": 500})
	if s == null:
		return
	var d: Dictionary = start(s, lvl("hoof_tap"))
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(d.tracker.coins), 500)
	assert_eq(int(s.coins()), 500)
