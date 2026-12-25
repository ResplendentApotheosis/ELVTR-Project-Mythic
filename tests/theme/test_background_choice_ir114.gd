# GUT tests for IR-114 (level background: the world's decayed picture at 30% until its last level is won, then restored) and the
# IR-107 thumbnail change (restored only when the area is complete).
# New API (tests/API_CONTRACT.md, section "IR-108 to IR-115"): class BackgroundChoice, src/theme/background_choice.gd, static:
# STRENGTH = 0.3; world_of(level) -> int; world_restored(world, next_level) -> bool; for_level(level, next_level) -> Dictionary
# {"key": "BG_01_10_decayed", "strength": 0.3}; thumbnail_key(area, next_level) -> String. HomeScreen.areas()[k].thumbnail_key
# must agree with thumbnail_key. Keys use the existing CharacterArt names (BG_01_10_decayed / BG_01_10_restored).
# Check: run the GUT suite on res://tests/theme.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const PATH: String = "res://src/theme/background_choice.gd"
const RANGES: Array = ["01_10", "11_20", "21_30", "31_40", "41_50"]


class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _clock: FakeClock
var _file: String = ""


func before_each() -> void:
	_clock = FakeClock.new()
	_file = "user://zf_bg_%d.json" % Time.get_ticks_usec()


func after_each() -> void:
	for f in [_file, _file + ".tmp", _file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _level(level: int, next_level: int) -> Dictionary:
	var r: Variant = NA.call_static(self, PATH, "for_level", [level, next_level])
	return r if r is Dictionary else {}


func _thumb(area: int, next_level: int) -> String:
	var r: Variant = NA.call_static(self, PATH, "thumbnail_key", [area, next_level])
	return String(r) if r != null else "<missing>"


func test_IR114_level_1_and_level_10_use_the_decayed_picture_at_30_percent() -> void:
	for pair in [[1, 1], [10, 10]]:
		var r: Dictionary = _level(pair[0], pair[1])
		if r.is_empty():
			return
		assert_eq(String(r.key), "BG_01_10_decayed", "level %d" % pair[0])
		assert_almost_eq(float(r.strength), 0.3, 0.0001)


func test_IR114_level_11_after_world_1_is_won_uses_world_2_decayed() -> void:
	var r: Dictionary = _level(11, 11)
	if r.is_empty():
		return
	assert_eq(String(r.key), "BG_11_20_decayed", "never world 1's restored picture")
	assert_almost_eq(float(r.strength), 0.3, 0.0001)


func test_IR114_every_world_starts_decayed() -> void:
	for w in range(1, 6):
		var first: int = 10 * (w - 1) + 1
		var r: Dictionary = _level(first, first)
		if r.is_empty():
			return
		assert_eq(String(r.key), "BG_%s_decayed" % RANGES[w - 1], "level %d" % first)
		var last: Dictionary = _level(10 * w, 10 * w)
		assert_eq(String(last.key), "BG_%s_decayed" % RANGES[w - 1], "level %d, the world's last, is still decayed" % (10 * w))


func test_IR114_world_of_and_world_restored() -> void:
	for pair in [[1, 1], [10, 1], [11, 2], [20, 2], [21, 3], [50, 5]]:
		assert_eq(NA.call_static(self, PATH, "world_of", [pair[0]]), pair[1], "world of level %d" % pair[0])
	assert_false(NA.call_static(self, PATH, "world_restored", [1, 10]), "level 10 not won yet (next = 10)")
	assert_true(NA.call_static(self, PATH, "world_restored", [1, 11]), "level 10 won (next = 11)")
	assert_false(NA.call_static(self, PATH, "world_restored", [2, 11]))
	assert_true(NA.call_static(self, PATH, "world_restored", [5, 51]), "level 50 won")


func test_IR114_thumbnails_after_levels_1_to_9_10_and_14_won() -> void:
	assert_eq(_thumb(1, 10), "BG_01_10_decayed", "levels 1-9 won")
	assert_eq(_thumb(2, 10), "", "area 2 not visited")
	assert_eq(_thumb(1, 11), "BG_01_10_restored", "levels 1-10 won")
	assert_eq(_thumb(2, 11), "BG_11_20_decayed", "area 2 visited, 0 / 10")
	assert_eq(_thumb(3, 11), "")
	assert_eq(_thumb(1, 15), "BG_01_10_restored", "levels 1-14 won")
	assert_eq(_thumb(2, 15), "BG_11_20_decayed", "area 2 at 4 / 10")
	for k in [3, 4, 5]:
		assert_eq(_thumb(k, 15), "", "area %d" % k)


func test_IR114_level_50_won_restores_all_five_thumbnails() -> void:
	for k in range(1, 6):
		assert_eq(_thumb(k, 51), "BG_%s_restored" % RANGES[k - 1], "area %d" % k)


func test_IR114_new_player_shows_only_area_1_decayed() -> void:
	assert_eq(_thumb(1, 1), "BG_01_10_decayed")
	for k in range(2, 6):
		assert_eq(_thumb(k, 1), "")


func test_IR114_failed_or_quit_level_20_keeps_world_2_decayed() -> void:
	# A failed or quit level never moves next_level (IR-79), so next stays 20.
	var r: Dictionary = _level(20, 20)
	if not r.is_empty():
		assert_eq(String(r.key), "BG_11_20_decayed")
	assert_eq(_thumb(2, 20), "BG_11_20_decayed")


func test_IR114_home_screen_areas_use_the_same_thumbnails() -> void:
	for next_level in [1, 10, 11, 15, 24, 51]:
		var s: SaveService = SaveService.new(_file + str(next_level), Callable(_clock, "read"))
		s.debug_set({"next_level": next_level})
		var areas: Array = HomeScreen.areas(s)
		for k in range(1, 6):
			assert_eq(String(areas[k - 1].thumbnail_key), _thumb(k, next_level), "next level %d, area %d" % [next_level, k])
		for f in [_file + str(next_level), _file + str(next_level) + ".tmp", _file + str(next_level) + ".bak"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func test_IR114_the_pictures_exist() -> void:
	for r in RANGES:
		assert_true(CharacterArt.texture("BG_%s_decayed" % r) != null, r + " decayed")
		assert_true(CharacterArt.texture("BG_%s_restored" % r) != null, r + " restored")
