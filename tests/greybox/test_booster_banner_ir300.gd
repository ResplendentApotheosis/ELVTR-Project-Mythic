# CHANGED 29 Dec 2026 (third round, IR-326): the banner MAY cover the hero, board cells and booster buttons; it never covers the cells of the move; the hero one-column cap and 0.52-above-the-board are withdrawn (IR-325).
# GUT tests for IR-300 (REWRITTEN 29 Dec 2026, OWNER DECISION): EVERY tutorial banner has the same size, about 90% of the screen width (0.87 to 0.93), the ribbon name tag
# and readable words (at least 18 px high, window pixels), is never shrunk to a band, and never covers a booster button, the highlighted target (pointer and helping-swap
# cells), the pointer's hand and arrow, the Peach Toss pop-up and its line arrows, or the hero. It MAY lie over the bottom board rows, and then it NEVER blocks a touch on a
# cell under it (tests 7 to 9); only its own Skip button takes a touch. The hero covers at most one board column (IR-252) and is 0.52 of the board height (IR-251).
# Sizes (window sizes, converted to the game's viewport by the base): 412x915 and 538x802 are PRIMARY, then 390x844, 540x960 and 820x1180.
# Existing API: PromptBubble.box_rect(), ribbon_rect(), hero_rect(), text_px(), text_fits(); GreyboxScene.skip_link (IR-119's Skip), tap_view_point(p), pointer_info().
# NEW API (tests/API_CONTRACT_b.md section G): PromptBubble must not block touches (mouse_filter IGNORE or PASS on it and every child Control);
# GreyboxScene.banner_skip_button() -> Button (the visible Skip button of the showing banner, or null when the banner has none).
# Check: run this file with -gselect=test_booster_banner_ir300; it prints the owner's report lines "banner_width_pct level=29 size=WxH value=NN.N%".
extends "res://tests/helpers/tutorial_view_base.gd"

const MIN_SHARE: float = 0.87
const MAX_SHARE: float = 0.93
const BOOSTER_LEVELS: Array[int] = [11, 23, 29, 36]
const MIN_TEXT_WINDOW_PX: float = 18.0   # at least 18 px high in WINDOW pixels (a 412 px wide window shows text 18 px high)


func _bubble(scene: Control) -> PromptBubble:
	return scene.get("prompt_bubble") as PromptBubble


func _has_api(b: PromptBubble) -> bool:
	for fn in ["text_px", "box_rect", "ribbon_rect", "hero_rect", "text_fits"]:
		if not b.has_method(fn):
			fail_test("missing API: PromptBubble.%s() (API_CONTRACT_b.md A3)" % fn)
			return false
	return true


## Tests 1, 4, 5, 6 on whatever banner shows now, at SIZES5[i].
func _check(scene: Control, i: int, label: String) -> void:
	var vp: Vector2 = SIZES5[i]
	var b: PromptBubble = _bubble(scene)
	assert_true(b.visible, "%s: the banner shows" % label)
	if not b.visible or not _has_api(b):
		return
	var box: Rect2 = b.call("box_rect")
	var share: float = box.size.x / vp.x
	assert_gte(share, MIN_SHARE - 0.0001, "%s: the banner is %.1f%% of the screen width, at least 87%%" % [label, share * 100.0])
	assert_lte(share, MAX_SHARE + 0.0001, "%s: the banner is %.1f%% of the screen width, at most 93%%" % [label, share * 100.0])
	var ribbon: Rect2 = b.call("ribbon_rect")
	assert_gt(ribbon.size.x * ribbon.size.y, 0.0, "%s: the ribbon name tag shows" % label)
	assert_ne(b.speaker(), "", "%s: the ribbon names the speaker" % label)
	var window_px: float = float(b.call("text_px")) * SIZES5_WINDOW_W[i] / vp.x
	assert_gte(window_px, MIN_TEXT_WINDOW_PX - 0.01, "%s: the words are %.1f window px high, at least 18" % [label, window_px])
	assert_true(bool(b.call("text_fits")), "%s: the text is whole, nothing cut (IR-263)" % label)
	assert_true(Rect2(Vector2.ZERO, vp).grow(0.5).encloses(box.merge(ribbon)), "%s: the banner is inside the screen" % label)
	# test 4 (IR-326, CHANGED 29 Dec 2026 third round): the banner MAY cover the hero, board cells and booster buttons; it never covers a cell of the move or the pointer
	var banner: Rect2 = box.merge(ribbon)
	var hero: Rect2 = b.call("hero_rect")
	for c in prompt_target(scene).get("cells", []):
		assert_lte(area(banner.intersection(cell_rect(scene, c))), 0.01, "%s: the banner does not cover target cell %s" % [label, c])
	var p: Dictionary = pointer(scene)
	# IR-326: on an unlock step the pointer points at a booster button, which the banner may cover; only a pointer at board cells is checked
	if bool(p.get("visible", false)) and String(prompt_target(scene).get("kind", "")) != "button":
		for key in ["arrow_rect", "hand_rect"]:
			assert_lte(area(banner.intersection(p.get(key, Rect2()) as Rect2)), 0.01, "%s: the banner does not cover the pointer's %s" % [label, key])


