# LevelLoader and validator tests for how the water gourd (IR-103, working ID OB17) and the whole-board dew goal appear in a
# level file (17 Dec 2026): IR-66 (the gourd entry), IR-67 (debut 4, 11 MVP IDs), IR-61 (dew count = playable cells, through
# the real validator) and IR-103 test 9 (never a goal, never under moss). The gourd's id is the one constant in src/
# (tests/helpers/gourd_ids.gd). Check: run the level_loader tests.
extends "res://tests/level_loader/level_loader_test_base.gd"


func _gourd(x: int, y: int, extra: Dictionary = {}) -> Dictionary:
	var d: Dictionary = {"type": GourdIds.id(), "x": x, "y": y}
	for k in extra:
		d[k] = extra[k]
	return d


## Medium level 12 (2-3 goals) with a dew goal and an OB02 goal: gourd (4,2), brambles (0..2,6), pinned line_h at (0,4).
## `second_goal` replaces the OB02 goal (the brambles stay on the board).
func _dew12(second_goal: Dictionary = {"obstacle": "OB02", "count": 3}, extra_objects: Array = []) -> Dictionary:
	var d: Dictionary = LF.valid(39)
	d["goals"] = [{"obstacle": "OB04", "count": 81}, second_goal]
	var objects: Array = [_gourd(4, 2)]
	for x in range(3):
		objects.append({"type": "OB02", "x": x, "y": 6, "hp": 2})
	objects.append_array(extra_objects)
	d["objects"] = objects
	d["fixed_tiles"] = [{"x": 0, "y": 4, "tile": "line_h"}]
	return d


# ---------------------------------------------------------------- IR-66

func test_IR66_loader_gourd_entry_is_a_closed_one_hit_gourd_with_no_piece_and_no_dew() -> void:
	var a: Variant = load_attempt(LF.dew_level(31), {"seed": 5})
	if a == null:
		return
	var b: BoardModel = a.board
	assert_eq(b.content_id(4, 4), GourdIds.id(), "a water gourd at (4,4)")
	assert_eq(b.content_hp(4, 4), 1, "1 hit left")
	assert_eq(b.get_kind(4, 4), "", "no piece in the gourd's cell")
	assert_eq(BB.dew_cells(b).size(), 0, "no dew anywhere")
	assert_eq(b.get_kind(0, 4), "rocket_row", "the pinned line_h special is on the board")


func test_IR66_loader_several_gourds_each_is_its_own_closed_gourd() -> void:
	var level: Dictionary = LF.dew_level(31, {"objects": [_gourd(1, 1), _gourd(7, 1), _gourd(4, 7)]})
	var a: Variant = load_attempt(level, {"seed": 5})
	if a == null:
		return
	for c in [Vector2i(1, 1), Vector2i(7, 1), Vector2i(4, 7)]:
		assert_eq(a.board.content_id(c.x, c.y), GourdIds.id(), "gourd at %s" % c)
		assert_eq(a.board.content_hp(c.x, c.y), 1)
		assert_eq(a.board.get_kind(c.x, c.y), "")


func test_IR66_validator_gourd_entry_rules() -> void:
	expect_valid(LF.dew_level(31, {"objects": [_gourd(4, 4, {"hp": 1})]}), "an explicit hp 1 is fine", 31)
	expect_valid(LF.dew_level(31), "no hp key is fine", 31)
	expect_rejected(LF.dew_level(31, {"objects": [_gourd(4, 4, {"hp": 2})]}), "IR-66", "hp 2 (always one hit)")
	expect_rejected(LF.dew_level(31, {"objects": [_gourd(4, 4, {"w": 2})]}), "IR-66", "w 2 (one cell only)")
	expect_rejected(LF.dew_level(31, {"objects": [_gourd(4, 4, {"h": 2})]}), "IR-66", "h 2 (one cell only)")
	var cells: Array = LF.with_char(LF.rows(9, 9, "#"), 4, 4, ".")
	expect_rejected(LF.dew_level(31, {"cells": cells}), "IR-66", "a gourd on a . cell")
	expect_rejected(LF.dew_level(31, {"objects": [_gourd(4, 4), _gourd(4, 4)]}), "IR-66", "two gourds on the same cell")


