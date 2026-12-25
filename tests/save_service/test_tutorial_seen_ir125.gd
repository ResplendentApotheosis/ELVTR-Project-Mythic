# GUT tests for IR-125 (the save keeps `tutorial_seen`, the prompts already shown; older saves are migrated).
# NEW API (tests/API_CONTRACT.md section 39.5): SaveService.is_tutorial_seen(id: String) -> bool, mark_tutorial_seen(id: String) (written at once,
# never twice), tutorial_seen_ids() -> Array (a copy); file key "tutorial_seen" (Array of String); schema_version one higher than IR-120's;
# debug_set key "tutorial_seen": Array; debug_reset() empties it. Check: run the GUT suite on res://tests/save_service.
extends "res://tests/save_service/save_test_base.gd"

const TA := preload("res://tests/helpers/tutorial_api.gd")


func _need(s: Object, fn: String) -> bool:
	if not s.has_method(fn):
		fail_test("missing API: SaveService.%s() (API_CONTRACT.md section 39.5)" % fn)
		return false
	return true


func _seen(s: Object, id: String) -> bool:
	return bool(s.call("is_tutorial_seen", id)) if _need(s, "is_tutorial_seen") else false


func _ids(s: Object) -> Array:
	return (s.call("tutorial_seen_ids") as Array) if _need(s, "tutorial_seen_ids") else []


## All the ids of the IR-124 table for levels below `next_level`.
func _ids_below(next_level: int) -> Array:
	var out: Array = []
	for lv in TA.MOMENTS:
		if int(lv) < next_level:
			for m in TA.MOMENTS[lv]:
				out.append("%s.%s" % [lv, m])
	return out


func test_IR125_new_save_starts_empty_marks_write_at_once_and_read_back_without_duplicates() -> void:
	var s: Variant = open_save()
	if s == null or not _need(s, "mark_tutorial_seen"):
		return
	assert_eq(_ids(s), [], "a new save")
	assert_false(_seen(s, "1.start"))
	s.call("mark_tutorial_seen", "1.start")
	var raw: Variant = read_file_json()
	if raw is Dictionary:
		assert_eq((raw as Dictionary).get("tutorial_seen"), ["1.start"], "the file holds it at once")
	var again: Variant = reopen()
	assert_true(_seen(again, "1.start"), "read back by a new SaveService")
	again.call("mark_tutorial_seen", "1.start")
	assert_eq(_ids(again), ["1.start"], "showing it again adds nothing")


func test_IR125_the_schema_version_is_one_higher_than_the_ir120_one() -> void:
	var v: int = write_pre_ir125_save(12)
	if v < 0:
		return
	var s: Variant = reopen()
	if s == null:
		return
	var raw: Variant = read_file_json()
	if raw is Dictionary:
		assert_eq(int((raw as Dictionary).get("schema_version", -1)), v)
	assert_gte(v, 3, "IR-120 made it 2, IR-125 makes it 3 or more")


func test_IR125_old_save_with_next_level_12_gets_every_id_of_levels_1_to_11_and_the_home_mark() -> void:
	if write_pre_ir125_save(12) < 0:
		return
	var s: Variant = reopen()
	if s == null:
		return
	for id in _ids_below(12):
		assert_true(_seen(s, id), id)
	assert_true(_seen(s, "11.after_first_tap"))
	assert_true(_seen(s, "4.after_gourd_open"))
	assert_true(_seen(s, "home.first_visit"))
	for id in ["13.start", "16.start", "17.start", "22.start", "12.start"]:
		assert_false(_seen(s, id), id + " is not yet reached")
	assert_eq(_ids(s).size(), _ids_below(12).size() + 1, "nothing else")


func test_IR125_loading_a_migrated_save_again_changes_nothing() -> void:
	if write_pre_ir125_save(12) < 0:
		return
	var s: Variant = reopen()
	if s == null:
		return
	var first: String = JSON.stringify(read_file_json())
	var s2: Variant = reopen()
	assert_eq(JSON.stringify(read_file_json()), first, "not migrated twice")
	assert_eq(_ids(s2), _ids(s))


func test_IR125_old_save_with_next_level_1_has_an_empty_list_so_the_home_hint_still_shows() -> void:
	if write_pre_ir125_save(1) < 0:
		return
	var s: Variant = reopen()
	if s == null:
		return
	assert_eq(_ids(s), [])
	assert_false(_seen(s, "home.first_visit"))


func test_IR125_cancelled_attempt_takes_back_the_id_marked_at_that_start() -> void:
	var s: Variant = save_with({"next_level": 7, "coins": 500})
	if s == null or not _need(s, "mark_tutorial_seen"):
		return
	assert_true(started(start(s, 7)))
	s.call("mark_tutorial_seen", "7.start")
	assert_true(_seen(s, "7.start"))
	s.cancel_attempt()
	assert_false(_seen(s, "7.start"), "IR-88: the mark is put back like a beat")
	var s2: Variant = reopen()
	assert_false(_seen(s2, "7.start"), "and it stays undone after closing the app")


func test_IR125_reset_progress_empties_the_list() -> void:
	var s: Variant = save_with({"next_level": 12, "tutorial_seen": ["1.start", "home.first_visit"]})
	if s == null:
		return
	assert_true(_seen(s, "1.start"), "debug_set can set the list")
	s.debug_reset()
	assert_eq(_ids(s), [])


func test_IR125_ids_the_game_never_writes_are_ignored_on_load() -> void:
	var s: Variant = save_with({"next_level": 12, "tutorial_seen": ["1.start", "99.nonsense", "banana"]})
	if s == null:
		return
	var s2: Variant = reopen()
	assert_true(_seen(s2, "1.start"))
	assert_false(_seen(s2, "99.nonsense"), "not in the table: ignored")
	assert_false(_seen(s2, "banana"))


func test_IR125_a_corrupt_save_still_starts_a_new_player() -> void:
	var f: FileAccess = FileAccess.open(_file, FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	var s: Variant = open_save()
	if s == null:
		return
	assert_eq(_ids(s), [])
