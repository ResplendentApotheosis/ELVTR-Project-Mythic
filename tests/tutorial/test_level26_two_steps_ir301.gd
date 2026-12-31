# GUT tests for IR-301 (28 Dec 2026): the level 26 tutorial is two Monkey steps. Step 1 `26.start` (the loose fragment), step 2 `26.after_first_collect`
# (after the fragment goal is collected). The id of step 2 is the engineer's default (OQ-369 (d)); the texts are the rule's, character for character.
# No new API beyond data/tutorial/prompts.json and TutorialPrompts.MOMENTS["26"] = ["start", "after_first_collect"] (tests/API_CONTRACT_b.md A4).
# Check: run this file with -gselect=test_level26_two_steps_ir301.
extends GutTest

const TA := preload("res://tests/helpers/tutorial_api.gd")
const STEP1: String = "This glowing fragment is a piece of the Rat's soul. It is trapped inside a pangolin cocoon. Match next to the cocoon to break it free."
const STEP2: String = "One piece of the Rat's soul is safe! Gather them all and a guardian can wake."
const PRONOUNS: Array[String] = ["he", "she", "his", "her", "him"]

class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _clock: FakeClock
var _file: String = ""
var _save: SaveService


func before_each() -> void:
	_clock = FakeClock.new()
	_file = "user://zf_ir301_%d.json" % Time.get_ticks_usec()
	_save = SaveService.new(_file, Callable(_clock, "read"))


func after_each() -> void:
	for f in [_file, _file + ".tmp", _file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _block() -> Dictionary:
	return ((TA.shipped().get("levels", {}) as Dictionary).get("26", {})) as Dictionary


func test_IR301_1_level_26_holds_exactly_two_monkey_entries_with_the_exact_texts() -> void:
	var b: Dictionary = _block()
	assert_eq(b.size(), 2, "level 26 has exactly two prompts (got %s)" % [b.keys()])
	var texts: Array = []
	for k in b:
		var e: Dictionary = b[k]
		assert_eq(String(e.get("speaker", "")), "Monkey", "%s: speaker Monkey" % k)
		assert_lte(String(e.get("text", "")).length(), 140, "%s: at most 140 characters" % k)
		texts.append(String(e.get("text", "")))
	assert_true(texts.has(STEP1), "step 1 text equals the rule's string")
	assert_true(texts.has(STEP2), "step 2 text equals the rule's string")
	assert_eq(String((b.get("start", {}) as Dictionary).get("text", "")), STEP1, "step 1 is `start`")
	assert_eq(String((b.get("after_first_collect", {}) as Dictionary).get("text", "")), STEP2, "step 2 is `after_first_collect` (OQ-369 (d) default)")


func test_IR301_2_cocoon_only_in_start_no_sealed_and_no_pronoun_for_the_rat() -> void:
	for k in _block():
		var text: String = String((_block()[k] as Dictionary).get("text", "")).to_lower()
		assert_eq(text.contains("cocoon"), k == "start", "%s: IR-377: cocoon only in 26.start" % k)
		assert_false(text.contains("sealed"), "%s: no 'sealed'" % k)
		var words: PackedStringArray = text.replace(".", " ").replace(",", " ").replace("!", " ").split(" ", false)
		for w in PRONOUNS:
			assert_false(words.has(w), "%s: no pronoun '%s' (always 'the Rat')" % [k, w])


func _session() -> LevelSession:
	_save.debug_set({"next_level": 26, "coins": 500, "lives": 5, "seen_beats": range(1, 51), "tutorial_seen": [],
		"hero_unlocked": ["hoof_tap", "tail_slam", "peach_toss"], "booster_uses": {"hoof_tap": 2, "tail_slam": 2, "peach_toss": 2},
		"booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss"]})
	var s: LevelSession = LevelSession.new(LevelLoader.level_path(26), _save)
	assert_true(s.start({"seed": 7}), s.last_error)
	return s


func _fragment_goal_index(s: LevelSession) -> int:
	var rows: Array = s.goal_rows()
	for i in range(rows.size()):
		if bool((rows[i] as Dictionary).get("fragment", false)):
			return i
	return -1


func test_IR301_3_step_1_shows_at_the_start_step_2_only_after_the_fragment_is_collected_and_a_retry_shows_neither() -> void:
	var s: LevelSession = _session()
	var due: Dictionary = s.show_tutorial_prompt()
	assert_eq(String(due.get("id", "")), "26.start", "step 1 shows at the start")
	assert_eq(String(due.get("text", "")), STEP1)
	s.dismiss_tutorial_prompt()
	assert_eq(String(s.tutorial_prompt_due().get("id", "")), "", "step 2 is not due while the fragment is not collected")
	# the player's first swap is free (IR-195 (5)): a legal swap is accepted
	var hint: Dictionary = HintFinder.find(s.board(), s.attempt.level)
	assert_eq(hint.kind, "swap", "the board has a legal swap")
	var cells: Array = hint.cells
	if cells.size() == 2:
		assert_gt(s.swap(cells[0], cells[1]).size(), 0, "the first swap is accepted, nothing forces another move")
		assert_ne(String(s.tutorial_prompt_due().get("id", "")), "26.after_first_collect", "one swap that does not collect the fragment does not show step 2")
	# the fragment is collected: poke the tracker as the tests of IR-258 do
	var index: int = _fragment_goal_index(s)
	assert_gte(index, 0, "level 26 has a fragment goal")
	var done: Array = s.attempt.tracker.get("_done")
	done[index] = int(s.attempt.tracker.goal_units_total(index))
	var after: Dictionary = s.tutorial_prompt_due()
	assert_eq(String(after.get("id", "")), "26.after_first_collect", "step 2 is due once the fragment goal is done")
	assert_eq(String(after.get("text", "")), STEP2)
	assert_eq(String(after.get("speaker", "")), "Monkey")
	assert_eq(String(s.show_tutorial_prompt().get("id", "")), "26.after_first_collect")
	s.dismiss_tutorial_prompt()
	assert_eq(String(s.tutorial_prompt_due().get("id", "")), "", "step 2 shows once")
	assert_true(_save.is_tutorial_seen("26.start") and _save.is_tutorial_seen("26.after_first_collect"), "both marked seen")
	var again: LevelSession = LevelSession.new(LevelLoader.level_path(26), _save)
	_save.end_attempt("fail")
	assert_true(again.start({"seed": 9}), again.last_error)
	if again.attempt != null:
		assert_eq(String(again.tutorial_prompt_due().get("id", "")), "", "a retry shows neither step again")
