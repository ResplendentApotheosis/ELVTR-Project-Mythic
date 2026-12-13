# Validator tests for IR-100: every drop item has a path to an exit (LevelValidator, via LevelLoader.validate).
# Parts that depend on a PROVISIONAL reading carry a comment naming the open question:
#   P1 = OQ-154 (breakable obstacles don't block), P2 = OQ-155 (sideways moves count),
#   P3 = OQ-156 (every column that can receive an item must reach an exit), P4 = OQ-157 (exit_columns entries).
# Contract: tests/API_CONTRACT.md 11.4 (error starts with "IR-100:"). Check: run the GUT suite.
extends "res://tests/level_loader/level_loader_test_base.gd"

const SPLIT: String = "####.####"


## Level 36 (easy, one OB11 goal of 3), 9x9 open board unless `cells` is given, total 3, max_on_board 1.
## `exits` null = no exit_columns key. `objects` are obstacle entries.
func _lvl(exits: Variant, cells: Array = [], objects: Array = []) -> Dictionary:
	var drops: Dictionary = {"type": "OB11", "total": 3, "max_on_board": 1}
	if exits != null:
		drops["exit_columns"] = exits
	var o: Dictionary = {"goals": [{"obstacle": "OB11", "count": 3}], "objects": objects,
		"spawn": {"drop_items": drops, "generators": null}}
	if not cells.is_empty():
		o["cells"] = cells
	return LF.valid(36, o)


func _split_cells() -> Array:
	var out: Array = []
	for y in range(9):
		out.append(SPLIT)
	return out


func _rows_of(row: String, n: int = 9) -> Array:
	var out: Array = []
	for y in range(n):
		out.append(row)
	return out


## Cells where each of `cols` is "." for rows `ys`.
func _holes(cols: Array, ys: Array) -> Array:
	var cells: Array = LF.rows(9, 9, "#")
	for x in cols:
		for y in ys:
			cells = LF.with_char(cells, x, y, ".")
	return cells


func _expect_ir100_with_column(level: Dictionary, why: String) -> void:
	expect_rejected(level, "IR-100", why)
	var e: Variant = errors_of(level)
	if e == null:
		return
	for m in (e as Array):
		if String(m).begins_with("IR-100"):
			assert_true(String(m).contains("column"), why + ": the IR-100 error names a column, got: " + String(m))
			return


# ---------------------------------------------------------------- no exit_columns

func test_IR100_no_exit_columns_open_board_is_valid() -> void:
	expect_valid(_lvl(null), "open 9x9, no exit_columns")


func test_IR100_hole_at_column_bottom_still_valid() -> void:
	expect_valid(_lvl(null, _holes([4], [6, 7, 8])), "column 4 rows 6-8 are '.', its exit cell is (4,5)")


func test_IR100_hole_mid_column_still_valid() -> void:
	expect_valid(_lvl(null, _holes([3], [3, 4, 5])), "items fall straight through (3,3)-(3,5) to (3,8)")


func test_IR100_P1_OQ154_breakable_obstacles_do_not_block() -> void:
	var objs: Array = []
	for x in range(9):
		objs.append({"type": "OB02", "x": x, "y": 7, "hp": 3})
		objs.append({"type": "OB03", "x": x, "y": 8, "hp": 3})
	expect_valid(_lvl(null, [], objs), "bramble row 7 and moss row 8 do not block (OQ-154 A)")


func test_IR100_P4_OQ157_empty_exit_columns_is_same_as_none() -> void:
	expect_valid(_lvl([]), "exit_columns [] on the open board (OQ-157 B)")


# ---------------------------------------------------------------- exit_columns on an open board

func test_IR100_P2_P3_OQ155_OQ156_exits_2_and_6_open_board_valid() -> void:
	expect_valid(_lvl([2, 6]), "open board, every column reaches (2,8) or (6,8) by sideways moves (OQ-155 B, OQ-156 A)")


# ---------------------------------------------------------------- split board

func test_IR100_split_board_one_exit_is_rejected() -> void:
	_expect_ir100_with_column(_lvl([6], _split_cells()), "columns 0-3 can't reach (6,8)")


