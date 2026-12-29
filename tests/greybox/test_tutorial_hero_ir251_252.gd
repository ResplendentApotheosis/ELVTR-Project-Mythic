# GUT tests for IR-251 (hero height 0.52 of the board height, 0.48 to 0.56, CHANGED 29 Dec 2026), IR-252 (hero side away from the target, overlap at most ONE board column at 412x915 and 538x802 and 390x844, 540x960, 820x1180,
# never over the target, pointer or banner; the banner may lie over the bottom board rows but never over a booster button, a target cell, the pointer or the hero), IR-255 (closing line, same hero rules) in stages 1 and 5.
# NEW API (tests/API_CONTRACT.md section 54.2), all in view pixels:
#   PromptBubble.hero_rect() -> Rect2        the hero's OPAQUE pixels' rectangle as drawn (scaled, mirrored), not the transparent canvas
#   PromptBubble.hero_side() -> String       "left" or "right": the side of the board's centre line the hero stands on
#   PromptBubble.shown_text() -> String      the words on the banner now
#   GreyboxScene.pointer_info() -> Dictionary  (section 54.1)
# Check: run this file; it fails today (the hero is about 0.33 of the board height and sits over the dialogue box).
extends "res://tests/helpers/tutorial_view_base.gd"

const HEROES: Array[String] = ["Kancil", "Binturong", "Red Panda", "Peafowl", "Monkey"]


func _bubble(scene: Control) -> PromptBubble:
	return scene.get("prompt_bubble") as PromptBubble


func _has_hero_api(scene: Control) -> bool:
	var b: PromptBubble = _bubble(scene)
	for fn in ["hero_rect", "hero_side", "shown_text"]:
		if not b.has_method(fn):
			fail_test("missing API: PromptBubble.%s() (API_CONTRACT.md section 54.2)" % fn)
			return false
	return true


## The expected side by IR-252: target in the right half -> left; left half -> right; exactly on the centre line or no target -> left.
func _expected_side(scene: Control) -> String:
	var x: float = target_x(scene)
	if is_nan(x):
		return "left"
	var cx: float = board_rect(scene).get_center().x
	if absf(x - cx) < 0.5:
		return "left"
	return "right" if x < cx else "left"


## Every check of stage 1 / stage 5 on the banner that shows now.
func _check_hero(scene: Control, vp: Vector2, label: String) -> void:
	var bubble: PromptBubble = _bubble(scene)
	assert_true(bubble.visible, "%s: a banner shows" % label)
	if not _has_hero_api(scene):
		return
	var board: Rect2 = board_rect(scene)
	var hero: Rect2 = bubble.call("hero_rect")
	assert_gt(hero.size.y, 0.0, "%s: the hero has an opaque rectangle" % label)
	# IR-251
	var ratio: float = hero.size.y / board.size.y
	print("hero_ratio %s value=%.3f overlap_px=%.1f column_px=%.1f" % [label, ratio, maxf(hero.intersection(board).size.x, 0.0), cell_px(scene)])
	assert_gte(ratio, 0.48 - 0.0001, "%s: hero height / board height = %.3f is at least 0.48 (IR-251, 29 Dec 2026; the old 0.65 is withdrawn)" % [label, ratio])
	assert_lte(ratio, 0.56 + 0.0001, "%s: hero height / board height = %.3f is at most 0.56" % [label, ratio])
	assert_true(Rect2(Vector2.ZERO, vp).grow(0.5).encloses(hero), "%s: the hero's opaque rectangle %s is inside the viewport %s" % [label, hero, vp])
	# IR-252 side
	assert_eq(String(bubble.call("hero_side")), _expected_side(scene), "%s: the hero stands on the side away from the target (prompt %s)" % [label, showing_id(scene)])
	var side_by_x: String = "left" if hero.get_center().x < board.get_center().x else "right"
	assert_eq(side_by_x, String(bubble.call("hero_side")), "%s: hero_side agrees with where the picture is drawn" % label)
	# IR-252 overlap (FIRM, owner 28 Dec; checked at 412x915 and 538x802 and the three other sizes, 29 Dec 2026): the hero covers at most ONE board column sideways
	var overlap_w: float = maxf(hero.intersection(board).size.x, 0.0)
	assert_lte(overlap_w, cell_px(scene) + 0.5, "%s: the hero covers %.1f px of the board's width, at most one column (%.1f px)" % [label, overlap_w, cell_px(scene)])
	# the banner (box + ribbon) may lie over the BOTTOM board rows (29 Dec 2026) but never over a target cell, the hero or a booster button
	var box: Rect2 = bubble.call("box_rect")
	var ribbon: Rect2 = bubble.call("ribbon_rect")
	var banner: Rect2 = box.merge(ribbon)
	assert_lte(area(banner.intersection(hero)), 0.01, "%s: the banner does not cover the hero" % label)
	for r in booster_rects(scene):
		assert_lte(area(banner.intersection(r)), 0.01, "%s: the banner does not cover a booster button %s" % [label, r])
	# never over a target cell or the pointer
	var target: Dictionary = prompt_target(scene)
	for c in target.get("cells", []):
		assert_lte(area(hero.intersection(cell_rect(scene, c))), 0.01, "%s: the hero does not cover target cell %s" % [label, c])
		assert_lte(area(banner.intersection(cell_rect(scene, c))), 0.01, "%s: the banner does not cover target cell %s" % [label, c])
	var kind: String = String(target.get("kind", "none"))
	if kind == "button" or kind == "button+cell":
		var br: Rect2 = (scene.get("hud") as GreyboxHud).booster_rect(String(target.get("button", "")))
		if br.size.x > 0.0:
			assert_lte(area(hero.intersection(br)), 0.01, "%s: the hero does not cover the booster button" % label)
	var p: Dictionary = pointer(scene)
	if bool(p.get("visible", false)):
		for key in ["arrow_rect", "hand_rect"]:
			var r: Rect2 = p.get(key, Rect2())
			assert_lte(area(hero.intersection(r)), 0.01, "%s: the hero does not cover the pointer's %s" % [label, key])
			assert_lte(area(banner.intersection(r)), 0.01, "%s: the banner does not cover the pointer's %s" % [label, key])


