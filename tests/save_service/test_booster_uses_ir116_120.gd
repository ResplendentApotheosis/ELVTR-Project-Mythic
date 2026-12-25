# GUT tests for IR-116 (unlock level is one data value), IR-117 (3 stored uses on unlock, once), IR-118 (stored before coins),
# IR-120 (save fields booster_uses / booster_tutorial_done, migration). Written BEFORE the code (21 Dec 2026).
# API: tests/API_CONTRACT.md section 38. Check: run the GUT suite.
extends "res://tests/save_service/save_test_base.gd"

const IDS: Array = ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]


# ---------------------------------------------------------------- IR-116 the unlock level is data

func test_IR116_every_booster_has_one_level_and_they_rise_in_order() -> void:
	var last: int = 0
	for id in IDS:
		var l: int = lvl(id)
		assert_gt(l, last, "%s unlock level is above the previous booster's" % id)
		last = l
	assert_eq(lvl("tail_slam"), 23)
	assert_eq(lvl("peach_toss"), 29)
	assert_eq(lvl("feather_fan"), 36)


func test_IR116_first_start_of_a_level_unlocks_only_the_booster_of_that_level() -> void:
	var s: Variant = save_with({"next_level": lvl("feather_fan"), "coins": 500,
		"hero_unlocked": ["hoof_tap", "tail_slam", "peach_toss"], "booster_uses": {"hoof_tap": 2, "tail_slam": 2, "peach_toss": 2}})
	if s == null:
		return
	assert_true(started(start(s, lvl("feather_fan"))))
	assert_true(s.hero_unlocked("feather_fan"))
	assert_eq(stored(s, "feather_fan"), 3)
	assert_eq(stored(s, "peach_toss"), 2, "the others are not touched")


