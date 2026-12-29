# Checks the final board art wired into ObstacleTheme.TEXTURES: files exist, load, are 256x256 squares, keys are known,
# and piece_plan returns the art layer. No rule is tested here.
# Check: run the GUT suite; this file is tests/greybox/test_board_art.gd.
extends GutTest

const BOARD_KEYS: Array[String] = ["R", "Y", "B", "G", "crane", "firecracker", "rocket_row", "rocket_col", "orb"]
const FIXED_KEYS: Array[String] = ["R", "Y", "B", "G", "rocket_row", "rocket_col", "firecracker", "crane", "orb",
	"drop", "FRAGMENT", "OB06_cap", "OB06_mid", "OB06_base", "floor", "floor_light", "floor_dark"]

var _saved: Dictionary = {}


func before_each() -> void:
	_saved = ObstacleTheme.textures.duplicate()
	# Use the real table so these tests look at what the game ships.
	ObstacleTheme.textures = ObstacleTheme.TEXTURES.duplicate()


func after_each() -> void:
	ObstacleTheme.textures = _saved.duplicate()


func _key_is_known(key: String) -> bool:
	# CHANGED 25 Dec 2026 (IR-214): the harvest cart keys CART_tied and CART_open.
	if key in FIXED_KEYS or key.begins_with("drop_") or key in ["CART_tied", "CART_open"]:
		return true
	var re: RegEx = RegEx.new()
	# CHANGED 25 Dec 2026 (IR-200, IR-204, IR-205): pillar stage keys OB06_<part>_<stage> and lantern keys OB08_<r|b|g|y>_<state>; the bare OB08 closed forms are gone; CHANGED 28 Dec 2026 (IR-275): only closed, open, lit.
	re.compile("^(OB\\d{2}(_\\d+|_open|_sealed)?|OB06_(cap|mid|base)_(cracked|crumbling)|OB08_[rbgy]_(closed|open|lit))$")
	return re.search(key) != null


func test_every_value_is_a_loadable_texture_path() -> void:
	for key in ObstacleTheme.TEXTURES:
		var path: String = String(ObstacleTheme.TEXTURES[key])
		assert_true(path.begins_with("res://"), "%s: path starts with res://" % key)
		assert_true(ResourceLoader.exists(path), "%s: %s exists" % [key, path])
		assert_true(load(path) is Texture2D, "%s: loads as Texture2D" % key)


func test_every_key_is_known_to_the_theme() -> void:
	for key in ObstacleTheme.TEXTURES:
		assert_true(_key_is_known(String(key)), "unknown theme key: %s" % key)


func test_board_images_are_256_squares() -> void:
	for key in BOARD_KEYS:
		var tex: Texture2D = load(String(ObstacleTheme.TEXTURES.get(key, ""))) as Texture2D
		assert_not_null(tex, "%s has an image" % key)
		if tex != null:
			assert_eq(tex.get_width(), 256, "%s width" % key)
			assert_eq(tex.get_height(), 256, "%s height" % key)


func test_has_art_true_for_board_keys() -> void:
	for key in BOARD_KEYS:
		assert_true(ObstacleTheme.has_art(key), "has_art(%s)" % key)


func test_piece_plan_plain_piece_uses_art() -> void:
	for color in ["R", "Y", "B", "G"]:
		var plan: Array[Dictionary] = ObstacleTheme.piece_plan({"kind": "plain", "color": color})
		assert_eq(plan.size(), 1, "%s: one art layer" % color)
		if plan.size() == 1:
			assert_eq(plan[0]["key"], color)
			assert_false(plan[0]["rotate"])


func test_piece_plan_specials_use_art() -> void:
	for kind in ["crane", "firecracker", "rocket_row", "rocket_col", "orb"]:
		var plan: Array[Dictionary] = ObstacleTheme.piece_plan({"kind": kind, "color": ""})
		assert_eq(plan.size(), 1, "%s: one art layer" % kind)
		if plan.size() == 1:
			assert_eq(plan[0]["key"], kind)
			assert_false(plan[0]["rotate"], "%s is not turned (it has its own image)" % kind)


func test_crane_art_ignores_any_colour() -> void:
	var plan: Array[Dictionary] = ObstacleTheme.piece_plan({"kind": "crane", "color": "R"})
	assert_eq(plan.size(), 1)
	if plan.size() == 1:
		assert_eq(plan[0]["key"], "crane")


func test_pieces_without_art_stay_placeholder() -> void:
	assert_eq(ObstacleTheme.piece_plan({"kind": "drop", "color": "", "item": "nope"}).size(), 0)
	assert_eq(ObstacleTheme.floor_key(0, 0), "")
	assert_eq(ObstacleTheme.art_key("OB99", 2), "")
