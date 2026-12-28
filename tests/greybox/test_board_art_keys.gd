# Checks the obstacle art keys wired into ObstacleTheme.TEXTURES (handoff sections 1-8): keys exist, images load,
# plus the moss wash alpha, the lantern keys (colour keys: see IR-204), the fragment key and the 3-block pillar. No game rule.
# Check: run the GUT suite; this file is tests/greybox/test_board_art_keys.gd.
extends GutTest

const KEYS: Dictionary = {
	"OB02_3": "res://assets/board/obstacle_ob02_3.png",
	"OB02_2": "res://assets/board/obstacle_ob02_2.png",
	"OB02_1": "res://assets/board/obstacle_ob02_1.png",
	"OB03_3": "res://assets/board/overlay_ob03_3.png",
	"OB03_2": "res://assets/board/overlay_ob03_2.png",
	"OB03_1": "res://assets/board/overlay_ob03_1.png",
	"OB06_cap": "res://assets/board/obstacle_ob06_cap.png",
	"OB06_mid": "res://assets/board/obstacle_ob06_mid.png",
	"OB06_base": "res://assets/board/obstacle_ob06_base.png",
	"OB05": "res://assets/board/obstacle_ob05.png",
	"OB07_3": "res://assets/board/obstacle_ob07_3.png",
	"OB07_2": "res://assets/board/obstacle_ob07_2.png",
	"OB07_1": "res://assets/board/obstacle_ob07_1.png",
	"OB04": "res://assets/board/underlay_ob04.png",
	"OB10": "res://assets/board/underlay_ob10.png",
	"OB11": "res://assets/board/obstacle_ob11.png",
	# CHANGED 25 Dec 2026 (IR-204, IR-205): the three old lantern keys are replaced by twelve colour keys (details in tests/theme/test_lantern_keys_ir204.gd).
	"OB08_r_closed": "res://assets/board/obstacle_ob08_r_closed.png",
	"OB08_r_torn": "res://assets/board/obstacle_ob08_r_torn.png",
	"OB08_r_open": "res://assets/board/obstacle_ob08_r_open.png",
	"OB08_b_closed": "res://assets/board/obstacle_ob08_b_closed.png",
	"OB08_b_torn": "res://assets/board/obstacle_ob08_b_torn.png",
	"OB08_b_open": "res://assets/board/obstacle_ob08_b_open.png",
	"OB08_g_closed": "res://assets/board/obstacle_ob08_g_closed.png",
	"OB08_g_torn": "res://assets/board/obstacle_ob08_g_torn.png",
	"OB08_g_open": "res://assets/board/obstacle_ob08_g_open.png",
	"OB08_y_closed": "res://assets/board/obstacle_ob08_y_closed.png",
	"OB08_y_torn": "res://assets/board/obstacle_ob08_y_torn.png",
	"OB08_y_open": "res://assets/board/obstacle_ob08_y_open.png",
	# CHANGED 28 Dec 2026 (IR-275): the four `lit` pictures (16 in all; details in tests/theme/test_lantern_v2_ir270.gd).
	"OB08_r_lit": "res://assets/board/obstacle_ob08_r_lit.png",
	"OB08_b_lit": "res://assets/board/obstacle_ob08_b_lit.png",
	"OB08_g_lit": "res://assets/board/obstacle_ob08_g_lit.png",
	"OB08_y_lit": "res://assets/board/obstacle_ob08_y_lit.png",
	"OB12_2": "res://assets/board/obstacle_ob12_2.png",
	"OB12_1": "res://assets/board/obstacle_ob12_1.png",
	"FRAGMENT": "res://assets/board/item_soul_fragment.png",
}

var _saved: Dictionary = {}


func before_each() -> void:
	_saved = ObstacleTheme.textures.duplicate()
	ObstacleTheme.textures = ObstacleTheme.TEXTURES.duplicate()


func after_each() -> void:
	ObstacleTheme.textures = _saved.duplicate()


