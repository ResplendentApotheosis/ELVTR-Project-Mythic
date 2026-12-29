# GUT tests for IR-124 (when each tutorial prompt shows and where it points) through LevelSession, plus the seen marks (IR-125).
# NEW API (tests/API_CONTRACT.md section 39.8) on LevelSession:
#   set_story_scene_open(v: bool), set_popup_open(v: bool)      (set_busy(v) already exists: a move is resolving)
#   tutorial_prompt_due() -> Dictionary     the prompt that would show now, else {}: {"id": "1.start", "level": 1, "moment": "start",
#       "speaker": String, "text": String (both from prompts.json), "target": {"kind": "cell"|"swap"|"tap"|"button"|"needs_row"|"none",
#       "cells": Array[Vector2i], "button": String}}. {} while a story scene or pop-up is open, while busy, while another prompt shows,
#       when the id is already in the save's tutorial_seen, in a state other than PLAYING, or for a level not in the table.
#   show_tutorial_prompt() -> Dictionary    like tutorial_prompt_due() and also marks the id seen in the save AT ONCE and makes it "showing"
#   tutorial_prompt_showing() -> Dictionary the showing prompt or {}
#   dismiss_tutorial_prompt() -> void       any touch; swap(), tap(), and a use of a hero booster dismiss it too
#   notify_hint_shown() -> void             the idle hint hand just showed (level 5's `hint` moment)
# Moments (IR-124 table): `first_move` of level 1 is due once `start` is dismissed; `after_first_match` once the board accepts input after a move
# that cleared a match; `after_gourd_open` after a `gourd_opened` event; level 11 `unlock` while the Hoof Tap step is pending, `after_first_tap`
# once the tutorial use is done. Check: run the GUT suite on res://tests/tutorial.
extends GutTest

const BA := preload("res://tests/helpers/booster_api.gd")
const TA := preload("res://tests/helpers/tutorial_api.gd")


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
	_file = "user://zf_trig_%d.json" % Time.get_ticks_usec()
	_save = SaveService.new(_file, Callable(_clock, "read"))


func after_each() -> void:
	BA.reset_levels()
	for f in [_file, _file + ".tmp", _file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


## A started session on level `id` (real level file), earlier boosters set up as past their tutorial.
func _session(id: int, seen: Array = []) -> LevelSession:
	var earlier: Array = []
	var uses: Dictionary = {}
	for b in ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]:
		if BA.lv(self, b) < id:
			earlier.append(b)
			uses[b] = 2
	_save.debug_set({"next_level": id, "coins": 500, "lives": 5, "hero_unlocked": earlier, "booster_uses": uses,
		"booster_tutorial_done": earlier, "seen_beats": range(1, 51), "tutorial_seen": seen})
	var s: LevelSession = LevelSession.new(LevelLoader.level_path(id), _save)
	assert_true(s.start({"seed": 7}), s.last_error)
	return s


func _need(s: Object, fn: String) -> bool:
	if not s.has_method(fn):
		fail_test("missing API: LevelSession.%s() (API_CONTRACT.md section 39.8)" % fn)
		return false
	return true


func _due(s: LevelSession) -> Dictionary:
	return s.call("tutorial_prompt_due") if _need(s, "tutorial_prompt_due") else {}


func _show(s: LevelSession) -> Dictionary:
	return s.call("show_tutorial_prompt") if _need(s, "show_tutorial_prompt") else {}


func _dismiss(s: LevelSession) -> void:
	if _need(s, "dismiss_tutorial_prompt"):
		s.call("dismiss_tutorial_prompt")


func _seen(id: String) -> bool:
	return _save.is_tutorial_seen(id) if _save.has_method("is_tutorial_seen") else false


## First cell (top row first, then left) satisfying `pred`.
func _first_cell(board: BoardModel, pred: Callable) -> Vector2i:
	for y in range(board.height):
		for x in range(board.width):
			if pred.call(x, y):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _cells(raw: Array) -> Array:
	var out: Array = []
	for c in raw:
		out.append(Vector2i(int(c[0]), int(c[1])))
	return out


# ---------------------------------------------------------------- level 1

