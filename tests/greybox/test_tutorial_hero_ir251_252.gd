# GUT tests for IR-325 (29 Dec 2026, OWNER DECISION, REPLACES IR-251 and IR-252; the file keeps its old name): the tutorial hero comes out at the start of the level on the side OPPOSITE the move,
# may cover board cells (no one-column cap, no placement above the board, the banner may cover it) but never a cell of the move (swapped cells, tapped cell, booster target, Peach Toss pop-up and
# line arrows), and is drawn at 0.80 x HERO_PICTURE_SCALE (IR-346, 30 Dec: the opaque-height 0.52 check and ORIGINAL_HERO_SCALE are removed). IR-255 (closing line) uses the same checks in stage 5.
# Checked at 412x915 and 538x802 (primary) plus the three other sizes. WITHDRAWN here: the old one-column cap test, "the banner never covers the hero", "the hero stands above the board".
# NEW API (tests/API_CONTRACT_b.md section L): PromptBubble.ORIGINAL_HERO_SCALE, PromptBubble.hero_scale() -> float; existing: hero_rect(), hero_side(), shown_text(), pointer_info().
# Check: run this file with -gselect=test_tutorial_hero_ir251_252.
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


## IR-325: every rectangle of "the move" on screen now: the target cells, the pointer's helping-swap cells, and for Peach Toss the pop-up and its line arrows.
func _move_rects(scene: Control) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c in prompt_target(scene).get("cells", []):
		out.append(cell_rect(scene, c))
	for c in pointer(scene).get("cells", []):
		out.append(cell_rect(scene, c))
	var session: LevelSession = scene.get("session") as LevelSession
	if session.line_choice_cell() != LevelSession.NO_CELL:
		var popups: GreyboxPopups = scene.get("popups") as GreyboxPopups
		out.append(popups.line_popup.get_global_rect())
		for line in popups.line_buttons:
			out.append((popups.line_buttons[line] as Control).get_global_rect())
	return out


## The constants the contract asks for (API_CONTRACT_b.md section L): PromptBubble.ORIGINAL_HERO_SCALE; PromptBubble.hero_scale() -> float; no HERO_ABOVE_BOARD.
func _bubble_consts() -> Dictionary:
	return (load("res://scenes/greybox/prompt_bubble.gd") as GDScript).get_script_constant_map()


