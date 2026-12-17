# GUT tests for IR-78: the save keeps the player's progress between sessions and attempts.
# API: tests/API_CONTRACT.md section 12. Check: run the GUT suite.
extends "res://tests/save_service/save_test_base.gd"


func test_ir78_new_save_starting_values() -> void:
	var s: Variant = open_save()
	if s == null:
		return
	assert_eq(int(s.coins()), 500, "new save: 500 coins")
	assert_eq(int(s.lives()), 5, "new save: 5 lives")
	assert_eq(int(s.next_level()), 1)
	assert_eq(int(s.streak()), 0)
	assert_false(s.chest_waiting())
	assert_eq(int(s.fragments("rat")), 0)
	assert_eq(s.restored(), [])


func test_ir78_new_save_owns_none_of_the_pre_level_items() -> void:
	# OQ-135 (2): the save keeps an owned count per item, always 0 in the MVP
	var s: Variant = open_save()
	if s == null:
		return
	for item in PRE_ITEMS:
		assert_eq(owned(s, item), 0, "new save: owned %s is 0" % item)


func test_ir78_owned_counts_survive_closing_the_app() -> void:
	var s: Variant = save_with({"pre_unlocked": true, "pre_owned": {"rocket": 2, "crane": 0, "firecracker": 1}})
	if s == null:
		return
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_eq(owned(s2, "rocket"), 2)
	assert_eq(owned(s2, "crane"), 0)
	assert_eq(owned(s2, "firecracker"), 1)