func test_IR124_level_1_walkthrough_start_first_move_after_first_match() -> void:
	var s: LevelSession = _session(1)
	var p: Dictionary = _due(s)
	assert_eq(String(p.get("id", "")), "1.start")
	assert_eq(String(p.get("speaker", "")), "Red Panda")
	assert_eq(String(p.get("text", "")), String(TA.shipped().levels["1"].start.text), "words come from the file")
	# owner round 5 (22 Dec 2026): no bramble pointer at 1.start; the peach swap hint of IR-149 shows from here
	var bramble: Vector2i = _first_cell(s.board(), func(x: int, y: int) -> bool: return s.board().content_id(x, y) == "OB02")
	var hint0: Array = _cells(s.attempt.tutorial.hint_cells)
	assert_eq(String(_tg(p).get("kind", "")), "swap", "1.start points with the swap hand")
	assert_eq(_tg(p).get("cells", []), hint0, "1.start points at the two hint_cells only")
	assert_false((_tg(p).get("cells", []) as Array).has(bramble), "1.start never points at a bramble")
	assert_eq(String(_show(s).get("id", "")), "1.start")
	assert_true(_seen("1.start"), "marked the moment it starts to show")
	assert_eq(_due(s), {}, "one prompt at a time; first_move waits for the dismissal")
	_dismiss(s)
	var f: Dictionary = _due(s)
	assert_eq(String(f.get("id", "")), "1.first_move")
	assert_eq(String(f.get("speaker", "")), "Kancil")
	assert_eq(String(_tg(f).get("kind", "")), "swap")
	var hint: Array = _cells(s.attempt.tutorial.hint_cells)
	assert_eq(_tg(f).get("cells", []), hint, "the hand on the two hint cells (no bramble pointer at first_move either)")
	_show(s)
	var ev: Array = s.swap(hint[0], hint[1])
	assert_gt(ev.size(), 0, "the swap is played")
	assert_eq(_showing(s), {}, "the first move dismissed it")
	var m: Dictionary = _due(s)
	assert_eq(String(m.get("id", "")), "1.after_first_match")
	assert_eq(String(_tg(m).get("kind", "")), "cell", "the pointer moves to the bramble (owner round 5)")
	var bramble_now: Vector2i = _first_cell(s.board(), func(x: int, y: int) -> bool: return s.board().content_id(x, y) == "OB02")
	assert_ne(bramble_now, Vector2i(-1, -1), "a bramble is still on the board")
	assert_eq(_tg(m).get("cells", []), [bramble_now], "1.after_first_match points at the top-most, left-most bramble now on the board")
	_show(s)
	assert_eq(_save.call("tutorial_seen_ids") if _save.has_method("tutorial_seen_ids") else ["missing tutorial_seen_ids"], ["1.start", "1.first_move", "1.after_first_match"])


func test_IR124_a_prompt_waits_while_a_move_resolves() -> void:
	var s: LevelSession = _session(1, ["1.start", "1.first_move"])
	s.set_busy(true)
	assert_eq(_due(s), {}, "nothing while a move resolves")
	s.set_busy(false)
	s.set_busy(false)
	assert_eq(_due(s), {}, "first_move and start are already seen; after_first_match needs a match first")


func test_IR124_level_1_fail_retry_and_reopen_show_nothing() -> void:
	var s: LevelSession = _session(1)
	_show(s)
	_dismiss(s)
	_show(s)
	_dismiss(s)
	s.attempt.board.moves = 0
	s.attempt.tracker.moves_ran_out(s.attempt.board)
	s.state = LevelSession.OFFER
	s.decline_offer()
	assert_true(s.retry({"seed": 8}), s.last_error)
	assert_eq(_due(s), {}, "a retry never shows a seen prompt")
	var again: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	var s2: LevelSession = LevelSession.new(LevelLoader.level_path(1), again)
	assert_true(s2.start({"seed": 9}), s2.last_error)
	assert_eq(_due(s2), {}, "not after the game is closed and opened either")


# ---------------------------------------------------------------- level 31 (was level 4: the gourd tutorial moved, no scene on 31 either)

func test_IR124_level_31_start_points_at_the_rocket_and_the_tap_costs_a_move() -> void:
	var s: LevelSession = _session(31)
	# CHANGED 26 Dec 2026: the gourd prompts moved from level 4 to 31 (IR-198); 31.start shows as soon as the board first accepts input.
	var p: Dictionary = _due(s)
	assert_eq(String(p.get("id", "")), "31.start")
	assert_eq(String(p.get("speaker", "")), "Binturong")
	assert_eq(String(_tg(p).get("kind", "")), "tap")
	assert_eq(_tg(p).get("cells", []), [Vector2i(4, 4)], "the Rocket cell")
	_show(s)
	var moves: int = s.moves_left()
	var ev: Array = s.tap(Vector2i(4, 4))
	assert_gt(ev.size(), 0, "the Rocket fires")
	assert_eq(s.moves_left(), moves - 1, "26 -> 25")
	assert_eq(_showing(s), {}, "the tap dismissed it")
	var opened: bool = false
	for e in ev:
		if e.type == "gourd_opened":
			opened = true
	assert_true(opened, "precondition: the line breaks a gourd")
	s.set_busy(true)
	assert_eq(_due(s), {}, "after_gourd_open waits for the board to settle")
	s.set_busy(false)
	assert_eq(String(_due(s).get("id", "")), "31.after_gourd_open")


