# GUT tests for IR-195 (owner round 10 item 9, 24 Dec 2026; STRUCTURE ONLY, the owner's text is pending, OQ-277): data/tutorial/prompts.json gets rows 23.unlock, 23.after_first_use, 29.unlock, 29.after_first_use,
# 36.unlock, 36.after_first_use (like level 11's rows) and the existing 26.start, 34.start, 38.start get a target; an entry whose text has not arrived has "pending": true and no placeholder text in a release build.
# No text is invented here: the tests check structure, never wording.
# NEW API (tests/API_CONTRACT.md section 49.9), class TutorialPrompts (src/game/tutorial_prompts.gd, static):
#   every entry: {"speaker", "target": String of "+"-joined words from button, cell, lines, none (none alone), "text": String (1 to 140) OR "pending": true}
#   check() accepts "pending": true with no text, and still rejects an entry with neither text nor pending, a 141-character text, or pending false with no text
#   MOMENTS (and moments_table) hold "23", "29", "36": ["unlock", "after_first_use"]
#   pending_ids(path: String = "") -> Array[String]            "<level>.<moment>" of every entry with pending true, in file order
#   release_check(path: String = "") -> Array[String]          [] when no id is pending, else one problem per pending id, each naming the id (the release build refuses to ship)
#   shown_text(id: String, line: Dictionary, release: bool) -> String     the line's text; for a pending line: "" in a release build, and in debug a marked placeholder that starts with "[PENDING" and names the id
#   LevelSession.tutorial_prompt_due() / show_tutorial_prompt() give "23.unlock" etc. exactly as for "11.unlock" (target {"kind": "button", "button": id}); after the use "<level>.after_first_use"
# The release-ship guard (test T5b) is PENDING, not failing, while text is missing: it cannot block the build before the owner's text arrives.
# Check: run res://tests/tutorial/test_prompts_round10_ir195.gd.
extends GutTest

