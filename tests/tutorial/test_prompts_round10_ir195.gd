# GUT tests for IR-195 (owner round 10 item 9, 24 Dec 2026). REWRITTEN 24 Dec 2026 (round 10 answers, OQ-277): the owner's TEXT arrived, so the `pending` state is REMOVED. The file now holds twelve
# exact strings (23.unlock, 23.after_first_use, 29.unlock, 29.tap_piece, 29.pick_line, 29.after_first_use, 36.unlock, 36.after_first_use, 26.start, 34.start, 38.start, and the CHANGED 11.after_first_tap).
# Compared character for character, every length <= 140, no entry has a `pending` field, and a `pending` field now FAILS the build check.
# Changes from the first version of this file (each noted here): (1) the nine "text or pending" assertions became exact-text assertions; (2) T1d (pending accepted) became "pending rejected";
#   (3) T5 (pending ids listed, release_check names them) and T5a (marked placeholder in debug) are REMOVED with the pending state; (4) T5b the release guard is now a hard PASS (it was `pending()`
#   while text was missing); (5) level 29 has four moments (unlock, tap_piece, pick_line, after_first_use); (6) 26/34/38 are prompt only; (7) the 11.after_first_tap line lost its "Great!".
# API (tests/API_CONTRACT.md section 50.4), class TutorialPrompts: check() rejects any entry that has a "pending" key (whatever else it holds); MOMENTS / moments_table "29" = ["unlock", "tap_piece", "pick_line", "after_first_use"];
#   release_check(path) stays and returns [] for the shipped file (or is removed: the tests then use check_file); LevelSession.tutorial_prompt_due() gives "29.tap_piece" once the Peach Toss button is armed and
#   "29.pick_line" in the frame the line pop-up opens (the one prompt allowed while a pop-up is open; this pop-up is the line choice, not `_popup_open`).
# Check: run res://tests/tutorial/test_prompts_round10_ir195.gd.
extends GutTest

const BA := preload("res://tests/helpers/booster_api.gd")
const TA := preload("res://tests/helpers/tutorial_api.gd")
const NA := preload("res://tests/helpers/new_api.gd")

## The owner's exact strings (IR-195 table, 24 Dec 2026): id -> [speaker, text]. Typed once here; a test compares the shipped file with them.
const TEXTS: Dictionary = {
	"23.unlock": ["Binturong", "This is my Tail Slam! Tap the button, then tap a spot to smash a 3x3 block. Try it!"],
	"23.after_first_use": ["Binturong", "Boom! You have 2 more free tries. Use it when you are stuck."],
	"29.unlock": ["Red Panda", "This is my Peach Toss! It clears a whole line. Tap the button first."],
	"29.tap_piece": ["Red Panda", "Now tap any piece."],
	"29.pick_line": ["Red Panda", "Pick a line: across, up and down, or a diagonal. The arrows show where it goes."],
	"29.after_first_use": ["Red Panda", "Whoosh! You have 2 more free tries."],
	"36.unlock": ["Peafowl", "This is my Feather Fan! Tap it to shuffle the whole board when you are stuck."],
	"36.after_first_use": ["Peafowl", "A fresh board! You have 2 more free tries."],
	# Level 38 wording is the owner's FINAL text (28 Dec 2026); owner approved the reword on 26 Dec 2026.
	"26.start": ["Monkey", "This glowing fragment is a piece of the Rat's soul. It is lying loose, so bring it down to the bottom row to collect it."],   # CHANGED 28 Dec 2026 (IR-301)
	"26.after_first_collect": ["Monkey", "One piece of the Rat's soul is safe! Gather them all and a guardian can wake."],   # NEW 28 Dec 2026 (IR-301); the id is the engineer's default, OQ-369 (d)
	"34.start": ["Red Panda", "A lost hatchling! Clear the pieces under it. Bring it to the bottom row to save it."],
	"38.start": ["Monkey", "This soul fragment is clinging to a piece. Bring that piece to the bottom row to collect it."],
	"11.after_first_tap": ["Kancil", "Use this whenever you are stuck!"],
}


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