func _pass_to_prompt(scene: Control, id: String) -> bool:
	var session: LevelSession = scene.get("session") as LevelSession
	var guard: int = 0
	while showing_id(scene) != id and guard < 8:
		session.dismiss_tutorial_prompt()
		await frames(scene, 3)
		guard += 1
	return showing_id(scene) == id


# ---------------------------------------------------------------- IR-251 height ratio, IR-252 side and overlap: every named hero at all five sizes

func test_IR251_IR252_level_1_kancil_first_move_banner_at_all_five_sizes() -> void:
	for i in range(SIZES5.size()):
		var scene: Control = await open_live(1, SIZES5[i])
		assert_true(await _pass_to_prompt(scene, "1.first_move"), "level 1: 1.first_move shows")
		await frames(scene, 20)   # past the 0.3 s enter animation
		assert_eq(_bubble(scene).speaker(), "Kancil")
		_check_hero(scene, SIZES5[i], "1.first_move (Kancil) at %s" % SIZES5_NAMES[i])


func test_IR252_level_1_hint_cells_2_5_and_3_5_are_in_the_left_half_so_the_hero_is_right_of_the_board_centre() -> void:
	for i in range(SIZES5.size()):
		var scene: Control = await open_live(1, SIZES5[i])
		assert_true(await _pass_to_prompt(scene, "1.first_move"))
		await frames(scene, 20)
		if not _has_hero_api(scene):
			return
		var hero: Rect2 = _bubble(scene).call("hero_rect")
		assert_gt(hero.get_center().x, board_rect(scene).get_center().x, "%s: the hero's centre x is right of the board's centre x" % SIZES5_NAMES[i])
		assert_eq(String(_bubble(scene).call("hero_side")), "right")


func test_IR251_IR252_level_1_start_banner_targets_the_swap_cells_in_the_left_half_so_the_hero_is_on_the_right() -> void:
	for i in range(SIZES5.size()):
		var scene: Control = await open_live(1, SIZES5[i])
		assert_eq(showing_id(scene), "1.start")
		await frames(scene, 20)
		_check_hero(scene, SIZES5[i], "1.start (Red Panda, swap cells (2,5),(3,5)) at %s" % SIZES5_NAMES[i])
		if _has_hero_api(scene):
			# IR-124, IR-149, IR-250: 1.start points at the swap cells, in the left half, so the hero stands on the right
			assert_eq(String(_bubble(scene).call("hero_side")), "right", "%s: target in the left half = hero on the right" % SIZES5_NAMES[i])


func test_IR251_IR252_level_11_kancil_hoof_tap_unlock_banner_at_all_five_sizes() -> void:
	for i in range(SIZES5.size()):
		var scene: Control = await open_live(11, SIZES5[i])
		assert_eq(showing_id(scene), "11.unlock")
		await frames(scene, 20)
		_check_hero(scene, SIZES5[i], "11.unlock (Kancil) at %s" % SIZES5_NAMES[i])


