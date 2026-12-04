# Tests for IR-89 combo tutorials (4 Dec 2026): `teach` may be "rocket_rocket" (level 8) or "rocket_firecracker"
# (level 12); the validator needs both hint cells pinned in `fixed_tiles` with the right specials (OQ-119).
# Check: run the GUT suite (tests/level_loader/). Moss under any hint cell is refused for every teach name (GDD row 121, OQ-121 A).
extends "res://tests/level_loader/level_loader_test_base.gd"

const CELLS: Array = [[3, 4], [4, 4]]


func _pin(x: int, y: int, tile: String) -> Dictionary:
	return {"x": x, "y": y, "tile": tile}


func _combo(id: int, teach: String, tiles: Array) -> Dictionary:
	return LF.valid(id, {"tutorial": {"teach": teach, "hint_cells": CELLS.duplicate(true)}, "fixed_tiles": tiles})


## Level 12 fixture with its two moss objects moved off row 4, so the hint cells are not under moss.
func _combo12(teach: String, tiles: Array) -> Dictionary:
	var d: Dictionary = _combo(12, teach, tiles)
	var objs: Array = []
	for o in d["objects"]:
		var c: Dictionary = (o as Dictionary).duplicate()
		if c["type"] == "OB03":
			c["y"] = 2
		objs.append(c)
	d["objects"] = objs
	return d


# ---------------------------------------------------------------- validator: names

func test_IR89_combo_names_are_accepted_with_pinned_specials_and_other_names_rejected() -> void:
	expect_valid(_combo(8, "rocket_rocket", [_pin(3, 4, "line_h"), _pin(4, 4, "line_v")]), "rocket_rocket pinned")
	expect_valid(_combo12("rocket_firecracker", [_pin(3, 4, "line_h"), _pin(4, 4, "firecracker")]), "rocket_firecracker pinned")
	for bad in ["rocket+rocket", "Rocket_Rocket", "firecracker_rocket", "rocket_orb", "firecracker_firecracker"]:
		expect_rejected(_combo(8, bad, [_pin(3, 4, "line_h"), _pin(4, 4, "line_v")]), "IR-89", "teach '%s'" % bad)


# ---------------------------------------------------------------- validator: rocket_rocket (cases 15)

func test_IR89_rocket_rocket_valid_pin_mixes() -> void:
	for pair in [["line_h", "line_h"], ["line_v", "line_v"], ["line_v", "line_h"]]:
		expect_valid(_combo(8, "rocket_rocket", [_pin(3, 4, pair[0]), _pin(4, 4, pair[1])]), "rocket_rocket %s + %s" % pair)


func test_IR89_rocket_rocket_rejected_without_the_right_pins() -> void:
	expect_rejected(_combo(8, "rocket_rocket", [_pin(3, 4, "line_h")]), "IR-89", "no entry at (4,4)")
	expect_rejected(_combo(8, "rocket_rocket", [_pin(3, 4, "line_h"), _pin(4, 4, "red")]), "IR-89", "(4,4) pinned as a plain red")
	for bad in ["firecracker", "crane", "orb"]:
		expect_rejected(_combo(8, "rocket_rocket", [_pin(3, 4, "line_h"), _pin(4, 4, bad)]), "IR-89", "(4,4) pinned as " + bad)
	expect_rejected(_combo(8, "rocket_rocket", []), "IR-89", "neither cell pinned")


# ---------------------------------------------------------------- validator: rocket_firecracker (case 16)

func test_IR89_rocket_firecracker_valid_in_either_order() -> void:
	expect_valid(_combo12("rocket_firecracker", [_pin(3, 4, "line_h"), _pin(4, 4, "firecracker")]), "Rocket then Firecracker")
	expect_valid(_combo12("rocket_firecracker", [_pin(3, 4, "firecracker"), _pin(4, 4, "line_v")]), "Firecracker then Rocket")


