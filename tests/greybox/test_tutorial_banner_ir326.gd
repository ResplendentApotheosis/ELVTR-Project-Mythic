# CHANGED 31 Dec 2026 (IR-369 supersedes "always at the bottom", "one bottom edge" and "may cover booster buttons" in part): edges are compared per place (top banners together, bottom banners together); the width, text-size and move-cell checks stay.
# GUT tests for IR-326 (29 Dec 2026, OWNER DECISION, GDD row 179): every tutorial banner sits at the BOTTOM of the screen, is the same standard width (0.87 to 0.93 of the screen; CHANGED 30 Dec 2026, IR-345: the height follows the wrapped line count, equal counts equal heights, no longer one fixed
# height), the same bottom edge y at one viewport size, text at least 18 window px, ribbon), Peach Toss included, may cover the hero, board cells and booster buttons, never a cell of the move
# (swapped cells, tapped cell, booster target, Peach Toss pop-up cells and line arrows), and the board, cells and booster buttons never move. Touch pass-through and Skip-only touches stay in
# test_booster_banner_ir300.gd (IR-300 tests 7 and 8). Levels 1, 2, 3, 6, 11, 23, 29, 36 at 412x915 and 538x802 (primary) and 390x844.
# No new API: PromptBubble.box_rect(), ribbon_rect(), text_px(), text_fits(), hero_rect(). Check: run this file with -gselect=test_tutorial_banner_ir326.
extends "res://tests/helpers/tutorial_view_base.gd"

const LEVELS: Array[int] = [1, 2, 3, 6, 11, 23, 29, 36]


func _bubble(scene: Control) -> PromptBubble:
	return scene.get("prompt_bubble") as PromptBubble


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


