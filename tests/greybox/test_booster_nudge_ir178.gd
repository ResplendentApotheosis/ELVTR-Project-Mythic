# GUT tests for IR-178 (owner round 9 item 3, 23 Dec 2026; text PROVISIONAL, OQ-266): while a booster's tutorial step is pending (levels 11, 23, 29, 36) a refused swap or piece tap
# shows "Tap the <booster name> first!" and a pointing hand on that booster's button; arming then tapping a cell uses it. The refusal itself is unchanged: no move, no event.
# NEW API (tests/API_CONTRACT.md section 48.3):
#   LevelSession.last_refusal() -> Dictionary    {"reason": "booster_tutorial_pending", "booster": id} of the last refused swap/tap; {} after an accepted move or a use
#   GreyboxScene.booster_nudge: Label            ONE reused node in the prompt band; booster_nudge_text() -> String ("" when hidden); booster_nudge_left() -> float (seconds, 2.0 at a refusal)
#   the pointing hand is the scene's prompt_hand (TutorialHand), shown on the booster's button from the first refusal until the booster is armed or the step is cleared
# The scene's existing intent entry `_do({"action": "swap" | "tap", ...})` is the refusal path under test.
# Check: run res://tests/greybox/test_booster_nudge_ir178.gd.
extends GutTest

const R9 := preload("res://tests/helpers/round9.gd")
const R8 := preload("res://tests/helpers/round8.gd")
const NAMES: Dictionary = {11: ["hoof_tap", "Hoof Tap"], 23: ["tail_slam", "Tail Slam"], 29: ["peach_toss", "Peach Toss"], 36: ["feather_fan", "Feather Fan"]}
const A: Vector2i = Vector2i(3, 3)
const B: Vector2i = Vector2i(4, 3)

var _paths: Array[String] = []


func after_each() -> void:
	for p in _paths:
		R9.cleanup(p)
	_paths = []


func _open(level: int) -> Control:
	var o: Dictionary = await R9.open_scene(self, level)
	_paths.append(o.path)
	return o.scene


func _refuse_swap(scene: Control) -> void:
	scene.call("_do", {"action": "swap", "from": A, "to": B})


func _has_api(scene: Control) -> bool:
	return R9.need_method(self, scene, "booster_nudge_text", "GreyboxScene") and R9.need_method(self, scene, "booster_nudge_left", "GreyboxScene") \
		and R9.need_method(self, scene.get("session"), "last_refusal", "LevelSession")


func _hand_on_button(scene: Control, booster: String) -> bool:
	var hand: Node2D = scene.get("prompt_hand") as Node2D
	var rect: Rect2 = (scene.get("hud") as GreyboxHud).booster_rect(booster)
	return hand.visible and rect.grow(60.0).has_point(hand.global_position)


func test_IR178_T1_level_23_refused_swap_shows_the_nudge_and_a_hand_then_the_nudge_goes_after_2_s() -> void:
	var scene: Control = await _open(23)
	if not _has_api(scene):
		return
	var session: LevelSession = scene.get("session")
	assert_eq(session.booster_tutorial_pending(), "tail_slam", "precondition: the Tail Slam step is pending")
	var h0: int = R8.model_hash(session.board())
	var moves: int = session.moves_left()
	_refuse_swap(scene)
	await get_tree().process_frame
	assert_eq(R8.model_hash(session.board()), h0, "the refusal changes nothing")
	assert_eq(session.moves_left(), moves, "the moves counter stays")
	var ref: Dictionary = session.last_refusal()
	assert_eq(ref.get("reason", ""), "booster_tutorial_pending")
	assert_eq(ref.get("booster", ""), "tail_slam")
	assert_eq(scene.call("booster_nudge_text"), "Tap the Tail Slam first!", "the nudge names the booster")
	assert_true(_hand_on_button(scene, "tail_slam"), "a pointing hand sits on the Tail Slam button")
	var nudge: Control = scene.get("booster_nudge") as Control
	assert_false(nudge.get_global_rect().intersects((scene.get("board_frame") as Control).get_global_rect()), "the nudge is never over the board")
	await get_tree().create_timer(2.1).timeout
	assert_eq(scene.call("booster_nudge_text"), "", "the nudge is gone 2 s later")
	assert_true(_hand_on_button(scene, "tail_slam"), "the hand stays")


