# GUT tests for IR-107 "Progress and areas" (OQ-210 (h)): levels won, soul fragments, guardians restored and the five
# 10-level areas on the home screen. Written BEFORE the code. Pure logic, read-only. API expected (static, in
# src/game/home_screen.gd, class HomeScreen; each takes a SaveService and writes nothing):
#   HomeScreen.levels_won(save) -> int                  W, 0..50 (n-1 for next level n; 50 once level 50 is won)
#   HomeScreen.fragments(save) -> int                   F of 8
#   HomeScreen.guardians_restored(save) -> Array        e.g. ["rat"] or []
#   HomeScreen.areas(save) -> Array[Dictionary]         five entries, k = 1..5:
#       {"index": k, "name": "Levels 1-10", "visited": bool, "current": bool, "complete": bool, "won": int (0 when not
#        visited), "thumbnail_key": "BG_01_10_restored" ... (visited) or "" (not visited)}
# Check: run the GUT suite; tests/game/test_home_progress_ir107.gd.
extends GutTest

const HOME: String = "res://src/game/home_screen.gd"
const T0: int = 1700000000
const FRAGMENT_LEVELS: Array = [26, 30, 33, 35, 38, 40, 45, 50]
const NAMES: Array = ["Levels 1-10", "Levels 11-20", "Levels 21-30", "Levels 31-40", "Levels 41-50"]
# CHANGED 21 Dec 2026 (IR-114, owner decision): decayed picture while the area is not complete, restored when complete.
const THUMB_RANGES: Array = ["01_10", "11_20", "21_30", "31_40", "41_50"]

class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _clock: FakeClock
var _file: String = ""


func before_each() -> void:
	_clock = FakeClock.new()
	_file = "user://zf_home_prog_%d.json" % Time.get_ticks_usec()