# ---------------------------------------------------------------- level 11

func test_IR124_level_11_unlock_points_at_the_button_a_swap_dismisses_and_the_use_brings_after_first_tap() -> void:
	var hoof: int = BA.lv(self, "hoof_tap")
	var s: LevelSession = _session(hoof)
	var p: Dictionary = _due(s)
	assert_eq(String(p.get("id", "")), "%d.unlock" % hoof)
	assert_eq(String(_tg(p).get("kind", "")), "button")
	assert_eq(String(_tg(p).get("button", "")), "hoof_tap")
	_show(s)
	var moves: int = s.moves_left()
	assert_eq(s.swap(Vector2i(0, 0), Vector2i(1, 0)).size(), 0, "a swap is refused (IR-119)")
	assert_eq(s.moves_left(), moves)
	assert_eq(_showing(s), {}, "and it also dismisses the bubble")
	assert_true(s.arm_hero_booster("hoof_tap"))
	assert_true(bool(s.use_hero_booster(Vector2i(4, 4)).get("ok", false)))
	assert_eq(String(_due(s).get("id", "")), "%d.after_first_tap" % hoof)
	_show(s)
	_dismiss(s)
	s.attempt.board.moves = 0
	s.attempt.tracker.moves_ran_out(s.attempt.board)
	s.state = LevelSession.OFFER
	s.decline_offer()
	assert_true(s.retry({"seed": 8}), s.last_error)
	assert_eq(_due(s), {}, "retry: neither shows again")


func test_IR124_level_11_unlock_does_not_show_again_on_a_later_attempt_while_the_step_is_pending() -> void:
	var hoof: int = BA.lv(self, "hoof_tap")
	var s: LevelSession = _session(hoof)
	_show(s)
	_dismiss(s)
	_save.end_attempt("quit")
	var s2: LevelSession = LevelSession.new(LevelLoader.level_path(hoof), _save)
	assert_true(s2.start({"seed": 7}), s2.last_error)
	assert_eq(_due(s2), {}, "the prompt does not show again")
	assert_eq(s2.booster_tutorial_pending(), "hoof_tap", "but the step is still pending")


# ---------------------------------------------------------------- the other levels

func test_IR124_level_4_moss_shows_once_points_at_a_helping_swap_not_the_moss_and_a_touch_only_dismisses() -> void:
	# IR-299 (28 Dec 2026) replaces "points at the first moss": the pointer is a swap, never a moss cell (detail: tests/tutorial/test_new_item_pointer_ir299.gd).
	var s: LevelSession = _session(4)
	var p: Dictionary = _due(s)
	assert_eq(String(p.get("id", "")), "4.start")
	assert_eq(String(p.get("speaker", "")), "Peafowl")
	assert_eq(String(_tg(p).get("kind", "")), "swap", "IR-299: a swap, not the item")
	var cells: Array = _tg(p).get("cells", [])
	assert_eq(cells.size(), 2)
	for c in cells:
		assert_ne(s.board().overlay_id((c as Vector2i).x, (c as Vector2i).y), "OB03", "the pointer is not on a moss cell")
	_show(s)
	var snap: String = str(BoardSnapshot.piece_grid(s.board()))
	var moves: int = s.moves_left()
	_dismiss(s)
	assert_eq(str(BoardSnapshot.piece_grid(s.board())), snap, "nothing else happens")
	assert_eq(s.moves_left(), moves)
	assert_eq(_due(s), {}, "once")


func test_IR124_obstacle_targets_level_19_points_at_the_item_levels_10_and_17_at_a_swap_not_the_item() -> void:
	# Level 19 (OB06) keeps the item pointer; levels 10 and 17 follow IR-299 (a swap, never the lantern / pangolin cell).
	var s19: LevelSession = _session(19)
	var want: Vector2i = _first_cell(s19.board(), func(x: int, y: int) -> bool: return s19.board().content_id(x, y) == "OB06")
	var p19: Dictionary = _due(s19)
	assert_eq(String(p19.get("id", "")), "19.start")
	assert_eq(p19.get("target", {}).get("cells", []), [want], "level 19 points at the first OB06")
	_save.end_attempt("quit")
	for c in [[17, "OB07"], [10, "OB08"]]:
		var s: LevelSession = _session(int(c[0]))
		var id: String = c[1]
		var p: Dictionary = _due(s)
		assert_eq(String(p.get("id", "")), "%d.start" % int(c[0]))
		assert_eq(String(_tg(p).get("kind", "")), "swap", "level %d: IR-299 swap pointer" % int(c[0]))
		for cell in _tg(p).get("cells", []):
			assert_ne(s.board().content_id((cell as Vector2i).x, (cell as Vector2i).y), id, "level %d: the pointer is not on a %s cell" % [int(c[0]), id])
		_save.end_attempt("quit")


