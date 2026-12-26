# Tests the final-art texture table of ObstacleTheme: plain colour pieces, one neutral image per special (no colour layer, OQ-131), hp-specific obstacle art, pillars built
# from blocks, checker floor art and fragment markers. Art skin only; no game rule (IR) is tested here.
# Check: run the GUT suite; this file is tests/greybox/test_theme_art_slots.gd.
extends GutTest

const PLAIN: Array[String] = ["R", "Y", "B", "G"]
const BADGED: Array[String] = ["rocket_row", "rocket_col", "firecracker", "crane"]

var _saved: Dictionary = {}
var _draw_calls: int = 0
var _draw_done: int = 0


func before_each() -> void:
	_saved = ObstacleTheme.textures.duplicate()
	ObstacleTheme.textures = {}


func after_each() -> void:
	ObstacleTheme.textures = _saved.duplicate()


# ---------------------------------------------------------------- helpers

func _tex() -> Texture2D:
	return ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))


func _give(keys: Array) -> void:
	for k in keys:
		ObstacleTheme.textures[String(k)] = _tex()


func _give_everything() -> void:
	var keys: Array = ["R", "Y", "B", "G", "rocket_row", "rocket_col", "firecracker", "crane", "orb", "drop",
		"drop_fragment", "drop_OB11", "OB02", "OB02_1", "OB02_2", "OB02_3", "OB03", "OB03_1", "OB03_2",
		"OB04", "OB05", "OB06", "OB06_cap", "OB06_mid", "OB06_base", "OB10", "floor", "floor_light", "floor_dark"]
	_give(keys)


func _keys_of(plan: Array[Dictionary]) -> Array:
	var out: Array = []
	for e in plan:
		out.append(e["key"])
	return out


func _node_with_draw(body: Callable) -> Node2D:
	var node: Node2D = Node2D.new()
	add_child_autofree(node)
	_draw_calls = 0
	_draw_done = 0
	node.draw.connect(func() -> void:
		_draw_calls += 1
		body.call(node)
		_draw_done += 1)
	node.queue_redraw()
	return node


func _run_draw(body: Callable) -> void:
	_node_with_draw(body)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_gt(_draw_calls, 0, "the draw callback ran")
	assert_eq(_draw_done, _draw_calls, "every draw callback finished without stopping early")


func _draw_everything(node: Node2D) -> void:
	var rect: Rect2 = Rect2(0, 0, 64, 64)
	var font: Font = ThemeDB.fallback_font
	for c in PLAIN:
		ObstacleTheme.draw_piece(node, {"kind": "plain", "color": c}, 64.0)
	for k in BADGED:
		ObstacleTheme.draw_piece(node, {"kind": k, "color": "R"}, 64.0)
	ObstacleTheme.draw_piece(node, {"kind": "orb", "color": ""}, 64.0)
	ObstacleTheme.draw_piece(node, {"kind": "drop", "color": "", "item": "fragment"}, 64.0)
	ObstacleTheme.draw_piece(node, {"kind": "drop", "color": "", "item": "OB11"}, 64.0)
	for hp in [1, 2, 3]:
		ObstacleTheme.draw_content(node, rect, {"id": "OB02", "hp": hp}, font)
		ObstacleTheme.draw_content(node, rect, {"id": "OB02", "hp": hp, "fragment": true}, font)
	for hp in [1, 2]:
		ObstacleTheme.draw_overlay(node, rect, "OB03", hp, font)
	ObstacleTheme.draw_content(node, rect, {"id": "OB05", "hp": 3, "slots": ["R", "R", "Y"]}, font)
	ObstacleTheme.draw_content(node, rect, {"id": "OB05", "hp": 3, "slots": ["", "R"]}, font)
	for hp in [1, 2, 3, 4]:
		ObstacleTheme.draw_content(node, Rect2(0, 0, 64, 256), {"id": "OB06", "hp": hp}, font)
		ObstacleTheme.draw_content(node, Rect2(0, 0, 256, 64), {"id": "OB06", "hp": hp}, font)
	ObstacleTheme.draw_underlay(node, rect, "OB04", 1)
	ObstacleTheme.draw_underlay(node, rect, "OB10", 2)
	ObstacleTheme.draw_floor(node, rect, 0, 0)
	ObstacleTheme.draw_floor(node, rect, 1, 0)


