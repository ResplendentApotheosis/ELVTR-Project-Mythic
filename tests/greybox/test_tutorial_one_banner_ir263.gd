# GUT tests for IR-263 (NEW 28 Dec 2026): at most one tutorial banner exists in any frame; a new banner replaces the old one in the same frame, with no
# overlap and no doubled text. Level 29 (Peach Toss banner, then 29.tap_piece) is the named failing case.
# NEW API (tests/API_CONTRACT.md section 54.3):
#   PromptBubble.shown_text() -> String
#   GreyboxScene.show_tutorial_banner(speaker: String, text: String) -> void   shows a banner on the tutorial layer through the same path as a due prompt;
#                                                                              if one is showing, it is replaced in that call (no second node)
# Banners are counted by walking the scene tree for PromptBubble nodes; "exists" = any node (visible or not) must be at most 1 in total.
# Check: run this file.
extends "res://tests/helpers/tutorial_view_base.gd"


func _text_of(file: Dictionary, level: String, moment: String) -> String:
	return String((((file.levels as Dictionary)[level] as Dictionary)[moment] as Dictionary).text)


func test_IR263_level_29_next_prompt_replaces_the_peach_toss_banner_with_one_banner_in_every_frame() -> void:
	var scene: Control = await open_live(29, SIZES[0])
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial/prompts.json")) as Dictionary
	assert_eq(showing_id(scene), "29.unlock")
	assert_eq(visible_banners(scene).size(), 1, "one banner shows")
	# arm the button WITHOUT dismissing the banner by hand: the next prompt (29.tap_piece) becomes due while the old one shows
	scene.call("_on_hero_button", "peach_toss")
	var saw_new: bool = false
	for i in range(60):
		await frames(scene, 1)
		assert_lte(visible_banners(scene).size(), 1, "frame %d: at most one banner is visible" % i)
		assert_lte(all_banner_nodes(scene).size(), 1, "frame %d: at most one banner node exists" % i)
		for b in visible_banners(scene):
			if not b.has_method("shown_text"):
				fail_test("missing API: PromptBubble.shown_text() (API_CONTRACT.md section 54.3)")
				return
			var text: String = String(b.call("shown_text"))
			assert_false(text.contains(_text_of(file, "29", "unlock")) and text.contains(_text_of(file, "29", "tap_piece")), "frame %d: the text is not doubled" % i)
			if showing_id(scene) == "29.tap_piece":
				assert_eq(text, _text_of(file, "29", "tap_piece"), "frame %d: only the new prompt's text shows" % i)
				saw_new = true
		if get_fail_count() > 4:
			return
	assert_true(saw_new or showing_id(scene) != "29.tap_piece", "the new prompt's banner was shown (or nothing is due)")


func test_IR263_two_prompts_in_the_same_frame_show_one_banner_the_later_one() -> void:
	var scene: Control = await open_live(29, SIZES[0])
	if not scene.has_method("show_tutorial_banner"):
		fail_test("missing API: GreyboxScene.show_tutorial_banner(speaker, text) (API_CONTRACT.md section 54.3)")
		return
	scene.call("show_tutorial_banner", "Red Panda", "First line of the first prompt.")
	scene.call("show_tutorial_banner", "Kancil", "Second prompt, later in the same frame.")
	assert_lte(visible_banners(scene).size(), 1, "right away: one visible banner")
	await get_tree().process_frame
	assert_eq(visible_banners(scene).size(), 1, "one banner after the frame")
	assert_eq(all_banner_nodes(scene).size(), 1, "one banner node in total")
	var b: Node = visible_banners(scene)[0]
	assert_eq(String(b.call("shown_text")), "Second prompt, later in the same frame.", "the later prompt's text only")
	assert_eq(String(b.call("speaker")), "Kancil")


func test_IR263_a_banner_dismissed_by_touch_then_a_new_one_leaves_no_node_from_the_first() -> void:
	var scene: Control = await open_live(1, SIZES[0])
	assert_eq(showing_id(scene), "1.start")
	(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
	await frames(scene, 20)
	await until(scene, func() -> bool: return showing_id(scene) == "1.first_move", 30)
	await frames(scene, 20)
	assert_lte(all_banner_nodes(scene).size(), 1, "no leftover node from 1.start")
	assert_lte(visible_banners(scene).size(), 1, "one visible banner")
	if scene.has_method("show_tutorial_banner"):
		scene.call("show_tutorial_banner", "Monkey", "Some narration line.")
		scene.call("show_tutorial_banner", "Monkey", "A newer narration line.")
		await frames(scene, 20)
		assert_lte(all_banner_nodes(scene).size(), 1, "narration banners share the one banner")
		assert_lte(visible_banners(scene).size(), 1)
	else:
		fail_test("missing API: GreyboxScene.show_tutorial_banner(speaker, text) (API_CONTRACT.md section 54.3)")


func test_IR263_the_closing_banner_replaces_a_banner_still_showing() -> void:
	var scene: Control = await open_live(1, SIZES[0])
	var session: LevelSession = scene.get("session") as LevelSession
	var guard: int = 0
	while showing_id(scene) != "1.first_move" and guard < 6:
		session.dismiss_tutorial_prompt()
		await frames(scene, 3)
		guard += 1
	session.dismiss_tutorial_prompt()
	await frames(scene, 3)
	session.swap(Vector2i(2, 5), Vector2i(3, 5))
	for i in range(160):
		await frames(scene, 1)
		assert_lte(visible_banners(scene).size(), 1, "frame %d: one banner at most" % i)
		assert_lte(all_banner_nodes(scene).size(), 1, "frame %d: one banner node at most" % i)
		if get_fail_count() > 4 or showing_id(scene) == "1.after_first_match":
			break
	assert_eq(showing_id(scene), "1.after_first_match", "the closing banner showed")
