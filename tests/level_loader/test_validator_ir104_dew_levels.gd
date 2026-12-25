# Validator tests (LevelLoader.validate) for IR-104 (17 Dec 2026, GDD rows 169, 170, 172): a level with a dew (OB04) goal
# must have (a) no `s` in `underlay`, (b) at least one water gourd in `objects`, (c) a dew count equal to its playable cells,
# (d) at least one pinned `fixed_tiles` special: `line_h`, `line_v`, `firecracker` or `crane`. Test numbers (T1 ...) are the
# numbered cases of IR-104. How errors are reported: tests/API_CONTRACT.md section 31 (each missing condition gives one
# error starting "IR-104" and naming its letter, e.g. "IR-104 (d): ..."). PROVISIONAL: T5 (OQ-198, a special under moss is locked).
# Check: run the level_loader tests.
extends "res://tests/level_loader/level_loader_test_base.gd"


## True if some error starts with "IR-104" and contains the rule letter, e.g. "(d)".
func _names_rule(errors: Array, letter: String) -> bool:
	for e in errors:
		var s: String = String(e)
		if s.begins_with("IR-104") and s.contains("(%s)" % letter):
			return true
	return false


func _expect_104(level: Dictionary, letter: String, why: String) -> void:
	var e: Variant = errors_of(level, int(level["id"]))
	if e == null:
		return
	assert_true(_names_rule(e, letter), "%s (expected an error starting IR-104 and naming rule (%s), got %s)" % [why, letter, e])


func _with_tiles(tiles: Array) -> Dictionary:
	return LF.dew_level(31, {"fixed_tiles": tiles})


## A medium level 39 (CHANGED 25 Dec 2026, IR-198: dew and gourds debut at 31) with a dew goal as its third goal: OB02 brambles (0..2,6), two OB03 moss cells at (4,4), (5,4), a gourd at
## (4,2) and `tiles` pinned. The moss lets T5 put a special under it (moss is allowed from level 7).
func _medium_dew(tiles: Array) -> Dictionary:
	var d: Dictionary = LF.valid(39)
	var goals: Array = (d["goals"] as Array).duplicate()
	goals.append({"obstacle": "OB04", "count": 81})
	d["goals"] = goals
	var objs: Array = (d["objects"] as Array).duplicate()
	objs.append({"type": GourdIds.id(), "x": 4, "y": 2})
	d["objects"] = objs
	d["fixed_tiles"] = tiles
	return d


func test_IR104_T1_a_dew_level_with_a_gourd_and_a_pinned_special_is_valid() -> void:
	expect_valid(LF.dew_level(31), "level 31: 81 playable cells, OB04 count 81, one gourd, one line_h", 31)
	expect_valid(LF.dew_level(32, {"fixed_tiles": [{"x": 0, "y": 4, "tile": "line_h"}]}), "the same on an easy level 32", 32)


func test_IR104_T2_no_pinned_special_is_rejected_orb_does_not_count() -> void:
	_expect_104(_with_tiles([]), "d", "no fixed_tiles at all")
	_expect_104(_with_tiles([{"x": 0, "y": 4, "tile": "orb"}]), "d", "only an orb tile (a plain Orb does not open a gourd, IR-103)")
	_expect_104(_with_tiles([{"x": 0, "y": 4, "tile": "red"}]), "d", "only a plain piece tile")
	for tile in ["crane", "firecracker", "line_v", "line_h"]:
		expect_valid(_with_tiles([{"x": 0, "y": 4, "tile": tile}]), "a pinned %s is enough" % tile, 31)


func test_IR104_T3_no_gourd_a_seed_or_a_wrong_count_is_rejected() -> void:
	_expect_104(LF.dew_level(31, {"objects": []}), "b", "no gourd")
	var seeded: Array = LF.with_char(LF.rows(9, 9, "."), 2, 0, "s")
	var e: Variant = errors_of(LF.dew_level(31, {"underlay": seeded}), 31)
	if e != null:
		var tagged: int = LF.count_ir(e, "IR-65") + LF.count_ir(e, "IR-104")
		assert_gt(tagged, 0, "an `s` in the underlay is rejected (IR-65 / IR-104 (a)), got %s" % [e])
	for count in [72, 82]:
		var level: Dictionary = LF.dew_level(31, {"goals": [{"obstacle": "OB04", "count": count}]})
		_expect_104(level, "c", "goal count %d on 81 playable cells" % count)


func test_IR104_T4_several_gourds_and_one_pinned_firecracker_is_valid() -> void:
	var g: String = GourdIds.id()
	var level: Dictionary = LF.dew_level(31, {
		"objects": [{"type": g, "x": 2, "y": 2}, {"type": g, "x": 6, "y": 2}, {"type": g, "x": 4, "y": 6}],
		"fixed_tiles": [{"x": 0, "y": 4, "tile": "firecracker"}]})
	expect_valid(level, "three OB17 objects and one pinned firecracker", 31)


func test_IR104_T5_a_special_under_moss_is_locked_and_does_not_count_PROVISIONAL_OQ198() -> void:
	# PROVISIONAL (OQ-198, spec default): the only pinned special sits under an OB03 moss cell -> rejected (d); a second pinned
	# special not under moss -> valid. The moss of LF.valid(12) is at (4,4) and (5,4).
	_expect_104(_medium_dew([{"x": 4, "y": 4, "tile": "line_h"}]), "d", "the only pinned special is under moss at (4,4)")
	expect_valid(_medium_dew([{"x": 0, "y": 0, "tile": "line_h"}]), "a pinned special not under moss is valid (sanity: the medium dew level itself)", 39)
	expect_valid(_medium_dew([{"x": 4, "y": 4, "tile": "line_h"}, {"x": 0, "y": 0, "tile": "crane"}]), "a second pinned special not under moss", 39)


func test_IR104_T6_the_count_is_the_playable_cells() -> void:
	# A board with 6 `.` cells has 75 playable cells; count 75 is valid, count 81 is rejected.
	var cells: Array = LF.rows(9, 9, "#")
	cells[8] = "......###"
	assert_eq(String(cells[8]).count("."), 6, "precondition: 6 holes, 75 playable cells")
	var ok: Dictionary = LF.dew_level(31, {"cells": cells, "goals": [{"obstacle": "OB04", "count": 75}]})
	expect_valid(ok, "count 75 on 75 playable cells", 31)
	var bad: Dictionary = LF.dew_level(31, {"cells": cells, "goals": [{"obstacle": "OB04", "count": 81}]})
	_expect_104(bad, "c", "count 81 on 75 playable cells")


func test_IR104_T7_a_level_with_no_dew_goal_is_not_asked_for_gourds_or_pinned_specials() -> void:
	var level: Dictionary = LF.valid(39)
	var e: Variant = errors_of(level, 39)
	if e == null:
		return
	assert_eq(LF.count_ir(e, "IR-104"), 0, "no IR-104 error on a level without an OB04 goal: %s" % [e])
	expect_valid(level, "an ordinary level 39 stays valid", 39)