# ---------------------------------------------------------------- table basics

func test_has_art_false_for_empty_table() -> void:
	assert_false(ObstacleTheme.has_art("R"))
	assert_false(ObstacleTheme.has_art(""))


func test_has_art_true_for_texture_object() -> void:
	_give(["R"])
	assert_true(ObstacleTheme.has_art("R"))
	assert_false(ObstacleTheme.has_art("Y"))


func test_has_art_false_for_missing_path() -> void:
	ObstacleTheme.textures["R"] = "res://does/not/exist.png"
	assert_false(ObstacleTheme.has_art("R"), "a path that does not resolve is not art")


func test_empty_table_every_plan_is_placeholder() -> void:
	assert_eq(ObstacleTheme.piece_plan({"kind": "plain", "color": "R"}).size(), 0)
	assert_eq(ObstacleTheme.piece_plan({"kind": "rocket_row", "color": "R"}).size(), 0)
	assert_eq(ObstacleTheme.piece_plan({"kind": "orb", "color": ""}).size(), 0)
	assert_eq(ObstacleTheme.piece_plan({"kind": "drop", "color": "", "item": "fragment"}).size(), 0)
	assert_eq(ObstacleTheme.pillar_plan(Rect2(0, 0, 64, 192), 3).size(), 0)
	assert_eq(ObstacleTheme.art_key("OB02", 3), "")
	assert_eq(ObstacleTheme.floor_key(0, 0), "")
	assert_eq(ObstacleTheme.floor_key(1, 0), "")


# ---------------------------------------------------------------- (1) specials: one neutral image each, no colour layer (OQ-131)

func test_plain_piece_uses_colour_art() -> void:
	_give(["R"])
	var plan: Array[Dictionary] = ObstacleTheme.piece_plan({"kind": "plain", "color": "R"})
	assert_eq(plan.size(), 1)
	assert_eq(plan[0]["key"], "R")
	assert_false(plan[0]["rotate"])
	assert_eq(ObstacleTheme.piece_plan({"kind": "plain", "color": "Y"}).size(), 0, "no art for Y")


func test_special_uses_one_neutral_image_and_ignores_any_colour() -> void:
	for k in ["rocket_row", "firecracker", "crane"]:
		ObstacleTheme.textures = {}
		_give(["R", "B", k])
		for color in ["", "R", "B"]:
			var plan: Array[Dictionary] = ObstacleTheme.piece_plan({"kind": k, "color": color})
			assert_eq(_keys_of(plan), [k], "%s (look colour '%s'): one layer, the special's own image, no colour layer" % [k, color])
			assert_false(plan[0]["rotate"])


func test_red_and_blue_looking_rockets_get_the_same_single_layer() -> void:
	_give(["R", "B", "rocket_row"])
	var red: Array[Dictionary] = ObstacleTheme.piece_plan({"kind": "rocket_row", "color": "R"})
	var blue: Array[Dictionary] = ObstacleTheme.piece_plan({"kind": "rocket_row", "color": "B"})
	assert_eq(_keys_of(red), ["rocket_row"])
	assert_eq(_keys_of(blue), ["rocket_row"])


func test_rocket_col_uses_own_art_when_present() -> void:
	_give(["rocket_row", "rocket_col"])
	var plan: Array[Dictionary] = ObstacleTheme.piece_plan({"kind": "rocket_col", "color": ""})
	assert_eq(_keys_of(plan), ["rocket_col"])
	assert_false(plan[0]["rotate"])