## Every check of stage 1 / stage 5 on the banner that shows now (IR-325, IR-326 test 2).
func _check_hero(scene: Control, vp: Vector2, label: String) -> void:
	var bubble: PromptBubble = _bubble(scene)
	assert_true(bubble.visible, "%s: a banner shows" % label)
	if not _has_hero_api(scene):
		return
	var board: Rect2 = board_rect(scene)
	var hero: Rect2 = bubble.call("hero_rect")
	assert_gt(hero.size.y, 0.0, "%s: the hero has an opaque rectangle" % label)
	# CHANGED 30 Dec 2026 (IR-346): the opaque-height ratio check (0.52 +- 0.04) is REMOVED; the size is read from the 512 px canvas only (test_hero_scale_ir346.gd)
	assert_true(Rect2(Vector2.ZERO, vp).grow(0.5).encloses(hero), "%s: the hero's opaque rectangle %s is inside the viewport %s" % [label, hero, vp])
	# IR-325 side: opposite the move; exactly on the centre line or no target: left
	assert_eq(String(bubble.call("hero_side")), _expected_side(scene), "%s: the hero stands on the side opposite the move (prompt %s)" % [label, showing_id(scene)])
	var side_by_x: String = "left" if hero.get_center().x < board.get_center().x else "right"
	assert_eq(side_by_x, String(bubble.call("hero_side")), "%s: hero_side agrees with where the picture is drawn" % label)
	# IR-325 test 5: the hero is not placed above the board (the old 0.52-above-the-board design is removed)
	assert_gte(hero.position.y, board.position.y - 0.5, "%s: the hero's top %.1f is not above the board's top %.1f (no placement above the board)" % [label, hero.position.y, board.position.y])
	# IR-325 / IR-326 test 2: never over a cell of the move; any other cell, the banner over the hero or a booster is NOT a failure
	var banner: Rect2 = (bubble.call("box_rect") as Rect2).merge(bubble.call("ribbon_rect") as Rect2)
	for r in _move_rects(scene):
		assert_lte(area(hero.intersection(r)), 0.01, "%s: the hero does not cover the move rect %s" % [label, r])
		assert_lte(area(banner.intersection(r)), 0.01, "%s: the banner does not cover the move rect %s" % [label, r])
	var kind: String = String(prompt_target(scene).get("kind", "none"))
	if kind == "button" or kind == "button+cell":
		var br: Rect2 = (scene.get("hud") as GreyboxHud).booster_rect(String(prompt_target(scene).get("button", "")))
		if br.size.x > 0.0:
			assert_lte(area(hero.intersection(br)), 0.01, "%s: the hero does not cover the booster button of the move" % label)
	# IR-325 test 4 (CHANGED 30 Dec 2026, IR-346): the drawn scale is 0.80 x HERO_PICTURE_SCALE (the Monkey 1.4 times), read from the canvas; measured in test_hero_scale_ir346.gd
	var consts: Dictionary = _bubble_consts()
	var hs: Dictionary = (load("res://src/presentation/hero_scale.gd") as GDScript).get_script_constant_map() if FileAccess.file_exists("res://src/presentation/hero_scale.gd") else {}
	if not hs.has("HERO_PICTURE_SCALE") or not bubble.has_method("hero_scale"):
		fail_test("missing API: HeroScale.HERO_PICTURE_SCALE and PromptBubble.hero_scale() (API_CONTRACT_b.md sections L and T)")
	else:
		assert_almost_eq(float(hs.HERO_PICTURE_SCALE), 0.7225, 0.0001, "IR-357: HERO_PICTURE_SCALE is 0.7225")
		var want: float = 0.80 * float(hs.HERO_PICTURE_SCALE) * (1.4 if bubble.speaker() == "Monkey" else 1.0)
		assert_almost_eq(float(bubble.call("hero_scale")), want, want * 0.001, "%s: hero scale is 0.80 x HERO_PICTURE_SCALE (Monkey x 1.4)" % label)
	assert_false(consts.has("ORIGINAL_HERO_SCALE"), "ORIGINAL_HERO_SCALE is removed (IR-346)")
	assert_false(consts.has("HERO_ABOVE_BOARD"), "the constant HERO_ABOVE_BOARD (the old design) does not exist")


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


## IR-251 test 5 (CHANGED 30 Dec 2026, IR-346): every hero of every tutorial level is drawn at the one scale: 0.80 x HERO_PICTURE_SCALE (Monkey 1.4 times), measured on the picture node at 540x960.
func test_IR251_5_every_hero_of_every_tutorial_level_uses_the_same_factor_at_540x960() -> void:
	var vp: Vector2 = SIZES5[3]
	var hs: Dictionary = (load("res://src/presentation/hero_scale.gd") as GDScript).get_script_constant_map() if FileAccess.file_exists("res://src/presentation/hero_scale.gd") else {}
	if not hs.has("HERO_PICTURE_SCALE"):
		fail_test("missing API: HeroScale.HERO_PICTURE_SCALE (API_CONTRACT_b.md section T)")
		return
	for level in tutorial_levels():
		var scene: Control = await open_live(level, vp)
		await frames(scene, 20)
		if showing_id(scene) == "" or not _bubble(scene).visible:
			continue   # a level whose first prompt is not a hero banner at once
		var tr: TextureRect = _bubble(scene).get("_portrait") as TextureRect
		var got: float = tr.size.x * tr.get_global_transform().get_scale().x / float(tr.texture.get_width())
		var want: float = 0.80 * float(hs.HERO_PICTURE_SCALE) * (1.4 if _bubble(scene).speaker() == "Monkey" else 1.0)
		print("hero_scale level=%d prompt=%s size=540x960 drawn=%.4f want=%.4f" % [level, showing_id(scene), got, want])
		assert_almost_eq(got, want, want * 0.001, "level %d (%s, %s): drawn canvas scale %.4f is %.4f (IR-346)" % [level, showing_id(scene), _bubble(scene).speaker(), got, want])
		var lit: float = 0.578 * clampf(minf(vp.x / 1080.0, vp.y / 1920.0), 0.1, 1.0) * (1.4 if _bubble(scene).speaker() == "Monkey" else 1.0)
		assert_almost_eq(got, lit, lit * 0.001, "level %d: IR-357 literal 0.578 (Monkey 0.8092) x view factor = %.4f" % [level, lit])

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


