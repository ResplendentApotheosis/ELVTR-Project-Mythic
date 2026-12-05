# GUT tests for IR-82 (OQ-146 revised, 5 Dec 2026): hero boosters unlock at 11, 23, 29, 36 when that level is first started;
# each has ONE free use, only in that tutorial level; every other use costs coins. The free use is session-only (not saved).
# API: tests/API_CONTRACT.md section 12.6 (hero_free_available is NEW). Check: run the GUT suite.
extends "res://tests/save_service/save_test_base.gd"


## Sets the coins mid-attempt for both the save and the attempt's tracker (the save reads the tracker's coins first, 12.2).
func _coins(s: Variant, d: Dictionary, n: int) -> void:
	s.debug_set({"coins": n})
	d.tracker.coins = n


func test_ir82_nothing_usable_before_level_11() -> void:
	var s: Variant = save_with({"next_level": 10, "coins": 1000})
	if s == null:
		return
	for bname in HERO:
		assert_false(s.hero_unlocked(bname), "%s not unlocked" % bname)
		assert_false(s.use_hero_booster(bname), "%s cannot be used" % bname)
		assert_false(free_avail(s, bname), "%s: no free use either" % bname)
	assert_eq(int(s.coins()), 1000)


func test_ir82_level_35_started_feather_fan_still_locked() -> void:
	var s: Variant = open_save()
	if s == null:
		return
	play_to(s, 35)
	assert_true(started(start(s, 35)))
	assert_true(s.hero_unlocked("hoof_tap"))
	assert_true(s.hero_unlocked("tail_slam"))
	assert_true(s.hero_unlocked("bamboo_dash"))
	assert_false(s.hero_unlocked("feather_fan"), "Feather Fan unlocks at 36")
	assert_false(s.use_hero_booster("feather_fan"))


func test_ir82_unlock_when_first_started_with_its_free_use_available() -> void:
	var s: Variant = open_save()
	if s == null:
		return
	for bname in ["hoof_tap", "tail_slam", "bamboo_dash", "feather_fan"]:
		var info: Dictionary = HERO[bname]
		play_to(s, int(info.level))
		assert_false(s.hero_unlocked(bname), "%s: not unlocked before level %d is started" % [bname, info.level])
		assert_false(free_avail(s, bname), "%s: no free use before the level starts" % bname)
		assert_true(started(start(s, int(info.level))))
		assert_true(s.hero_unlocked(bname), "%s unlocked when level %d starts" % [bname, info.level])
		assert_true(free_avail(s, bname), "%s: its one free use is available" % bname)
		var before: int = int(s.coins())
		assert_true(s.use_hero_booster(bname))
		assert_eq(int(s.coins()), before, "%s: the first use in its level is free" % bname)
		assert_false(free_avail(s, bname), "%s: spent" % bname)
		assert_true(s.use_hero_booster(bname))
		assert_eq(int(s.coins()), before - int(info.price), "%s: the second use costs its price" % bname)
		s.end_attempt("win", 0)


func test_ir82_level_11_first_free_then_100_then_100() -> void:
	var s: Variant = save_with({"next_level": 11, "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, 11)))
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(s.coins()), 500, "free")
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(s.coins()), 400)
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(s.coins()), 300)


func test_ir82_free_use_needs_no_coins_then_second_refused() -> void:
	var s: Variant = save_with({"next_level": 11, "coins": 0})
	if s == null:
		return
	assert_true(started(start(s, 11)))
	assert_true(s.use_hero_booster("hoof_tap"), "a free use is not refused for lack of coins")
	assert_eq(int(s.coins()), 0)
	assert_false(s.use_hero_booster("hoof_tap"), "the second use is refused")
	assert_eq(int(s.coins()), 0)


func test_ir82_retry_without_a_use_still_has_the_free_use() -> void:
	var s: Variant = save_with({"next_level": 11, "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, 11)))
	s.end_attempt("fail")
	assert_true(started(start(s, 11)), "retry")
	assert_true(free_avail(s, "hoof_tap"), "nothing was used, so it is still there")
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(s.coins()), 500)
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(s.coins()), 400)


func test_ir82_free_use_spent_stays_spent_after_fail_and_after_quit() -> void:
	for how in ["fail", "quit"]:
		var s: Variant = save_with({"next_level": 11, "coins": 500})
		if s == null:
			return
		assert_true(started(start(s, 11)))
		assert_true(s.use_hero_booster("hoof_tap"))
		assert_eq(int(s.coins()), 500)
		s.end_attempt(how)
		assert_true(started(start(s, 11)), "retry after %s" % how)
		assert_false(free_avail(s, "hoof_tap"), "the free use does not come back after a %s" % how)
		assert_true(s.use_hero_booster("hoof_tap"))
		assert_eq(int(s.coins()), 400, "next Hoof Tap costs 100 after a %s" % how)


func test_ir82_unused_free_use_is_gone_when_the_level_is_won() -> void:
	var s: Variant = save_with({"next_level": 11, "coins": 500})
	if s == null:
		return
	win(s, 11)
	var c: int = int(s.coins())
	assert_true(started(start(s, 12)))
	assert_false(free_avail(s, "hoof_tap"))
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(s.coins()), c - 100, "level 12: Hoof Tap costs 100; the unused free use is gone")
	var raw: Variant = read_file_json()
	assert_false(JSON.stringify(raw).contains("free"), "nothing about a free use in the save")


