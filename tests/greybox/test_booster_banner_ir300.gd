# GUT tests for IR-300 (28 Dec 2026, owner playtest section 6 item 3): the four hero-booster tutorial banners (levels 11, 23, 29, 36) are large and readable
# and leave the board visible: text at least 18 px at 390 x 844 (scaled with the screen width), banner at least 80 percent of the screen width, the banner and
# ribbon never touch the board, the hero overlaps the board by at most ONE column, the Peach Toss pop-up and its line arrows are never covered, no cut text.
# NEW API (tests/API_CONTRACT_b.md A3): PromptBubble.text_px() -> float, the font height of the words as drawn, in view pixels (font size times the bubble scale).
# Existing: PromptBubble.box_rect(), ribbon_rect(), hero_rect(), text_fits(); GreyboxPopups.line_popup and line_buttons.
# Sizes are PROVISIONAL (OQ-370 default A). Check: run this file with -gselect=test_booster_banner_ir300.
extends "res://tests/helpers/tutorial_view_base.gd"

const MIN_TEXT_PER_WIDTH: float = 18.0 / 390.0   # 18 px on the 390 px wide reference screen
const MIN_BANNER_SHARE: float = 0.80
const SIZE_INDEXES: Array[int] = [1, 0, 3]   # 390x844, 540x960, 820x1180


func _bubble(scene: Control) -> PromptBubble:
	return scene.get("prompt_bubble") as PromptBubble


func _check(scene: Control, vp: Vector2, label: String) -> void:
	var b: PromptBubble = _bubble(scene)
	assert_true(b.visible, "%s: the banner shows" % label)
	for fn in ["text_px", "box_rect", "ribbon_rect", "hero_rect", "text_fits"]:
		if not b.has_method(fn):
			fail_test("missing API: PromptBubble.%s() (API_CONTRACT_b.md A3)" % fn)
			return
	var board: Rect2 = board_rect(scene)
	var px: float = float(b.call("text_px"))
	if not vp.is_equal_approx(SIZES[1]):   # only 390x844 stays live
		pending("OQ-327 owner decision pending: at the bigger sizes the IR-161 band above the booster row is ~127 px, too small for 18 px text at 80%% width (%s)" % label)
	else:
		assert_gte(px / vp.x, MIN_TEXT_PER_WIDTH - 0.0001, "%s: text %.1f px on a %.0f px wide view is at least 18/390 of the width" % [label, px, vp.x])
	var box: Rect2 = b.call("box_rect")
	assert_gte(box.size.x / vp.x, MIN_BANNER_SHARE - 0.0001, "%s: the banner is %.0f px wide, at least 80%% of %.0f" % [label, box.size.x, vp.x])
	assert_lte(area(box.intersection(board)), 0.01, "%s: the banner does not cover a board cell" % label)
	assert_lte(area((b.call("ribbon_rect") as Rect2).intersection(board)), 0.01, "%s: the ribbon does not cover a board cell" % label)
	var hero: Rect2 = b.call("hero_rect")
	var overlap: Rect2 = hero.intersection(board)
	pending("OQ-327 owner decision pending: hero covers at most one board column (IR-300) conflicts with IR-251 (hero 0.65 board height); %s" % label)
	if false:
		assert_lte(maxf(overlap.size.x, 0.0), cell_px(scene) + 0.5, "%s: the hero covers at most one board column (overlap %.1f px)" % [label, overlap.size.x])
	assert_true(bool(b.call("text_fits")), "%s: the text is whole (IR-263)" % label)


