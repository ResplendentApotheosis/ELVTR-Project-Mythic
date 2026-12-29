# Base class for the story-flow tests (IR-234 to IR-239): a throwaway save (never user://greybox_save.json), a fake
# clock and short helpers around the placeholder StoryFlow (tests/API_CONTRACT.md section 54). Check: run the GUT suite.
extends GutTest

const FLOW_SCRIPT: String = "res://src/game/story_flow.gd"

class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var clock: FakeClock
var file: String = ""
var save: SaveService
var flow: Variant = null


func before_each() -> void:
	clock = FakeClock.new()
	file = "user://zf_storyflow_%d.json" % Time.get_ticks_usec()
	save = SaveService.new(file, Callable(clock, "read"))
	flow = null


func after_each() -> void:
	for f in [file, file + ".tmp", file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


## A save at `next_level` with these beats already seen, then a StoryFlow on it. Null (and a failed test) when StoryFlow is missing.
func flow_at(next_level: int, seen: Array = [], extra: Dictionary = {}) -> Variant:
	var values: Dictionary = {"next_level": next_level, "lives": 5, "coins": 500, "seen_beats": seen}
	values.merge(extra, true)
	save.debug_set(values)
	return make_flow(save)


func make_flow(for_save: SaveService) -> Variant:
	if not ResourceLoader.exists(FLOW_SCRIPT):
		fail_test("StoryFlow missing: " + FLOW_SCRIPT + " (tests/API_CONTRACT.md section 54)")
		return null
	flow = (load(FLOW_SCRIPT) as GDScript).new(for_save)
	return flow


## "The game was closed and opened": a brand-new SaveService on the same file and a new StoryFlow on it.
func kill_and_reopen() -> Variant:
	save = SaveService.new(file, Callable(clock, "read"))
	return make_flow(save)


## Taps the open scene to its end (capped). Returns the number of taps.
func tap_through(f: Variant) -> int:
	var n: int = 0
	while f.scene() != null and n < 60:
		f.tap()
		n += 1
	return n


## Presses Play and gets onto the board of the save's next level: confirms the booster choice and taps through any scene.
func enter_board(f: Variant) -> void:
	assert_true(f.press_play(), "Play is accepted")
	if f.booster_choice_open():
		assert_true(f.confirm_booster_choice())
	tap_through(f)


func has_event_prefix(events: Array, prefix: String) -> bool:
	for e in events:
		if String(e).begins_with(prefix):
			return true
	return false


func is_seen(level: int) -> bool:
	return (save.seen_story_beats() as Array).has(level)


## The beat number of the open scene, or -1 when none is open (so a missing scene fails an assert instead of a script error).
func scene_level(f: Variant) -> int:
	return f.scene().level() if f.scene() != null else -1


## The page index of the open scene, or -1 when none is open.
func scene_index(f: Variant) -> int:
	return f.scene().current_index() if f.scene() != null else -1


## IR-320 / IR-321 (29 Dec 2026): a win shows the popup and NO scene; the due scenes start only when "Next level" is pressed. Wins then presses; returns the press's result.
func win_then_next(f: Variant) -> bool:
	f.win()
	return f.press_next_level()
