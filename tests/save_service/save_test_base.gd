# Base class for the SaveService tests: loads SaveService by path (a missing class or method FAILS the test
# with a clear message), gives a fake clock, a temp save file and short helpers. Contract: tests/API_CONTRACT.md
# section 12. Check: run the GUT suite; tests/save_service/ shows the results.
extends "res://tests/helpers/goal_test_base.gd"

const SAVE_SCRIPT: String = "res://src/game/save_service.gd"
const T0: int = 1700000000   # "T" in the spec's timelines (unix seconds)

# The GDD's prices and unlock levels, written once here (spec section K: "tests read them from one place").
const START_COINS: int = 500
const MAX_LIVES: int = 5
const BUY_LIVES_PRICE: int = 150
const FRAGMENT_LEVELS: Array = [26, 30, 33, 35, 38, 40, 45, 50]
const BEAT_LEVELS: Array = [1, 4, 15, 17, 20, 25, 30, 35, 40, 45, 50]
# Hero boosters (IR-82, OQ-146): unlock level (= the tutorial level, which holds the one free use) and price.
const HERO: Dictionary = {
	"hoof_tap": {"level": 11, "price": 100},
	"tail_slam": {"level": 23, "price": 200},
	"peach_toss": {"level": 29, "price": 150},
	"feather_fan": {"level": 36, "price": 100},
}
# Pre-level items (IR-83, owner decision OQ-135): three separate items, 150 coins each unless owned, none free.
const PRE_PRICE: int = 150
const PRE_ITEMS: Array = ["rocket", "crane", "firecracker"]
const REQUIRED_METHODS: Array = [
	"next_level", "can_start", "start_attempt", "sync_attempt", "end_attempt", "coins", "lives",
	"unlimited_lives_active", "buy_all_lives", "retry_choices", "streak", "chest_waiting", "fragments",
	"restored", "hero_unlocked", "use_hero_booster", "pre_boosters_unlocked",
	"attempt_log", "life_log", "should_play_story_beat", "mark_story_beat_seen",
	"seen_story_beats", "debug_set",
]


class FakeClock:
	extends RefCounted
	var now: int = 0

	func read() -> int:
		return now


var clock: FakeClock
var _file: String = ""


func before_each() -> void:
	clock = FakeClock.new()
	clock.now = T0
	_file = "user://zf_test_save_%d.json" % Time.get_ticks_usec()


func after_each() -> void:
	for f in [_file, _file + ".tmp", _file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


## Sets the fake clock to T + minutes.
func at(minutes: int) -> void:
	clock.now = T0 + minutes * 60


## Opens the save file (new if it does not exist). Calling it again = "the game was closed and opened":
## a brand-new SaveService reads the same file. Null (and a failed test) if the class or a method is missing.
func open_save() -> Variant:
	if not ResourceLoader.exists(SAVE_SCRIPT):
		fail_test("SaveService missing: " + SAVE_SCRIPT + " (API_CONTRACT.md section 12)")
		return null
	var script: GDScript = load(SAVE_SCRIPT)
	var s: Variant = script.new(_file, Callable(clock, "read"))
	if s == null:
		fail_test("SaveService.new(path, clock) returned null")
		return null
	for m in REQUIRED_METHODS:
		if not s.has_method(m):
			fail_test("SaveService.%s() is missing (API_CONTRACT.md section 12)" % m)
			return null
	return s


func reopen() -> Variant:
	return open_save()


## A save in a chosen state (see SaveService.debug_set in API_CONTRACT.md 12.8).
func save_with(values: Dictionary) -> Variant:
	var s: Variant = open_save()
	if s == null:
		return null
	s.debug_set(values)
	return s


## Starts an attempt. Returns {"tracker": GoalTracker, "result": Dictionary}.
func start(s: Variant, level: int, pre: Array = []) -> Dictionary:
	var t: Variant = loose_tracker([obstacle_goal("OB02", 5)], level)
	var r: Variant = s.start_attempt(level, t, pre)
	return {"tracker": t, "result": r}


## A save state with level 16+ boosters unlocked and an owned count per pre-level item (0 in the MVP).
func pre_state(next_level: int, coins: int, owned_rocket: int = 0, owned_crane: int = 0, owned_firecracker: int = 0) -> Dictionary:
	return {"next_level": next_level, "coins": coins, "pre_unlocked": true,
		"pre_owned": {"rocket": owned_rocket, "crane": owned_crane, "firecracker": owned_firecracker}}


## The save's owned count for one pre-level item. SaveService.pre_owned(item) is NEW API (API_CONTRACT.md 12.7);
## a missing method fails the test with a clear message (kept out of REQUIRED_METHODS so one missing method
## does not fail every save test).
func owned(s: Variant, item: String) -> int:
	if not s.has_method("pre_owned"):
		fail_test("SaveService.pre_owned(item) is missing (API_CONTRACT.md 12.7)")
		return -1
	return int(s.call("pre_owned", item))


## True while the booster's one free use is available in the attempt in progress (IR-82, OQ-146).
## SaveService.hero_free_available(booster) is NEW API (API_CONTRACT.md 12.6); a missing method fails the test.
func free_avail(s: Variant, booster: String) -> bool:
	if not s.has_method("hero_free_available"):
		fail_test("SaveService.hero_free_available(booster) is missing (API_CONTRACT.md 12.6)")
		return false
	return bool(s.call("hero_free_available", booster))


func refusal_reason(d: Dictionary) -> String:
	if d.result is Dictionary:
		return String((d.result as Dictionary).get("reason", ""))
	return ""


func started(d: Dictionary) -> bool:
	return d.result is Dictionary and bool((d.result as Dictionary).get("ok", false))


func pre_specials_of(d: Dictionary) -> Array:
	if not (d.result is Dictionary):
		return []
	return (d.result as Dictionary).get("pre_specials", [])


## Starts and wins a level (rockets = finale Rockets left).
func win(s: Variant, level: int, rockets: int = 0) -> void:
	var d: Dictionary = start(s, level)
	assert_true(started(d), "level %d can be started" % level)
	s.end_attempt("win", rockets)


## Starts a level and ends it as a fail (offer declined).
func lose(s: Variant, level: int) -> void:
	var d: Dictionary = start(s, level)
	assert_true(started(d), "level %d can be started" % level)
	s.end_attempt("fail")


## Starts a level and quits it.
func quit_level(s: Variant, level: int) -> void:
	var d: Dictionary = start(s, level)
	assert_true(started(d), "level %d can be started" % level)
	s.end_attempt("quit")


## Wins every level in order until `target` is the next level.
func play_to(s: Variant, target: int) -> void:
	while int(s.next_level()) < target:
		win(s, int(s.next_level()))


## Moves run out on the tracker's board (the offer becomes pending).
func run_out(t: Variant, board: BoardModel) -> void:
	board.moves = 0
	t.moves_ran_out(board)


func read_file_json() -> Variant:
	if not FileAccess.file_exists(_file):
		fail_test("the save file was not written: " + _file)
		return null
	var f: FileAccess = FileAccess.open(_file, FileAccess.READ)
	return JSON.parse_string(f.get_as_text())


## buy_all_lives() returns a Dictionary with "ok" (API_CONTRACT.md 12.3).
func _bought(r: Variant) -> bool:
	return r is Dictionary and bool((r as Dictionary).get("ok", false))