func test_board_keys_are_in_textures_with_the_listed_paths() -> void:
	for key in KEYS:
		assert_true(ObstacleTheme.TEXTURES.has(key), "TEXTURES has %s" % key)
		assert_eq(ObstacleTheme.TEXTURES.get(key, ""), KEYS[key], "path for %s" % key)


func test_board_key_textures_load() -> void:
	for key in KEYS:
		assert_true(ObstacleTheme.has_art(key), "has_art(%s)" % key)
		var tex: Texture2D = load(String(KEYS[key])) as Texture2D
		assert_not_null(tex, "%s loads" % key)
		if tex != null:
			assert_gt(tex.get_width(), 0, "%s width" % key)
			assert_gt(tex.get_height(), 0, "%s height" % key)


func test_art_key_picks_the_new_hp_images() -> void:
	for hp in [1, 2, 3]:
		assert_eq(ObstacleTheme.art_key("OB02", hp), "OB02_%d" % hp)
		assert_eq(ObstacleTheme.art_key("OB03", hp), "OB03_%d" % hp)
		assert_eq(ObstacleTheme.art_key("OB07", hp), "OB07_%d" % hp)
	assert_eq(ObstacleTheme.art_key("OB12", 2), "OB12_2")
	assert_eq(ObstacleTheme.art_key("OB12", 1), "OB12_1")
	assert_eq(ObstacleTheme.art_key("OB05", 2), "OB05")
	assert_eq(ObstacleTheme.art_key("OB04", 1), "OB04")
	assert_eq(ObstacleTheme.art_key("OB10", 2), "OB10")
	assert_eq(ObstacleTheme.art_key("OB11", 1), "OB11")


# ---------------------------------------------------------------- moss wash (section 2)

func test_moss_wash_alpha_by_layers_left() -> void:
	assert_almost_eq(ObstacleTheme.moss_wash_alpha(3), 0.62, 0.0001)
	assert_almost_eq(ObstacleTheme.moss_wash_alpha(2), 0.42, 0.0001)
	assert_almost_eq(ObstacleTheme.moss_wash_alpha(1), 0.22, 0.0001)


func test_moss_wash_alpha_is_zero_outside_1_to_3() -> void:
	assert_eq(ObstacleTheme.moss_wash_alpha(0), 0.0)
	assert_eq(ObstacleTheme.moss_wash_alpha(4), 0.0)
	assert_eq(ObstacleTheme.moss_wash_alpha(-1), 0.0)


func test_moss_wash_colour() -> void:
	assert_eq(ObstacleTheme.MOSS_WASH, Color(0.69, 0.67, 0.80))


# CHANGED 25 Dec 2026 (IR-204, IR-205): the two one-argument lantern_key tests (old closed/torn/open keys) moved to tests/theme/test_lantern_keys_ir204.gd (colour + state, 12 keys).



# ---------------------------------------------------------------- fragment (section 8)

func test_fragment_key_is_FRAGMENT_and_loads() -> void:
	assert_eq(ObstacleTheme.fragment_key(), "FRAGMENT")
	assert_true(ObstacleTheme.has_art(ObstacleTheme.fragment_key()))


func test_fragment_drop_item_uses_the_fragment_key() -> void:
	var plan: Array[Dictionary] = ObstacleTheme.piece_plan({"kind": "drop", "color": "", "item": "fragment"})
	assert_eq(plan.size(), 1, "a fragment drop item has art")
	if plan.size() == 1:
		assert_eq(plan[0]["key"], "FRAGMENT")


# ---------------------------------------------------------------- pillar (section 4)

func test_three_block_pillar_picks_cap_mid_base() -> void:
	var plan: Array[Dictionary] = ObstacleTheme.pillar_plan(Rect2(0, 0, 64, 192), 3)
	var keys: Array = []
	for block in plan:
		keys.append(block["key"])
	assert_eq(keys, ["OB06_cap", "OB06_mid", "OB06_base"])