func test_IR66_IR103_T9_a_gourd_and_a_moss_entry_on_the_same_cell_are_rejected() -> void:
	# IR-103 test 9: a gourd is not under moss (no two objects share a cell). Moss is allowed from level 4; this is a medium level 39.
	var moss: Dictionary = {"type": "OB03", "x": 4, "y": 2, "hp": 1}
	expect_valid(_dew12(), "the baseline medium dew level is valid", 39)
	var d: Dictionary = _dew12({"obstacle": "OB02", "count": 3}, [moss])
	expect_rejected(d, "IR-66", "a gourd and an OB03 on (4,2)")


# ---------------------------------------------------------------- IR-103 test 9: never a goal

func test_IR103_T9_a_gourd_goal_is_rejected() -> void:
	expect_valid(_dew12(), "baseline: dew goal + bramble goal, a gourd, a pinned special", 39)
	var d: Dictionary = _dew12({"obstacle": GourdIds.id(), "count": 1})
	expect_rejected(d, ["goals", "IR-61", "IR-103"], "a goal {obstacle: gourd, count: 1} (rules-keeper reading, OQ-196)", 39)


# ---------------------------------------------------------------- IR-67

func test_IR198_gourd_debuts_at_31_and_the_mvp_has_11_obstacle_ids() -> void:
	expect_rejected(LF.valid_with(30, _gourd(6, 3)), "IR-198", "a gourd at level 30 (CHANGED 25 Dec 2026: debut 31)")
	expect_valid(LF.dew_level(31), "a gourd (with a dew goal and a pinned special) at level 31", 31)
	var debut: Dictionary = LevelValidator.DEBUT
	assert_eq(debut.size(), 11, "11 obstacle types in the MVP (OB02, OB03, OB04, OB05, OB06, OB07, OB08, OB10, OB11, OB12, OB17)")
	assert_true(debut.has(GourdIds.id()), "the gourd is in the debut table")
	assert_eq(int(debut.get(GourdIds.id(), -1)), 31, "it debuts at level 31 (IR-198)")
	assert_eq(int(debut.get("OB04", -1)), 31, "healing dew debuts at level 31 too")


# ---------------------------------------------------------------- IR-61 through the real validator

func test_IR61_validator_dew_count_81_valid_72_80_82_rejected() -> void:
	expect_valid(LF.dew_level(31), "count 81 on 81 playable cells", 31)
	for count in [72, 80, 82]:
		var level: Dictionary = LF.dew_level(31, {"goals": [{"obstacle": "OB04", "count": count}]})
		var e: Variant = errors_of(level, 31)
		if e != null:
			assert_gt((e as Array).size(), 0, "count %d on 81 playable cells is rejected" % count)


func test_IR61_validator_70_playable_cells_count_70_valid_63_rejected() -> void:
	var cells: Array = LF.rows(9, 9, "#")
	cells[8] = "........."
	cells[7] = "..#######"
	var ok: Dictionary = LF.dew_level(31, {"cells": cells, "goals": [{"obstacle": "OB04", "count": 70}]})
	expect_valid(ok, "count 70 on 70 playable cells", 31)
	var low: Dictionary = LF.dew_level(31, {"cells": cells, "goals": [{"obstacle": "OB04", "count": 63}]})
	var e: Variant = errors_of(low, 31)
	if e != null:
		assert_gt((e as Array).size(), 0, "count 63 on 70 playable cells is rejected (the old 90% limit is gone)")


func test_IR61_validator_78_playable_cells_count_78_valid_81_rejected() -> void:
	var cells: Array = LF.rows(9, 9, "#")
	cells[8] = "...######"
	var ok: Dictionary = LF.dew_level(31, {"cells": cells, "goals": [{"obstacle": "OB04", "count": 78}]})
	expect_valid(ok, "count 78 on 78 playable cells", 31)
	var high: Dictionary = LF.dew_level(31, {"cells": cells, "goals": [{"obstacle": "OB04", "count": 81}]})
	var e: Variant = errors_of(high, 31)
	if e != null:
		assert_gt((e as Array).size(), 0, "count 81 on 78 playable cells is rejected")