func test_IR89_rocket_firecracker_rejected_for_wrong_pairs() -> void:
	expect_rejected(_combo12("rocket_firecracker", [_pin(3, 4, "line_h"), _pin(4, 4, "line_h")]), "IR-89", "both Rockets")
	expect_rejected(_combo12("rocket_firecracker", [_pin(3, 4, "firecracker"), _pin(4, 4, "firecracker")]), "IR-89", "both Firecrackers")
	expect_rejected(_combo12("rocket_firecracker", [_pin(3, 4, "line_h"), _pin(4, 4, "orb")]), "IR-89", "Rocket + Orb")
	expect_rejected(_combo12("rocket_firecracker", [_pin(3, 4, "line_h"), _pin(4, 4, "crane")]), "IR-89", "Rocket + Crane")
	expect_rejected(_combo12("rocket_firecracker", [_pin(3, 4, "line_h")]), "IR-89", "only one cell pinned")
	expect_rejected(_combo12("rocket_firecracker", [_pin(4, 4, "firecracker")]), "IR-89", "only the other cell pinned")


# ---------------------------------------------------------------- validator: pins elsewhere (case 17), single names (case 18)

func test_IR89_a_pin_that_is_not_a_hint_cell_does_not_count() -> void:
	expect_rejected(_combo(8, "rocket_rocket", [_pin(3, 4, "line_h"), _pin(5, 4, "line_v")]), "IR-89", "line_v at (5,4), nothing at (4,4)")


func test_IR89_single_special_names_do_not_check_pins() -> void:
	for t in ["rocket", "firecracker", "crane", "orb"]:
		expect_valid(LF.valid(2, {"tutorial": {"teach": t, "hint_cells": CELLS.duplicate(true)}}), "teach " + t + " with no pins (OQ-98 A)")


# ---------------------------------------------------------------- validator: moss (case 19)

func _moss(x: int, y: int, hp: int = 1) -> Dictionary:
	return {"type": "OB03", "x": x, "y": y, "hp": hp}


func test_IR89_row121_single_special_hint_cell_under_moss_is_rejected() -> void:
	for teach in ["rocket", "firecracker", "crane", "orb"]:
		for cell in [[4, 4], [3, 4]]:
			expect_rejected(LF.valid_with(9, _moss(cell[0], cell[1]), {"tutorial": {"teach": teach, "hint_cells": CELLS.duplicate(true)}}),
					"IR-89", "%s: moss on hint cell %s" % [teach, cell])
	for hp in [2, 3]:
		expect_rejected(LF.valid_with(9, _moss(4, 4, hp), {"tutorial": {"teach": "rocket", "hint_cells": CELLS.duplicate(true)}}),
				"IR-89", "moss hp %d on a hint cell" % hp)


func test_IR89_row121_combo_hint_cell_under_moss_is_rejected() -> void:
	var d: Dictionary = _combo12("rocket_firecracker", [_pin(3, 4, "line_h"), _pin(4, 4, "firecracker")])
	var objs: Array = d["objects"]
	objs.append(_moss(4, 4))
	d["objects"] = objs
	expect_rejected(d, "IR-89", "rocket_firecracker: moss on the firecracker cell")
	var r: Dictionary = _combo(8, "rocket_rocket", [_pin(3, 4, "line_h"), _pin(4, 4, "line_v")])
	var objs8: Array = r["objects"]
	objs8.append(_moss(4, 4))
	r["objects"] = objs8
	expect_rejected(r, "IR-89", "rocket_rocket: moss on a Rocket cell")


func test_IR89_row121_moss_next_to_a_hint_cell_or_elsewhere_is_allowed() -> void:
	var d: Dictionary = LF.valid(9, {"tutorial": {"teach": "rocket", "hint_cells": CELLS.duplicate(true)}})
	var objs: Array = d["objects"]
	for o in objs:
		(o as Dictionary)["y"] = 0 if o["type"] == "OB03" else o["y"]
	for c in [[3, 3], [5, 4], [4, 5]]:
		objs.append(_moss(c[0], c[1]))
	d["objects"] = objs
	var ok: bool = true
	for o in objs:
		if o["type"] == "OB03" and [[3, 4], [4, 4]].has([o["x"], o["y"]]):
			ok = false
	assert_true(ok, "precondition: no moss on a hint cell")
	var errs: Variant = errors_of(d)
	if errs != null:
		assert_eq(LF.count_ir(errs, "IR-89"), 0, "moss next to the hint cells gives no IR-89 error: %s" % [errs])