func test_IR178_T2_each_unlock_level_names_its_own_booster() -> void:
	for level in [11, 29, 36]:
		var scene: Control = await _open(level)
		if not _has_api(scene):
			return
		var pair: Array = NAMES[level]
		assert_eq((scene.get("session") as LevelSession).booster_tutorial_pending(), pair[0], "level %d: precondition" % level)
		_refuse_swap(scene)
		await get_tree().process_frame
		assert_eq(scene.call("booster_nudge_text"), "Tap the %s first!" % pair[1], "level %d" % level)
		assert_true(_hand_on_button(scene, pair[0]), "level %d: the hand is on %s" % [level, pair[0]])
		scene.queue_free()
		await get_tree().process_frame


func test_IR178_T3_arming_then_tapping_a_cell_fires_the_booster_and_clears_the_step() -> void:
	var scene: Control = await _open(23)
	if not _has_api(scene):
		return
	var session: LevelSession = scene.get("session")
	var stored: int = int(session.hero_booster_state("tail_slam").stored)
	var coins: int = session.coins()
	var moves: int = session.moves_left()
	_refuse_swap(scene)
	await get_tree().process_frame
	(scene.get("hud") as GreyboxHud).booster_pressed.emit("tail_slam")
	assert_eq(session.armed_hero_booster(), "tail_slam", "the button arms it")
	scene.call("_use_hero_booster", Vector2i(4, 4))
	await get_tree().process_frame
	assert_eq(session.booster_tutorial_pending(), "", "the step is cleared")
	assert_eq(int(session.hero_booster_state("tail_slam").stored), stored - 1, "one stored use spent")
	assert_eq(session.coins(), coins, "no coins")
	assert_eq(session.moves_left(), moves, "no move")
	assert_eq(scene.call("booster_nudge_text"), "", "the nudge is removed in that frame")
	assert_false(_hand_on_button(scene, "tail_slam"), "and so is the hand")


func test_IR178_T4_two_refusals_half_a_second_apart_reuse_one_node_and_restart_the_timer() -> void:
	var scene: Control = await _open(23)
	if not _has_api(scene):
		return
	_refuse_swap(scene)
	await get_tree().process_frame
	var nodes: int = R9.subtree(scene)
	var node: Object = scene.get("booster_nudge")
	await get_tree().create_timer(0.5).timeout
	var left: float = float(scene.call("booster_nudge_left"))
	assert_lt(left, 1.7, "the first timer has run down (%.2f)" % left)
	_refuse_swap(scene)
	await get_tree().process_frame
	assert_gt(float(scene.call("booster_nudge_left")), 1.9, "a new refusal restarts the 2.0 s")
	assert_eq(R9.subtree(scene), nodes, "no node is added (IR-173)")
	assert_same(scene.get("booster_nudge"), node, "the same node")


func test_IR178_T5_a_refused_swap_on_a_level_with_no_step_shows_no_nudge() -> void:
	var scene: Control = await _open(24)
	if not _has_api(scene):
		return
	var session: LevelSession = scene.get("session")
	assert_eq(session.booster_tutorial_pending(), "", "precondition: no step on level 24")
	scene.call("_do", {"action": "swap", "from": Vector2i(0, 0), "to": Vector2i(1, 0)})   # no match: the soft swap-back
	await get_tree().process_frame
	assert_eq(scene.call("booster_nudge_text"), "", "no nudge")
	assert_true(session.last_refusal().is_empty() or session.last_refusal().get("reason", "") != "booster_tutorial_pending", "not a tutorial refusal")


func test_IR178_T6_level_36_with_a_refused_swap_also_offers_skip_and_skip_clears_nudge_and_hand() -> void:
	var scene: Control = await _open(36)
	if not _has_api(scene):
		return
	var session: LevelSession = scene.get("session")
	_refuse_swap(scene)
	await get_tree().process_frame
	assert_eq(scene.call("booster_nudge_text"), "Tap the Feather Fan first!")
	if session.booster_tutorial_skippable():
		assert_true(session.skip_booster_tutorial(), "Skip works")
		scene.call("_update_prompt")
		await get_tree().process_frame
		assert_eq(scene.call("booster_nudge_text"), "", "Skip clears the nudge")
		assert_false(_hand_on_button(scene, "feather_fan"), "and the hand")
	else:
		pass_test("the Fan can change something on this board, so no Skip is offered (IR-119); the Skip case is covered by the IR-119 tests")


func test_IR178_T7_a_piece_tap_while_pending_shows_the_same_nudge_and_changes_nothing() -> void:
	var scene: Control = await _open(29)
	if not _has_api(scene):
		return
	var session: LevelSession = scene.get("session")
	var h0: int = R8.model_hash(session.board())
	scene.call("_do", {"action": "tap", "cell": Vector2i(4, 4)})
	await get_tree().process_frame
	assert_eq(scene.call("booster_nudge_text"), "Tap the Peach Toss first!")
	assert_eq(R8.model_hash(session.board()), h0, "the model state hash is equal before and after")