func test_IR251_IR252_level_23_binturong_tail_slam_unlock_banner_at_all_five_sizes() -> void:
	for i in range(SIZES5.size()):
		var scene: Control = await open_live(23, SIZES5[i])
		assert_eq(showing_id(scene), "23.unlock")
		await frames(scene, 20)
		_check_hero(scene, SIZES5[i], "23.unlock (Binturong) at %s" % SIZES5_NAMES[i])


func test_IR251_IR252_level_29_red_panda_peach_toss_banners_at_all_five_sizes() -> void:
	for i in range(SIZES5.size()):
		var scene: Control = await open_live(29, SIZES5[i])
		assert_eq(showing_id(scene), "29.unlock")
		await frames(scene, 20)
		_check_hero(scene, SIZES5[i], "29.unlock (Red Panda) at %s" % SIZES5_NAMES[i])
		(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
		scene.call("_on_hero_button", "peach_toss")
		assert_true(await until(scene, func() -> bool: return showing_id(scene) == "29.tap_piece"), "29.tap_piece shows once the button is armed")
		await frames(scene, 20)
		_check_hero(scene, SIZES5[i], "29.tap_piece at %s" % SIZES5_NAMES[i])


func test_IR251_IR252_level_29_target_in_the_right_half_puts_the_hero_on_the_left() -> void:
	var scene: Control = await open_live(29, SIZES5[0])
	await frames(scene, 20)
	if not _has_hero_api(scene):
		return
	var x: float = target_x(scene)
	assert_false(is_nan(x), "the Peach Toss button has a place")
	var cx: float = board_rect(scene).get_center().x
	if x > cx:
		assert_eq(String(_bubble(scene).call("hero_side")), "left", "target (button) in the right half -> hero on the left")
	else:
		assert_eq(String(_bubble(scene).call("hero_side")), "right", "target (button) in the left half -> hero on the right")


func test_IR251_IR252_level_36_peafowl_feather_fan_unlock_banner_at_all_five_sizes() -> void:
	for i in range(SIZES5.size()):
		var scene: Control = await open_live(36, SIZES5[i])
		assert_eq(showing_id(scene), "36.unlock")
		await frames(scene, 20)
		_check_hero(scene, SIZES5[i], "36.unlock (Peafowl) at %s" % SIZES5_NAMES[i])


func test_IR251_the_monkey_at_level_26_has_the_same_height_ratio() -> void:
	for i in [0, 1, 3]:
		var scene: Control = await open_live(26, SIZES5[i])
		assert_eq(showing_id(scene), "26.start")
		await frames(scene, 20)
		_check_hero(scene, SIZES5[i], "26.start (Monkey) at %s" % SIZES5_NAMES[i])


func test_IR252_the_hero_overlap_of_the_board_is_at_most_one_column_at_the_primary_sizes_and_the_other_three() -> void:
	# CHANGED 29 Dec 2026: no more pending. Heroes of levels 1, 11, 23, 29, 36 and the Monkey (26) at all five sizes, the cap measured sideways.
	for level in [1, 11, 23, 29, 36, 26]:
		for i in range(SIZES5.size()):
			var scene: Control = await open_live(level, SIZES5[i])
			await frames(scene, 20)
			if not _has_hero_api(scene):
				return
			var hero: Rect2 = _bubble(scene).call("hero_rect")
			var overlap_w: float = maxf(hero.intersection(board_rect(scene)).size.x, 0.0)
			assert_lte(overlap_w, cell_px(scene) + 0.5, "level %d at %s: hero overlap %.1f px is at most one column %.1f px" % [level, SIZES5_NAMES[i], overlap_w, cell_px(scene)])


## IR-251 test 5: every tutorial hero in every tutorial uses the same factor: at 540x960 each is 0.52 +- 0.04, no tutorial keeps a larger hero.
func test_IR251_5_every_hero_of_every_tutorial_level_uses_the_same_factor_at_540x960() -> void:
	var vp: Vector2 = SIZES5[3]
	for level in tutorial_levels():
		var scene: Control = await open_live(level, vp)
		await frames(scene, 20)
		if showing_id(scene) == "" or not _bubble(scene).visible:
			continue   # a level whose first prompt is not a hero banner at once
		if not _has_hero_api(scene):
			return
		var hero: Rect2 = _bubble(scene).call("hero_rect")
		if hero.size.y <= 0.0:
			continue
		var ratio: float = hero.size.y / board_rect(scene).size.y
		print("hero_ratio level=%d prompt=%s size=540x960 value=%.3f" % [level, showing_id(scene), ratio])
		assert_almost_eq(ratio, 0.52, 0.04 + 0.0001, "level %d (%s, %s): hero ratio %.3f is 0.52 +- 0.04 (IR-251 test 5)" % [level, showing_id(scene), _bubble(scene).speaker(), ratio])
		assert_lte(ratio, 0.56 + 0.0001, "level %d: no tutorial keeps a larger hero" % level)


# ---------------------------------------------------------------- IR-255 / stage 5: the closing hero

func test_IR255_level_1_first_match_shows_the_kancil_closing_line_from_the_file_and_a_touch_dismisses_it() -> void:
	var scene: Control = await open_live(1, SIZES5[0])
	var session: LevelSession = scene.get("session") as LevelSession
	assert_true(await _pass_to_prompt(scene, "1.first_move"))
	session.dismiss_tutorial_prompt()
	await frames(scene, 3)
	var moves0: int = session.moves_left()
	session.swap(Vector2i(2, 5), Vector2i(3, 5))
	assert_true(await until(scene, func() -> bool: return showing_id(scene) == "1.after_first_match", 1200), "after the settle the closing banner 1.after_first_match shows")
	await frames(scene, 20)
	if not _has_hero_api(scene):
		return
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial/prompts.json")) as Dictionary
	var line: String = String((((file.levels as Dictionary)["1"] as Dictionary).after_first_match as Dictionary).text)
	assert_eq(String(_bubble(scene).call("shown_text")), line, "the closing text is the file's, unchanged")
	assert_eq(_bubble(scene).speaker(), "Kancil")
	assert_eq(stage(scene), 5, "this is stage 5")
	_check_hero(scene, SIZES5[0], "closing banner of level 1")
	var moves_after_swap: int = session.moves_left()
	session.dismiss_tutorial_prompt()
	await frames(scene, 6)
	assert_eq(session.moves_left(), moves_after_swap, "dismissing the closing banner spends no move")
	assert_eq(moves_after_swap, moves0 - 1, "the swap itself cost one move")
	assert_false(_bubble(scene).visible, "the banner is gone")


func test_IR255_closing_banners_of_levels_11_23_29_36_follow_the_hero_height_and_side_rules() -> void:
	for level in [11, 23, 29, 36]:
		var vp: Vector2 = SIZES5[0]
		var scene: Control = await open_live(level, vp)
		var session: LevelSession = scene.get("session") as LevelSession
		session.dismiss_tutorial_prompt()
		await frames(scene, 3)
		var booster: String = String(BOOSTER_OF[level])
		scene.call("_on_hero_button", booster)
		await frames(scene, 3)
		if booster != "feather_fan":
			session.dismiss_tutorial_prompt()
			await frames(scene, 3)
			# tap the cell the pointer actually shows (level 11's (3,3) is a lantern cell)
			var tcells: Array = pointer(scene).get("cells", [])
			var tap: Vector2i = Vector2i(3, 3)
			if tcells.size() > 0:
				tap = tcells[0] as Vector2i
			await tap_cell(scene, tap)
			if level == 29:
				await frames(scene, 3)
				session.dismiss_tutorial_prompt()
				session.pick_line("row")
		var closing: String = "%d.%s" % [level, "after_first_tap" if level == 11 else "after_first_use"]
		assert_true(await until(scene, func() -> bool: return showing_id(scene) == closing, 1200), "level %d: %s shows after the settle" % [level, closing])
		await frames(scene, 20)
		_check_hero(scene, vp, "closing banner of level %d" % level)


func test_IR255_a_step_with_no_after_moment_shows_no_closing_frame() -> void:
	var scene: Control = await open_live(2, SIZES5[0])   # level 2 has only "start"
	var session: LevelSession = scene.get("session") as LevelSession
	session.dismiss_tutorial_prompt()
	await frames(scene, 3)
	var hint: Array = (session.attempt.tutorial as Dictionary).get("hint_cells", [])
	if hint.size() == 2:
		session.swap(Vector2i(int(hint[0][0]), int(hint[0][1])), Vector2i(int(hint[1][0]), int(hint[1][1])))
	await frames(scene, 90)
	assert_eq(showing_id(scene), "", "no closing prompt shows on a level whose file has no after_* moment")
	assert_false(_bubble(scene).visible, "no banner")