func test_rocket_col_falls_back_to_turned_row_art() -> void:
	_give(["rocket_row"])
	var plan: Array[Dictionary] = ObstacleTheme.piece_plan({"kind": "rocket_col", "color": ""})
	assert_eq(_keys_of(plan), ["rocket_row"])
	assert_true(plan[0]["rotate"], "row image turned for a column rocket")


func test_rocket_row_never_rotates() -> void:
	_give(["rocket_row"])
	var plan: Array[Dictionary] = ObstacleTheme.piece_plan({"kind": "rocket_row", "color": ""})
	assert_false(plan[0]["rotate"])


func test_missing_special_art_falls_back_whole_piece() -> void:
	_give(["R", "B"])
	for k in BADGED:
		assert_eq(ObstacleTheme.piece_plan({"kind": k, "color": ""}).size(), 0, "%s without its image is all placeholder" % k)


func test_special_needs_no_colour_art() -> void:
	_give(["rocket_row", "rocket_col", "firecracker", "crane"])
	for k in BADGED:
		assert_eq(ObstacleTheme.piece_plan({"kind": k, "color": ""}).size(), 1, "%s needs only its own image" % k)


func test_rocket_col_with_no_row_or_col_image_falls_back() -> void:
	_give(["R"])
	assert_eq(ObstacleTheme.piece_plan({"kind": "rocket_col", "color": ""}).size(), 0)


func test_orb_plan() -> void:
	_give(["orb"])
	var plan: Array[Dictionary] = ObstacleTheme.piece_plan({"kind": "orb", "color": ""})
	assert_eq(_keys_of(plan), ["orb"])
	assert_false(plan[0]["rotate"])


func test_drop_prefers_item_key_then_generic() -> void:
	_give(["drop"])
	assert_eq(_keys_of(ObstacleTheme.piece_plan({"kind": "drop", "color": "", "item": "fragment"})), ["drop"])
	_give(["drop_fragment"])
	assert_eq(_keys_of(ObstacleTheme.piece_plan({"kind": "drop", "color": "", "item": "fragment"})), ["drop_fragment"])
	assert_eq(_keys_of(ObstacleTheme.piece_plan({"kind": "drop", "color": "", "item": "OB11"})), ["drop"],
		"other items use the generic drop art")


func test_drop_without_any_art_is_placeholder() -> void:
	_give(["R"])
	assert_eq(ObstacleTheme.piece_plan({"kind": "drop", "color": "", "item": "fragment"}).size(), 0)


# ---------------------------------------------------------------- (2) hp-specific obstacle art

func test_layered_obstacle_prefers_hp_key() -> void:
	_give(["OB02", "OB02_3"])
	assert_eq(ObstacleTheme.art_key("OB02", 3), "OB02_3")
	assert_eq(ObstacleTheme.art_key("OB02", 2), "OB02", "no OB02_2 art, so the base key")


func test_layered_obstacle_falls_back_to_base_key() -> void:
	_give(["OB02"])
	for hp in [1, 2, 3]:
		assert_eq(ObstacleTheme.art_key("OB02", hp), "OB02")


func test_layered_obstacle_no_art_gives_empty_key() -> void:
	_give(["OB03"])
	assert_eq(ObstacleTheme.art_key("OB02", 1), "")


func test_layered_obstacle_hp_only_art_without_base() -> void:
	_give(["OB03_2"])
	assert_eq(ObstacleTheme.art_key("OB03", 2), "OB03_2")
	assert_eq(ObstacleTheme.art_key("OB03", 1), "")


# ---------------------------------------------------------------- (3) pillar built from blocks

