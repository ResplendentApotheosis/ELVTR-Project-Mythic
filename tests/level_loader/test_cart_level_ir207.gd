# GUT tests for how a level file writes the harvest cart (OB05; IR-207, owner decision GDD rows 176, 77, 88, OQ-285 answered 25 Dec 2026), the cart's goal count
# (IR-215 tests 2 and 3) and several carts (IR-216 / IR-207 test 7). Validator and loader only, on synthetic level data: no file under levels/ is read
# (step 3 reworks those). Replaces the shrine tests of IR-73 (test_validator_rules.gd, test_board_layout.gd).
# Error tags (tests/API_CONTRACT.md 52.2): a cart shape / needs / hp problem starts "IR-207"; a debut problem "IR-198"; a goal count problem "IR-61".
# Check: run res://tests/level_loader/test_cart_level_ir207.gd.
extends "res://tests/level_loader/level_loader_test_base.gd"

const THREE: Dictionary = {"tier": "intro", "colors": 3, "color_set": ["red", "yellow", "blue"]}


func _cart(needs: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var d: Dictionary = {"type": "OB05", "x": 3, "y": 3, "w": 2, "h": 2, "needs": needs}
	for k in extra:
		d[k] = extra[k]
	return d


## A level 13 (the cart's debut, an intro level: one goal slot) whose only goal is the cart.
func _level13(cart: Dictionary, overrides: Dictionary = {}) -> Dictionary:
	var o: Dictionary = {"goals": [{"obstacle": "OB05", "count": 1}], "objects": [cart]}
	for k in overrides:
		o[k] = overrides[k]
	return LF.valid(13, o)


# ---------------------------------------------------------------- IR-207 validator

func test_IR207_T1_valid_needs_on_level_13() -> void:
	for needs in [{"red": 4}, {"red": 2, "blue": 2}, {"red": 1}, {"red": 1, "blue": 1, "green": 1, "yellow": 1}]:
		expect_valid(_level13(_cart(needs)), "needs %s" % [needs], 13)


func test_IR207_T2_rejected_needs() -> void:
	expect_rejected(_level13(_cart({"red": 3, "blue": 2})), "IR-207", "total 5")
	expect_rejected(_level13(_cart({})), "IR-207", "empty needs")
	var no_needs: Dictionary = _cart({})
	no_needs.erase("needs")
	expect_rejected(_level13(no_needs), "IR-207", "no needs")
	expect_rejected(_level13(_cart({"red": 2, "blue": 0})), "IR-207", "a count of 0")
	expect_rejected(_level13(_cart({"purple": 1})), "IR-207", "purple")
	expect_rejected(_level13(_cart({"red": -1, "blue": 2})), "IR-207", "a negative count")


func test_IR207_T2b_needs_must_be_among_the_levels_colours() -> void:
	# a 3-colour level (red, yellow, blue) is an intro level; level 13 is an intro level in the plan.
	expect_rejected(_level13(_cart({"green": 1}), THREE), "IR-207", "green on a red/yellow/blue level")
	expect_valid(_level13(_cart({"yellow": 2}), THREE), "yellow is allowed there", 13)


func test_IR207_T3_only_a_2x2_on_playable_free_cells_is_valid() -> void:
	for size in [[1, 1], [3, 1], [1, 3], [3, 3], [2, 3], [3, 2], [2, 1], [1, 2]]:
		expect_rejected(_level13(_cart({"red": 1}, {"w": size[0], "h": size[1]})), "IR-207", "size %dx%d" % [size[0], size[1]])
	var no_size: Dictionary = _cart({"red": 1})
	no_size.erase("w")
	no_size.erase("h")
	expect_rejected(_level13(no_size), "IR-207", "no w and h (1x1 by default is not a cart)")
	var hole: Array = LF.with_char(LF.rows(9, 9, "#"), 4, 4, ".")
	expect_rejected(_level13(_cart({"red": 1}), {"cells": hole}), ["IR-66", "IR-207"], "a cart cell on a . cell")
	var other: Dictionary = {"type": "OB02", "x": 4, "y": 4, "hp": 1}
	expect_rejected(_level13(_cart({"red": 1}), {"objects": [_cart({"red": 1}), other]}), ["IR-66", "IR-207"], "an object on a cart cell")
	expect_rejected(_level13(_cart({"red": 1}, {"x": 8, "y": 3})), ["IR-66", "IR-207"], "a cart one cell off the right edge")
	expect_rejected(_level13(_cart({"red": 1}, {"x": 3, "y": 8})), ["IR-66", "IR-207"], "a cart one cell off the bottom edge")


func test_IR207_T4_an_hp_field_on_a_cart_is_an_error_in_the_validator() -> void:
	expect_rejected(_level13(_cart({"red": 2}, {"hp": 2})), "IR-207", "hp 2 (owner answer OQ-285, 25 Dec 2026)")
	expect_rejected(_level13(_cart({"red": 2}, {"hp": 1})), "IR-207", "hp 1")


func test_IR207_T6_a_cart_before_level_13_is_rejected_by_the_debut_table() -> void:
	expect_rejected(LF.valid(12, {"goals": [{"obstacle": "OB05", "count": 1}], "objects": [_cart({"red": 2})]}), "IR-198", "level 12 with a cart")
	expect_valid(_level13(_cart({"red": 2})), "level 13 with a cart", 13)


func test_IR207_T7_several_carts_are_rejected_while_the_default_stands() -> void:
	var a: Dictionary = _cart({"red": 1}, {"x": 1, "y": 1})
	var b: Dictionary = _cart({"blue": 1}, {"x": 5, "y": 5})
	expect_rejected(LF.valid(19, {"goals": [{"obstacle": "OB05", "count": 2}, {"obstacle": "OB02", "count": 3}], "objects": [a, b,
		{"type": "OB02", "x": 0, "y": 6, "hp": 2}, {"type": "OB02", "x": 1, "y": 6, "hp": 2}, {"type": "OB02", "x": 2, "y": 6, "hp": 2}]}),
		["IR-207", "IR-216"], "two carts and goal count 2 (at most 1 cart per level, OQ-290 default)")
	expect_rejected(_level13(a, {"objects": [a, b]}), "IR-61", "goal count 1 with 2 carts placed")


# ---------------------------------------------------------------- IR-215 (validator)

func test_IR215_T2_goal_count_must_equal_the_carts_placed() -> void:
	expect_rejected(_level13(_cart({"red": 2}), {"goals": [{"obstacle": "OB05", "count": 2}]}), "IR-61", "goal OB05 count 2 with one cart")
	expect_valid(_level13(_cart({"red": 2})), "goal count 1 with one cart", 13)


func test_IR215_T3_a_fragment_level_with_a_cart_uses_one_slot_for_the_cart() -> void:
	var goo: Array = LF.with_char(LF.rows(9, 9, "."), 0, 8, "1")
	var d: Dictionary = LF.valid(33, {
		"underlay": goo,
		"goals": [{"obstacle": "OB07", "count": 1, "fragment": true}, {"obstacle": "OB05", "count": 1}, {"obstacle": "OB10", "count": 1}],
		"objects": [{"type": "OB07", "x": 8, "y": 8, "hp": 1, "fragment": true}, _cart({"red": 2, "blue": 1}, {"x": 2, "y": 2})]})
	expect_valid(d, "fragment + cart + goo = 3 goals on a medium level; the fragment keeps its own slot (IR-31)", 33)


# ---------------------------------------------------------------- IR-207 loader

func _board_of(level: Dictionary) -> Variant:
	var a: Variant = _call("load_level", [level, {}])
	return null if a == null else a.board


func test_IR207_T5_loader_places_the_cart_with_its_tied_pieces_in_board_letters() -> void:
	var level: Dictionary = LF.level(13, {"objects": [_cart({"red": 2, "blue": 1})]})
	var b: Variant = _board_of(level)
	if b == null:
		fail_test("the loader refused a valid cart: %s" % [LevelLoader.last_errors])
		return
	for c in [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(4, 4)]:
		assert_eq(b.content_id(c.x, c.y), "OB05", "the cart covers %s" % c)
		assert_eq(b.get_kind(c.x, c.y), "", "no piece in the cart cell %s" % c)
	assert_eq(b.get_content(3, 3).rect, Rect2i(3, 3, 2, 2))
	assert_eq(b.shrine_needs(3, 3), {"R": 2, "B": 1}, "needs stored in board letters")
	assert_eq(b.get_content(3, 3).needs_total, {"R": 2, "B": 1}, "the starting counts are kept")
	assert_eq(BB.cart_slots(b, 3, 3), ["R", "R", "B"], "compartments: reading order, colours in the order the file lists them (OQ-286)")


func test_IR207_loader_keeps_the_order_of_needs_for_the_compartments() -> void:
	var b: Variant = _board_of(LF.level(13, {"objects": [_cart({"green": 1, "red": 1, "yellow": 1, "blue": 1})]}))
	if b == null:
		return
	assert_eq(BB.cart_slots(b, 3, 3), ["G", "R", "Y", "B"], "one compartment per tied piece, in the file's colour order")


func test_IR207_T4_the_loader_refuses_a_cart_with_an_hp_field() -> void:
	var a: Variant = _call("load_level", [LF.level(13, {"objects": [_cart({"red": 2}, {"hp": 2})]}), {}])
	assert_eq(a, null, "no attempt is built from a cart with hp (owner answer OQ-285)")
	var errors: Array = LevelLoader.last_errors
	assert_gt(LF.count_ir(errors, "IR-207"), 0, "last_errors has an error starting IR-207, got %s" % [errors])


func test_IR207_a_cart_without_hp_loads_with_no_error() -> void:
	var a: Variant = _call("load_level", [LF.level(13, {"objects": [_cart({"red": 2})]}), {}])
	assert_ne(a, null, "a good cart builds")
	assert_eq(LevelLoader.last_errors, [])


func test_IR207_retry_rebuilds_the_cart_with_all_pieces_tied_again() -> void:
	var a: Variant = load_attempt(LF.level(13, {"objects": [_cart({"red": 2, "blue": 1})]}), {"seed": 4})
	if a == null:
		return
	var r: Variant = retry(a)
	if r == null:
		return
	assert_eq(BB.cart_slots(r.board, 3, 3), ["R", "R", "B"], "a retry starts with every piece tied (IR-71)")
