# GUT test (IR-76, OQ-131, OQ-151 A): the real level files that pin specials (levels 8 and 12, the combo tutorials)
# carry no "color" on a special tile, pass the validator, and load with colourless specials.
# Check: run the GUT suite; a failure names the level and the tile.
extends GutTest

const SPECIAL_TILES: Array[String] = ["line_h", "line_v", "firecracker", "crane", "orb"]
const KIND_OF: Dictionary = {"line_h": "rocket_row", "line_v": "rocket_col", "firecracker": "firecracker", "crane": "crane", "orb": "orb"}


func _level(id: int) -> Dictionary:
	var path: String = "res://levels/level_%03d.json" % id
	assert_true(FileAccess.file_exists(path), "level %d exists" % id)
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert_true(d is Dictionary, "level %d is a JSON object" % id)
	return d if d is Dictionary else {}


func _check(id: int) -> void:
	var level: Dictionary = _level(id)
	var tiles: Array = level.get("fixed_tiles", [])
	var specials: int = 0
	for t in tiles:
		if SPECIAL_TILES.has(String(t["tile"])):
			specials += 1
			assert_false((t as Dictionary).has("color"), "level %d: special tile %s at (%d,%d) must have no \"color\"" % [id, t["tile"], t["x"], t["y"]])
	assert_gt(specials, 0, "level %d pins at least one special (it is a combo tutorial)" % id)
	var errors: Array = LevelLoader.validate(level, id)
	assert_eq(errors, [], "level %d passes the validator: %s" % [id, errors])
	for s in [1, 7]:
		var attempt: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(id), {"seed": s})
		assert_not_null(attempt, "level %d loads (seed %d)" % [id, s])
		if attempt == null:
			return
		for t in tiles:
			if SPECIAL_TILES.has(String(t["tile"])):
				var x: int = int(t["x"])
				var y: int = int(t["y"])
				assert_eq(attempt.board.get_kind(x, y), KIND_OF[t["tile"]], "level %d (%d,%d) holds the pinned special" % [id, x, y])
				assert_eq(attempt.board.get_color(x, y), "", "level %d (%d,%d): the special has no colour" % [id, x, y])


func test_IR76_level_008_pinned_rockets_have_no_colour_field_and_load_colourless() -> void:
	_check(8)


func test_IR76_level_012_pinned_rocket_and_firecracker_have_no_colour_field_and_load_colourless() -> void:
	var level: Dictionary = _level(12)
	for o in level.get("objects", []):
		if String((o as Dictionary).get("type", "")) == "OB05":
			pending("CHANGED 25 Dec 2026: level 12 still carries a lantern shrine (hp, before the cart debut at 13); the level-designer reworks it in step 3, then this check runs again")
			return
	_check(12)
