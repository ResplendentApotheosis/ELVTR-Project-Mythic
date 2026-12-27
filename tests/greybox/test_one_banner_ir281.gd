# GUT tests for IR-281 (owner playtest 27 Dec 2026, level 29 "the Peach Toss banner shows a second banner behind it"; OQ-350 Option A, AI default:
# the NEWEST banner replaces the older one, the older is not shown again). At most one banner is visible in any frame. The banners are the
# scene's PromptBubble (hero prompt / idle line) and BoosterNudge (IR-178 text). No new API: reads GreyboxScene.prompt_bubble and .booster_nudge.
# Check: run res://tests/greybox/test_one_banner_ir281.gd.
extends GutTest

const R9 := preload("res://tests/helpers/round9.gd")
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


func _visible_banners(scene: Control) -> Array[String]:
	var out: Array[String] = []
	if (scene.get("prompt_bubble") as Control).visible:
		out.append("PromptBubble")
	var nudge: Control = scene.get("booster_nudge") as Control
	if nudge != null and nudge.visible:
		out.append("BoosterNudge")
	return out


## Waits (up to 4 s) for the level's hero prompt. False if none showed.
func _wait_for_prompt(scene: Control) -> bool:
	var until: int = Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < until:
		if (scene.get("prompt_bubble") as Control).visible:
			return true
		await get_tree().process_frame
	return false


func _refuse(scene: Control) -> void:
	scene.call("_do", {"action": "swap", "from": A, "to": B})


func test_IR281_T1_level_29_prompt_then_refused_swap_shows_one_banner_the_nudge() -> void:
	var scene: Control = await _open(29)
	var got: bool = await _wait_for_prompt(scene)
	assert_true(got, "precondition: level 29 shows its Peach Toss prompt")
	assert_eq(_visible_banners(scene).size(), 1, "one banner before the refusal")
	_refuse(scene)
	for i in range(30):
		assert_lte(_visible_banners(scene).size(), 1, "frame %d after the refusal: at most one banner (%s)" % [i, str(_visible_banners(scene))])
		await get_tree().process_frame
	assert_eq(scene.call("booster_nudge_text"), "Tap the Peach Toss first!", "the nudge text is whole")
	assert_eq(_visible_banners(scene), ["BoosterNudge"] as Array[String], "the nudge shows alone; the older prompt is gone")


func test_IR281_T1b_the_replaced_prompt_is_not_shown_again_while_the_nudge_shows() -> void:
	var scene: Control = await _open(29)
	var got: bool = await _wait_for_prompt(scene)
	assert_true(got, "precondition: prompt shown")
	_refuse(scene)
	var until: int = Time.get_ticks_msec() + 1800   # the nudge lasts 2 s
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		assert_lte(_visible_banners(scene).size(), 1, "never two banners at once")


func test_IR281_T2_prompt_visible_then_6_s_of_idle_never_draws_a_second_banner() -> void:
	var scene: Control = await _open(29)
	var got: bool = await _wait_for_prompt(scene)
	assert_true(got, "precondition: prompt shown")
	var speaker: String = (scene.get("prompt_bubble") as PromptBubble).speaker()
	var until: int = Time.get_ticks_msec() + 6000   # the idle hint fires after 5 s
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		assert_lte(_visible_banners(scene).size(), 1, "at most one banner while the idle hint timer fires")
	var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
	if bubble.visible:
		assert_eq(bubble.speaker(), speaker, "the prompt was not overwritten by an idle line")


func test_IR281_T3_two_banners_requested_in_the_same_frame_show_the_later_one_whole() -> void:
	var scene: Control = await _open(29)
	var got: bool = await _wait_for_prompt(scene)
	assert_true(got, "precondition: prompt shown")
	scene.call("_show_booster_nudge", "hoof_tap")
	scene.call("_show_booster_nudge", "peach_toss")
	await get_tree().process_frame
	assert_eq(_visible_banners(scene).size(), 1, "one banner after two requests in one frame")
	assert_eq(scene.call("booster_nudge_text"), "Tap the Peach Toss first!", "the later one, with no words cut")


func test_IR281_T4_ten_replacements_never_show_two_and_none_is_left_after_hide() -> void:
	var scene: Control = await _open(29)
	var got: bool = await _wait_for_prompt(scene)
	assert_true(got, "precondition: prompt shown")
	var names: Array = ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]
	for i in range(10):
		scene.call("_show_booster_nudge", names[i % 4])
		assert_lte(_visible_banners(scene).size(), 1, "replacement %d: at most one banner (%s)" % [i, str(_visible_banners(scene))])
		await get_tree().process_frame
		assert_lte(_visible_banners(scene).size(), 1, "replacement %d, next frame" % i)
	scene.call("_clear_booster_nudge")
	scene.call("_clear_prompt_views")
	assert_eq(_visible_banners(scene).size(), 0, "none left after hiding")
