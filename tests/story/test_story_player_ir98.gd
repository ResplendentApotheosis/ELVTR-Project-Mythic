# GUT tests for IR-98: one data file per story beat, GDD text as placeholder, Skip or tap to continue. Pure logic.
# Written BEFORE the code (API: tests/API_CONTRACT.md section 21): src/story/story_player.gd, data/story/beat_NNN.json.
extends GutTest

const REQUIRED: Array[int] = [1, 7, 15, 17, 20, 25, 30, 35, 40, 45, 50]
const SCRIPT: String = "res://src/story/story_player.gd"

class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _file: String = ""
var _clock: FakeClock
var _save: SaveService


func before_each() -> void:
	_clock = FakeClock.new()
	_file = "user://zf_story_save_%d.json" % Time.get_ticks_usec()
	_save = SaveService.new(_file, Callable(_clock, "read"))


func after_each() -> void:
	for f in [_file, _file + ".tmp", _file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _sp() -> Variant:
	var sc: Variant = load(SCRIPT) if ResourceLoader.exists(SCRIPT) else null
	assert_not_null(sc, "StoryPlayer missing: " + SCRIPT)
	return sc


func _beat(level: int) -> Dictionary:
	var path: String = "res://data/story/beat_%03d.json" % level
	assert_true(FileAccess.file_exists(path), path + " exists")
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert_true(v is Dictionary, path + " parses as an object")
	return v if v is Dictionary else {}


func _texts(d: Dictionary) -> Array:
	var out: Array = []
	for p in d.get("panels", []):
		out.append(String(p.get("text", "")) if p is Dictionary else "")
	return out


func test_IR98_every_beat_level_has_a_file_with_nonempty_panels() -> void:
	for lv in REQUIRED:
		var d: Dictionary = _beat(lv)
		assert_eq(int(d.get("level", -1)), lv, "level number in beat_%03d" % lv)
		assert_eq(String(d.get("delivered_as", "")), "comic" if lv == 1 else "scene", "delivered_as of %d" % lv)
		var texts: Array = _texts(d)
		assert_gte(texts.size(), 1, "at least one panel in %d" % lv)
		for t in texts:
			assert_ne(String(t).strip_edges(), "", "no empty panel in %d" % lv)


func test_IR98_beat_1_is_a_comic_of_four_panels_from_the_gdd_lines() -> void:
	var d: Dictionary = _beat(1)
	assert_eq(d.get("delivered_as", ""), "comic")
	var t: Array = _texts(d)
	assert_eq(t.size(), 4)
	if t.size() == 4:
		assert_string_contains(t[0], "Our forest is fading!")
		assert_string_contains(t[3], "The Jade Temple is upriver. We go now!")


func test_IR98_delivery_kinds_of_25_15_20_17() -> void:
	var d25: Dictionary = _beat(25)
	# Owner decision 20 Dec 2026: level 25 is a 16-panel story scene (12 until the 26 Dec 2026 playtest), not a poster (timing rules unchanged).
	assert_eq(d25.get("delivered_as", ""), "scene")
	assert_eq(_texts(d25).size(), 16)
	assert_eq(_beat(15).get("delivered_as", ""), "scene")
	assert_eq(_beat(20).get("delivered_as", ""), "scene")
	assert_eq(_beat(17).get("delivered_as", ""), "scene")


func test_IR98_no_file_for_non_beat_levels_and_every_file_names_a_beat_level() -> void:
	assert_true(FileAccess.file_exists("res://data/story/beat_016.json"))
	assert_false(FileAccess.file_exists("res://data/story/beat_018.json"))
	var dir: DirAccess = DirAccess.open("res://data/story")
	assert_not_null(dir, "data/story exists")
	if dir == null:
		return
	for name in dir.get_files():
		if not name.begins_with("beat_") or not name.ends_with(".json") or name == "beat_004.json":   # kept on disk, never played (OQ-303)
			continue
		var lv: int = int(name.substr(5, 3))
		assert_eq(name, "beat_%03d.json" % lv, "3-digit name")
		assert_true(MetaRules.STORY_BEAT_LEVELS.has(lv), name + " is a beat level")
		assert_eq(int(_beat(lv).get("level", -1)), lv)


func test_IR98_story_player_loads_a_beat_and_reports_its_panels() -> void:
	var sc: Variant = _sp()
	if sc == null:
		return
	var p: Variant = sc.new(15, _save)
	assert_true(p.is_loaded())
	assert_eq(p.level(), 15)
	assert_eq(p.delivered_as(), "scene")
	assert_gte(p.panel_count(), 1)
	assert_ne(p.current_text().strip_edges(), "")
	assert_true(p.is_open())
	var q: Variant = sc.new(1, _save)
	assert_eq(q.panel_count(), 4)
	assert_eq(q.current_index(), 0)


func test_IR98_level_15_skip_closes_and_marks_seen() -> void:
	var sc: Variant = _sp()
	if sc == null:
		return
	var p: Variant = sc.new(15, _save)
	assert_true(_save.should_play_story_beat(15))
	p.skip()
	assert_false(p.is_open())
	assert_false(_save.should_play_story_beat(15))
	assert_true(_save.seen_story_beats().has(15))


func test_IR98_level_1_three_taps_show_panels_2_3_4_the_fourth_closes_and_marks_seen() -> void:
	var sc: Variant = _sp()
	if sc == null:
		return
	var p: Variant = sc.new(1, _save)
	var first: String = p.current_text()
	var seen_texts: Array = [first]
	for i in range(3):
		p.tap()
		assert_true(p.is_open(), "still open after tap %d" % (i + 1))
		assert_eq(p.current_index(), i + 1)
		seen_texts.append(p.current_text())
	assert_eq(seen_texts.size(), 4)
	assert_eq(seen_texts.duplicate().size(), 4)
	assert_ne(seen_texts[0], seen_texts[1])
	assert_true(_save.should_play_story_beat(1), "not marked before the last panel is done")
	p.tap()
	assert_false(p.is_open())
	assert_true(_save.seen_story_beats().has(1))


func test_IR98_level_1_skip_on_panel_2_closes_at_once_and_marks_seen() -> void:
	var sc: Variant = _sp()
	if sc == null:
		return
	var p: Variant = sc.new(1, _save)
	p.tap()
	assert_eq(p.current_index(), 1)
	p.skip()
	assert_false(p.is_open())
	assert_true(_save.seen_story_beats().has(1))


func test_IR98_marking_survives_close_and_reopen() -> void:
	var sc: Variant = _sp()
	if sc == null:
		return
	sc.new(20, _save).skip()
	var again: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	assert_true(again.seen_story_beats().has(20))


func test_IR98_load_of_a_level_without_a_file_is_not_loaded() -> void:
	var sc: Variant = _sp()
	if sc == null:
		return
	var p: Variant = sc.new(18, _save)
	assert_false(p.is_loaded())
	assert_false(p.is_open())
	assert_eq(_save.seen_story_beats(), [], "nothing marked")
