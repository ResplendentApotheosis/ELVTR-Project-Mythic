# GUT tests for IR-88 (OQ-97 Option A, pre-level part REWRITTEN for OQ-135): a cancelled attempt puts the whole save back as it was, so every
# chosen pre-level item (its owned count or 150 coins), a used streak chest and a hero booster unlocked by that start all come back.
# API: SaveService.cancel_attempt, API_CONTRACT.md 15.1 / 16.1. Check: run the GUT suite.
extends "res://tests/save_service/save_test_base.gd"


func _cancel(s: Variant) -> void:
	if not s.has_method("cancel_attempt"):
		fail_test("SaveService.cancel_attempt() is missing (API_CONTRACT.md 15.1)")
		return
	s.cancel_attempt()


func test_IR88_owned_item_count_comes_back() -> void:
	# OQ-135 (e): an owned item is spent at the start, a cancel gives the count back
	var s: Variant = save_with(pre_state(18, 500, 0, 0, 1))
	if s == null:
		return
	assert_true(started(start(s, 18, ["firecracker"])))
	assert_eq(owned(s, "firecracker"), 0, "spent at the start")
	_cancel(s)
	assert_eq(owned(s, "firecracker"), 1, "owned count back")
	assert_eq(owned(s, "rocket"), 0)
	assert_eq(owned(s, "crane"), 0)
	assert_eq(int(s.coins()), 500)


func test_IR88_paid_item_gives_the_150_coins_back_and_charges_again_next_time() -> void:
	var s: Variant = save_with(pre_state(18, 500))
	if s == null:
		return
	var d: Dictionary = start(s, 18, ["rocket"])
	assert_true(started(d))
	assert_eq(int(s.coins()), 350)
	_cancel(s)
	assert_eq(int(s.coins()), 500, "coins back")
	assert_eq(owned(s, "rocket"), 0)
	var d2: Dictionary = start(s, 18, ["rocket"])
	assert_true(started(d2))
	assert_eq(pre_specials_of(d2), ["rocket"])
	assert_eq(int(s.coins()), 350, "the next attempt pays again")


func test_IR88_mixed_owned_and_paid_items_all_come_back() -> void:
	var s: Variant = save_with(pre_state(18, 500, 0, 1, 0))
	if s == null:
		return
	assert_true(started(start(s, 18, ["rocket", "crane", "firecracker"])))
	assert_eq(int(s.coins()), 200, "Rocket and Firecracker paid")
	assert_eq(owned(s, "crane"), 0)
	_cancel(s)
	assert_eq(int(s.coins()), 500, "all coins paid are back")
	assert_eq(owned(s, "crane"), 1, "the owned Crane is back")
	assert_eq(owned(s, "rocket"), 0)
	assert_eq(owned(s, "firecracker"), 0)


func test_IR88_streak_chest_is_waiting_again_and_the_next_board_gets_it() -> void:
	var s: Variant = save_with({"next_level": 22, "streak": 0, "chest_waiting": true, "coins": 500})
	if s == null:
		return
	var d: Dictionary = start(s, 22)
	assert_eq(pre_specials_of(d), ["rocket", "crane"])
	assert_false(s.chest_waiting(), "used up by the start")
	_cancel(s)
	assert_true(s.chest_waiting(), "waiting again")
	assert_eq(int(s.streak()), 0)
	var d2: Dictionary = start(s, 22)
	assert_true(started(d2))
	assert_eq(pre_specials_of(d2), ["rocket", "crane"], "the next board has the chest's specials")
	assert_false(s.chest_waiting(), "now used up")


func test_IR88_hero_booster_unlocked_by_the_cancelled_start_is_locked_again_and_the_grant_undone() -> void:
	var id: String = "hoof_tap"
	var s: Variant = save_with({"next_level": lvl(id), "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, lvl(id))))
	assert_true(s.hero_unlocked(id))
	assert_eq(stored(s, id), 3, "granted at the start")
	_cancel(s)
	assert_false(s.hero_unlocked(id), "locked again")
	assert_eq(stored(s, id), 0, "the grant is undone (count removed)")
	var raw: Variant = read_file_json()
	if raw is Dictionary:
		assert_false(((raw as Dictionary).get("booster_uses", {}) as Dictionary).has(id), "no count in the file")
	assert_false(s.use_hero_booster(id), "a locked booster can't be used")
	assert_eq(int(s.coins()), 500, "nothing charged")
	assert_true(started(start(s, lvl(id))))
	assert_true(s.hero_unlocked(id))
	assert_eq(stored(s, id), 3, "the next attempt that builds grants 3 again")
	assert_true(s.use_hero_booster(id))
	assert_eq(int(s.coins()), 500, "a stored use")


func test_IR88_a_use_spent_in_the_cancelled_attempt_is_not_a_second_grant() -> void:
	var id: String = "hoof_tap"
	var s: Variant = save_with({"next_level": lvl(id), "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, lvl(id))))
	assert_true(s.use_hero_booster(id))
	_cancel(s)
	assert_false(s.hero_unlocked(id))
	assert_true(started(start(s, lvl(id))))
	assert_eq(stored(s, id), 3, "the cancel put the whole save back, so the count is a fresh 3")


func test_IR88_cancel_does_not_undo_an_earlier_real_attempts_unlock_or_spent_use() -> void:
	var id: String = "hoof_tap"
	var s: Variant = save_with({"next_level": lvl(id), "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, lvl(id))))
	assert_true(s.use_hero_booster(id))
	s.end_attempt("fail")
	assert_true(started(start(s, lvl(id))), "retry")
	_cancel(s)
	assert_true(s.hero_unlocked(id), "unlocked by the real attempt 1")
	assert_eq(stored(s, id), 2, "spent in attempt 1, which was a real attempt: stays spent")


func test_IR88_pre_level_boosters_unlocked_by_the_cancelled_start_are_locked_again() -> void:
	var s: Variant = save_with({"next_level": 16, "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, 16, ["rocket"])))
	_cancel(s)
	assert_false(s.pre_boosters_unlocked())
	assert_eq(int(s.coins()), 500)
	assert_true(started(start(s, 16, ["rocket"])))
	assert_true(s.pre_boosters_unlocked())
	assert_eq(int(s.coins()), 350, "paid again on the next real start (no free use)")


func test_IR88_story_beat_marked_seen_during_the_cancelled_attempt_is_undone() -> void:
	var s: Variant = save_with({"next_level": 15, "seen_beats": [1]})
	if s == null:
		return
	var before: Array = s.seen_story_beats().duplicate()
	assert_true(started(start(s, 15)))
	assert_true(s.should_play_story_beat(15))
	s.mark_story_beat_seen(15)
	assert_false(s.should_play_story_beat(15))
	_cancel(s)
	assert_true(s.should_play_story_beat(15), "the card plays again on the next real start")
	assert_eq(s.seen_story_beats(), before, "seen list back to before")
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_true(s2.should_play_story_beat(15), "still undone after closing the app")


func test_IR88_cancel_survives_closing_the_app() -> void:
	var s: Variant = save_with(pre_state(18, 500, 0, 0, 1))
	if s == null:
		return
	assert_true(started(start(s, 18, ["rocket", "crane", "firecracker"])))
	_cancel(s)
	var s2: Variant = reopen()
	assert_eq(int(s2.coins()), 500)
	assert_eq(int(s2.lives()), 5)
	assert_eq(s2.attempt_log().size(), 0)