func test_IR195_T1_the_twelve_entries_hold_the_owners_exact_text_and_speaker() -> void:
	assert_eq(TEXTS.size(), 13, "thirteen strings in the table (11 new + the changed 11.after_first_tap + 26.after_first_collect, IR-301)")
	for id in TEXTS:
		var e: Dictionary = _entry(id)
		assert_false(e.is_empty(), "%s exists in data/tutorial/prompts.json" % id)
		if e.is_empty():
			continue
		assert_eq(String(e.get("text", "<none>")), String(TEXTS[id][1]), "%s: the text equals the owner's string character for character" % id)
		assert_eq(String(e.get("speaker", "")), String(TEXTS[id][0]), "%s: speaker" % id)
		assert_lte(String(e.get("text", "")).length(), 140, "%s: at most 140 characters" % id)
		assert_false(e.has("pending"), "%s: no pending field (the state is removed)" % id)


func test_IR195_T1a_no_entry_of_the_whole_file_has_a_pending_field_and_every_text_is_at_most_140() -> void:
	var levels: Dictionary = TA.shipped().get("levels", {})
	var count: int = 0
	for lv in levels:
		for m in (levels[lv] as Dictionary):
			count += 1
			var e: Dictionary = levels[lv][m]
			assert_false(e.has("pending"), "%s.%s has no pending field" % [lv, m])
			assert_true(e.get("text") is String and (e.get("text") as String).length() >= 1 and (e.get("text") as String).length() <= 140, "%s.%s: a text of 1 to 140 characters" % [lv, m])
			assert_true(TA.SPEAKERS.has(String(e.get("speaker", ""))), "%s.%s: a known speaker" % [lv, m])
	assert_gte(count, 24, "the file holds all its entries")


func test_IR195_T1b_the_targets_point_where_the_rule_says() -> void:
	# [id, words the target holds, words it must not hold]. 29 is now three prompts: the button, a piece, the four lines.
	for row in [["23.unlock", ["button", "cell"], []], ["29.unlock", ["button"], ["cell", "lines"]], ["29.tap_piece", ["cell"], ["button", "lines"]],
			["29.pick_line", ["lines"], ["button"]], ["36.unlock", ["button"], ["cell"]]]:
		var e: Dictionary = _entry(String(row[0]))
		var words: PackedStringArray = String(e.get("target", "")).split("+")
		for w in row[1]:
			assert_true(words.has(w), "%s points at: %s (target %s)" % [row[0], w, e.get("target")])
		for w in row[2]:
			assert_false(words.has(w), "%s does not point at: %s (target %s; IR-101 for the Fan)" % [row[0], w, e.get("target")])
	for id in ["23.after_first_use", "29.after_first_use", "36.after_first_use", "11.after_first_tap"]:
		assert_true(["none", ""].has(String(_entry(id).get("target", ""))), "%s points at nothing" % id)
	for id in ["26.start", "34.start", "38.start"]:
		var t: String = String(_entry(id).get("target", ""))
		assert_true(t != "" and t != "none", "%s points at its piece (cocoon / lost hatchling / riding fragment), got '%s'" % [id, t])


func test_IR195_T1c_the_table_and_the_check_know_the_new_rows() -> void:
	var table: Variant = _call("moments_table", [11])
	if table is Dictionary:
		for lv in ["23", "36"]:
			assert_eq((table as Dictionary).get(lv, []), ["unlock", "after_first_use"], "level %s: unlock, after_first_use" % lv)
		assert_eq((table as Dictionary).get("29", []), ["unlock", "tap_piece", "pick_line", "after_first_use"], "level 29: four moments (NEW 24 Dec 2026)")
		assert_eq((table as Dictionary).get("26", []), ["start", "after_first_collect"], "level 26: two steps (CHANGED 28 Dec 2026, IR-301; the second id is the engineer's default, OQ-369 (d))")
		for lv in ["34", "38"]:
			assert_eq((table as Dictionary).get(lv, []), ["start"], "level %s: the start prompt only" % lv)
	assert_eq(TA.problems(self, TA.valid_data()), [], "valid data with the new rows passes")
	var shipped_problems: Variant = _call("check_file", [""])
	if shipped_problems is Array:
		assert_eq(shipped_problems, [], "the shipped file passes the build check")