func test_IR116_seam_moves_hoof_tap_to_the_next_level_and_everything_follows() -> void:
	var old_level: int = lvl("hoof_tap")
	BA.set_lv(self, "hoof_tap", old_level + 1)
	assert_eq(lvl("hoof_tap"), old_level + 1, "the one value changed")
	var s: Variant = save_with({"next_level": old_level, "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, old_level)))
	assert_false(s.hero_unlocked("hoof_tap"), "the old level unlocks nothing now")
	assert_eq(stored(s, "hoof_tap"), 0)
	s.end_attempt("win", 0)
	assert_true(started(start(s, old_level + 1)))
	assert_true(s.hero_unlocked("hoof_tap"), "the new level unlocks it")
	assert_eq(stored(s, "hoof_tap"), 3, "and grants 3")


func test_IR116_unknown_booster_has_no_default_level() -> void:
	var v: Variant = BA.lv(self, "monkey_staff")
	assert_true(v == null or int(v) <= 0, "no unlock level for an unknown id (got %s)" % str(v))


# ---------------------------------------------------------------- IR-117 the grant

func test_IR117_first_start_unlocks_and_writes_3_to_the_file_at_once() -> void:
	var id: String = "hoof_tap"
	var s: Variant = save_with({"next_level": lvl(id), "coins": 500})
	if s == null:
		return
	assert_eq(stored(s, id), 0, "nothing before the start")
	assert_true(started(start(s, lvl(id))))
	assert_true(s.hero_unlocked(id))
	assert_eq(stored(s, id), 3)
	var raw: Variant = read_file_json()
	if raw is Dictionary:
		assert_eq(int(((raw as Dictionary).get("booster_uses", {}) as Dictionary).get(id, -1)), 3, "the file already holds 3")


func test_IR117_a_retry_a_later_start_and_a_restart_never_grant_again() -> void:
	var id: String = "hoof_tap"
	var s: Variant = save_with({"next_level": lvl(id), "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, lvl(id))))
	s.end_attempt("fail")
	assert_true(started(start(s, lvl(id))))
	assert_eq(stored(s, id), 3, "not 6")
	assert_true(s.use_hero_booster(id))
	s.end_attempt("quit")
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_true(started(start(s2, lvl(id))))
	assert_eq(stored(s2, id), 2, "not granted again after a restart")


func test_IR117_grant_booster_sets_3_once_and_never_adds() -> void:
	var s: Variant = save_with({"next_level": 5, "coins": 500})
	if s == null:
		return
	BA.grant(self, s, "tail_slam")
	assert_eq(stored(s, "tail_slam"), 3)
	assert_true(BA.spend(self, s, "tail_slam"))
	BA.grant(self, s, "tail_slam")
	assert_eq(stored(s, "tail_slam"), 2, "granted already: a second grant changes nothing")


func test_IR117_the_next_booster_unlock_leaves_the_earlier_count() -> void:
	var s: Variant = save_with({"next_level": lvl("tail_slam"), "coins": 500, "hero_unlocked": ["hoof_tap"], "booster_uses": {"hoof_tap": 1}})
	if s == null:
		return
	assert_true(started(start(s, lvl("tail_slam"))))
	assert_eq(stored(s, "tail_slam"), 3)
	assert_eq(stored(s, "hoof_tap"), 1)


func test_IR117_closed_and_reopened_mid_level_is_not_granted_again() -> void:
	var id: String = "feather_fan"
	var s: Variant = save_with({"next_level": lvl(id), "coins": 500, "hero_unlocked": ["hoof_tap", "tail_slam", "peach_toss"]})
	if s == null:
		return
	assert_true(started(start(s, lvl(id))))
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_true(s2.hero_unlocked(id))
	assert_eq(stored(s2, id), 3)
	assert_true(started(start(s2, lvl(id))))
	assert_eq(stored(s2, id), 3, "still 3")


# ---------------------------------------------------------------- IR-118 stored before coins, counts never below 0

func test_IR118_stored_2_then_coins_for_the_third() -> void:
	var s: Variant = save_with({"next_level": 20, "coins": 500, "hero_unlocked": ["tail_slam"], "booster_uses": {"tail_slam": 2}})
	if s == null:
		return
	assert_true(started(start(s, 20)))
	assert_true(s.use_hero_booster("tail_slam"))
	assert_eq(stored(s, "tail_slam"), 1)
	assert_eq(int(s.coins()), 500)
	assert_true(s.use_hero_booster("tail_slam"))
	assert_eq(stored(s, "tail_slam"), 0)
	assert_eq(int(s.coins()), 500)
	assert_true(s.use_hero_booster("tail_slam"))
	assert_eq(int(s.coins()), 300)
	assert_eq(stored(s, "tail_slam"), 0, "never below 0")


func test_IR118_stored_1_with_0_coins_goes_through_stored_0_and_199_coins_is_refused() -> void:
	var s: Variant = save_with({"next_level": 20, "coins": 0, "hero_unlocked": ["tail_slam"], "booster_uses": {"tail_slam": 1}})
	if s == null:
		return
	var d: Dictionary = start(s, 20)
	assert_true(started(d))
	assert_true(s.use_hero_booster("tail_slam"))
	assert_eq(stored(s, "tail_slam"), 0)
	assert_eq(int(s.coins()), 0)
	s.debug_set({"coins": 199})
	d.tracker.coins = 199
	assert_false(s.use_hero_booster("tail_slam"), "199 < 200")
	assert_eq(int(s.coins()), 199)
	assert_eq(stored(s, "tail_slam"), 0)


func test_IR118_a_failed_attempt_gives_a_spent_use_back_to_nobody() -> void:
	var s: Variant = save_with({"next_level": 20, "coins": 500, "hero_unlocked": ["peach_toss"], "booster_uses": {"peach_toss": 1}})
	if s == null:
		return
	assert_true(started(start(s, 20)))
	assert_true(s.use_hero_booster("peach_toss"))
	s.end_attempt("fail")
	assert_true(started(start(s, 20)), "retry")
	assert_eq(stored(s, "peach_toss"), 0, "0 at the retry, not 1 (OQ-220 provisional)")


func test_IR118_a_quit_with_no_use_keeps_the_3_and_the_unlock() -> void:
	var id: String = "hoof_tap"
	var s: Variant = save_with({"next_level": lvl(id), "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, lvl(id))))
	s.end_attempt("quit")
	assert_true(s.hero_unlocked(id))
	assert_eq(stored(s, id), 3)


func test_IR118_spend_booster_use_returns_false_at_0_and_changes_nothing() -> void:
	var s: Variant = save_with({"next_level": 20, "coins": 500, "hero_unlocked": ["hoof_tap"], "booster_uses": {"hoof_tap": 0}})
	if s == null:
		return
	assert_false(BA.spend(self, s, "hoof_tap"))
	assert_eq(stored(s, "hoof_tap"), 0)
	assert_eq(int(s.coins()), 500, "spend_booster_use never touches coins")
	assert_false(BA.spend(self, s, "tail_slam"), "a locked booster has nothing to spend")


# ---------------------------------------------------------------- IR-120 save fields and migration

func test_IR120_new_save_writes_both_fields_and_a_higher_version() -> void:
	var s: Variant = save_with({"next_level": lvl("hoof_tap"), "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, lvl("hoof_tap"))))
	var raw: Variant = read_file_json()
	if not (raw is Dictionary):
		return
	var d: Dictionary = raw
	assert_true(d.has("booster_uses"), "booster_uses is written")
	assert_true(d.has("booster_tutorial_done"), "booster_tutorial_done is written")
	assert_eq((d["boosters"] as Array), ["hoof_tap"])
	assert_false((d["booster_uses"] as Dictionary).has("tail_slam"), "a locked booster has no entry")


func test_IR120_tutorial_use_taken_written_and_loaded_again_and_loading_does_not_migrate() -> void:
	var id: String = "hoof_tap"
	var s: Variant = save_with({"next_level": lvl(id), "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, lvl(id))))
	assert_true(s.use_hero_booster(id))
	BA.mark_done(self, s, id)
	# End the attempt first: reopening a save with an open attempt ends it as a quit (IR-38).
	s.end_attempt("quit")
	var first: Variant = read_file_json()
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_eq(stored(s2, id), 2)
	assert_true(BA.done(self, s2, id))
	assert_false(BA.done(self, s2, "tail_slam"))
	var s3: Variant = reopen()
	if s3 == null:
		return
	assert_eq(stored(s3, id), 2, "loading again changes nothing")
	assert_eq(JSON.stringify(read_file_json()), JSON.stringify(first), "the file is not rewritten differently")


func test_IR120_old_save_next_level_28_with_two_boosters_gives_2_and_done() -> void:
	var v: int = write_old_save(28, ["hoof_tap", "tail_slam"], 840)
	if v < 0:
		return
	var s: Variant = reopen()
	if s == null:
		return
	assert_eq(stored(s, "hoof_tap"), 2)
	assert_eq(stored(s, "tail_slam"), 2)
	assert_true(BA.done(self, s, "hoof_tap"))
	assert_true(BA.done(self, s, "tail_slam"))
	assert_eq(stored(s, "peach_toss"), 0, "no entry for peach_toss")
	assert_eq(stored(s, "feather_fan"), 0)
	assert_false(BA.done(self, s, "peach_toss"))
	assert_eq(int(s.coins()), 840, "coins unchanged")
	assert_eq(int(s.next_level()), 28)
	var raw: Variant = read_file_json()
	if raw is Dictionary:
		assert_eq(int((raw as Dictionary).get("schema_version", -1)), v, "the version goes up by one")


func test_IR120_old_save_level_started_but_not_won_gets_3_and_not_done() -> void:
	var l: int = lvl("hoof_tap")
	if write_old_save(l, ["hoof_tap"]) < 0:
		return
	var s: Variant = reopen()
	if s == null:
		return
	assert_eq(stored(s, "hoof_tap"), 3)
	assert_false(BA.done(self, s, "hoof_tap"), "the tutorial will force it again")


func test_IR120_old_save_next_level_40_with_no_boosters_listed_reaches_all_four_by_level() -> void:
	if write_old_save(40, []) < 0:
		return
	var s: Variant = reopen()
	if s == null:
		return
	for id in IDS:
		assert_eq(stored(s, id), 2, "%s reached by level: 2" % id)
		assert_true(BA.done(self, s, id), "%s done" % id)
		assert_true(s.hero_unlocked(id), "%s unlocked" % id)


func test_IR120_old_save_with_old_counts_drops_them() -> void:
	if write_old_save(25, {"hoof_tap": 3, "tail_slam": 2}) < 0:
		return
	var s: Variant = reopen()
	if s == null:
		return
	assert_eq(stored(s, "hoof_tap"), 2)
	assert_eq(stored(s, "tail_slam"), 2)
	assert_true(BA.done(self, s, "hoof_tap"))
	assert_true(BA.done(self, s, "tail_slam"))
	var raw: Variant = read_file_json()
	if raw is Dictionary:
		assert_true((raw as Dictionary).get("boosters") is Array, "the file now holds the unlocked list, no numbers")


func test_IR120_migration_uses_the_data_value_at_load_time() -> void:
	BA.set_lv(self, "hoof_tap", 12)
	if write_old_save(12, ["hoof_tap"]) < 0:
		return
	var s: Variant = reopen()
	if s == null:
		return
	assert_eq(stored(s, "hoof_tap"), 3, "level 12 not won: 3, not done")
	assert_false(BA.done(self, s, "hoof_tap"))
	if write_old_save(13, ["hoof_tap"]) < 0:
		return
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_eq(stored(s2, "hoof_tap"), 2, "level 13: 2 and done")
	assert_true(BA.done(self, s2, "hoof_tap"))


func test_IR120_counts_stay_between_0_and_3() -> void:
	if write_old_save(50, ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]) < 0:
		return
	var s: Variant = reopen()
	if s == null:
		return
	for id in IDS:
		assert_between(stored(s, id), 0, 3)


func test_IR120_a_corrupt_save_still_starts_a_new_player() -> void:
	var f: FileAccess = FileAccess.open(_file, FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	var s: Variant = reopen()
	if s == null:
		return
	assert_eq(int(s.next_level()), 1)
	for id in IDS:
		assert_eq(stored(s, id), 0)
		assert_false(s.hero_unlocked(id))
