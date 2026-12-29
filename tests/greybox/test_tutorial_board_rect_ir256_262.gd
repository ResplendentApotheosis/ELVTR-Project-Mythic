# GUT tests for IR-256 and IR-262 (NEW 28 Dec 2026): the board's rectangle (global origin of board_grid, size = grid dims * cell size) and board_scale()
# are identical before, during (every frame, enter and leave animation included) and after every tutorial banner, on levels 1, 11, 23, 29, 36 at the
# five window sizes 540x960, 390x844, 360x800, 820x1180, 768x1024. The "normal frame" is the same level and viewport with every prompt seen.
# No new API is needed for this file except the ones the base class names (GreyboxScene.set_view_size / board_scale, existing). Tolerance 0.01 px.
# Check: run this file; it fails today on levels 11 and 29 (the board shrinks for the banner, owner playtest 27 Dec 2026).
extends "res://tests/helpers/tutorial_view_base.gd"


## One sample of the board: label, rect and scale.
func _sample(scene: Control, label: String, out: Array) -> void:
	out.append({"label": label, "rect": board_rect(scene), "scale": float(scene.call("board_scale")), "cs": cell_px(scene)})


func _sample_frames(scene: Control, label: String, out: Array, n: int = 20) -> void:
	for i in range(n):
		scene.call("_process", 1.0 / 60.0)
		await get_tree().process_frame
		_sample(scene, "%s +%d" % [label, i], out)


## Walks the whole tutorial of `level`, sampling every frame. Returns the samples.
func _walk(level: int, vp: Vector2) -> Array:
	var scene: Control = await open_live(level, vp)
	var out: Array = []
	var session: LevelSession = scene.get("session") as LevelSession
	_sample(scene, "open", out)
	await _sample_frames(scene, "stage 1 banner", out, 6)
	var guard: int = 0
	while not session.tutorial_prompt_showing().is_empty() and guard < 8:
		session.dismiss_tutorial_prompt()
		await _sample_frames(scene, "after dismissing banner %d" % guard, out, 20)   # the 0.3 s leave animation and the pointer-only stage
		guard += 1
	if level == 1:
		session.swap(Vector2i(2, 5), Vector2i(3, 5))
		await _sample_frames(scene, "level 1 after the swap", out, 40)
	else:
		var booster: String = String(BOOSTER_OF[level])
		scene.call("_on_hero_button", booster)
		await _sample_frames(scene, "armed %s" % booster, out, 20)
		guard = 0
		while not session.tutorial_prompt_showing().is_empty() and guard < 4:   # 29.tap_piece
			session.dismiss_tutorial_prompt()
			await _sample_frames(scene, "armed, banner %d dismissed" % guard, out, 12)
			guard += 1
		if booster != "feather_fan":
			await tap_cell(scene, Vector2i(3, 3))
			await _sample_frames(scene, "second action tapped", out, 24)   # level 29: the line pop-up is open now
			if session.line_choice_cell() != LevelSession.NO_CELL:
				guard = 0
				while not session.tutorial_prompt_showing().is_empty() and guard < 4:   # 29.pick_line
					session.dismiss_tutorial_prompt()
					await _sample_frames(scene, "pop-up, banner %d dismissed" % guard, out, 12)
					guard += 1
				session.pick_line("row")
				await _sample_frames(scene, "line picked", out, 40)
		else:
			await _sample_frames(scene, "fan used", out, 40)
	await until(scene, func() -> bool: return not session.tutorial_prompt_showing().is_empty(), 60)
	await _sample_frames(scene, "closing banner", out, 20)
	guard = 0
	while not session.tutorial_prompt_showing().is_empty() and guard < 4:
		session.dismiss_tutorial_prompt()
		await _sample_frames(scene, "after closing banner %d" % guard, out, 20)
		guard += 1
	await _sample_frames(scene, "after all banners", out, 6)
	return out