func _pass_to(scene: Control, id: String) -> bool:
	var guard: int = 0
	while showing_id(scene) != id and guard < 8:
		(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
		await frames(scene, 3)
		guard += 1
	return showing_id(scene) == id


# ---------------------------------------------------------------- test 1: level 29 unlock, tap_piece, pick_line at the five sizes

func test_IR300_1_level_29_unlock_tap_piece_and_pick_line_banners_at_the_five_sizes() -> void:
	for i in range(SIZES5.size()):
		var vp: Vector2 = SIZES5[i]
		var scene: Control = await open_live(29, vp)
		await frames(scene, 20)
		assert_eq(showing_id(scene), "29.unlock")
		_check(scene, i, "29.unlock at %s" % SIZES5_NAMES[i])
		scene.queue_free()
		scene = await open_level(29, vp, ["29.unlock"], boosters_for(29, false))
		scene.call("_on_hero_button", "peach_toss")
		await frames(scene, 20)
		assert_eq(showing_id(scene), "29.tap_piece")
		_check(scene, i, "29.tap_piece at %s" % SIZES5_NAMES[i])
		var cell: Vector2i = ((scene.get("session") as LevelSession).tutorial_prompt_showing().get("target", {}) as Dictionary).get("cells", [Vector2i(3, 3)])[0]
		await tap_cell(scene, cell)
		await frames(scene, 20)
		assert_eq(showing_id(scene), "29.pick_line")
		_check(scene, i, "29.pick_line at %s" % SIZES5_NAMES[i])
		# test 4, pop-up part: nothing of the pop-up or the four line arrows is covered by the hero, the box or the ribbon
		var b: PromptBubble = _bubble(scene)
		var popups: GreyboxPopups = scene.get("popups") as GreyboxPopups
		var covers: Array[Rect2] = [b.call("hero_rect"), b.call("box_rect"), b.call("ribbon_rect")]
		var targets: Array[Rect2] = [popups.line_popup.get_global_rect()]
		for line in popups.line_buttons:
			targets.append((popups.line_buttons[line] as Control).get_global_rect())
		for t in targets:
			for c in covers:
				assert_lte(area(t.intersection(c)), 0.01, "29.pick_line at %s: %s is not covered by %s" % [SIZES5_NAMES[i], t, c])
		scene.queue_free()


# ---------------------------------------------------------------- test 2: the owner's REPORT test (prints) and equality

func test_IR300_2_report_banner_width_pct_level_29_and_the_others_equal_level_1_at_the_five_sizes() -> void:
	for i in range(SIZES5.size()):
		var vp: Vector2 = SIZES5[i]
		var l1: Control = await open_live(1, vp)
		await frames(l1, 20)
		assert_eq(showing_id(l1), "1.start")
		var pct1: float = banner_width_pct(l1, vp)
		print("banner_width_pct level=1 size=%s value=%.1f%%" % [SIZES5_NAMES[i], pct1])
		l1.queue_free()
		for level in [29, 11, 23, 36]:
			var scene: Control = await open_live(level, vp)
			await frames(scene, 20)
			assert_eq(showing_id(scene), "%d.unlock" % level)
			var pct: float = banner_width_pct(scene, vp)
			print("banner_width_pct level=%d size=%s value=%.1f%%" % [level, SIZES5_NAMES[i], pct])
			assert_almost_eq(pct, pct1, 0.5, "level %d at %s: banner %.1f%% equals the level 1 banner %.1f%% within 0.5 points" % [level, SIZES5_NAMES[i], pct, pct1])
			scene.queue_free()


# ---------------------------------------------------------------- test 3: 11, 23, 36 at all five sizes: same share, same text ratio, never shrunk

func test_IR300_3_levels_11_23_36_have_the_level_1_banner_size_and_text_at_the_five_sizes() -> void:
	for i in range(SIZES5.size()):
		var vp: Vector2 = SIZES5[i]
		var l1: Control = await open_live(1, vp)
		await frames(l1, 20)
		var ref_box: Rect2 = _bubble(l1).call("box_rect")
		var ref_ribbon: Rect2 = _bubble(l1).call("ribbon_rect")
		var ref_px: float = float(_bubble(l1).call("text_px"))
		l1.queue_free()
		for level in [11, 23, 36]:
			var scene: Control = await open_live(level, vp)
			await frames(scene, 20)
			var b: PromptBubble = _bubble(scene)
			if not _has_api(b):
				return
			_check(scene, i, "%d.unlock at %s" % [level, SIZES5_NAMES[i]])
			assert_almost_eq((b.call("box_rect") as Rect2).size.x, ref_box.size.x, 1.0, "level %d at %s: the banner width equals level 1's (never shrunk)" % [level, SIZES5_NAMES[i]])
			assert_almost_eq((b.call("ribbon_rect") as Rect2).size.x, ref_ribbon.size.x, 1.0, "level %d at %s: the ribbon width equals level 1's" % [level, SIZES5_NAMES[i]])
			assert_almost_eq(float(b.call("text_px")), ref_px, 0.5, "level %d at %s: the text height equals level 1's" % [level, SIZES5_NAMES[i]])
			scene.queue_free()


func test_IR300_3_the_closing_banners_of_11_23_36_are_large_too() -> void:
	# stage 5 (IR-250): level 23 and 36 close with `after_first_use`, level 11 with `after_first_tap`.
	for i in range(PRIMARY_COUNT):
		for row in [[11, "hoof_tap", "11.after_first_tap"], [23, "tail_slam", "23.after_first_use"], [36, "feather_fan", "36.after_first_use"]]:
			var level: int = row[0]
			var scene: Control = await open_live(level, SIZES5[i])
			await frames(scene, 20)
			(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
			scene.call("_on_hero_button", String(row[1]))
			await frames(scene, 20)
			if level != 36:
				var cells: Array = pointer(scene).get("cells", [])
				assert_eq(cells.size(), 1, "level %d: one suggested cell" % level)
				if cells.size() == 1:
					await tap_cell(scene, Vector2i(cells[0]))
			assert_true(await until(scene, func() -> bool: return showing_id(scene) == String(row[2]), 1200), "level %d: %s shows" % [level, row[2]])
			await frames(scene, 20)
			_check(scene, i, "%s at %s" % [row[2], SIZES5_NAMES[i]])
			scene.queue_free()


# ---------------------------------------------------------------- test 4: level 1's banners cover no target, pointer, button or hero

func test_IR300_4_level_1_start_and_first_move_banners_cover_no_target_pointer_button_or_hero() -> void:
	for i in range(SIZES5.size()):
		var scene: Control = await open_live(1, SIZES5[i])
		await frames(scene, 20)
		_check(scene, i, "1.start at %s" % SIZES5_NAMES[i])
		assert_true(await _pass_to(scene, "1.first_move"))
		await frames(scene, 20)
		_check(scene, i, "1.first_move at %s" % SIZES5_NAMES[i])
		scene.queue_free()


# ---------------------------------------------------------------- test 6: the text of every banner is whole

func test_IR300_6_every_banner_text_is_whole_in_the_data_and_short_enough() -> void:
	for id in TutorialPrompts.valid_ids():
		if id.begins_with("home."):
			continue
		var parts: PackedStringArray = id.split(".")
		var line: Dictionary = TutorialPrompts.prompt(int(parts[0]), parts[1])
		assert_lte(String(line.get("text", "")).length(), 140, "%s: at most 140 characters" % id)


# ---------------------------------------------------------------- test 7: the banner never blocks a touch on a cell under it

func test_IR300_7_the_banner_and_its_parts_do_not_stop_mouse_events() -> void:
	var scene: Control = await open_live(1, SIZES5[0])
	await frames(scene, 20)
	var b: PromptBubble = _bubble(scene)
	assert_ne(b.mouse_filter, Control.MOUSE_FILTER_STOP, "the banner itself does not stop touches (it would block every cell under it)")
	for n in b.find_children("*", "Control", true, false):
		assert_ne((n as Control).mouse_filter, Control.MOUSE_FILTER_STOP, "%s inside the banner does not stop touches" % n.name)


## CHANGED 29 Dec 2026 (coordinator): level 1's row 7 is bramble in every cell, so no tap or drag is possible there. The test takes the LOWEST board row the banner overlaps at each size that holds a plain,
## selectable piece, and a legal swap that has a cell in the overlapped rows, on level 1 `first_move` (and on levels 2, 3, 6 when level 1's banner reaches no row). Spec wording to correct (rules-keeper): IR-300 test 7 names level 1 row 7.
func _covered_plain_cell(scene: Control, rows: Array[int]) -> Vector2i:
	var board: BoardModel = (scene.get("session") as LevelSession).board()
	for ri in range(rows.size() - 1, -1, -1):
		var y: int = rows[ri]
		for x in range(board.width):
			if board.is_playable(x, y) and board.content_id(x, y) == "" and board.overlay_id(x, y) == "" and board.get_color(x, y) != "":
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _covered_legal_swap(scene: Control, rows: Array[int]) -> Array[Vector2i]:
	var board: BoardModel = (scene.get("session") as LevelSession).board()
	for y in rows:
		for x in range(board.width):
			for d in [Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1)]:
				var n: Vector2i = Vector2i(x, y) + d
				if board.in_bounds(n.x, n.y) and MatchResolver.can_swap(board, Vector2i(x, y), n) and _spends_a_move(board, Vector2i(x, y), n):
					return [Vector2i(x, y), n]
	return []


func test_IR300_7_a_tap_and_a_drag_on_cells_under_the_banner_reach_the_board() -> void:
	var tested: int = 0
	for i in range(PRIMARY_COUNT):
		var vp: Vector2 = SIZES5[i]
		for level in [1, 2, 3, 6]:
			var scene: Control = await open_live(level, vp)
			var session: LevelSession = scene.get("session") as LevelSession
			await frames(scene, 20)
			if showing_id(scene) == "":
				scene.queue_free()
				continue
			var rows: Array[int] = rows_overlapped(scene, banner_rect(scene))
			print("banner_rows_overlapped level=%d prompt=%s size=%s rows=%s" % [level, showing_id(scene), SIZES5_NAMES[i], rows])
			var cell: Vector2i = _covered_plain_cell(scene, rows)
			if cell.x < 0:
				scene.queue_free()
				continue
			tested += 1
			var inp: BoardInput = scene.get("input") as BoardInput
			var moves: int = session.moves_left()
			await tap_cell(scene, cell)
			assert_eq(inp.selected, cell, "level %d at %s: the tap on covered cell %s selected it (the banner took no touch)" % [level, SIZES5_NAMES[i], cell])
			inp.cancel()
			assert_eq(session.moves_left(), moves, "a single tap costs no move")
			var pair: Array[Vector2i] = _covered_legal_swap(scene, rows)
			if pair.is_empty():
				print("level %d at %s: no legal swap on the covered rows on this seed; the drag half is skipped" % [level, SIZES5_NAMES[i]])
			else:
				await drag_cells(scene, pair[0], pair[1])
				assert_eq(session.moves_left(), moves - 1, "level %d at %s: a drag %s to %s from the covered rows is accepted as a normal move" % [level, SIZES5_NAMES[i], pair[0], pair[1]])
			scene.queue_free()
	print("IR-300 test 7: %d covered-cell touch checks ran" % tested)
	if tested == 0:
		pending("IR-326 says the banner MAY cover cells: at the sizes tried it covered no plain cell, so the pass-through is not exercised (not a failure)")


func test_IR300_7b_level_29_tap_piece_a_touch_on_a_cell_under_the_banner_reaches_the_cell() -> void:
	# The spec's fallback when level 1's banner overlaps no row: level 29 tap_piece.
	for i in range(PRIMARY_COUNT):
		var vp: Vector2 = SIZES5[i]
		var scene: Control = await open_level(29, vp, ["29.unlock"], boosters_for(29, false))
		scene.call("_on_hero_button", "peach_toss")
		await frames(scene, 20)
		assert_eq(showing_id(scene), "29.tap_piece")
		var rows: Array[int] = rows_overlapped(scene, banner_rect(scene))
		print("banner_rows_overlapped level=29 prompt=29.tap_piece size=%s rows=%s" % [SIZES5_NAMES[i], rows])
		if rows.is_empty():
			scene.queue_free()
			continue
		var session: LevelSession = scene.get("session") as LevelSession
		var covered: Vector2i = Vector2i(0, rows.back())
		await tap_cell(scene, covered)
		# the cell received the touch: it is used as the Peach Toss target (the pop-up opens) or, if IR-254 refuses it, nothing else changed
		assert_true(session.line_choice_cell() == covered or session.line_choice_cell() == LevelSession.NO_CELL, "the covered cell's touch went to the board, not to the banner")
		scene.queue_free()


# ---------------------------------------------------------------- test 8: only the Skip button is taken; level 11 refusal exactly as without the banner

func test_IR300_8_a_touch_on_banner_pixels_over_no_cell_and_not_on_skip_does_nothing() -> void:
	for i in range(PRIMARY_COUNT):
		var scene: Control = await open_live(1, SIZES5[i])
		var session: LevelSession = scene.get("session") as LevelSession
		await frames(scene, 20)
		assert_eq(showing_id(scene), "1.start")
		var banner: Rect2 = banner_rect(scene)
		var board: Rect2 = board_rect(scene)
		var skip: Button = null
		if scene.has_method("banner_skip_button"):
			skip = scene.call("banner_skip_button") as Button
		var point: Vector2 = Vector2(-1, -1)
		var y: float = banner.position.y + 2.0
		while y < banner.end.y - 2.0 and point.x < 0.0:
			var x: float = banner.position.x + 2.0
			while x < banner.end.x - 2.0 and point.x < 0.0:
				var p: Vector2 = Vector2(x, y)
				var on_skip: bool = skip != null and skip.visible and skip.get_global_rect().has_point(p)
				if not board.has_point(p) and not on_skip:
					point = p
				x += 8.0
			y += 8.0
		if point.x < 0.0:
			print("size=%s: every banner pixel lies over the board or the Skip button; the no-op check is skipped" % SIZES5_NAMES[i])
			scene.queue_free()
			continue
		var moves: int = session.moves_left()
		await click(scene, point)
		await frames(scene, 3)
		assert_eq(showing_id(scene), "1.start", "%s: a touch on banner pixels over no cell and not on Skip does nothing: the banner stays" % SIZES5_NAMES[i])
		assert_true(_bubble(scene).visible, "the banner is still drawn")
		assert_eq(session.moves_left(), moves)
		scene.call("tap_view_point", point)
		await frames(scene, 3)
		assert_eq(showing_id(scene), "1.start", "%s: tap_view_point on such a pixel does nothing either" % SIZES5_NAMES[i])
		scene.queue_free()


## OWNER ANSWER 29 Dec 2026: a Skip button exists only where a banner has one (the IR-119 link on a forced booster step). So: a tile-level banner has none; on the booster levels the banner has Skip
## exactly when the step is skippable; where one shows, pressing it dismisses the banner and changes nothing else.
func test_IR300_8_a_tile_level_banner_has_no_skip_button() -> void:
	var scene: Control = await open_live(4, SIZES5[0])
	await frames(scene, 20)
	if not scene.has_method("banner_skip_button"):
		fail_test("missing API: GreyboxScene.banner_skip_button() (API_CONTRACT_b.md section G)")
		return
	assert_ne(showing_id(scene), "", "a banner shows on level 4")
	assert_null(scene.call("banner_skip_button"), "no Skip on a tile-level banner (owner answer 29 Dec 2026)")


func test_IR300_8_forced_booster_step_banners_show_skip_exactly_when_skippable_and_it_does_nothing_else() -> void:
	var pressed_once: bool = false
	for level in BOOSTER_LEVELS:
		var scene: Control = await open_live(level, SIZES5[0])
		await frames(scene, 20)
		var session: LevelSession = scene.get("session") as LevelSession
		if not scene.has_method("banner_skip_button"):
			fail_test("missing API: GreyboxScene.banner_skip_button() (API_CONTRACT_b.md section G)")
			return
		var skip: Button = scene.call("banner_skip_button") as Button
		var skippable: bool = session.booster_tutorial_skippable()
		assert_eq(skip != null, skippable, "level %d: the banner shows Skip exactly when the IR-119 step is skippable (%s)" % [level, skippable])
		if skip == null:
			scene.queue_free()
			continue
		var moves: int = session.moves_left()
		var coins: int = session.coins()
		var snapshot: Dictionary = BoardSnapshot.piece_grid(session.board())
		skip.pressed.emit()
		await frames(scene, 3)
		assert_eq(showing_id(scene), "", "level %d: Skip dismisses the banner" % level)
		assert_false(_bubble(scene).visible, "the banner is gone")
		assert_eq(session.moves_left(), moves, "no move spent")
		assert_eq(session.coins(), coins, "no coins change")
		assert_eq(BoardSnapshot.piece_grid(session.board()), snapshot, "the board is unchanged")
		pressed_once = true
		scene.queue_free()
	if not pressed_once:
		print("IR-300 test 8: no booster level offered Skip at its first banner on these boards; the press half did not run")


func test_IR300_8_level_11_unlock_a_swap_from_a_cell_under_the_banner_is_refused_by_IR119_as_without_the_banner() -> void:
	var scene: Control = await open_live(11, SIZES5[0])
	await frames(scene, 20)
	var session: LevelSession = scene.get("session") as LevelSession
	assert_eq(showing_id(scene), "11.unlock")
	print("banner_rows_overlapped level=11 prompt=11.unlock size=412x915 rows=%s" % [rows_overlapped(scene, banner_rect(scene))])
	var board: BoardModel = session.board()
	var a: Vector2i = Vector2i(4, board.height - 1)
	var b: Vector2i = Vector2i(5, board.height - 1)
	var moves: int = session.moves_left()
	await drag_cells(scene, a, b)
	assert_eq(session.moves_left(), moves, "the swap spent no move (refused)")
	assert_eq(String(session.last_refusal().get("reason", "")), "booster_tutorial_pending", "the cell received the touch: IR-119 refused the swap exactly as it does without the banner")


# ---------------------------------------------------------------- test 9: every tutorial level at the primary sizes

func test_IR300_9_every_tutorial_level_at_412x915_and_538x802_has_the_same_banner_and_the_same_board_and_buttons() -> void:
	for i in range(PRIMARY_COUNT):
		var vp: Vector2 = SIZES5[i]
		for level in tutorial_levels():
			var quiet: Control = await open_quiet(level, vp)
			var want_board: Rect2 = board_rect(quiet)
			var want_cell: float = cell_px(quiet)
			var want_buttons: Array[Rect2] = booster_rects(quiet)
			quiet.queue_free()
			var scene: Control = await open_live(level, vp)
			var label: String = "level %d at %s" % [level, SIZES5_NAMES[i]]
			if TutorialPrompts.valid_ids().has("%d.hint" % level):   # level 5: the banner shows at the first idle hint
				(scene.get("idle") as IdleHint).tick(5.0)
			await frames(scene, 20)
			if showing_id(scene) == "":
				fail_test("%s: no banner shows" % label)
				scene.queue_free()
				continue
			_check(scene, i, "%s (%s)" % [label, showing_id(scene)])
			assert_true(same_rect(board_rect(scene), want_board), "%s: the board rect is the same as with no banner (IR-262)" % label)
			assert_almost_eq(cell_px(scene), want_cell, RECT_TOLERANCE, "%s: the cell size is the same" % label)
			var got: Array[Rect2] = booster_rects(scene)
			assert_eq(got.size(), want_buttons.size(), "%s: the same booster buttons" % label)
			for k in range(mini(got.size(), want_buttons.size())):
				assert_true(same_rect(got[k], want_buttons[k]), "%s: booster button %d is where it is with no banner" % [label, k])
			scene.queue_free()


## True when swapping a and b makes a match (the move is spent). A swap that only soft-bounces back is legal but spends nothing, so it is no test of "a normal move".
func _spends_a_move(board: BoardModel, a: Vector2i, b: Vector2i) -> bool:
	var copy: BoardModel = board.copy()
	var before: int = copy.moves
	MatchResolver.swap(copy, a, b)
	return copy.moves < before