func test_pillar_tiles_rect_with_cap_mid_base() -> void:
	_give(["OB06_cap", "OB06_mid", "OB06_base"])
	var rect: Rect2 = Rect2(10, 20, 64, 256)
	var plan: Array[Dictionary] = ObstacleTheme.pillar_plan(rect, 4)
	assert_eq(_keys_of(plan), ["OB06_cap", "OB06_mid", "OB06_mid", "OB06_base"])
	var y: float = rect.position.y
	for e in plan:
		var r: Rect2 = e["rect"]
		assert_almost_eq(r.position.x, rect.position.x, 0.001)
		assert_almost_eq(r.size.x, rect.size.x, 0.001)
		assert_almost_eq(r.position.y, y, 0.001, "no gap or overlap")
		assert_almost_eq(r.size.y, 64.0, 0.001, "equal blocks")
		assert_false(e["rotate"])
		y += r.size.y
	assert_almost_eq(y, rect.end.y, 0.001, "blocks cover the whole rect")


func test_pillar_hp_one_is_a_single_cap() -> void:
	_give(["OB06_cap", "OB06_mid", "OB06_base"])
	var rect: Rect2 = Rect2(0, 0, 64, 192)
	var plan: Array[Dictionary] = ObstacleTheme.pillar_plan(rect, 1)
	assert_eq(_keys_of(plan), ["OB06_cap"])
	assert_eq(plan[0]["rect"], rect)


func test_pillar_hp_zero_counts_as_one_block() -> void:
	_give(["OB06_cap"])
	assert_eq(_keys_of(ObstacleTheme.pillar_plan(Rect2(0, 0, 64, 128), 0)), ["OB06_cap"])


func test_pillar_hp_two_is_cap_and_base() -> void:
	_give(["OB06_cap", "OB06_base"])
	var plan: Array[Dictionary] = ObstacleTheme.pillar_plan(Rect2(0, 0, 64, 128), 2)
	assert_eq(_keys_of(plan), ["OB06_cap", "OB06_base"])
	assert_almost_eq((plan[0]["rect"] as Rect2).size.y, 64.0, 0.001)
	assert_almost_eq((plan[1]["rect"] as Rect2).position.y, 64.0, 0.001)


func test_pillar_hp_three_has_one_mid() -> void:
	_give(["OB06_cap", "OB06_mid", "OB06_base"])
	var plan: Array[Dictionary] = ObstacleTheme.pillar_plan(Rect2(0, 0, 64, 192), 3)
	assert_eq(_keys_of(plan), ["OB06_cap", "OB06_mid", "OB06_base"])


func test_wide_pillar_rotates() -> void:
	_give(["OB06_cap", "OB06_mid", "OB06_base"])
	var rect: Rect2 = Rect2(5, 7, 192, 64)
	var plan: Array[Dictionary] = ObstacleTheme.pillar_plan(rect, 3)
	assert_eq(_keys_of(plan), ["OB06_cap", "OB06_mid", "OB06_base"], "first block first")
	var x: float = rect.position.x
	for e in plan:
		var r: Rect2 = e["rect"]
		assert_true(e["rotate"], "wide pillar blocks are turned")
		assert_almost_eq(r.position.x, x, 0.001, "left to right, no gaps")
		assert_almost_eq(r.size.x, 64.0, 0.001)
		assert_almost_eq(r.position.y, rect.position.y, 0.001)
		assert_almost_eq(r.size.y, rect.size.y, 0.001)
		x += r.size.x
	assert_almost_eq(x, rect.end.x, 0.001)


func test_square_rect_counts_as_tall() -> void:
	_give(["OB06_cap", "OB06_base"])
	var plan: Array[Dictionary] = ObstacleTheme.pillar_plan(Rect2(0, 0, 64, 64), 2)
	assert_eq(plan.size(), 2)
	assert_false(plan[0]["rotate"], "height >= width is tall")
	assert_almost_eq((plan[1]["rect"] as Rect2).position.y, 32.0, 0.001)


func test_pillar_missing_mid_art_falls_back_whole() -> void:
	_give(["OB06_cap", "OB06_base"])
	assert_eq(ObstacleTheme.pillar_plan(Rect2(0, 0, 64, 192), 3).size(), 0, "mid needed but missing")
	assert_eq(ObstacleTheme.pillar_plan(Rect2(0, 0, 64, 128), 2).size(), 2, "mid not needed at hp 2")