# ---------------------------------------------------------------- IR-325 additions (29 Dec 2026)

func test_IR325_first_banner_of_levels_1_2_3_6_at_the_primary_sizes_and_390x844() -> void:
	for level in [1, 2, 3, 6]:
		for i in range(3):
			var scene: Control = await open_live(level, SIZES5[i])
			await frames(scene, 20)
			if showing_id(scene) == "":
				fail_test("level %d at %s: no banner shows" % [level, SIZES5_NAMES[i]])
				continue
			_check_hero(scene, SIZES5[i], "level %d %s at %s" % [level, showing_id(scene), SIZES5_NAMES[i]])


func test_IR325_level_29_pick_line_the_hero_never_covers_the_popup_or_its_line_arrows() -> void:
	for i in range(3):
		var scene: Control = await open_level(29, SIZES5[i], ["29.unlock"], boosters_for(29, false))
		scene.call("_on_hero_button", "peach_toss")
		assert_true(await until(scene, func() -> bool: return showing_id(scene) == "29.tap_piece"), "29.tap_piece shows")
		var cell: Vector2i = (prompt_target(scene).get("cells", [Vector2i(3, 3)]) as Array)[0]
		await tap_cell(scene, cell)
		assert_true(await until(scene, func() -> bool: return showing_id(scene) == "29.pick_line"), "29.pick_line shows")
		await frames(scene, 20)
		assert_gt(_move_rects(scene).size(), 4, "the move includes the pop-up and its four line arrows")
		_check_hero(scene, SIZES5[i], "29.pick_line at %s" % SIZES5_NAMES[i])


func test_IR325_4_one_scale_for_the_four_heroes_and_the_monkey_1_4_times() -> void:   # CHANGED 30 Dec 2026 (IR-346): the Monkey is 1.4 times; the four heroes are equal
	var scales: Dictionary = {}
	for level in [11, 23, 29, 36, 26, 1]:
		var scene: Control = await open_live(level, SIZES5[0])
		await frames(scene, 20)
		if not _has_hero_api(scene) or not _bubble(scene).has_method("hero_scale"):
			fail_test("missing API: PromptBubble.hero_scale() (API_CONTRACT_b.md section L)")
			return
		scales["%s (level %d)" % [_bubble(scene).speaker(), level]] = float(_bubble(scene).call("hero_scale"))
	var hero: float = -1.0
	for k in scales:
		if not String(k).begins_with("Monkey"):
			if hero < 0.0:
				hero = float(scales[k])
			assert_almost_eq(float(scales[k]), hero, hero * 0.001, "%s: the same hero scale as the other heroes: %s" % [k, scales])
	var seen_monkey: bool = false
	for k in scales:
		if String(k).begins_with("Monkey"):
			seen_monkey = true
			assert_almost_eq(float(scales[k]), 1.4 * hero, 1.4 * hero * 0.001, "%s is 1.4 times a hero" % k)
	assert_true(seen_monkey, "the Monkey was measured")