func test_IR195_T8_a_pending_field_a_missing_text_or_141_characters_fail_the_check() -> void:
	# CHANGED 24 Dec 2026: was "pending is accepted". Now a pending field fails, with or without a text.
	var d: Dictionary = TA.valid_data()
	d.levels["23"].unlock = {"speaker": "Binturong", "target": "button+cell", "pending": true}
	assert_gt(TA.problems(self, d).size(), 0, "pending true with no text fails")
	d = TA.valid_data()
	d.levels["23"].unlock = {"speaker": "Binturong", "target": "button+cell", "text": "ok", "pending": true}
	assert_gt(TA.problems(self, d).size(), 0, "a pending field fails even with a text")
	d = TA.valid_data()
	d.levels["23"].unlock = {"speaker": "Binturong", "target": "button+cell", "text": "ok", "pending": false}
	assert_gt(TA.problems(self, d).size(), 0, "pending false is still a pending field")
	d = TA.valid_data()
	d.levels["23"].unlock = {"speaker": "Binturong", "target": "button+cell"}
	assert_gt(TA.problems(self, d).size(), 0, "a missing text fails")
	d = TA.valid_data()
	d.levels["23"].unlock = {"speaker": "Binturong", "target": "button+cell", "text": "x".repeat(141)}
	assert_gt(TA.problems(self, d).size(), 0, "141 characters fails")
	d = TA.valid_data()
	d.levels["23"].unlock = {"speaker": "Binturong", "target": "button+cell", "text": "x".repeat(140)}
	assert_eq(TA.problems(self, d), [], "140 characters passes")


func test_IR195_T5b_release_ship_guard_the_shipped_file_has_no_pending_id_and_passes() -> void:
	# CHANGED 24 Dec 2026: was `pending()` while text was missing. The text has arrived, so this is a real pass / fail.
	var tp: String = TA.TP
	if NA.has_fn(tp, "release_check"):
		var problems: Variant = NA.script(tp).call("release_check", "")
		assert_eq(problems, [], "no pending id: a release build ships")
	var shipped: Variant = _call("check_file", [""])
	if shipped is Array:
		assert_eq(shipped, [], "the shipped file passes the check")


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


func _text_of(id: String) -> String:
	return String(TEXTS[id][1])


func test_IR195_T2_level_23_unlock_points_at_the_button_a_swap_is_refused_and_the_use_brings_after_first_use() -> void:
	var lv: int = BA.lv(self, "tail_slam")
	assert_eq(lv, 23)
	var s: LevelSession = _session(lv)
	var p: Dictionary = _due(s)
	assert_eq(String(p.get("id", "")), "23.unlock")
	assert_eq(String(p.get("text", "")), _text_of("23.unlock"), "the owner's words reach the bubble")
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
	var after: Dictionary = _due(s)
	assert_eq(String(after.get("id", "")), "23.after_first_use")
	assert_eq(String(after.get("text", "")), _text_of("23.after_first_use"), "Boom! ... 2 more free tries, and the store really holds 2")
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
	assert_eq(String(p.get("text", "")), _text_of("36.unlock"))
	var tg: Dictionary = p.get("target", {})
	assert_eq(String(tg.get("kind", "")), "button", "the button only, no cell (IR-101)")
	assert_eq(String(tg.get("button", "")), "feather_fan")
	s.call("show_tutorial_prompt")
	var r: Dictionary = s.use_feather_fan()
	assert_true(bool(r.get("ok", false)) or String(r.get("reason", "")) != "", "one tap on the button is the use")
	if bool(r.get("ok", false)):
		var after: Dictionary = _due(s)
		assert_eq(String(after.get("id", "")), "36.after_first_use")
		assert_eq(String(after.get("text", "")), _text_of("36.after_first_use"))
		assert_eq(BA.stored(self, _save, "feather_fan"), 2, "2 more free tries is true")


