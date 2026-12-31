# GUT tests for IR-369 (31 Dec 2026, OWNER DECISION, owner notes item 3): the tutorial banner goes on TOP when the demo item is low (mean row, 1-based from the top, greater than 5: banner's lower edge no lower
# than the bottom of row 3) and at the BOTTOM when it is high (mean row 5 or less, row 5 is high by the OQ-395 (b) default: banner's upper edge no higher than the top of row 7); the hero stands on the opposite
# side (mean column < 5: hero RIGHT, mean column 5 or more: hero LEFT, column 5 is right by default), faces inward with its tail outside; the banner never covers a demo cell, the tutorial hand or a booster
# button that must be tapped. The three "never" clauses are hard; where one overrides a row limit (a must-tap booster button, the Peach Toss pop-up) the step is PRINTED with its level (OQ-395 d) and only the hard clauses are asserted.
# NEW API (tests/API_CONTRACT_e.md section 3): TutorialBannerLayout.choose(...) (pure), PromptBubble.banner_place() -> "top" | "bottom", PromptBubble.place_tutorial(..., at_top: bool = false).
# Demo item here = the target cells and the pointer's cells; with none, a must-tap booster button's centre; with none at all the step has no place rule (printed). The hand is checked every frame of a 1.15 s loop, not averaged in.
# Levels: every level of data/tutorial/prompts.json at 412x915 and 538x802 (first banners, then the next ones after a dismiss; the booster levels 11, 23, 29, 36 also after the booster button is pressed).
# Check: run this file with -gselect=test_tutorial_banner_place_ir369.
extends "res://tests/helpers/tutorial_view_base.gd"

const TBL: String = "res://src/presentation/tutorial_banner_layout.gd"
const BOARD: Rect2 = Rect2(40.0, 300.0, 900.0, 900.0)   # a 9 x 9 board of 100 px cells for the pure tests
const MAX_STEPS_PER_LEVEL: int = 6


func _bubble(scene: Control) -> PromptBubble:
	return scene.get("prompt_bubble") as PromptBubble


# ---------------------------------------------------------------- pure decision (IR-369 tests 2, 3, 4)

func _have_layout() -> bool:
	if FileAccess.file_exists(TBL):
		return true
	fail_test("missing API: TutorialBannerLayout (%s), API_CONTRACT_e.md section 3" % TBL)
	return false


func _choose(cells: Array[Vector2i], points: Array[Vector2] = []) -> Dictionary:
	return (load(TBL) as GDScript).call("choose", BOARD, 9, 9, cells, points) as Dictionary


func test_IR369_2_mean_row_8_is_top_mean_row_3_is_bottom() -> void:
	if not _have_layout():
		return
	assert_eq(String(_choose([Vector2i(3, 7), Vector2i(4, 7)] as Array[Vector2i]).place), "top", "a swap on row 8 (y 7): top")
	assert_eq(String(_choose([Vector2i(3, 7), Vector2i(3, 8)] as Array[Vector2i]).place), "top", "rows 8 and 9: top")
	assert_eq(String(_choose([Vector2i(3, 2), Vector2i(4, 2)] as Array[Vector2i]).place), "bottom", "a swap on row 3 (y 2): bottom")
	assert_eq(String(_choose([Vector2i(0, 0)] as Array[Vector2i]).place), "bottom", "row 1: bottom")
	assert_eq(String(_choose([Vector2i(3, 5)] as Array[Vector2i]).place), "top", "row 6 (y 5): top (low = rows 6 to 9)")
	assert_almost_eq(float(_choose([Vector2i(3, 7), Vector2i(3, 8)] as Array[Vector2i]).mean_row), 8.5, 0.001, "mean_row is 1-based from the top")


