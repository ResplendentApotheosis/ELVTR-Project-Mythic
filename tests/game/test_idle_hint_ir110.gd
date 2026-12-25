# GUT tests for IR-110 (idle hint clock): 5 s with no move or touch shows the hand; it shows again after each 5 s.
# The clock is a pure class driven by a fake clock (tick(delta)). New API (tests/API_CONTRACT.md, section "IR-108 to IR-115"):
# class IdleHint, src/game/idle_hint.gd, extends RefCounted. Check: run the GUT suite on res://tests/game.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const PATH: String = "res://src/game/idle_hint.gd"


func _hint() -> Object:
	var h: Object = NA.make(self, PATH)
	if h != null:
		h.call("set_playing", true)
	return h


func _showing(h: Object) -> bool:
	return bool(h.call("is_showing"))


func test_IR110_constant_is_five_seconds() -> void:
	var s: Script = NA.script(PATH)
	if s == null:
		fail_test("missing API: " + PATH)
		return
	assert_eq(float(s.get_script_constant_map().get("IDLE_SECONDS", -1.0)), 5.0)


func test_IR110_no_hand_at_4_9_seconds_hand_at_5() -> void:
	var h: Object = _hint()
	if h == null:
		return
	h.call("tick", 4.9)
	assert_false(_showing(h), "no hand at 4.9 s")
	h.call("tick", 0.1)
	assert_true(_showing(h), "the hand shows at 5.0 s")


func test_IR110_touch_hides_at_once_and_next_hand_comes_5_seconds_later() -> void:
	var h: Object = _hint()
	if h == null:
		return
	h.call("tick", 6.0)
	assert_true(_showing(h))
	h.call("touch")
	assert_false(_showing(h), "gone at once")
	h.call("tick", 4.5)
	assert_false(_showing(h), "4.5 s after the touch")
	h.call("tick", 0.5)
	assert_true(_showing(h), "5.0 s after the touch")


func test_IR110_a_move_hides_the_hand_and_the_clock_stops_while_it_resolves() -> void:
	var h: Object = _hint()
	if h == null:
		return
	h.call("tick", 6.0)
	h.call("move_made")
	h.call("set_playing", false)   # the move is resolving: falls, cascades
	assert_false(_showing(h))
	h.call("tick", 30.0)
	assert_false(_showing(h), "the clock does not run during the resolve")
	h.call("set_playing", true)   # the board accepts input again
	h.call("tick", 4.9)
	assert_false(_showing(h))
	h.call("tick", 0.1)
	assert_true(_showing(h), "5.0 s after the board accepts input again")


func test_IR110_blocked_by_a_story_scene_or_pop_up_then_clock_starts_at_zero() -> void:
	var h: Object = _hint()
	if h == null:
		return
	h.call("set_blocked", true)   # a story scene, pause or continue pop-up
	h.call("tick", 20.0)
	assert_false(_showing(h), "no hand while a scene is open")
	h.call("set_blocked", false)
	h.call("tick", 4.9)
	assert_false(_showing(h), "the clock started at 0 when it closed")
	h.call("tick", 0.1)
	assert_true(_showing(h))


func test_IR110_armed_booster_counts_as_blocked() -> void:
	var h: Object = _hint()
	if h == null:
		return
	h.call("set_blocked", true)   # Hoof Tap armed
	h.call("tick", 8.0)
	assert_false(_showing(h))


func test_IR110_no_legal_swap_means_no_hand() -> void:
	var h: Object = _hint()
	if h == null:
		return
	h.call("set_hint_available", false)
	h.call("tick", 12.0)
	assert_false(_showing(h))
	h.call("set_hint_available", true)
	assert_true(_showing(h), "the 5 s are already over and a swap exists")


func test_IR110_hint_shows_three_times_with_no_move() -> void:
	var h: Object = _hint()
	if h == null:
		return
	var shown: int = 0
	for round in range(3):
		h.call("tick", 5.0)
		if _showing(h):
			shown += 1
		h.call("touch")
	assert_eq(shown, 3)
	assert_eq(int(h.call("shown_count")), 3, "the clock counts how often the hand appeared")


func test_IR110_not_playing_at_the_start_means_no_hand() -> void:
	var h: Object = NA.make(self, PATH)
	if h == null:
		return
	h.call("tick", 10.0)
	assert_false(_showing(h), "a new clock is not playing until set_playing(true)")