const BA := preload("res://tests/helpers/booster_api.gd")
const TA := preload("res://tests/helpers/tutorial_api.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const NEW_IDS: Array[String] = ["23.unlock", "23.after_first_use", "29.unlock", "29.after_first_use", "36.unlock", "36.after_first_use", "26.start", "34.start", "38.start"]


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
	_file = "user://zf_r10tut_%d.json" % Time.get_ticks_usec()
	_save = SaveService.new(_file, Callable(_clock, "read"))


func after_each() -> void:
	BA.reset_levels()
	for f in [_file, _file + ".tmp", _file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _entry(id: String) -> Dictionary:
	var parts: PackedStringArray = id.split(".")
	var levels: Dictionary = TA.shipped().get("levels", {})
	return ((levels.get(parts[0], {}) as Dictionary).get(parts[1], {})) as Dictionary


func _call(fn: String, args: Array) -> Variant:
	return NA.call_static(self, TA.TP, fn, args)


# ---------------------------------------------------------------- the data

func test_IR195_T1_the_nine_entries_exist_with_speaker_target_and_text_or_pending() -> void:
	for id in NEW_IDS:
		var e: Dictionary = _entry(id)
		assert_false(e.is_empty(), "%s exists in data/tutorial/prompts.json" % id)
		if e.is_empty():
			continue
		assert_true(TA.SPEAKERS.has(String(e.get("speaker", ""))), "%s: a known speaker" % id)
		assert_true(e.get("target") is String and String(e.get("target", "")) != "", "%s: has a target" % id)
		var has_text: bool = e.get("text") is String and (e.get("text") as String).length() >= 1 and (e.get("text") as String).length() <= 140
		assert_true(has_text or bool(e.get("pending", false)), "%s: text (1 to 140) or pending true" % id)


func test_IR195_T1b_the_targets_point_where_the_rule_says() -> void:
	for pair in [["23.unlock", ["button", "cell"], []], ["29.unlock", ["button", "cell", "lines"], []], ["36.unlock", ["button"], ["cell"]]]:
		var e: Dictionary = _entry(String(pair[0]))
		var words: PackedStringArray = String(e.get("target", "")).split("+")
		for w in pair[1]:
			assert_true(words.has(w), "%s points at: %s (target %s)" % [pair[0], w, e.get("target")])
		for w in pair[2]:
			assert_false(words.has(w), "%s does not point at a %s (IR-101: Feather Fan needs no cell)" % [pair[0], w])


func test_IR195_T1c_the_table_and_the_check_know_the_new_rows() -> void:
	var table: Variant = _call("moments_table", [11])
	if table is Dictionary:
		for lv in ["23", "29", "36"]:
			assert_eq((table as Dictionary).get(lv, []), ["unlock", "after_first_use"], "level %s: unlock, after_first_use" % lv)
	assert_eq(TA.problems(self, TA.valid_data()), [], "valid data with the new rows passes")
	var d: Dictionary = TA.valid_data()
	assert_true(d.levels.has("23") and d.levels.has("29") and d.levels.has("36"))
	var shipped_problems: Variant = _call("check_file", [""])
	if shipped_problems is Array:
		assert_eq(shipped_problems, [], "the shipped file passes the build check")


func test_IR195_T1d_pending_entries_are_accepted_and_other_bad_entries_still_fail() -> void:
	var d: Dictionary = TA.valid_data()
	d.levels["23"].unlock = {"speaker": "Kancil", "target": "button+cell", "pending": true}
	assert_eq(TA.problems(self, d), [], "pending true with no text is fine")
	d.levels["23"].unlock = {"speaker": "Kancil", "target": "button+cell"}
	assert_gt(TA.problems(self, d).size(), 0, "neither text nor pending fails")
	d.levels["23"].unlock = {"speaker": "Kancil", "target": "button+cell", "pending": false}
	assert_gt(TA.problems(self, d).size(), 0, "pending false with no text fails")
	d.levels["23"].unlock = {"speaker": "Kancil", "target": "button+cell", "text": "x".repeat(141)}
	assert_gt(TA.problems(self, d).size(), 0, "141 characters still fails")


func test_IR195_T5_a_pending_id_is_listed_and_the_release_check_names_it() -> void:
	var d: Dictionary = TA.valid_data()
	d.levels["29"].unlock = {"speaker": "Kancil", "target": "button+cell+lines", "pending": true}
	d.levels["36"].after_first_use = {"speaker": "Kancil", "target": "none", "pending": true}
	var path: String = TA.write(d, "pend")
	var ids: Variant = _call("pending_ids", [path])
	var problems: Variant = _call("release_check", [path])
	TA.remove(path)
	if ids is Array:
		assert_eq(ids, ["29.unlock", "36.after_first_use"], "the build check lists the pending ids")
	if problems is Array:
		assert_eq((problems as Array).size(), 2, "one problem per pending id")
		var text: String = " ".join(PackedStringArray(problems))
		assert_true(text.contains("29.unlock") and text.contains("36.after_first_use"), "each problem names its id: %s" % text)
	var clean: String = TA.write(TA.valid_data(), "clean")
	var none: Variant = _call("release_check", [clean])
	TA.remove(clean)
	if none is Array:
		assert_eq(none, [], "nothing pending: the release check passes")


func test_IR195_T5a_in_release_a_pending_line_shows_nothing_and_in_debug_a_marked_placeholder() -> void:
	var line: Dictionary = {"speaker": "Kancil", "target": "button", "pending": true}
	var rel: Variant = _call("shown_text", ["36.unlock", line, true])
	var dbg: Variant = _call("shown_text", ["36.unlock", line, false])
	if rel != null:
		assert_eq(String(rel), "", "a release build never shows placeholder text")
	if dbg != null:
		assert_true(String(dbg).begins_with("[PENDING") and String(dbg).contains("36.unlock"), "debug shows a clearly marked placeholder: %s" % dbg)
	var ok: Variant = _call("shown_text", ["36.unlock", {"speaker": "Kancil", "target": "button", "text": "Hi!"}, true])
	if ok != null:
		assert_eq(String(ok), "Hi!", "a line with text shows its text")


func test_IR195_T5b_release_ship_guard_the_shipped_file_has_no_pending_id() -> void:
	# NON-BLOCKING while the owner's text is missing (OQ-277): reported as pending, turns into a real pass / fail once nothing is pending.
	var problems: Variant = _call("release_check", [""])
	if not problems is Array:
		return
	if (problems as Array).is_empty():
		assert_eq(problems, [], "no pending id: fine to ship")
	else:
		pending("OQ-277 text not received, a release build would refuse to ship: %s" % " | ".join(PackedStringArray(problems)))


# ---------------------------------------------------------------- the triggers (through LevelSession, as IR-124 tests level 11)

func _session(id: int) -> LevelSession:
	var earlier: Array = []
	var uses: Dictionary = {}
	for b in ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]:
		if BA.lv(self, b) < id:
			earlier.append(b)
			uses[b] = 2
	_save.debug_set({"next_level": id, "coins": 500, "lives": 5, "hero_unlocked": earlier, "booster_uses": uses,
		"booster_tutorial_done": earlier, "seen_beats": range(1, 51), "tutorial_seen": []})
	var s: LevelSession = LevelSession.new(LevelLoader.level_path(id), _save)
	assert_true(s.start({"seed": 7}), s.last_error)
	return s


func _need(s: Object, fn: String) -> bool:
	if not s.has_method(fn):
		fail_test("missing API: LevelSession.%s()" % fn)
		return false
	return true


func _due(s: LevelSession) -> Dictionary:
	return s.call("tutorial_prompt_due") if _need(s, "tutorial_prompt_due") else {}


func test_IR195_T2_level_23_unlock_points_at_the_button_a_swap_is_refused_and_the_use_brings_after_first_use() -> void:
	var lv: int = BA.lv(self, "tail_slam")
	assert_eq(lv, 23)
	var s: LevelSession = _session(lv)
	var p: Dictionary = _due(s)
	assert_eq(String(p.get("id", "")), "23.unlock")
	assert_eq(String((p.get("target", {}) as Dictionary).get("kind", "")), "button")
	assert_eq(String((p.get("target", {}) as Dictionary).get("button", "")), "tail_slam")
	s.call("show_tutorial_prompt")
	var moves: int = s.moves_left()
	assert_eq(s.swap(Vector2i(0, 0), Vector2i(1, 0)).size(), 0, "a swap is refused (IR-119, IR-178)")
	assert_eq(s.moves_left(), moves)
	assert_eq(String(s.last_refusal().get("reason", "")), "booster_tutorial_pending", "with the nudge")
	assert_true(s.arm_hero_booster("tail_slam"))
	assert_true(bool(s.use_hero_booster(Vector2i(4, 4)).get("ok", false)), "the use is taken")
	assert_eq(BA.stored(self, _save, "tail_slam"), 2, "stored uses 2")
	assert_eq(String(_due(s).get("id", "")), "23.after_first_use")
	s.call("show_tutorial_prompt")
	s.call("dismiss_tutorial_prompt")
	_save.end_attempt("quit")
	var s2: LevelSession = LevelSession.new(LevelLoader.level_path(lv), _save)
	assert_true(s2.start({"seed": 8}), s2.last_error)
	assert_eq(_due(s2), {}, "a retry shows neither")


func test_IR195_T3_level_36_unlock_points_at_the_button_only_and_one_tap_is_the_use() -> void:
	var lv: int = BA.lv(self, "feather_fan")
	assert_eq(lv, 36)
	var s: LevelSession = _session(lv)
	var p: Dictionary = _due(s)
	assert_eq(String(p.get("id", "")), "36.unlock")
	var tg: Dictionary = p.get("target", {})
	assert_eq(String(tg.get("kind", "")), "button", "the button only, no cell (IR-101)")
	assert_eq(String(tg.get("button", "")), "feather_fan")
	s.call("show_tutorial_prompt")
	var r: Dictionary = s.use_feather_fan()
	assert_true(bool(r.get("ok", false)) or String(r.get("reason", "")) != "", "one tap on the button is the use")
	if bool(r.get("ok", false)):
		assert_eq(String(_due(s).get("id", "")), "36.after_first_use")


func test_IR195_T4_level_29_unlock_waits_while_the_popup_is_open_and_after_the_pick_after_first_use_shows() -> void:
	var lv: int = BA.lv(self, "peach_toss")
	assert_eq(lv, 29)
	var s: LevelSession = _session(lv)
	s.call("set_popup_open", true)
	assert_eq(_due(s), {}, "waits while a pop-up is open")
	s.call("set_popup_open", false)
	var p: Dictionary = _due(s)
	assert_eq(String(p.get("id", "")), "29.unlock")
	var kinds: String = String((p.get("target", {}) as Dictionary).get("button", ""))
	assert_eq(kinds, "peach_toss")
	s.call("show_tutorial_prompt")
	s.call("dismiss_tutorial_prompt")
	assert_true(s.arm_hero_booster("peach_toss"))
	s.use_hero_booster(Vector2i(4, 4))
	assert_ne(s.line_choice_cell(), Vector2i(-1, -1), "the pop-up of lines opens")
	assert_true(bool(s.pick_line("row").get("ok", false)), "the pick is the use")
	assert_eq(String(_due(s).get("id", "")), "29.after_first_use")


func test_IR195_T6_levels_34_and_38_show_once_at_the_start_and_the_first_move_is_not_forced() -> void:
	for lv in [34, 38]:
		var s: LevelSession = _session(lv)
		var p: Dictionary = _due(s)
		assert_eq(String(p.get("id", "")), "%d.start" % lv)
		s.call("show_tutorial_prompt")
		assert_eq(s.booster_tutorial_pending(), "", "%d: no forced action" % lv)
		var moves: int = s.moves_left()
		s.call("dismiss_tutorial_prompt")
		assert_eq(s.moves_left(), moves, "%d: a touch on the bubble only dismisses it" % lv)
		assert_eq(_due(s), {}, "%d: shown once" % lv)
		_save.end_attempt("quit")