func test_ir78_OQ136_an_old_save_with_free_uses_drops_them_and_owned_starts_at_0() -> void:
	# Owner decision, 5 Dec 2026 (OQ-136 c, Option A). An old file has "pre_boosters": {"rocket_crane": n, "firecracker": n} (free uses).
	var s: Variant = save_with({"next_level": 18, "coins": 500, "pre_unlocked": true})
	if s == null:
		return
	var data: Variant = read_file_json()
	if data == null:
		return
	data["pre_boosters"] = {"rocket_crane": 1, "firecracker": 1}
	data["pre_boosters_unlocked"] = true
	var f: FileAccess = FileAccess.open(_file, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	var s2: Variant = reopen()
	if s2 == null:
		return
	for item in PRE_ITEMS:
		assert_eq(owned(s2, item), 0, "old free uses are dropped: owned %s is 0" % item)
	assert_eq(int(s2.coins()), 500, "the rest of the save is kept")
	assert_eq(int(s2.next_level()), 18)
	var d: Dictionary = start(s2, 18, ["rocket"])
	assert_true(started(d))
	assert_eq(int(s2.coins()), 350, "the old free use does not make a Rocket free")


func test_ir78_OQ146_an_old_save_with_hero_free_uses_drops_them_and_keeps_unlocks() -> void:
	# Owner decision, 5 Dec 2026 (OQ-146). An old file holds the GDD example's "boosters": {"hoof_tap": 3, "tail_slam": 2, ...}.
	var s: Variant = save_with({"next_level": 24, "coins": 640, "hero_unlocked": ["hoof_tap", "tail_slam"]})
	if s == null:
		return
	var data: Variant = read_file_json()
	if data == null:
		return
	data["boosters"] = {"hoof_tap": 3, "tail_slam": 2, "peach_toss": 0, "feather_fan": 0}
	var f: FileAccess = FileAccess.open(_file, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_true(s2.hero_unlocked("hoof_tap"), "the unlock is kept")
	assert_true(s2.hero_unlocked("tail_slam"), "the unlock is kept")
	assert_false(s2.hero_unlocked("peach_toss"))
	assert_eq(int(s2.coins()), 640, "coins and the rest unchanged")
	assert_eq(int(s2.next_level()), 24)
	assert_true(started(start(s2, 24)))
	assert_false(free_avail(s2, "hoof_tap"), "the old 3 free uses are gone")
	assert_true(s2.use_hero_booster("hoof_tap"), "a use is paid")
	assert_eq(int(s2.coins()), 540, "the old 3 free uses are gone: Hoof Tap costs 100")
	assert_true(s2.use_hero_booster("tail_slam"))
	assert_eq(int(s2.coins()), 340, "the old 2 free Tail Slams are gone: it costs 200")
	var s3: Variant = reopen()
	if s3 == null:
		return
	var saved: Variant = read_file_json()
	if saved is Dictionary and (saved as Dictionary).get("boosters") is Dictionary:
		for k in (saved["boosters"] as Dictionary):
			assert_eq(int(saved["boosters"][k]), 0, "no hero count is kept in the file (%s)" % k)
	assert_eq(int(s3.coins()), 340)


func test_ir78_OQ146_level_11_free_use_spent_nothing_about_it_is_saved() -> void:
	var s: Variant = save_with({"next_level": 11, "coins": 500})
	if s == null:
		return
	assert_true(started(start(s, 11)))
	assert_true(s.use_hero_booster("hoof_tap"))
	var raw: Variant = read_file_json()
	if raw == null:
		return
	assert_false(JSON.stringify(raw).contains("free"), "no free-use mark in the file")
	if (raw as Dictionary).get("boosters") is Dictionary:
		for k in (raw["boosters"] as Dictionary):
			assert_false(raw["boosters"][k] is float or raw["boosters"][k] is int, "no hero count (%s)" % k)
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_true(s2.hero_unlocked("hoof_tap"), "the unlock is saved")
	for b in ["tail_slam", "peach_toss", "feather_fan"]:
		assert_false(s2.hero_unlocked(b))
	assert_eq(int(s2.coins()), 500)


func test_ir78_round_trip_every_value_and_schema_version() -> void:
	var s: Variant = save_with({
		"next_level": 28, "coins": 840, "lives": 5, "fragments_rat": 1, "restored": [],
		"hero_unlocked": ["hoof_tap", "tail_slam", "peach_toss"],
	})
	if s == null:
		return
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_eq(int(s2.next_level()), 28)
	assert_eq(int(s2.coins()), 840)
	assert_eq(int(s2.lives()), 5)
	assert_eq(int(s2.fragments("rat")), 1)
	assert_eq(s2.restored(), [])
	assert_true(s2.hero_unlocked("hoof_tap"))
	assert_true(s2.hero_unlocked("tail_slam"))
	assert_true(s2.hero_unlocked("peach_toss"))
	assert_false(s2.hero_unlocked("feather_fan"))
	var data: Variant = read_file_json()
	if data == null:
		return
	assert_true(data is Dictionary, "the save file is a JSON object")
	assert_true((data as Dictionary).has("schema_version"), "the file carries a schema_version")
	assert_gte(int((data as Dictionary).get("schema_version", 0)), 1)


func test_ir78_OQ199_old_key_bamboo_dash_in_a_save_reads_back_as_peach_toss() -> void:
	# OQ-199 rename: a save written before it holds "bamboo_dash"; it must load as peach_toss.
	var s: Variant = save_with({"next_level": 30, "coins": 400, "hero_unlocked": ["hoof_tap"]})
	if s == null:
		return
	var data: Variant = read_file_json()
	if data == null:
		return
	(data as Dictionary).erase("hero_unlocked")
	data["boosters_unlocked"] = ["hoof_tap", "tail_slam", "bamboo_dash"]
	var f: FileAccess = FileAccess.open(_file, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_true(s2.hero_unlocked("peach_toss"), "the old key reads back as peach_toss")
	assert_true(s2.hero_unlocked("tail_slam"))
	assert_true(s2.hero_unlocked("hoof_tap"))
	assert_eq(int(s2.coins()), 400)
	assert_false(s2.hero_unlocked("bamboo_dash"), "the old name is not kept")


func test_ir78_OQ199_old_and_new_ids_together_give_one_peach_toss() -> void:
	var migrated: Dictionary = SaveFile.migrate({"boosters_unlocked": ["bamboo_dash", "peach_toss", "hoof_tap"]})
	var list: Array = migrated.boosters_unlocked
	assert_eq(list.count("peach_toss"), 1, "one peach_toss only")
	assert_false(list.has("bamboo_dash"))
	assert_true(list.has("hoof_tap"))


func test_ir78_retry_starts_with_coins_and_lives_the_save_holds() -> void:
	var s: Variant = save_with({"next_level": 12, "lives": 4, "coins": 700})
	if s == null:
		return
	var d: Dictionary = start(s, 12)
	assert_true(started(d))
	var t: Variant = d.tracker
	var board: BoardModel = BB.blank()
	run_out(t, board)
	assert_true(t.accept_offer(board), "offer 1 accepted")
	assert_eq(int(t.coins), 400)
	s.sync_attempt()
	run_out(t, board)
	t.decline_offer()
	s.end_attempt("fail")
	var d2: Dictionary = start(s, 12)
	assert_true(started(d2), "retry starts")
	assert_eq(int(d2.tracker.coins), 400, "attempt 2 starts with coins 400, not 700")
	assert_eq(int(d2.tracker.lives), 3, "attempt 2 starts with lives 3, not 4")
	assert_eq(int(s.coins()), 400)
	assert_eq(int(s.lives()), 3)


func test_ir78_win_with_finale_rockets_survives_close_and_reopen() -> void:
	var s: Variant = save_with({"next_level": 26, "coins": 500, "fragments_rat": 0})
	if s == null:
		return
	win(s, 26, 2)
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_eq(int(s2.coins()), 530)
	assert_eq(int(s2.fragments("rat")), 1)
	assert_eq(int(s2.next_level()), 27)


func test_ir78_chest_streak_and_story_beats_survive_close_and_reopen() -> void:
	var s: Variant = save_with({"next_level": 21, "streak": 5, "seen_beats": [1, 15, 17, 20]})
	if s == null:
		return
	win(s, 21)
	assert_true(s.chest_waiting(), "chest waiting after the 6th win")
	assert_eq(int(s.streak()), 0)
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_true(s2.chest_waiting(), "the chest is still waiting")
	assert_eq(int(s2.streak()), 0)
	assert_eq(s2.seen_story_beats(), [1, 15, 17, 20])


func test_ir78_level_20_milestone_saves_nothing_extra() -> void:
	var s: Variant = save_with({
		"next_level": 20, "coins": 500, "streak": 2, "lives": 5, "pre_unlocked": true,
		"pre_owned": {"rocket": 1, "crane": 2, "firecracker": 3},
		"hero_unlocked": ["hoof_tap"],
	})
	if s == null:
		return
	win(s, 20, 0)
	assert_eq(int(s.coins()), 520, "no extra coins for the milestone")
	assert_eq(int(s.streak()), 3)
	assert_eq(int(s.next_level()), 21)
	assert_true(s.hero_unlocked("hoof_tap"), "no booster change")
	assert_eq(int(s.coins()), 520, "no free hero use added: coins stay as won")
	assert_eq(owned(s, "rocket"), 1)
	assert_eq(owned(s, "crane"), 2)
	assert_eq(owned(s, "firecracker"), 3)
	assert_eq(int(s.lives()), 5)
	assert_eq(int(s.fragments("rat")), 0)


func test_ir78_attempt_log_and_lives_survive_reopen() -> void:
	var s: Variant = save_with({"next_level": 12, "lives": 5})
	if s == null:
		return
	lose(s, 12)
	var s2: Variant = reopen()
	if s2 == null:
		return
	assert_eq(int(s2.lives()), 4)
	assert_eq((s2.attempt_log() as Array).size(), 1)


func _write_raw(text: String) -> void:
	var f: FileAccess = FileAccess.open(_file, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _assert_new_player(s: Variant) -> void:
	assert_eq(int(s.next_level()), 1, "next level 1")
	assert_eq(int(s.coins()), 500, "500 coins")
	assert_eq(int(s.lives()), 5, "5 lives")
	assert_eq(int(s.fragments("rat")), 0, "fragments.rat 0")
	assert_eq(s.restored(), [], "nothing restored")
	assert_eq(int(s.streak()), 0, "streak 0")
	assert_false(s.chest_waiting())
	assert_false(s.unlimited_lives_active())


func test_ir78_unreadable_save_without_temp_copy_starts_a_new_player() -> void:
	_write_raw("{ this is not json ][")
	var s: Variant = open_save()
	if s == null:
		return
	_assert_new_player(s)
	assert_true(s.can_start(1), "and level 1 can be started")


func test_ir78_progress_save_overwritten_with_invalid_json_starts_a_new_player() -> void:
	var s: Variant = save_with({"next_level": 30, "coins": 90, "lives": 2, "streak": 3,
		"fragments_rat": 4, "restored": ["rat"], "chest_waiting": true})
	if s == null:
		return
	assert_false(FileAccess.file_exists(_file + ".tmp"), "no temporary copy lying around")
	_write_raw("")
	var s2: Variant = reopen()
	if s2 == null:
		return
	_assert_new_player(s2)
	_write_raw("{\"schema_version\": 1, \"coins\": ")
	var s3: Variant = reopen()
	if s3 == null:
		return
	_assert_new_player(s3)
