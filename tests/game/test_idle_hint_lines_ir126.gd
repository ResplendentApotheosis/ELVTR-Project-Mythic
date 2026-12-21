# GUT tests for IR-126 (idle hint lines): each time the hand shows, a short line from a hero, three lines in a fixed order, 5 s clock.
# NEW API (tests/API_CONTRACT.md section 39.6) on IdleHint (src/game/idle_hint.gd), extending IR-110:
#   set_level(level: int) -> void                  which level's heroes speak (default 0 = unknown = Kancil)
#   set_prompts_path(path: String) -> void         "" = the shipped data/tutorial/prompts.json (a seam for the "file edit" test)
#   set_prompt_showing(v: bool) -> void            a tutorial prompt bubble (IR-124) is on screen: the hand follows IR-110 but no line shows
#   current_line() -> Dictionary                   {"speaker": String, "text": String} while the hand shows with a line, else {}
# The n-th showing in the attempt (n from 0; a NEW IdleHint = a new attempt) says idle_hints[n mod 3]; the speaker rotates among the
# distinct speakers of that level's prompts in the file, in file order (Kancil when the level has none).
# Check: run the GUT suite on res://tests/game.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const TA := preload("res://tests/helpers/tutorial_api.gd")
const PATH: String = "res://src/game/idle_hint.gd"

var _scratch: Array[String] = []


func after_each() -> void:
	for p in _scratch:
		TA.remove(p)
	_scratch = []


func _hint(level: int = 9) -> Object:
	var h: Object = NA.make(self, PATH)
	if h == null:
		return null
	for fn in ["set_level", "current_line"]:
		if not h.has_method(fn):
			fail_test("missing API: IdleHint.%s() (API_CONTRACT.md section 39.6)" % fn)
			return null
	h.call("set_level", level)
	h.call("set_playing", true)
	return h


## Waits 5 s with no input so the hand shows; returns the line.
func _show(h: Object) -> Dictionary:
	h.call("tick", 5.0)
	return h.call("current_line")


func _next(h: Object) -> Dictionary:
	h.call("touch")
	return _show(h)


func test_IR126_four_hand_showings_say_the_three_lines_then_the_first_again() -> void:
	var h: Object = _hint(9)
	if h == null:
		return
	var got: Array = []
	got.append(_show(h))
	for i in range(3):
		got.append(_next(h))
	assert_eq(got.map(func(l: Dictionary) -> String: return String(l.get("text", ""))), [TA.IDLE[0], TA.IDLE[1], TA.IDLE[2], TA.IDLE[0]])


func test_IR126_a_level_with_no_prompts_uses_kancil() -> void:
	var h: Object = _hint(9)
	if h == null:
		return
	assert_eq(String(_show(h).get("speaker", "")), "Kancil")
	assert_eq(String(_next(h).get("speaker", "")), "Kancil")


func test_IR126_unknown_level_zero_uses_kancil() -> void:
	var h: Object = _hint(0)
	if h == null:
		return
	assert_eq(String(_show(h).get("speaker", "")), "Kancil")


func test_IR126_a_new_attempt_starts_again_with_the_first_line() -> void:
	var h: Object = _hint(9)
	if h == null:
		return
	_show(h)
	_next(h)
	var retry: Object = _hint(9)
	assert_eq(String(_show(retry).get("text", "")), TA.IDLE[0])


func test_IR126_level_3_first_showing_is_from_red_panda() -> void:
	var h: Object = _hint(3)
	if h == null:
		return
	assert_eq(String(_show(h).get("speaker", "")), "Red Panda", "the speaker of 3.start, not Kancil")


func test_IR126_level_10_first_showing_is_from_peafowl() -> void:
	var h: Object = _hint(10)
	if h == null:
		return
	assert_eq(String(_show(h).get("speaker", "")), "Peafowl")


func test_IR126_level_1_rotates_red_panda_kancil_red_panda() -> void:
	var h: Object = _hint(1)
	if h == null:
		return
	var who: Array = [String(_show(h).get("speaker", ""))]
	who.append(String(_next(h).get("speaker", "")))
	who.append(String(_next(h).get("speaker", "")))
	assert_eq(who, ["Red Panda", "Kancil", "Red Panda"])


func test_IR126_the_clock_is_5_seconds_hand_and_line_together() -> void:
	var h: Object = _hint(9)
	if h == null:
		return
	h.call("tick", 4.9)
	assert_false(bool(h.call("is_showing")))
	assert_eq(h.call("current_line"), {}, "no line at 4.9 s")
	h.call("tick", 0.1)
	assert_true(bool(h.call("is_showing")))
	assert_ne(h.call("current_line"), {}, "both at 5.0 s")


func test_IR126_the_line_disappears_with_the_hand() -> void:
	var h: Object = _hint(9)
	if h == null:
		return
	_show(h)
	h.call("touch")
	assert_eq(h.call("current_line"), {})
	_show(h)
	h.call("move_made")
	assert_eq(h.call("current_line"), {})


func test_IR126_while_a_tutorial_prompt_shows_the_hand_comes_but_no_line() -> void:
	var h: Object = _hint(9)
	if h == null:
		return
	h.call("set_prompt_showing", true)
	h.call("tick", 5.0)
	assert_true(bool(h.call("is_showing")), "the hand follows IR-110")
	assert_eq(h.call("current_line"), {}, "no idle line over a prompt bubble")


func test_IR126_the_lines_come_from_the_file_not_from_code() -> void:
	var d: Dictionary = TA.valid_data()
	d.idle_hints[0].text = "Edited first line."
	var path: String = TA.write(d, "idle")
	_scratch.append(path)
	var h: Object = _hint(9)
	if h == null:
		return
	h.call("set_prompts_path", path)
	assert_eq(String(_show(h).get("text", "")), "Edited first line.")
