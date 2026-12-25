# GUT tests on the REAL level files for level order v2 (IR-198, owner decision 25 Dec 2026): levels 7, 19 and 31 introduce their
# debut element; level 4 has moss and no gourd; level 30 has no gourd and no dew goal; level 24 has every paper-screen lantern (OB08)
# at hp 1. EXPECTED to fail until the level designers finish levels/. Check: run res://tests/levels.
extends GutTest

const GourdIds := preload("res://tests/helpers/gourd_ids.gd")


func _level(id: int) -> Dictionary:
	var path: String = "res://levels/level_%03d.json" % id
	assert_true(FileAccess.file_exists(path), "level %d exists" % id)
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	assert_true(d is Dictionary, "level %d is a JSON object" % id)
	return d if d is Dictionary else {}


func _objects(level: Dictionary, type: String) -> Array:
	var out: Array = []
	for o in level.get("objects", []):
		if String((o as Dictionary).get("type", "")) == type:
			out.append(o)
	return out


func _has_goal(level: Dictionary, obstacle: String) -> bool:
	for g in level.get("goals", []):
		if String((g as Dictionary).get("obstacle", "")) == obstacle:
			return true
	return false


func _goo_cells(level: Dictionary) -> int:
	var n: int = 0
	for row in level.get("underlay", []):
		for ch in String(row):
			if ch == "1" or ch == "2":
				n += 1
	return n


func test_IR198_level_7_exists_and_introduces_goo_OB10() -> void:
	var l: Dictionary = _level(7)
	assert_gt(_goo_cells(l), 0, "level 7 has goo on its underlay")
	assert_true(_has_goal(l, "OB10"), "level 7 has an OB10 goal")


func test_IR198_level_19_exists_and_has_a_fallen_pillar_OB06() -> void:
	assert_gt(_objects(_level(19), "OB06").size(), 0, "level 19 has at least one OB06 pillar")


func test_IR198_level_31_exists_and_has_a_gourd_and_a_dew_goal() -> void:
	var l: Dictionary = _level(31)
	assert_gt(_objects(l, GourdIds.id()).size(), 0, "level 31 has a water gourd")
	assert_true(_has_goal(l, "OB04"), "level 31 has an OB04 healing dew goal")


func test_IR198_level_4_has_moss_and_no_gourd() -> void:
	var l: Dictionary = _level(4)
	assert_gt(_objects(l, "OB03").size(), 0, "level 4 has moss")
	assert_eq(_objects(l, GourdIds.id()).size(), 0, "level 4 has no gourd")
	assert_false(_has_goal(l, "OB04"), "level 4 has no dew goal")


func test_IR198_level_30_has_no_gourd_and_no_dew() -> void:
	var l: Dictionary = _level(30)
	assert_eq(_objects(l, GourdIds.id()).size(), 0, "level 30 has no gourd")
	assert_false(_has_goal(l, "OB04"), "level 30 has no dew goal")


func test_IR198_level_24_every_paper_screen_lantern_OB08_is_at_hp_1() -> void:
	var lanterns: Array = _objects(_level(24), "OB08")
	assert_gt(lanterns.size(), 0, "level 24 has lanterns")
	for o in lanterns:
		assert_eq(int((o as Dictionary).get("hp", -1)), 1, "lantern at (%s,%s) is hp 1" % [o.get("x"), o.get("y")])
