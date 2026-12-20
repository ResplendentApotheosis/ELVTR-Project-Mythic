# GUT tests for UiArt: every UI kit key and booster icon loads at the size the handoff gives (section 9 and 17),
# the nine-slice margins fit inside their pictures, and the retired Bamboo Dash icon has no key.
# Check: run the GUT suite. Needs src/theme/ui_art.gd (godot-engineer).
extends GutTest

const KIT: Dictionary = {
	"UI_PANEL": "ui_panel.png", "UI_PLATE": "ui_plate.png", "UI_BTN_RED": "ui_btn_red.png",
	"UI_BTN_RED_PRESSED": "ui_btn_red_pressed.png", "UI_BTN_RED_DISABLED": "ui_btn_red_disabled.png",
	"UI_BTN_CREAM": "ui_btn_cream.png", "UI_BTN_CREAM_PRESSED": "ui_btn_cream_pressed.png",
	"UI_BADGE": "ui_badge.png", "UI_FRAME": "ui_frame.png", "UI_SLOT": "ui_slot.png",
	"UI_PAUSE": "ui_pause.png", "UI_COIN": "ui_coin.png", "UI_HEART": "ui_heart.png",
	"UI_LOCK": "ui_lock.png", "UI_TICK": "ui_tick.png", "UI_HAND": "ui_hand.png",
	"UI_RIBBON": "ui_ribbon.png", "UI_BUBBLE": "ui_bubble.png",
}
const BOOSTERS: Array[String] = ["booster_hoof_tap", "booster_tail_slam", "booster_peach_toss", "booster_feather_fan"]
const SIZES: Dictionary = {
	"UI_PANEL": Vector2i(530, 425), "UI_PLATE": Vector2i(511, 304), "UI_BTN_RED": Vector2i(520, 305),
	"UI_BTN_CREAM": Vector2i(511, 271), "UI_BADGE": Vector2i(523, 266), "UI_FRAME": Vector2i(486, 485),
	"UI_SLOT": Vector2i(456, 462), "UI_PAUSE": Vector2i(454, 462), "UI_HAND": Vector2i(367, 377),
	"UI_BUBBLE": Vector2i(524, 388), "UI_RIBBON": Vector2i(528, 183),
}
const MARGINS: Dictionary = {
	"UI_PANEL": [100, 100, 100, 100], "UI_PLATE": [90, 90, 90, 90],
	"UI_BTN_RED": [110, 110, 110, 110], "UI_BTN_RED_PRESSED": [110, 110, 110, 110],
	"UI_BTN_RED_DISABLED": [110, 110, 110, 110],
	"UI_BTN_CREAM": [100, 100, 100, 100], "UI_BTN_CREAM_PRESSED": [100, 100, 100, 100],
	"UI_BADGE": [130, 0, 130, 0], "UI_FRAME": [60, 60, 60, 60],
}


func test_ui_kit_has_the_18_keys_with_the_right_paths() -> void:
	for key in KIT:
		assert_eq(UiArt.TEXTURES.get(key, ""), "res://assets/ui/kit/" + String(KIT[key]), "path of %s" % key)


func test_booster_icon_keys_have_the_right_paths() -> void:
	for key in BOOSTERS:
		assert_eq(UiArt.TEXTURES.get(key, ""), "res://assets/ui/%s.png" % key, "path of %s" % key)


func test_no_key_for_the_retired_bamboo_dash_icon() -> void:
	assert_false(UiArt.TEXTURES.has("booster_bamboo_dash"))
	assert_false(UiArt.has_art("booster_bamboo_dash"))
	assert_null(UiArt.texture("booster_bamboo_dash"))


func test_every_key_loads() -> void:
	for key in UiArt.TEXTURES:
		var tex: Texture2D = UiArt.texture(String(key))
		assert_not_null(tex, "%s loads" % key)
		if tex != null:
			assert_gt(tex.get_width(), 0)
			assert_gt(tex.get_height(), 0)
		assert_true(UiArt.has_art(String(key)))


func test_unknown_key_is_null() -> void:
	assert_null(UiArt.texture("UI_NOPE"))
	assert_null(UiArt.texture(""))
	assert_false(UiArt.has_art("UI_NOPE"))


func test_sizes_match_the_handoff() -> void:
	for key in SIZES:
		var tex: Texture2D = UiArt.texture(String(key))
		assert_not_null(tex, "%s loads" % key)
		if tex != null:
			assert_eq(Vector2i(tex.get_width(), tex.get_height()), SIZES[key], "size of %s" % key)


func test_booster_icons_are_256() -> void:
	for key in BOOSTERS:
		var tex: Texture2D = UiArt.texture(key)
		assert_not_null(tex, "%s loads" % key)
		if tex != null:
			assert_eq(Vector2i(tex.get_width(), tex.get_height()), Vector2i(256, 256), key)


func test_nine_slice_margins_are_the_handoff_values() -> void:
	assert_eq(UiArt.NINE_SLICE.size(), MARGINS.size(), "only the stretchable pieces have margins")
	for key in MARGINS:
		assert_eq(Array(UiArt.NINE_SLICE.get(key, [])), MARGINS[key], "margins of %s" % key)


func test_nine_slice_margins_fit_inside_their_pictures() -> void:
	for key in UiArt.NINE_SLICE:
		var m: Array = UiArt.NINE_SLICE[key]
		assert_eq(m.size(), 4, "%s has 4 margins" % key)
		var tex: Texture2D = UiArt.texture(String(key))
		assert_not_null(tex, "%s loads" % key)
		if tex == null or m.size() != 4:
			continue
		for v in m:
			assert_gte(int(v), 0)
		assert_lt(int(m[0]) + int(m[2]), tex.get_width(), "%s: left + right fit" % key)
		assert_lt(int(m[1]) + int(m[3]), tex.get_height(), "%s: top + bottom fit" % key)


func test_unstretched_pieces_have_no_margins() -> void:
	for key in ["UI_SLOT", "UI_PAUSE", "UI_COIN", "UI_HEART", "UI_LOCK", "UI_TICK", "UI_HAND", "UI_RIBBON", "UI_BUBBLE"]:
		assert_false(UiArt.NINE_SLICE.has(key), "%s is never stretched" % key)


func test_hoof_icon_is_the_booster_png() -> void:
	var icon: Texture2D = ObstacleTheme.hoof_icon()
	assert_not_null(icon)
	if icon != null:
		assert_eq(Vector2i(icon.get_width(), icon.get_height()), Vector2i(256, 256), "the PNG, not the 48 px SVG")
		assert_eq(icon, UiArt.texture("booster_hoof_tap"))