func test_IR369_3_row_5_is_high_row_5_and_6_is_low() -> void:
	if not _have_layout():
		return
	assert_eq(String(_choose([Vector2i(3, 4), Vector2i(4, 4)] as Array[Vector2i]).place), "bottom", "mean row exactly 5: bottom (OQ-395 b default)")
	assert_eq(String(_choose([Vector2i(3, 4), Vector2i(3, 5)] as Array[Vector2i]).place), "top", "rows 5 and 6 (mean 5.5): top")
	assert_eq(String(_choose([Vector2i(3, 3), Vector2i(3, 4)] as Array[Vector2i]).place), "bottom", "rows 4 and 5 (mean 4.5): bottom")


func test_IR369_4_hero_side_by_mean_column() -> void:
	if not _have_layout():
		return
	assert_eq(String(_choose([Vector2i(1, 2), Vector2i(2, 2)] as Array[Vector2i]).hero_side), "right", "columns 2 and 3 (mean 2.5): the demo is on the left, hero RIGHT")
	assert_eq(String(_choose([Vector2i(7, 2), Vector2i(6, 2)] as Array[Vector2i]).hero_side), "left", "columns 8 and 7: hero LEFT")
	assert_eq(String(_choose([Vector2i(4, 2), Vector2i(4, 3)] as Array[Vector2i]).hero_side), "left", "mean column exactly 5: hero LEFT (OQ-395 b default)")
	assert_eq(String(_choose([Vector2i(3, 2), Vector2i(4, 2)] as Array[Vector2i]).hero_side), "right", "columns 4 and 5 (mean 4.5): hero RIGHT")
	assert_eq(String(_choose([] as Array[Vector2i]).hero_side), "left", "no demo item: hero left (IR-325)")


func test_IR369_booster_button_counts_at_its_own_place_when_there_are_no_cells() -> void:
	if not _have_layout():
		return
	var low_button: Dictionary = _choose([] as Array[Vector2i], [Vector2(BOARD.position.x + 150.0, BOARD.end.y + 80.0)] as Array[Vector2])
	assert_eq(String(low_button.place), "top", "a button under the board is low: the banner goes on top")
	assert_eq(String(low_button.hero_side), "right", "a button in column 2: hero right")


# ---------------------------------------------------------------- live scene

## banner_place() when the API exists (the missing API is reported once per run), else read from where the banner is drawn, so the geometry checks still run.
var _warned: bool = false


func _place_of(b: PromptBubble, banner: Rect2, vp: Vector2) -> String:
	if b.has_method("banner_place"):
		return String(b.call("banner_place"))
	if not _warned:
		_warned = true
		fail_test("missing API: PromptBubble.banner_place() (API_CONTRACT_e.md section 3)")
	return "top" if banner.get_center().y < vp.y * 0.5 else "bottom"


## The demo item of the step that shows now: cells (target + pointer), the must-tap button rect (or an empty Rect2), the rects the banner must never cover.
func _demo(scene: Control) -> Dictionary:
	var cells: Array[Vector2i] = []
	for c in prompt_target(scene).get("cells", []):
		if not cells.has(Vector2i(c)):
			cells.append(Vector2i(c))
	for c in pointer(scene).get("cells", []):
		if not cells.has(Vector2i(c)):
			cells.append(Vector2i(c))
	var kind: String = String(prompt_target(scene).get("kind", "none"))
	var button: Rect2 = Rect2()
	if kind == "button" or kind == "button+cell":
		var r: Rect2 = (scene.get("hud") as GreyboxHud).booster_rect(String(prompt_target(scene).get("button", "")))
		if r.size.x > 0.0:
			button = r
	var never: Array[Rect2] = []
	for c in cells:
		never.append(cell_rect(scene, c))
	if button.size.x > 0.0:
		never.append(button)
	var popup: bool = false
	var session: LevelSession = scene.get("session") as LevelSession
	if session.line_choice_cell() != LevelSession.NO_CELL:
		popup = true
		var popups: GreyboxPopups = scene.get("popups") as GreyboxPopups
		never.append(popups.line_popup.get_global_rect())
		for line in popups.line_buttons:
			never.append((popups.line_buttons[line] as Control).get_global_rect())
	var cs: float = cell_px(scene)
	var br: Rect2 = board_rect(scene)
	var mean_row: float = NAN
	var mean_col: float = NAN
	if not cells.is_empty():
		var sy: float = 0.0
		var sx: float = 0.0
		for c in cells:
			sy += float(c.y + 1)
			sx += float(c.x + 1)
		mean_row = sy / float(cells.size())
		mean_col = sx / float(cells.size())
	elif button.size.x > 0.0:
		mean_row = (button.get_center().y - br.position.y) / cs + 0.5
		mean_col = (button.get_center().x - br.position.x) / cs + 0.5
	return {"cells": cells, "button": button, "never": never, "popup": popup, "mean_row": mean_row, "mean_col": mean_col, "must_tap": button.size.x > 0.0}