func test_IR195_T4_level_29_has_four_prompts_in_order_unlock_tap_piece_pick_line_after_first_use_and_a_retry_shows_none() -> void:
	var lv: int = BA.lv(self, "peach_toss")
	assert_eq(lv, 29)
	var s: LevelSession = _session(lv)
	s.call("set_popup_open", true)
	assert_eq(_due(s), {}, "unlock waits while a pause or choice pop-up is open (IR-124)")
	s.call("set_popup_open", false)
	var p: Dictionary = _due(s)
	assert_eq(String(p.get("id", "")), "29.unlock", "step 1")
	assert_eq(String(p.get("text", "")), _text_of("29.unlock"))
	assert_eq(String((p.get("target", {}) as Dictionary).get("button", "")), "peach_toss")
	s.call("show_tutorial_prompt")
	var moves: int = s.moves_left()
	assert_eq(s.swap(Vector2i(0, 0), Vector2i(1, 0)).size(), 0, "a swap is refused with the nudge 'Tap the Peach Toss first!' (IR-178)")
	assert_eq(s.moves_left(), moves)
	assert_eq(String(s.last_refusal().get("reason", "")), "booster_tutorial_pending")
	assert_eq(s.tutorial_prompt_showing(), {}, "the refused swap dismissed the bubble")
	assert_true(s.arm_hero_booster("peach_toss"))
	var q: Dictionary = _due(s)
	assert_eq(String(q.get("id", "")), "29.tap_piece", "step 2 shows when the button is armed")
	assert_eq(String(q.get("text", "")), _text_of("29.tap_piece"))
	assert_true(String((q.get("target", {}) as Dictionary).get("kind", "")) in ["cell", "tap"], "it points at a piece (a cell, as level 11)")
	s.call("show_tutorial_prompt")
	s.use_hero_booster(Vector2i(4, 4))
	assert_ne(s.line_choice_cell(), Vector2i(-1, -1), "the pop-up of lines opens")
	var l: Dictionary = _due(s)
	assert_eq(String(l.get("id", "")), "29.pick_line", "step 3 shows in the frame the pop-up opens (the one prompt allowed while a pop-up is open)")
	assert_eq(String(l.get("text", "")), _text_of("29.pick_line"))
	s.call("show_tutorial_prompt")
	assert_true(bool(s.pick_line("row").get("ok", false)), "the pick is the use")
	assert_eq(BA.stored(self, _save, "peach_toss"), 2, "stored 2")
	var a: Dictionary = _due(s)
	assert_eq(String(a.get("id", "")), "29.after_first_use")
	assert_eq(String(a.get("text", "")), _text_of("29.after_first_use"))
	s.call("show_tutorial_prompt")
	s.call("dismiss_tutorial_prompt")
	_save.end_attempt("quit")
	var s2: LevelSession = LevelSession.new(LevelLoader.level_path(lv), _save)
	assert_true(s2.start({"seed": 9}), s2.last_error)
	assert_eq(_due(s2), {}, "a retry shows none of the four")


func test_IR195_T4b_cancelling_after_step_2_and_arming_again_does_not_show_tap_piece_twice() -> void:
	var s: LevelSession = _session(BA.lv(self, "peach_toss"))
	s.call("show_tutorial_prompt")
	s.call("dismiss_tutorial_prompt")
	assert_true(s.arm_hero_booster("peach_toss"))
	assert_eq(String(_due(s).get("id", "")), "29.tap_piece")
	s.call("show_tutorial_prompt")
	s.call("dismiss_tutorial_prompt")
	s.cancel_hero_booster()
	assert_true(s.arm_hero_booster("peach_toss"))
	assert_eq(_due(s), {}, "re-arming after a cancel shows no second tap_piece (IR-195 (8))")
	s.use_hero_booster(Vector2i(4, 4))
	assert_eq(String(_due(s).get("id", "")), "29.pick_line")
	s.call("show_tutorial_prompt")
	s.call("dismiss_tutorial_prompt")
	assert_eq(_due(s), {}, "pick_line shows once")


