# GUT tests for IR-298 (28 Dec 2026): in the tile-match tutorials (levels 1 to 6, 8, 12) NO arrow picture is drawn on the swap pointer; the real pieces still
# slide in the swap loop (IR-167) and the hand (UI_HAND) still points. Level 29's line arrows (IR-194) and a one-cell hand stay.
# No new names: reads pointer_info() and tutorial_layer_texture_keys() of tests/API_CONTRACT.md section 54.1; the arrow_key of a swap pointer must now be "".
# Check: run this file with -gselect=test_tutorial_no_swap_arrow_ir298.
extends "res://tests/helpers/tutorial_view_base.gd"

const ARROW_KEYS: Array[String] = ["UI_ARROW_ROW", "UI_ARROW_COL", "UI_ARROW_DIAG_UP", "UI_ARROW_DIAG_DOWN"]
const SWAP_LEVELS: Array[int] = [1, 2, 3, 4, 6, 8, 12]   # level 5's pointer shows only with the idle hint (moment `hint`), checked separately


func _no_arrow(scene: Control, label: String) -> void:
	var p: Dictionary = pointer(scene)
	assert_eq(String(p.get("arrow_key", "x")), "", "%s: the pointer has no arrow key" % label)
	var r: Rect2 = p.get("arrow_rect", Rect2())
	assert_lte(r.size.x * r.size.y, 0.0, "%s: the arrow rectangle is empty (%s)" % [label, r])
	if scene.has_method("tutorial_layer_texture_keys"):
		for key in scene.call("tutorial_layer_texture_keys"):
			assert_false(ARROW_KEYS.has(String(key)), "%s: tutorial layer holds the arrow picture %s" % [label, key])
	else:
		fail_test("missing API: GreyboxScene.tutorial_layer_texture_keys() (API_CONTRACT.md section 54.1)")
	var arrow: Variant = scene.get("prompt_arrow")
	if arrow is Sprite2D:
		assert_false((arrow as Sprite2D).is_visible_in_tree(), "%s: the arrow sprite is not visible" % label)


func test_IR298_1_level_1_swap_pointer_is_the_hand_alone_with_the_cells_2_5_and_3_5() -> void:
	var scene: Control = await open_live(1, SIZES[0])
	var guard: int = 0
	while showing_id(scene) != "1.first_move" and guard < 6:
		(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
		await frames(scene, 3)
		guard += 1
	await frames(scene, 20)
	var p: Dictionary = pointer(scene)
	assert_true(bool(p.get("visible", false)), "the pointer shows")
	assert_eq(String(p.get("hand_key", "")), "UI_HAND", "the hand stays")
	var cells: Array = []
	for c in p.get("cells", []):
		cells.append(Vector2i(c))
	cells.sort()
	assert_eq(cells, [Vector2i(2, 5), Vector2i(3, 5)], "the swap cells")
	_no_arrow(scene, "level 1 first_move")
	if scene.has_method("tutorial_layer_texture_keys"):
		var keys: Array = scene.call("tutorial_layer_texture_keys")
		for key in keys:
			assert_eq(String(key), "UI_HAND", "the swapped cells are covered by no picture but the hand (got %s)" % key)
	assert_gt(float((p.get("hand_rect", Rect2()) as Rect2).size.x), 0.0, "the hand has a rectangle")


func test_IR298_2_every_tile_match_tutorial_start_prompt_has_the_hand_and_no_arrow() -> void:
	for level in SWAP_LEVELS:
		var scene: Control = await open_live(level, SIZES[0])
		await frames(scene, 20)
		var p: Dictionary = pointer(scene)
		assert_true(bool(p.get("visible", false)), "level %d: a swap pointer shows at the start" % level)
		assert_eq(String(p.get("hand_key", "")), "UI_HAND", "level %d: hand" % level)
		assert_eq((p.get("cells", []) as Array).size(), 2, "level %d: it points at a swap (two cells)" % level)
		_no_arrow(scene, "level %d start" % level)


func test_IR298_2b_level_5_idle_hint_pointer_has_no_arrow_when_it_shows() -> void:
	var scene: Control = await open_live(5, SIZES[0])
	await frames(scene, 20)
	(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
	(scene.get("idle") as IdleHint).touch()
	(scene.get("idle") as IdleHint).tick(5.1)
	await frames(scene, 20)
	_no_arrow(scene, "level 5")


func test_IR298_3_the_hand_is_the_same_instance_through_stages_1_and_2_without_the_arrow() -> void:
	var scene: Control = await open_live(1, SIZES[0])
	var guard: int = 0
	while showing_id(scene) != "1.first_move" and guard < 6:
		(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
		await frames(scene, 3)
		guard += 1
	await frames(scene, 10)
	var a: Dictionary = pointer(scene)
	(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
	await frames(scene, 5)
	var b: Dictionary = pointer(scene)
	assert_eq(int(b.get("instance_id", -1)), int(a.get("instance_id", -2)), "the same pointer node through stage 1 and 2")
	assert_eq(String(b.get("arrow_key", "x")), "", "still no arrow in stage 2")


func test_IR298_4_level_29_pick_line_step_still_draws_its_line_arrows() -> void:
	var scene: Control = await open_level(29, SIZES[0], ["29.unlock", "29.tap_piece"], boosters_for(29, false))
	scene.call("_on_hero_button", "peach_toss")
	await frames(scene, 6)
	await tap_cell(scene, Vector2i(3, 3))
	await frames(scene, 20)
	var p: Dictionary = pointer(scene)
	assert_true(bool(p.get("visible", false)), "the pointer shows the line choice")
	assert_true(ARROW_KEYS.has(String(p.get("arrow_key", ""))), "its line arrow stays (got '%s')" % p.get("arrow_key", ""))


func test_IR298_5_one_cell_hand_targets_keep_the_hand() -> void:
	var scene: Control = await open_live(23, SIZES[0])
	(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
	scene.call("_on_hero_button", "tail_slam")
	await frames(scene, 20)
	var p: Dictionary = pointer(scene)
	assert_true(bool(p.get("visible", false)))
	assert_eq(String(p.get("hand_key", "")), "UI_HAND")
	assert_eq(String(p.get("arrow_key", "x")), "")


func test_IR298_6_the_real_pieces_still_slide_in_the_swap_loop_with_the_hand() -> void:
	# IR-149 / IR-167 stay: the swap loop runs on the real pieces while the hand points; only the arrow went.
	var scene: Control = await open_live(1, SIZES[0])
	await frames(scene, 20)
	if not scene.has_method("swap_demo_running"):
		fail_test("missing API: GreyboxScene.swap_demo_running() (IR-167)")
		return
	assert_true(bool(scene.call("swap_demo_running")), "the swap loop of the real pieces runs at the tutorial's swap pointer")
	assert_eq(String(pointer(scene).get("hand_key", "")), "UI_HAND")