func test_pillar_missing_base_or_cap_falls_back() -> void:
	_give(["OB06_cap"])
	assert_eq(ObstacleTheme.pillar_plan(Rect2(0, 0, 64, 128), 2).size(), 0)
	assert_eq(ObstacleTheme.pillar_plan(Rect2(0, 0, 64, 64), 1).size(), 1)
	ObstacleTheme.textures = {}
	_give(["OB06_base"])
	assert_eq(ObstacleTheme.pillar_plan(Rect2(0, 0, 64, 64), 1).size(), 0)


# ---------------------------------------------------------------- (5) floor

func test_floor_checker_keys() -> void:
	_give(["floor_light", "floor_dark"])
	assert_eq(ObstacleTheme.floor_key(0, 0), "floor_light")
	assert_eq(ObstacleTheme.floor_key(1, 1), "floor_light")
	assert_eq(ObstacleTheme.floor_key(1, 0), "floor_dark")
	assert_eq(ObstacleTheme.floor_key(0, 1), "floor_dark")
	assert_eq(ObstacleTheme.floor_key(3, 4), "floor_dark")


func test_floor_falls_back_to_single_floor_key() -> void:
	_give(["floor"])
	assert_eq(ObstacleTheme.floor_key(0, 0), "floor")
	assert_eq(ObstacleTheme.floor_key(1, 0), "floor")


func test_floor_uses_single_key_when_only_one_checker_key_exists() -> void:
	_give(["floor", "floor_light"])
	assert_eq(ObstacleTheme.floor_key(0, 0), "floor_light")
	assert_eq(ObstacleTheme.floor_key(1, 0), "floor", "dark missing, so the plain floor key")


func test_floor_without_art_is_empty() -> void:
	_give(["R"])
	assert_eq(ObstacleTheme.floor_key(2, 2), "")


# ---------------------------------------------------------------- draw smoke tests (no errors)

func test_draw_everything_with_empty_table() -> void:
	await _run_draw(_draw_everything)


func test_draw_everything_with_every_key_filled() -> void:
	_give_everything()
	await _run_draw(_draw_everything)


func test_draw_fragment_marker_on_textured_obstacle() -> void:
	_give(["OB02", "OB02_2"])
	await _run_draw(func(node: Node2D) -> void:
		var font: Font = ThemeDB.fallback_font
		ObstacleTheme.draw_content(node, Rect2(0, 0, 64, 64), {"id": "OB02", "hp": 2, "fragment": true}, font)
		ObstacleTheme.draw_content(node, Rect2(0, 0, 64, 64), {"id": "OB02", "hp": 3, "fragment": true}, font))


## CHANGED 25 Dec 2026 (IR-214): a cart is drawn from its two pictures with its trapped pieces; there is no needs row any more.
func test_draw_cart_with_trapped_pieces_on_textured_cart() -> void:
	_give(["CART_tied", "CART_open"])
	await _run_draw(func(node: Node2D) -> void:
		var font: Font = ThemeDB.fallback_font
		ObstacleTheme.draw_content(node, Rect2(0, 0, 64, 64), {"id": "OB05", "hp": 3, "slots": ["R", "R", "Y"]}, font))


func test_draw_pillars_with_partial_art() -> void:
	_give(["OB06_cap", "OB06_base"])
	await _run_draw(func(node: Node2D) -> void:
		var font: Font = ThemeDB.fallback_font
		for hp in [1, 2, 3, 4]:
			ObstacleTheme.draw_content(node, Rect2(0, 0, 64, 256), {"id": "OB06", "hp": hp}, font)
			ObstacleTheme.draw_content(node, Rect2(0, 0, 256, 64), {"id": "OB06", "hp": hp}, font))


func test_table_is_restored_between_tests() -> void:
	assert_eq(ObstacleTheme.textures.size(), 0, "before_each starts every test with an empty table")