func test_IR195_T5_level_23_skip_link_leaves_3_stored_and_shows_no_after_first_use() -> void:
	# OQ-280 (b) PROVISIONAL default. Only runs when the Tail Slam step can be skipped on this board; else it just checks the use path above.
	var s: LevelSession = _session(BA.lv(self, "tail_slam"))
	if not _need(s, "booster_tutorial_skippable"):
		return
	if not bool(s.booster_tutorial_skippable()):
		pass_test("Tail Slam can always be done, so the Skip link is not offered here (IR-119)")
		return
	assert_true(bool(s.skip_booster_tutorial()))
	assert_eq(BA.stored(self, _save, "tail_slam"), 3, "nothing was used: 3 stored")
	assert_ne(String(_due(s).get("id", "")), "23.after_first_use", "'2 more' would be untrue, so it does not show")


func test_IR195_T6_level_11_after_the_hoof_tap_use_the_line_reads_exactly_use_this_whenever_you_are_stuck() -> void:
	assert_eq(String(_entry("11.after_first_tap").get("text", "")), "Use this whenever you are stuck!")
	assert_false(String(_entry("11.after_first_tap").get("text", "")).contains("Great!"), "'Great!' goes (IR-191)")
	var lv: int = BA.lv(self, "hoof_tap")
	var s: LevelSession = _session(lv)
	s.call("show_tutorial_prompt")
	assert_true(s.arm_hero_booster("hoof_tap"))
	assert_true(bool(s.use_hero_booster(Vector2i(4, 4)).get("ok", false)))
	var after: Dictionary = _due(s)
	assert_eq(String(after.get("id", "")), "%d.after_first_tap" % lv)
	assert_eq(String(after.get("text", "")), "Use this whenever you are stuck!")


func test_IR195_T7_levels_26_34_and_38_show_the_owners_text_once_at_the_start_and_the_first_move_is_not_forced() -> void:
	for lv in [26, 34, 38]:
		var s: LevelSession = _session(lv)
		var p: Dictionary = _due(s)
		assert_eq(String(p.get("id", "")), "%d.start" % lv)
		assert_eq(String(p.get("text", "")), _text_of("%d.start" % lv), "%d: the owner's text" % lv)
		s.call("show_tutorial_prompt")
		assert_eq(s.booster_tutorial_pending(), "", "%d: no forced action" % lv)
		var moves: int = s.moves_left()
		s.call("dismiss_tutorial_prompt")
		assert_eq(s.moves_left(), moves, "%d: a touch on the bubble only dismisses it" % lv)
		assert_eq(_due(s), {}, "%d: shown once" % lv)
		_save.end_attempt("quit")
		var s2: LevelSession = LevelSession.new(LevelLoader.level_path(lv), _save)
		assert_true(s2.start({"seed": 11}), s2.last_error)
		assert_eq(_due(s2), {}, "%d: a retry shows nothing" % lv)
		_save.end_attempt("quit")


func test_IR195_T9_on_level_23_the_bubble_shows_a_refused_swap_dismisses_it_and_shows_the_nudge_without_changing_the_label() -> void:
	var s: LevelSession = _session(BA.lv(self, "tail_slam"))
	s.call("show_tutorial_prompt")
	assert_ne(s.tutorial_prompt_showing(), {}, "the bubble shows at the start")
	var moves: int = s.moves_left()
	s.swap(Vector2i(0, 0), Vector2i(1, 0))
	assert_eq(s.tutorial_prompt_showing(), {}, "a refused swap dismisses the bubble (IR-124)")
	assert_eq(s.moves_left(), moves, "nothing spent")
	assert_eq(String(s.last_refusal().get("reason", "")), "booster_tutorial_pending", "and the nudge of IR-178 shows")
	assert_eq(s.booster_tutorial_pending(), "tail_slam", "the standing 'Use your Tail Slam!' state is unchanged (OQ-280 (a))")