func _check_walk(level: int, vp: Vector2, name: String) -> void:
	var quiet: Control = await open_quiet(level, vp)
	var want: Rect2 = board_rect(quiet)
	var want_scale: float = float(quiet.call("board_scale"))
	quiet.queue_free()
	await get_tree().process_frame
	var samples: Array = await _walk(level, vp)
	assert_gt(samples.size(), 20, "level %d at %s: frames were sampled" % [level, name])
	var bad: int = 0
	for s in samples:
		if not same_rect(s.rect, want) or absf(float(s.scale) - want_scale) > 0.0001:
			bad += 1
			if bad <= 3:
				fail_test("level %d at %s, frame '%s': board rect %s scale %.3f, normal frame %s scale %.3f" % [level, name, s.label, s.rect, s.scale, want, want_scale])
	assert_eq(bad, 0, "level %d at %s: every sampled frame has the normal board rect" % [level, name])


# ---------------------------------------------------------------- IR-256 (all five levels, all five sizes)

func test_IR256_level_1_board_rect_is_the_same_in_every_frame_at_all_five_sizes() -> void:
	for i in range(SIZES.size()):
		await _check_walk(1, SIZES[i], SIZE_NAMES[i])


func test_IR256_level_11_board_rect_is_the_same_in_every_frame_at_all_five_sizes() -> void:
	for i in range(SIZES.size()):
		await _check_walk(11, SIZES[i], SIZE_NAMES[i])


func test_IR256_level_23_board_rect_is_the_same_in_every_frame_at_all_five_sizes() -> void:
	for i in range(SIZES.size()):
		await _check_walk(23, SIZES[i], SIZE_NAMES[i])


func test_IR256_level_29_board_rect_is_the_same_in_every_frame_at_all_five_sizes() -> void:
	for i in range(SIZES.size()):
		await _check_walk(29, SIZES[i], SIZE_NAMES[i])


func test_IR256_level_36_board_rect_is_the_same_in_every_frame_at_all_five_sizes() -> void:
	for i in range(SIZES.size()):
		await _check_walk(36, SIZES[i], SIZE_NAMES[i])


## "UiLayout.board_rect_between(...) gives the same rectangle, so a prompt level lays out like any other": a level with no prompts and the same board size has the same rect as a prompt level's quiet frame.
func test_IR256_a_prompt_level_lays_out_like_a_level_without_prompts_of_the_same_board_size() -> void:
	var vp: Vector2 = SIZES[0]
	var plain: Control = await open_quiet(1, vp)
	var plain_rect: Rect2 = board_rect(plain)
	var plain_dims: Vector2i = Vector2i((plain.get("session") as LevelSession).board().width, (plain.get("session") as LevelSession).board().height)
	var live: Control = await open_live(1, vp)
	assert_true(same_rect(board_rect(live), plain_rect), "level 1 with its banner showing has the rect of level 1 with no prompt (%s vs %s)" % [board_rect(live), plain_rect])
	# a level of the same board dimensions that has no prompt in the file (level 7 is not in prompts.json)
	for other in [7, 9, 14, 15]:
		var o: Control = await open_level(other, vp, [], {})
		var b: BoardModel = (o.get("session") as LevelSession).board()
		if Vector2i(b.width, b.height) == plain_dims:
			assert_true(same_rect(board_rect(o), plain_rect), "level %d (no prompt, same board size) has level 1's rect" % other)
			return
	pending("no prompt-free level with level 1's board size found among 7, 9, 14, 15")


# ---------------------------------------------------------------- IR-262 (named failing levels, the pop-up, every tutorial level)

func test_IR262_levels_11_and_29_do_not_shrink_through_the_banner_at_540x960_390x844_and_820x1180() -> void:
	for level in [11, 29]:
		for i in [0, 1, 3]:
			await _check_walk(level, SIZES[i], SIZE_NAMES[i])