func after_each() -> void:
	for f in [_file, _file + ".tmp", _file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _hs() -> Variant:
	var s: Variant = load(HOME)
	if s == null:
		fail_test("src/game/home_screen.gd (HomeScreen) does not exist yet")
	return s


## A save where levels 1..n are won (n = 0..50): next level n+1, the fragments of the won fragment levels, the Rat at 50.
func _won(n: int) -> SaveService:
	var s: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	var f: int = 0
	for l in FRAGMENT_LEVELS:
		if int(l) <= n:
			f += 1
	var values: Dictionary = {"next_level": n + 1, "fragments_rat": f}
	if n >= 50:
		values["restored"] = ["rat"]
	s.debug_set(values)
	return s


func _area(hs: Variant, s: SaveService, k: int) -> Dictionary:
	var areas: Array = hs.areas(s)
	assert_eq(areas.size(), 5, "five areas")
	return areas[k - 1]


func _check_area(hs: Variant, s: SaveService, k: int, visited: bool, current: bool, complete: bool, won: int) -> void:
	var a: Dictionary = _area(hs, s, k)
	var tag: String = "area %d" % k
	assert_eq(int(a.index), k, tag)
	assert_eq(bool(a.visited), visited, tag + " visited")
	assert_eq(bool(a.current), current, tag + " current")
	assert_eq(bool(a.complete), complete, tag + " complete")
	assert_eq(int(a.won), won, tag + " won count")
	if visited:
		assert_eq(String(a.name), NAMES[k - 1], tag)
		assert_eq(String(a.thumbnail_key), "BG_%s_%s" % [THUMB_RANGES[k - 1], "restored" if complete else "decayed"], tag + " thumbnail (IR-114)")
		assert_true(CharacterArt.texture(String(a.thumbnail_key)) != null, tag + " the art exists")
	else:
		assert_eq(String(a.thumbnail_key), "", tag + " no thumbnail while locked")


# ---------------------------------------------------------------- the 9 cases

func test_IR107_progress_new_save() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	assert_eq(hs.levels_won(s), 0)
	assert_eq(hs.fragments(s), 0)
	assert_eq(hs.guardians_restored(s).size(), 0)
	_check_area(hs, s, 1, true, true, false, 0)
	for k in range(2, 6):
		_check_area(hs, s, k, false, false, false, 0)
	assert_eq(hs.coins(s), 500)
	assert_eq(hs.lives(s), 5)


func test_IR107_progress_levels_1_to_10_won_area_2_turns_visited_at_level_10() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _won(10)
	assert_eq(hs.levels_won(s), 10)
	_check_area(hs, s, 1, true, false, true, 10)
	_check_area(hs, s, 2, true, true, false, 0)
	for k in range(3, 6):
		_check_area(hs, s, k, false, false, false, 0)
	var nine: SaveService = _won(9)
	assert_eq(hs.levels_won(nine), 9)
	_check_area(hs, nine, 1, true, true, false, 9)
	_check_area(hs, nine, 2, false, false, false, 0)


func test_IR107_progress_mid_area_24_and_26_won() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _won(24)
	assert_eq(hs.levels_won(s), 24)
	_check_area(hs, s, 1, true, false, true, 10)
	_check_area(hs, s, 2, true, false, true, 10)
	_check_area(hs, s, 3, true, true, false, 4)
	_check_area(hs, s, 4, false, false, false, 0)
	_check_area(hs, s, 5, false, false, false, 0)
	assert_eq(hs.fragments(s), 0)
	var s26: SaveService = _won(26)
	assert_eq(hs.levels_won(s26), 26)
	_check_area(hs, s26, 3, true, true, false, 6)
	assert_eq(hs.fragments(s26), 1)
	assert_eq(hs.guardians_restored(s26).size(), 0, "the Rat is not restored yet")


func test_IR107_progress_45_won_fragments_7_of_8() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _won(45)
	assert_eq(hs.levels_won(s), 45)
	assert_eq(hs.fragments(s), 7)
	assert_eq(hs.guardians_restored(s).size(), 0)
	for k in range(1, 5):
		_check_area(hs, s, k, true, false, true, 10)
	_check_area(hs, s, 5, true, true, false, 5)


func test_IR107_progress_level_50_won_everything_complete_no_current_rat_restored() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	s.debug_set({"next_level": 50, "fragments_rat": 7})
	assert_true(bool(s.start_attempt(50).ok))
	s.end_attempt("win", 0)   # the real win path
	assert_eq(hs.levels_won(s), 50)
	assert_eq(hs.fragments(s), 8)
	assert_eq(hs.guardians_restored(s), ["rat"])
	for k in range(1, 6):
		_check_area(hs, s, k, true, false, true, 10)
	assert_false(bool(hs.play_target(s).allowed), "Play starts no level")


func test_IR107_progress_a_lost_quit_or_killed_level_never_counts() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _won(11)   # next level 12
	assert_true(bool(s.start_attempt(12).ok))
	s.end_attempt("fail")
	_check_area(hs, s, 2, true, true, false, 1)
	assert_eq(hs.levels_won(s), 11)
	assert_true(bool(s.start_attempt(12).ok))
	s.end_attempt("quit")
	assert_eq(hs.levels_won(s), 11)
	_check_area(hs, s, 2, true, true, false, 1)
	assert_true(bool(s.start_attempt(12).ok))
	var after_kill: SaveService = SaveService.new(_file, Callable(_clock, "read"))   # killed mid-level
	assert_eq(hs.levels_won(after_kill), 11)
	_check_area(hs, after_kill, 2, true, true, false, 1)
	assert_true(bool(after_kill.start_attempt(12).ok))
	after_kill.end_attempt("win", 0)
	assert_eq(hs.levels_won(after_kill), 12)
	_check_area(hs, after_kill, 2, true, true, false, 2)


func test_IR107_progress_fragment_level_30_fail_then_win() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _won(29)
	assert_eq(hs.fragments(s), 1)
	assert_true(bool(s.start_attempt(30).ok))
	s.end_attempt("fail")
	assert_eq(hs.fragments(s), 1, "unchanged by a fail")
	assert_true(bool(s.start_attempt(30).ok))
	s.end_attempt("win", 0)
	assert_eq(hs.fragments(s), 2)


func test_IR107_progress_counts_agree_for_every_n_0_to_50() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	for n in range(0, 51):
		var s: SaveService = _won(n)
		assert_eq(hs.levels_won(s), n, "n=%d" % n)
		var areas: Array = hs.areas(s)
		assert_eq(areas.size(), 5)
		var sum: int = 0
		var current: int = 0
		var frag: int = 0
		for l in FRAGMENT_LEVELS:
			if int(l) <= n:
				frag += 1
		assert_eq(hs.fragments(s), frag, "n=%d fragments" % n)
		for k in range(1, 6):
			var a: Dictionary = areas[k - 1]
			sum += int(a.won)
			var expect_won: int = mini(10, maxi(0, n - 10 * (k - 1)))
			var visited: bool = 10 * (k - 1) + 1 <= mini(n + 1, 50)
			assert_eq(bool(a.visited), visited, "n=%d area %d visited" % [n, k])
			assert_eq(int(a.won), expect_won if visited else 0, "n=%d area %d won" % [n, k])
			assert_eq(bool(a.complete), expect_won == 10, "n=%d area %d complete" % [n, k])
			if bool(a.current):
				current += 1
				assert_eq(k, ceili(float(n + 1) / 10.0), "n=%d current area" % n)
		assert_eq(sum, n, "n=%d: the area counts add up" % n)
		assert_eq(current, 1 if n < 50 else 0, "n=%d current areas" % n)


func test_IR107_progress_reset_returns_the_new_player_values() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	for n in [30, 50]:
		var s: SaveService = _won(n)
		s.debug_set({"fragments_rat": 2})
		s.reset_progress()
		assert_eq(hs.levels_won(s), 0)
		assert_eq(hs.fragments(s), 0)
		assert_eq(hs.guardians_restored(s).size(), 0)
		_check_area(hs, s, 1, true, true, false, 0)
		for k in range(2, 6):
			_check_area(hs, s, k, false, false, false, 0)


func test_IR107_progress_reading_the_home_screen_changes_nothing_in_the_save() -> void:
	var hs: Variant = _hs()
	if hs == null:
		return
	var s: SaveService = _won(26)
	s.debug_set({"lives": 3, "coins": 777, "streak": 2, "refill_started_at": T0 - 100})
	var before: Dictionary = SaveFile.read(_file)
	for i in 3:
		hs.levels_won(s)
		hs.fragments(s)
		hs.guardians_restored(s)
		hs.areas(s)
		hs.coins(s)
		hs.lives(s)
		hs.lives_countdown(s)
		hs.play_target(s)
	assert_eq(SaveFile.read(_file), before, "opening and leaving home writes nothing")
