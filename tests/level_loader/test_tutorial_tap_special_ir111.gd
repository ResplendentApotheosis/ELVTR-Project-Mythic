# Validator tests for the new `teach` name "tap_special" (IR-111 Tap hint, OQ-222): ONE hint cell, a pinned special on it, not under moss.
# Check: run the GUT suite (tests/level_loader/). The validator is LevelLoader.validate (tests/API_CONTRACT.md 11 and 39.9).
extends "res://tests/level_loader/level_loader_test_base.gd"


func _pin(x: int, y: int, tile: String) -> Dictionary:
	return {"x": x, "y": y, "tile": tile}


func _tap(id: int, cells: Array, tiles: Array, teach: String = "tap_special") -> Dictionary:
	return LF.valid(id, {"tutorial": {"teach": teach, "hint_cells": cells}, "fixed_tiles": tiles})


func test_IR111_tap_special_with_one_cell_on_a_pinned_special_is_valid() -> void:
	for tile in ["line_h", "line_v", "firecracker", "crane"]:
		expect_valid(_tap(4, [[4, 4]], [_pin(4, 4, tile)]), "pinned " + tile)


func test_IR111_tap_special_with_two_cells_is_rejected() -> void:
	expect_rejected(_tap(4, [[4, 4], [5, 4]], [_pin(4, 4, "line_h")]), "IR-89", "two cells")


func test_IR111_tap_special_on_a_plain_piece_is_rejected() -> void:
	expect_rejected(_tap(4, [[4, 4]], []), "IR-89", "no pinned special on the cell")
	expect_rejected(_tap(4, [[4, 4]], [_pin(5, 4, "line_h")]), "IR-89", "the pinned special is on another cell")


func test_IR111_tap_special_under_moss_is_rejected() -> void:
	var d: Dictionary = LF.valid_with(9, {"type": "OB03", "x": 4, "y": 4, "hp": 1},
			{"tutorial": {"teach": "tap_special", "hint_cells": [[4, 4]]}, "fixed_tiles": [_pin(4, 4, "line_h")]})
	expect_rejected(d, "IR-89", "moss on the tapped cell")


func test_IR111_a_swap_name_with_one_cell_is_rejected() -> void:
	expect_rejected(_tap(2, [[4, 4]], [_pin(4, 4, "line_h")], "rocket"), "IR-89", "teach rocket needs two cells")


func test_IR111_tap_special_cell_must_be_playable_and_inside_the_board() -> void:
	expect_rejected(_tap(4, [[9, 4]], []), "IR-89", "outside the board")
	var dot: Array = LF.with_char(LF.rows(9, 9, "#"), 4, 4, ".")
	expect_rejected(LF.valid(4, {"cells": dot, "tutorial": {"teach": "tap_special", "hint_cells": [[4, 4]]}, "fixed_tiles": [_pin(4, 4, "line_h")]}),
			"IR-89", "a hole")