func test_IR124_swap_prompts_of_levels_2_3_6_point_at_the_two_hint_cells() -> void:
	for lv in [2, 3, 6]:
		var s: LevelSession = _session(lv)
		var p: Dictionary = _due(s)
		assert_eq(String(p.get("id", "")), "%d.start" % lv)
		assert_eq(String(_tg(p).get("kind", "")), "swap")
		assert_eq(_tg(p).get("cells", []), _cells(s.attempt.tutorial.hint_cells), "level %d" % lv)
		_save.end_attempt("quit")


func test_IR124_levels_8_and_12_point_at_the_two_pinned_specials_and_a_prompt_is_no_pop_up() -> void:
	for lv in [8, 12]:
		var s: LevelSession = _session(lv)
		var p: Dictionary = _due(s)
		assert_eq(String(p.get("id", "")), "%d.start" % lv)
		assert_eq(String(_tg(p).get("kind", "")), "swap")
		assert_eq(_tg(p).get("cells", []), _cells(s.attempt.tutorial.hint_cells), "level %d" % lv)
		_save.end_attempt("quit")


func test_IR124_level_5_hint_prompt_shows_the_first_time_the_hand_shows_not_at_the_start() -> void:
	var s: LevelSession = _session(5)
	assert_eq(_due(s), {}, "nothing at the start")
	if not _need(s, "notify_hint_shown"):
		return
	s.call("notify_hint_shown")
	var p: Dictionary = _due(s)
	assert_eq(String(p.get("id", "")), "5.hint")
	assert_eq(_tg(p).get("cells", []), _cells(s.attempt.tutorial.hint_cells))
	_show(s)
	_dismiss(s)
	s.call("notify_hint_shown")
	assert_eq(_due(s), {}, "only the first time")


func test_IR124_levels_26_34_38_start_speakers() -> void:
	for pair in [[26, "Monkey"], [34, "Red Panda"], [38, "Monkey"]]:
		var s: LevelSession = _session(int(pair[0]))
		var p: Dictionary = _due(s)
		assert_eq(String(p.get("id", "")), "%d.start" % int(pair[0]))
		assert_eq(String(p.get("speaker", "")), String(pair[1]))
		_save.end_attempt("quit")


func test_IR124_levels_not_in_the_table_never_show_a_prompt() -> void:
	for lv in [9, 14, 15, 18, 20, 21]:
		var s: LevelSession = _session(lv)
		assert_eq(_due(s), {}, "level %d" % lv)
		_save.end_attempt("quit")


# ---------------------------------------------------------------- waiting, and the seen mark

func test_IR124_a_prompt_due_during_a_pop_up_or_scene_waits_and_shows_after_it_closes() -> void:
	var s: LevelSession = _session(4)
	if not _need(s, "set_popup_open"):
		return
	s.call("set_popup_open", true)
	assert_eq(_due(s), {}, "the continue offer, booster choice or pause is open")
	s.call("set_popup_open", false)
	assert_eq(String(_due(s).get("id", "")), "4.start")
	s.call("set_story_scene_open", true)
	assert_eq(_due(s), {}, "a story scene")
	s.call("set_story_scene_open", false)
	assert_eq(String(_due(s).get("id", "")), "4.start")


func test_IR124_a_cancelled_attempt_puts_the_mark_back() -> void:
	var s: LevelSession = _session(4)
	_show(s)
	assert_true(_seen("4.start"))
	_save.cancel_attempt()
	assert_false(_seen("4.start"), "IR-88 undoes it like a beat")
	var s2: LevelSession = LevelSession.new(LevelLoader.level_path(4), _save)
	assert_true(s2.start({"seed": 7}), s2.last_error)
	assert_eq(String(_due(s2).get("id", "")), "4.start", "it shows on the next attempt that builds")


func test_IR124_a_prompt_killed_while_showing_is_not_shown_again() -> void:
	var s: LevelSession = _session(4)
	_show(s)   # then the app is killed: no dismiss
	var again: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	var s2: LevelSession = LevelSession.new(LevelLoader.level_path(4), again)
	assert_true(s2.start({"seed": 7}), s2.last_error)
	assert_eq(_due(s2), {})


func _tg(p: Dictionary) -> Dictionary:
	return p.get("target", {})


func _showing(s: LevelSession) -> Dictionary:
	return s.call("tutorial_prompt_showing") if _need(s, "tutorial_prompt_showing") else {"missing": true}