## Every banner of the eight levels at one size: [{"label", "banner": Rect2, "box": Rect2, "scene" no}] (the scene is freed after each).
func _banners_at(i: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var vp: Vector2 = SIZES5[i]
	for level in LEVELS:
		var scene: Control = await open_live(level, vp)
		await frames(scene, 20)
		if showing_id(scene) == "":
			fail_test("level %d at %s: no banner shows" % [level, SIZES5_NAMES[i]])
			scene.queue_free()
			continue
		out.append(_measure(scene, "level %d %s at %s" % [level, showing_id(scene), SIZES5_NAMES[i]], i))
		if level == 29:   # Peach Toss: the tap_piece and pick_line banners are the same size too
			(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
			scene.call("_on_hero_button", "peach_toss")
			await until(scene, func() -> bool: return showing_id(scene) == "29.tap_piece")
			await frames(scene, 20)
			if showing_id(scene) == "29.tap_piece":
				out.append(_measure(scene, "level 29 29.tap_piece at %s" % SIZES5_NAMES[i], i))
				var cell: Vector2i = (prompt_target(scene).get("cells", [Vector2i(3, 3)]) as Array)[0]
				await tap_cell(scene, cell)
				await until(scene, func() -> bool: return showing_id(scene) == "29.pick_line")
				await frames(scene, 20)
				if showing_id(scene) == "29.pick_line":
					out.append(_measure(scene, "level 29 29.pick_line at %s" % SIZES5_NAMES[i], i))
		scene.queue_free()
		await get_tree().process_frame
	return out


func _measure(scene: Control, label: String, i: int) -> Dictionary:
	var b: PromptBubble = _bubble(scene)
	var box: Rect2 = b.call("box_rect")
	var banner: Rect2 = box.merge(b.call("ribbon_rect") as Rect2)
	var hits: Array[String] = []
	for r in _move_rects(scene):
		if area(banner.intersection(r)) > 0.01:
			hits.append(str(r))
	return {"label": label, "banner": banner, "box": box, "vp": SIZES5[i], "window_w": SIZES5_WINDOW_W[i], "move_hits": hits, "lines": int(b.call("line_count")) if b.has_method("line_count") else -1, "text_px": float(b.call("text_px")), "fits": bool(b.call("text_fits")),
		"board_bottom": board_rect(scene).end.y, "place": String(b.call("banner_place")) if b.has_method("banner_place") else "bottom"}


func _check_size(i: int) -> void:
	var rows: Array[Dictionary] = await _banners_at(i)
	assert_gte(rows.size(), LEVELS.size(), "a banner was measured for every level at %s" % SIZES5_NAMES[i])
	if rows.is_empty():
		return
	var first: Dictionary = rows[0]
	var vp: Vector2 = SIZES5[i]
	for r in rows:
		var share: float = (r.box as Rect2).size.x / vp.x
		print("banner_width_pct %s value=%.1f%% height=%.1f bottom=%.1f" % [r.label, share * 100.0, (r.banner as Rect2).size.y, (r.banner as Rect2).end.y])
		assert_between(share, 0.87 - 0.0001, 0.93 + 0.0001, "%s: banner width share %.3f is 0.87 to 0.93" % [r.label, share])
		assert_almost_eq(share, (first.box as Rect2).size.x / vp.x, 0.005, "%s: width within 0.5 percentage points of the first banner (%s)" % [r.label, first.label])
		# CHANGED 30 Dec 2026 (IR-345): the height follows the wrapped line count; equal counts give equal heights, more lines are taller (the 29 Dec "one height for all" is withdrawn)
		if int(r.lines) < 0:
			fail_test("missing API: PromptBubble.line_count() (API_CONTRACT_b.md section S)")
		for other in rows:
			if int(other.lines) == int(r.lines):
				assert_almost_eq((r.banner as Rect2).size.y, (other.banner as Rect2).size.y, 0.5, "%s: the same banner height as %s (same line count %d)" % [r.label, other.label, int(r.lines)])
			elif int(other.lines) > int(r.lines):
				assert_lt((r.banner as Rect2).size.y, (other.banner as Rect2).size.y, "%s: fewer lines (%d) than %s (%d) is shorter" % [r.label, int(r.lines), other.label, int(other.lines)])
		# CHANGED 31 Dec 2026 (IR-369): "always at the bottom" and "one bottom edge for every banner" now hold per PLACE: every bottom banner has the same bottom edge y, every top banner the same top edge y (placement itself is tested in test_tutorial_banner_place_ir369.gd)
		for other in rows:
			if String(other.place) == String(r.place):
				if String(r.place) == "top":
					assert_almost_eq((r.banner as Rect2).position.y, (other.banner as Rect2).position.y, 0.5, "%s: the same top edge y as %s (both on top)" % [r.label, other.label])
				else:
					assert_almost_eq((r.banner as Rect2).end.y, (other.banner as Rect2).end.y, 0.5, "%s: the same bottom edge y as %s (both at the bottom)" % [r.label, other.label])
		if String(r.place) == "bottom":
			assert_gte((r.banner as Rect2).end.y, vp.y * 0.6, "%s: a bottom banner is at the bottom of the screen (bottom edge %.1f of %.1f)" % [r.label, (r.banner as Rect2).end.y, vp.y])
		else:
			assert_lte((r.banner as Rect2).position.y, vp.y * 0.4, "%s: a top banner is in the top of the screen" % r.label)
		assert_gte(float(r.text_px) * float(r.window_w) / vp.x, 18.0 - 0.01, "%s: text at least 18 window px" % r.label)
		assert_true(bool(r.fits), "%s: the text is whole" % r.label)
		assert_eq(r.move_hits, [] as Array[String], "%s: the banner covers no cell of the move (IR-326 test 2)" % r.label)


func test_IR326_1_3_every_banner_has_the_standard_size_and_bottom_edge_at_412x915() -> void:
	await _check_size(0)


func test_IR326_1_3_every_banner_has_the_standard_size_and_bottom_edge_at_538x802() -> void:
	await _check_size(1)


func test_IR326_1_3_every_banner_has_the_standard_size_and_bottom_edge_at_390x844() -> void:
	await _check_size(2)


func test_IR326_2_the_banner_may_cover_the_hero_and_booster_buttons_so_those_overlaps_are_not_asserted() -> void:
	# a documentation test: overlap with the hero or a booster button is allowed (IR-326 test 2); it only prints what overlaps so the owner can see it
	for i in range(PRIMARY_COUNT):
		for level in [1, 11, 29]:
			var scene: Control = await open_live(level, SIZES5[i])
			await frames(scene, 20)
			var banner: Rect2 = banner_rect(scene)
			var hero: Rect2 = _bubble(scene).call("hero_rect")
			var covered: Array[String] = []
			if area(banner.intersection(hero)) > 0.01:
				covered.append("hero")
			for r in booster_rects(scene):
				if area(banner.intersection(r)) > 0.01:
					covered.append("booster")
			print("IR326 level %d at %s: banner covers %s" % [level, SIZES5_NAMES[i], covered])
	assert_true(true)


func test_IR326_5_the_board_cells_and_booster_buttons_are_where_they_are_without_a_banner() -> void:
	for i in range(PRIMARY_COUNT):
		for level in [1, 29, 36]:
			var quiet: Control = await open_quiet(level, SIZES5[i])
			var want_board: Rect2 = board_rect(quiet)
			var want_buttons: Array[Rect2] = booster_rects(quiet)
			quiet.queue_free()
			var scene: Control = await open_live(level, SIZES5[i])
			await frames(scene, 20)
			assert_true(same_rect(board_rect(scene), want_board), "level %d at %s: the board rect is unchanged by the banner" % [level, SIZES5_NAMES[i]])
			var got: Array[Rect2] = booster_rects(scene)
			assert_eq(got.size(), want_buttons.size())
			for k in range(mini(got.size(), want_buttons.size())):
				assert_true(same_rect(got[k], want_buttons[k]), "level %d at %s: booster button %d did not move" % [level, SIZES5_NAMES[i], k])