## Checks the banner that shows now. Returns {"label", "place", "banner", "lines", "override": bool}. Failures are asserted here.
func _check_step(scene: Control, vp: Vector2, label: String) -> Dictionary:
	var b: PromptBubble = _bubble(scene)
	assert_true(b.visible, "%s: a banner shows" % label)
	var banner: Rect2 = banner_rect(scene)
	var place: String = _place_of(b, banner, vp)
	var br: Rect2 = board_rect(scene)
	var cs: float = cell_px(scene)
	var d: Dictionary = _demo(scene)
	assert_true(["top", "bottom"].has(place), "%s: banner_place() is top or bottom (got %s)" % [label, place])
	assert_true(Rect2(Vector2.ZERO, vp).grow(0.5).encloses(banner), "%s: the banner %s is inside the screen" % [label, banner])
	assert_eq(place == "top", banner.get_center().y < vp.y * 0.5, "%s: banner_place() agrees with where the banner is drawn (%s, centre y %.0f of %.0f)" % [label, place, banner.get_center().y, vp.y])
	# the three hard clauses: demo cells, pop-up and arrows, the must-tap button
	for r in d.never:
		assert_lte(area(banner.intersection(r)), 0.01, "%s: the banner does not cover the demo item %s" % [label, r])
	# the row limits and the side, from the demo item's mean row / column
	var want_place: String = "" if is_nan(float(d.mean_row)) else ("top" if float(d.mean_row) > 5.0 else "bottom")
	# a hard clause may override a row limit only where both cannot hold: the Peach Toss pop-up, or a must-tap button while the demo is HIGH (a button-only demo is low, so the banner goes on top and both hold)
	var override: bool = bool(d.popup) or (bool(d.must_tap) and want_place == "bottom")
	if is_nan(float(d.mean_row)):
		print("IR369 NO DEMO ITEM %s: place %s (no place rule)" % [label, place])
	else:
		var want: String = want_place
		if override:
			print("IR369 OVERRIDE %s: mean row %.2f would give %s, banner is %s (a hard clause may override, OQ-395 d)" % [label, float(d.mean_row), want, place])
		else:
			assert_eq(place, want, "%s: mean row %.2f gives the banner at the %s" % [label, float(d.mean_row), want])
			if place == "top":
				assert_lte(banner.end.y, br.position.y + 3.0 * cs + 0.5, "%s: the top banner ends no lower than the bottom of row 3 (%.1f <= %.1f)" % [label, banner.end.y, br.position.y + 3.0 * cs])
			else:
				assert_gte(banner.position.y, br.position.y + 6.0 * cs - 0.5, "%s: the bottom banner starts no higher than the top of row 7 (%.1f >= %.1f)" % [label, banner.position.y, br.position.y + 6.0 * cs])
	var want_side: String = "left"
	if not is_nan(float(d.mean_col)):
		want_side = "right" if float(d.mean_col) < 5.0 else "left"
	if bool(d.popup):
		print("IR369 POPUP %s: hero side %s (the pop-up and its arrows are part of the demo item, so the mean column is not asserted)" % [label, b.call("hero_side")])
	else:
		assert_eq(String(b.call("hero_side")), want_side, "%s: mean column %s gives the hero on the %s" % [label, d.mean_col, want_side])
	# the hero faces inward with its tail outside
	var key: String = PromptBubble.portrait_key(b.speaker())
	var side: String = String(b.call("hero_side"))
	var mirrored: bool = b.hero_mirrored()
	var tail: String = HeroFacing.shown_tail(key, mirrored)
	var facing: String = HeroFacing.shown_facing(key, mirrored)
	assert_true((["L", "N"] if side == "left" else ["R", "N"]).has(tail), "%s: %s hero on the %s has its tail %s outside" % [label, b.speaker(), side, tail])
	assert_true((["R", "SR", "F"] if side == "left" else ["L", "SL", "F"]).has(facing), "%s: %s hero on the %s faces %s (inward)" % [label, b.speaker(), side, facing])
	return {"label": label, "place": place, "banner": banner, "lines": b.line_count(), "override": override}