func test_ir82_level_23_tail_slam_free_hoof_tap_paid() -> void:
	var s: Variant = save_with({"next_level": 23, "coins": 500, "hero_unlocked": ["hoof_tap"]})
	if s == null:
		return
	assert_true(started(start(s, 23)))
	assert_true(s.hero_unlocked("tail_slam"))
	assert_false(free_avail(s, "hoof_tap"), "Hoof Tap's free use was level 11's")
	assert_true(free_avail(s, "tail_slam"))
	assert_false(s.hero_unlocked("bamboo_dash"))
	assert_false(s.hero_unlocked("feather_fan"))
	assert_true(s.use_hero_booster("tail_slam"))
	assert_eq(int(s.coins()), 500, "first Tail Slam free")
	assert_true(s.use_hero_booster("tail_slam"))
	assert_eq(int(s.coins()), 300, "second costs 200")
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(s.coins()), 200, "Hoof Tap costs 100")


func test_ir82_level_36_first_feather_fan_free_then_level_37_refused_at_99() -> void:
	var s: Variant = save_with({"next_level": 36, "coins": 500, "hero_unlocked": ["hoof_tap", "tail_slam", "bamboo_dash"]})
	if s == null:
		return
	assert_true(started(start(s, 36)))
	assert_true(s.use_hero_booster("feather_fan"))
	assert_eq(int(s.coins()), 500)
	assert_true(s.use_hero_booster("feather_fan"))
	assert_eq(int(s.coins()), 400, "second costs 100")
	s.end_attempt("win", 0)
	s.debug_set({"coins": 99})
	var d37: Dictionary = start(s, 37)
	assert_true(started(d37))
	assert_false(free_avail(s, "feather_fan"))
	assert_false(s.use_hero_booster("feather_fan"), "99 coins refused at level 37")
	assert_eq(int(s.coins()), 99)
	_coins(s, d37, 100)
	assert_true(s.use_hero_booster("feather_fan"))
	assert_eq(int(s.coins()), 0)
	assert_false(s.use_hero_booster("feather_fan"))


func test_ir82_free_use_is_not_saved_closing_the_game_gives_it_again() -> void:
	var s: Variant = save_with({"next_level": 11, "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, 11)))
	assert_true(s.use_hero_booster("hoof_tap"))
	var raw: Variant = read_file_json()
	assert_false(JSON.stringify(raw).contains("free"), "no free-use mark in the file")
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_true(s2.hero_unlocked("hoof_tap"))
	assert_eq(int(s2.coins()), 500)
	assert_true(started(start(s2, 11)), "the killed attempt is a quit; level 11 is still unwon")
	assert_true(free_avail(s2, "hoof_tap"), "a new session has the free use again (default 3)")


func test_ir82_refused_use_spends_nothing_free_or_paid() -> void:
	# Locked booster at level 11: Tail Slam is locked, a use is refused and the Hoof Tap free use stays
	var s: Variant = save_with({"next_level": 11, "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, 11)))
	assert_false(s.use_hero_booster("tail_slam"))
	assert_eq(int(s.coins()), 500)
	assert_true(free_avail(s, "hoof_tap"))


func test_ir82_outside_the_tutorial_level_each_price_and_refusal_one_coin_short() -> void:
	for bname in HERO:
		var price: int = int(HERO[bname].price)
		var s: Variant = save_with({"next_level": 50, "coins": price - 1, "hero_unlocked": [bname]})
		if s == null:
			return
		var d50: Dictionary = start(s, 50)
		assert_true(started(d50))
		assert_false(free_avail(s, bname))
		assert_false(s.use_hero_booster(bname), "%s refused with %d coins" % [bname, price - 1])
		assert_eq(int(s.coins()), price - 1, "%s: nothing charged" % bname)
		_coins(s, d50, price)
		assert_true(s.use_hero_booster(bname), "%s used with %d coins" % [bname, price])
		assert_eq(int(s.coins()), 0, "%s price" % bname)


func test_ir82_level_30_tail_slam_150_refused_200_paid_bamboo_149_refused() -> void:
	var s: Variant = save_with({"next_level": 30, "coins": 150, "hero_unlocked": ["tail_slam", "bamboo_dash"]})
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
	assert_false(s.use_hero_booster("bamboo_dash"))
	assert_eq(int(s.coins()), 149)
	_coins(s, d30, 150)
	assert_true(s.use_hero_booster("bamboo_dash"))
	assert_eq(int(s.coins()), 0)


func test_ir82_level_15_hoof_tap_still_unlocked_costs_100() -> void:
	var s: Variant = save_with({"next_level": 14, "coins": 500, "hero_unlocked": ["hoof_tap"]})
	if s == null:
		return
	win(s, 14)
	var c: int = int(s.coins())
	assert_true(started(start(s, 15)))
	assert_true(s.hero_unlocked("hoof_tap"))
	assert_false(free_avail(s, "hoof_tap"))
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(s.coins()), c - 100)


func test_ir82_paid_use_during_an_attempt_keeps_continue_spend_and_tracker_in_step() -> void:
	var s: Variant = save_with({"next_level": 12, "coins": 1000, "hero_unlocked": ["hoof_tap"]})
	if s == null:
		return
	var d: Dictionary = start(s, 12)
	var board: BoardModel = BB.blank()
	run_out(d.tracker, board)
	assert_true(d.tracker.accept_offer(board))
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(s.coins()), 600, "1000 - 300 (continue) - 100 (Hoof Tap)")
	assert_eq(int(d.tracker.coins), 600, "the tracker's coins follow")


func test_ir82_free_use_leaves_tracker_coins_unchanged() -> void:
	var s: Variant = save_with({"next_level": 11, "coins": 500})
	if s == null:
		return
	var d: Dictionary = start(s, 11)
	assert_true(s.use_hero_booster("hoof_tap"))
	assert_eq(int(d.tracker.coins), 500)
	assert_eq(int(s.coins()), 500)