func _pass_to(scene: Control, id: String) -> bool:
	var guard: int = 0
	while showing_id(scene) != id and guard < 8:
		(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
		await frames(scene, 3)
		guard += 1
	return showing_id(scene) == id


func test_IR300_1_level_29_unlock_banner_at_390x844() -> void:
	var scene: Control = await open_live(29, SIZES[1])
	await frames(scene, 20)
	assert_eq(showing_id(scene), "29.unlock")
	_check(scene, SIZES[1], "29.unlock at 390x844")


func test_IR300_1_level_29_tap_piece_and_pick_line_banners_and_the_popup_stay_clear() -> void:
	for i in SIZE_INDEXES:
		var vp: Vector2 = SIZES[i]
		var scene: Control = await open_level(29, vp, ["29.unlock"], boosters_for(29, false))
		scene.call("_on_hero_button", "peach_toss")
		await frames(scene, 20)
		assert_eq(showing_id(scene), "29.tap_piece")
		_check(scene, vp, "29.tap_piece at %s" % SIZE_NAMES[i])
		var cell: Vector2i = ((scene.get("session") as LevelSession).tutorial_prompt_showing().get("target", {}) as Dictionary).get("cells", [Vector2i(3, 3)])[0]
		await tap_cell(scene, cell)
		await frames(scene, 20)
		assert_eq(showing_id(scene), "29.pick_line")
		_check(scene, vp, "29.pick_line at %s" % SIZE_NAMES[i])
		# test case 3: nothing of the pop-up or the four line arrows is covered by the hero or the banner
		var b: PromptBubble = _bubble(scene)
		var popups: GreyboxPopups = scene.get("popups") as GreyboxPopups
		var covers: Array[Rect2] = [b.call("hero_rect"), b.call("box_rect"), b.call("ribbon_rect")]
		var targets: Array[Rect2] = [popups.line_popup.get_global_rect()]
		for line in popups.line_buttons:
			targets.append((popups.line_buttons[line] as Control).get_global_rect())
		for t in targets:
			for c in covers:
				assert_lte(area(t.intersection(c)), 0.01, "29.pick_line at %s: %s is not covered by %s" % [SIZE_NAMES[i], t, c])


func test_IR300_2_levels_11_23_36_unlock_banners_at_three_sizes() -> void:
	for level in [11, 23, 36]:
		for i in SIZE_INDEXES:
			var scene: Control = await open_live(level, SIZES[i])
			await frames(scene, 20)
			assert_eq(showing_id(scene), "%d.unlock" % level)
			_check(scene, SIZES[i], "%d.unlock at %s" % [level, SIZE_NAMES[i]])


func test_IR300_2_the_closing_banners_of_11_23_36_are_large_too() -> void:
	# stage 5 (IR-250): level 23 and 36 close with `after_first_use`, level 11 with `after_first_tap`.
	for row in [[11, "hoof_tap", "11.after_first_tap"], [23, "tail_slam", "23.after_first_use"], [36, "feather_fan", "36.after_first_use"]]:
		var level: int = row[0]
		var scene: Control = await open_live(level, SIZES[1])
		await frames(scene, 20)
		(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
		scene.call("_on_hero_button", String(row[1]))
		await frames(scene, 20)
		if level != 36:
			var cells: Array = pointer(scene).get("cells", [])
			assert_eq(cells.size(), 1, "level %d: one suggested cell" % level)
			if cells.size() == 1:
				await tap_cell(scene, Vector2i(cells[0]))
		assert_true(await until(scene, func() -> bool: return showing_id(scene) == String(row[2]), 300), "level %d: %s shows" % [level, row[2]])
		await frames(scene, 20)
		_check(scene, SIZES[1], "%s at 390x844" % row[2])


func test_IR300_4_every_booster_banner_text_is_whole_in_the_data_and_short_enough() -> void:
	for id in TutorialPrompts.valid_ids():
		if id.begins_with("11.") or id.begins_with("23.") or id.begins_with("29.") or id.begins_with("36."):
			var parts: PackedStringArray = id.split(".")
			var line: Dictionary = TutorialPrompts.prompt(int(parts[0]), parts[1])
			assert_lte(String(line.get("text", "")).length(), 140, "%s: at most 140 characters" % id)