## Every hand frame of the loop never meets the banner.
func _check_hand(scene: Control, label: String) -> void:
	var p: Dictionary = pointer(scene)
	if not bool(p.get("visible", false)):
		return
	var banner: Rect2 = banner_rect(scene)
	var worst: float = 0.0
	for i in range(80):
		await frames(scene, 1)
		var h: Rect2 = pointer(scene).get("hand_rect", Rect2())
		if h.size.x > 0.0:
			worst = maxf(worst, area(banner.intersection(h)))
	assert_lte(worst, 0.01, "%s: the banner never meets the hand at any frame of its loop (worst overlap %.1f px2)" % [label, worst])


func _walk(level: int, vp: Vector2, size_name: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var scene: Control = await open_live(level, vp)
	await frames(scene, 20)
	var session: LevelSession = scene.get("session") as LevelSession
	var booster: String = String(BOOSTER_OF.get(level, ""))
	var pressed: bool = false
	for step in range(MAX_STEPS_PER_LEVEL):
		if showing_id(scene) == "":
			if booster != "" and not pressed:
				pressed = true
				scene.call("_on_hero_button", booster)
				await until(scene, func() -> bool: return showing_id(scene) != "", 60)
				await frames(scene, 20)
				if showing_id(scene) == "":
					break
			else:
				break
		var label: String = "level %d %s at %s" % [level, showing_id(scene), size_name]
		var row: Dictionary = _check_step(scene, vp, label)
		if not row.is_empty():
			out.append(row)
		await _check_hand(scene, label)
		if showing_id(scene) == "29.tap_piece":
			var cell: Vector2i = (prompt_target(scene).get("cells", [Vector2i(3, 3)]) as Array)[0]
			await tap_cell(scene, cell)
			await until(scene, func() -> bool: return showing_id(scene) == "29.pick_line", 120)
			await frames(scene, 20)
			continue
		session.dismiss_tutorial_prompt()
		await frames(scene, 20)
	scene.queue_free()
	await get_tree().process_frame
	return out


func _all_levels_at(i: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for level in tutorial_levels():
		rows.append_array(await _walk(level, SIZES5[i], SIZES5_NAMES[i]))
	return rows


func _check_edges(rows: Array[Dictionary], size_name: String) -> void:
	var top_y: float = NAN
	var bottom_y: float = NAN
	var by_lines: Dictionary = {}   # place + lines -> height
	for r in rows:
		var banner: Rect2 = r.banner
		if r.place == "top":
			if is_nan(top_y):
				top_y = banner.position.y
			assert_almost_eq(banner.position.y, top_y, 0.5, "%s: every top banner has the same top edge y" % r.label)
		else:
			if is_nan(bottom_y):
				bottom_y = banner.end.y
			assert_almost_eq(banner.end.y, bottom_y, 0.5, "%s: every bottom banner has the same bottom edge y" % r.label)
		var key: String = "%d" % int(r.lines)
		if by_lines.has(key):
			assert_almost_eq(banner.size.y, float(by_lines[key]), 0.5, "%s: the same line count gives the same height" % r.label)
		else:
			by_lines[key] = banner.size.y
	var counts: Dictionary = {"top": 0, "bottom": 0}
	for r in rows:
		counts[r.place] = int(counts[r.place]) + 1
	print("IR369 %s: %d banners on top, %d at the bottom" % [size_name, counts.top, counts.bottom])
	assert_gt(int(counts.top), 0, "%s: some banner goes on top (level 3 at least)" % size_name)
	assert_gt(int(counts.bottom), 0, "%s: some banner stays at the bottom" % size_name)


func test_IR369_1_level_3_banner_is_on_top_ends_by_row_3_and_covers_nothing_needed() -> void:
	for i in range(PRIMARY_COUNT):
		var vp: Vector2 = SIZES5[i]
		var scene: Control = await open_live(3, vp)
		await frames(scene, 20)
		assert_ne(showing_id(scene), "", "level 3: a banner shows at %s" % SIZES5_NAMES[i])
		var b: PromptBubble = _bubble(scene)
		var banner: Rect2 = banner_rect(scene)
		var br: Rect2 = board_rect(scene)
		assert_eq(_place_of(b, banner, vp), "top", "level 3 at %s: the banner is on top (the owner: the demo is low); it was at the bottom before IR-369" % SIZES5_NAMES[i])
		assert_lte(banner.end.y, br.position.y + 3.0 * cell_px(scene) + 0.5, "level 3 at %s: the banner's lower edge %.1f is at or above the bottom of row 3 (%.1f)" % [SIZES5_NAMES[i], banner.end.y, br.position.y + 3.0 * cell_px(scene)])
		var d: Dictionary = _demo(scene)
		assert_gt((d.cells as Array).size(), 0, "level 3 has demo cells")
		for r in d.never:
			assert_lte(area(banner.intersection(r)), 0.01, "level 3 at %s: the banner covers no demo cell %s" % [SIZES5_NAMES[i], r])
		await _check_hand(scene, "level 3 at %s" % SIZES5_NAMES[i])
		_check_step(scene, vp, "level 3 at %s" % SIZES5_NAMES[i])


func test_IR369_every_tutorial_level_at_412x915() -> void:
	var rows: Array[Dictionary] = await _all_levels_at(0)
	assert_gt(rows.size(), 12, "many tutorial steps were checked")
	_check_edges(rows, SIZES5_NAMES[0])


func test_IR369_every_tutorial_level_at_538x802() -> void:
	var rows: Array[Dictionary] = await _all_levels_at(1)
	assert_gt(rows.size(), 12, "many tutorial steps were checked")
	_check_edges(rows, SIZES5_NAMES[1])


func test_IR369_5_booster_levels_never_cover_the_button_that_must_be_tapped() -> void:
	for i in range(PRIMARY_COUNT):
		for level in [11, 23, 29, 36]:
			var scene: Control = await open_live(level, SIZES5[i])
			await frames(scene, 20)
			var d: Dictionary = _demo(scene)
			var banner: Rect2 = banner_rect(scene)
			if (d.button as Rect2).size.x > 0.0:
				assert_lte(area(banner.intersection(d.button)), 0.01, "level %d at %s: the banner does not cover the booster button that must be tapped" % [level, SIZES5_NAMES[i]])
			print("IR369 booster level %d at %s: banner %s, place %s, must-tap button %s" % [level, SIZES5_NAMES[i], banner, _bubble(scene).call("banner_place") if _bubble(scene).has_method("banner_place") else "?", d.button])
			scene.queue_free()
			await get_tree().process_frame