func test_IR89_row121_shipped_tutorial_levels_have_no_moss_on_a_hint_cell() -> void:
	for id in [2, 3, 5, 6, 8, 12]:
		var path: String = "res://levels/level_%03d.json" % id
		if not FileAccess.file_exists(path):
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not (d is Dictionary) or not (d as Dictionary).get("tutorial") is Dictionary:
			continue
		var hint: Array = ((d as Dictionary)["tutorial"] as Dictionary)["hint_cells"]
		for o in (d as Dictionary).get("objects", []):
			if o["type"] == "OB03":
				assert_false(hint.has([int(o["x"]), int(o["y"])]), "level %d: moss on hint cell" % id)


# ---------------------------------------------------------------- loader and swaps (cases 12 to 14)

func _level8() -> Dictionary:
	return _combo(8, "rocket_rocket", [_pin(3, 4, "line_h"), _pin(4, 4, "line_v")])


func test_IR89_level_8_loader_carries_the_field_and_the_pinned_rockets() -> void:
	var a: Variant = load_attempt(_level8(), {"seed": 3})
	if a == null:
		return
	assert_eq(a.tutorial, {"teach": "rocket_rocket", "hint_cells": [[3, 4], [4, 4]]}, "tutorial equals the field exactly")
	assert_eq(a.board.get_kind(3, 4), "rocket_row", "(3,4) holds a row Rocket")
	assert_eq(a.board.get_kind(4, 4), "rocket_col", "(4,4) holds a column Rocket")
	assert_eq(a.board.moves, 28, "moves as in the file")


func test_IR89_level_8_shown_swap_fires_rocket_rocket_centred_on_the_target() -> void:
	var a: Variant = load_attempt(_level8(), {"seed": 3})
	if a == null:
		return
	var events: Array[BoardEvent] = MatchResolver.swap(a.board, Vector2i(3, 4), Vector2i(4, 4))
	var want: Dictionary = EV.union([EV.row_cells(4), EV.col_cells(4)])
	assert_eq(EV.count(events, "combo"), 1, "one combo event")
	for c in want:
		assert_true(EV.cleared(events).has(c), "cleared %s (row 4 and column 4)" % c)
	assert_eq(a.board.moves, 27, "moves -1")


func test_IR89_level_8_other_drag_direction_centres_on_the_other_cell() -> void:
	var a: Variant = load_attempt(_level8(), {"seed": 3})
	if a == null:
		return
	var events: Array[BoardEvent] = MatchResolver.swap(a.board, Vector2i(4, 4), Vector2i(3, 4))
	var want: Dictionary = EV.union([EV.row_cells(4), EV.col_cells(3)])
	for c in want:
		assert_true(EV.cleared(events).has(c), "cleared %s (row 4 and column 3)" % c)
	assert_eq(a.board.moves, 27, "moves -1")


func test_IR89_level_12_loader_and_shown_swap_fire_rocket_firecracker() -> void:
	var a: Variant = load_attempt(_combo12("rocket_firecracker", [_pin(3, 4, "line_v"), _pin(4, 4, "firecracker")]), {"seed": 3})
	if a == null:
		return
	assert_eq(a.tutorial, {"teach": "rocket_firecracker", "hint_cells": [[3, 4], [4, 4]]}, "tutorial equals the field exactly")
	assert_eq(a.board.get_kind(3, 4), "rocket_col", "(3,4) holds a column Rocket")
	assert_eq(a.board.get_kind(4, 4), "firecracker", "(4,4) holds a Firecracker")
	var before: int = a.board.moves
	var events: Array[BoardEvent] = MatchResolver.swap(a.board, Vector2i(3, 4), Vector2i(4, 4))
	var want: Dictionary = EV.union([EV.rect_cells(0, 3, 8, 5), EV.rect_cells(3, 0, 5, 8)])
	for c in want:
		assert_true(EV.cleared(events).has(c), "cleared %s (rows 3-5 and columns 3-5)" % c)
	assert_eq(a.board.moves, before - 1, "moves -1")
	assert_eq(EV.count(events, "combo"), 1, "one combo event")