func test_IR100_split_board_exit_each_side_is_valid() -> void:
	expect_valid(_lvl([2, 6], _split_cells()), "split board with an exit on each side")


func test_IR100_split_board_no_exit_columns_is_valid() -> void:
	expect_valid(_lvl(null, _split_cells()), "split board, every column collects")


func test_IR100_P3_OQ156_refill_columns_count_not_just_starting_ones() -> void:
	var objs: Array = []
	for x in range(4):
		objs.append({"type": "OB02", "x": x, "y": 0, "hp": 1})
	# IR-75 passes (columns 5-8 are eligible), so the rejection must come from IR-100 (OQ-156 A).
	var level: Dictionary = _lvl([6], _split_cells(), objs)
	expect_rejected(level, "IR-100", "brambles on (0..3,0) don't hide the unreachable columns 0-3")
	var e: Variant = errors_of(level)
	if e != null:
		assert_eq(LF.count_ir(e, "IR-75"), 0, "IR-75's own check passes (4 eligible columns >= 1)")


# ---------------------------------------------------------------- bridges

func test_IR100_bridge_at_the_bottom_row_is_valid() -> void:
	var cells: Array = _rows_of(SPLIT, 8)
	cells.append("#########")
	expect_valid(_lvl([6], cells), "rows 0-7 split, row 8 joins them; items cross sideways through (4,8)")


func test_IR100_P2_P3_OQ155_OQ156_bridge_at_the_top_row_is_valid() -> void:
	var cells: Array = ["#########"] + _rows_of(SPLIT, 8)
	expect_valid(_lvl([6], cells), "row 0 joins the two halves; items move sideways along row 0 first (OQ-155 B, OQ-156 A/D)")


# ---------------------------------------------------------------- diagonal slides around stoppers

func test_IR100_P1_OQ154_column_of_brambles_around_the_exit_is_valid() -> void:
	var objs: Array = []
	for y in range(8):
		objs.append({"type": "OB02", "x": 5, "y": y, "hp": 3})
	expect_valid(_lvl([5], [], objs), "brambles (5,0)-(5,7), (5,8) plain, exit [5] (OQ-154 A)")


func test_IR100_P1_OQ154_pillar_on_the_exit_cell_is_valid() -> void:
	var pillar: Array = [{"type": "OB06", "x": 6, "y": 5, "w": 1, "h": 4, "hp": 4}]
	expect_valid(_lvl([6], [], pillar), "1x4 pillar hp 4 at (6,5)-(6,8), exit [6]: the pillar can be ground down (OQ-154 A)")


# ---------------------------------------------------------------- exit_columns entries (P4, OQ-157)

func test_IR100_P4_OQ157_column_9_is_rejected() -> void:
	expect_rejected(_lvl([9]), "IR-100", "no column 9 on a width-9 board")


func test_IR100_P4_OQ157_negative_column_is_rejected() -> void:
	expect_rejected(_lvl([-1]), "IR-100", "column -1")


func test_IR100_P4_OQ157_fractional_column_is_rejected() -> void:
	expect_rejected(_lvl([2.5]), "IR-100", "column 2.5")


func test_IR100_P4_OQ157_repeated_entry_counts_once() -> void:
	expect_valid(_lvl([2, 2, 6]), "[2, 2, 6] is valid")


func test_IR100_P4_OQ157_listed_column_without_cells_is_not_rejected_by_itself() -> void:
	var cells: Array = _rows_of(".########")
	expect_valid(_lvl([0, 6], cells), "column 0 has no cell; column 6 is reachable from every column")


func test_IR100_P4_OQ157_only_a_cellless_exit_column_is_rejected() -> void:
	var cells: Array = _rows_of(".########")
	expect_rejected(_lvl([0], cells), "IR-100", "no exit cell anywhere")


# ---------------------------------------------------------------- no drop items

func test_IR100_check_does_not_run_without_drop_items() -> void:
	var level: Dictionary = LF.valid(36, {"cells": _split_cells(), "spawn": {"drop_items": null, "generators": null}})
	var e: Variant = errors_of(level)
	if e == null:
		return
	assert_eq(LF.count_ir(e, "IR-100"), 0, "no IR-100 error when spawn.drop_items is null, got %s" % [e])