func test_IR262_level_29_peach_toss_popup_frames_keep_the_rect() -> void:
	var vp: Vector2 = SIZES[0]
	var quiet: Control = await open_quiet(29, vp)
	var want: Rect2 = board_rect(quiet)
	quiet.queue_free()
	var scene: Control = await open_level(29, vp, ["29.unlock", "29.tap_piece"], boosters_for(29, false))
	var session: LevelSession = scene.get("session") as LevelSession
	scene.call("_on_hero_button", "peach_toss")
	await frames(scene, 6)
	await tap_cell(scene, Vector2i(3, 3))
	await frames(scene, 6)
	assert_ne(session.line_choice_cell(), LevelSession.NO_CELL, "the line pop-up is open")
	for i in range(30):
		await frames(scene, 1)
		assert_true(same_rect(board_rect(scene), want), "pop-up frame %d: board rect %s, normal %s" % [i, board_rect(scene), want])
		if i == 10 and not session.tutorial_prompt_showing().is_empty():
			session.dismiss_tutorial_prompt()


func test_IR262_every_tutorial_level_of_the_file_has_rect_before_equal_during_equal_after_each_banner_at_540x960() -> void:
	await _every_level(SIZES[0])


func test_IR262_every_tutorial_level_at_the_primary_sizes_412x915_and_538x802() -> void:   # 29 Dec 2026
	await _every_level(SIZES5[0])
	await _every_level(SIZES5[1])


func test_IR256_IR262_booster_levels_11_23_29_36_keep_the_rect_at_the_primary_sizes() -> void:   # 29 Dec 2026
	for level in [11, 23, 29, 36]:
		for i in range(PRIMARY_COUNT):
			await _check_walk(level, SIZES5[i], SIZES5_NAMES[i])


func _every_level(vp: Vector2) -> void:
	var levels: Array = []
	for id in TutorialPrompts.valid_ids():
		if id.begins_with("home."):
			continue
		var lv: int = int(id.split(".")[0])
		if not levels.has(lv):
			levels.append(lv)
	assert_gt(levels.size(), 15, "the file names many tutorial levels")
	for lv in levels:
		var quiet: Control = await open_quiet(lv, vp)
		var want: Rect2 = board_rect(quiet)
		quiet.queue_free()
		await get_tree().process_frame
		var scene: Control = await open_live(lv, vp)
		var session: LevelSession = scene.get("session") as LevelSession
		var guard: int = 0
		var seen_banner: bool = false
		# a level whose moment is `hint` (level 5) shows its banner only at the first idle hint (5 s): advance the idle clock
		if TutorialPrompts.valid_ids().has("%d.hint" % lv):
			(scene.get("idle") as IdleHint).tick(5.0)
			await frames(scene, 2)
		while guard < 8:
			if not session.tutorial_prompt_showing().is_empty():
				seen_banner = true
			for i in range(8):
				await frames(scene, 1)
				assert_true(same_rect(board_rect(scene), want), "level %d, banner '%s', frame %d: rect %s, normal %s" % [lv, showing_id(scene), i, board_rect(scene), want])
			if session.tutorial_prompt_showing().is_empty():
				break
			session.dismiss_tutorial_prompt()
			guard += 1
		await frames(scene, 6)
		assert_true(same_rect(board_rect(scene), want), "level %d after its banners: rect %s, normal %s" % [lv, board_rect(scene), want])
		assert_true(seen_banner, "level %d showed a banner" % lv)
		scene.queue_free()
		await get_tree().process_frame


func test_IR256_a_resize_between_frames_compares_both_frames_at_the_new_size() -> void:
	var scene: Control = await open_live(1, SIZES[0])
	for i in [1, 2, 3]:
		var vp: Vector2 = SIZES[i]
		scene.call("set_view_size", vp)
		await frames(scene, 3)
		var with_banner: Rect2 = board_rect(scene)
		(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
		await frames(scene, 20)
		var without: Rect2 = board_rect(scene)
		assert_true(same_rect(with_banner, without), "%s: the rect with and without the banner is the same (%s vs %s)" % [SIZE_NAMES[i], with_banner, without])
		var quiet: Control = await open_quiet(1, vp)
		assert_true(same_rect(without, board_rect(quiet)), "%s: and equals the normal frame at that size" % SIZE_NAMES[i])
		quiet.queue_free()
		await get_tree().process_frame
