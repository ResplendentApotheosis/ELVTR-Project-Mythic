# GUT tests for handoff section 19: the Peach Toss arrow keys and the combo word keys in UiArt load at the
# handoff's sizes, and UiArt.arrow_key maps each Peach Toss line to the arrow that points along it.
# Check: run the GUT suite. Needs UI_COMBO_* keys and UiArt.arrow_key (godot-engineer).
extends GutTest

const BB = preload("res://tests/helpers/board_builder.gd")
const EU = preload("res://tests/helpers/event_utils.gd")

const SIZES: Dictionary = {
	"UI_ARROW_ROW": Vector2i(480, 246), "UI_ARROW_COL": Vector2i(237, 481),
	"UI_ARROW_DIAG_UP": Vector2i(339, 345), "UI_ARROW_DIAG_DOWN": Vector2i(339, 346),
	"UI_COMBO_GREAT": Vector2i(716, 295), "UI_COMBO_AMAZING": Vector2i(1012, 356),
}
const PATHS: Dictionary = {
	"UI_COMBO_GREAT": "res://assets/ui/kit/ui_combo_great.png",
	"UI_COMBO_AMAZING": "res://assets/ui/kit/ui_combo_amazing.png",
	"UI_COMBO_LEGENDARY": "res://assets/ui/kit/ui_combo_legendary.png",
}


func test_section19_keys_load_at_the_handoff_sizes() -> void:
	for key in SIZES:
		var tex: Texture2D = UiArt.texture(String(key))
		assert_not_null(tex, "%s loads" % key)
		if tex != null:
			assert_eq(Vector2i(tex.get_width(), tex.get_height()), SIZES[key], "size of %s" % key)
		assert_true(UiArt.has_art(String(key)))


func test_combo_keys_have_the_right_paths() -> void:
	for key in PATHS:
		assert_eq(UiArt.TEXTURES.get(key, ""), PATHS[key], "path of %s" % key)


func test_combo_words_are_never_nine_sliced() -> void:
	for key in PATHS:
		assert_false(UiArt.NINE_SLICE.has(key))


func test_arrow_key_for_each_peach_line() -> void:
	assert_eq(_arrow_key("row"), "UI_ARROW_ROW")
	assert_eq(_arrow_key("col"), "UI_ARROW_COL")
	assert_eq(_arrow_key("diag_down_right"), "UI_ARROW_DIAG_DOWN")
	assert_eq(_arrow_key("diag_down_left"), "UI_ARROW_DIAG_UP")


func test_arrow_key_exists_for_every_peach_line_and_is_distinct() -> void:
	var seen: Dictionary = {}
	for line in BoosterService.PEACH_LINES:
		var key: String = _arrow_key(line)
		assert_true(UiArt.TEXTURES.has(key), "%s has a key" % line)
		assert_true(UiArt.has_art(key), "%s loads" % line)
		seen[key] = true
	assert_eq(seen.size(), BoosterService.PEACH_LINES.size(), "four lines, four different arrows")


## Checked against the real cells: "diag_down_right" runs top-left to bottom-right (DIAG_DOWN),
## "diag_down_left" runs top-right to bottom-left, i.e. bottom-left to top-right (DIAG_UP).
func test_arrow_key_matches_the_cells_each_line_covers() -> void:
	var board: BoardModel = BB.blank(5, 5)
	var centre := Vector2i(2, 2)
	var tl_br: Array[Vector2i] = BoosterService.peach_line_cells(board, centre, "diag_down_right")
	assert_eq(tl_br.front(), Vector2i(0, 0))
	assert_eq(tl_br.back(), Vector2i(4, 4))
	assert_eq(_arrow_key("diag_down_right"), "UI_ARROW_DIAG_DOWN", "top-left to bottom-right")
	var tr_bl: Array[Vector2i] = BoosterService.peach_line_cells(board, centre, "diag_down_left")
	assert_eq(tr_bl.front(), Vector2i(4, 0))
	assert_eq(tr_bl.back(), Vector2i(0, 4))
	assert_eq(_arrow_key("diag_down_left"), "UI_ARROW_DIAG_UP", "bottom-left to top-right")
	var row: Array[Vector2i] = BoosterService.peach_line_cells(board, centre, "row")
	assert_eq(row.front().y, row.back().y)
	var col: Array[Vector2i] = BoosterService.peach_line_cells(board, centre, "col")
	assert_eq(col.front().x, col.back().x)


func test_arrow_key_unknown_line_is_empty() -> void:
	assert_eq(_arrow_key("nope"), "")
	assert_eq(_arrow_key(""), "")
	assert_eq(_arrow_key("ROW"), "")


# Looked up by name so a missing UiArt.arrow_key fails these tests instead of stopping the whole file loading.
func _arrow_key(line: String) -> String:
	var sc: GDScript = UiArt as GDScript
	if not sc.has_method("arrow_key"):
		fail_test("UiArt.arrow_key does not exist yet")
		return "<missing>"
	return String(sc.call("arrow_key", line))


func test_legendary_replaces_festival_and_loads_when_it_arrives() -> void:
	assert_false(UiArt.TEXTURES.has("UI_COMBO_FESTIVAL"), "no Festival key remains")
	if not ResourceLoader.exists("res://assets/ui/kit/ui_combo_legendary.png"):
		pending("waiting for ui_combo_legendary.png from the art branch")
		return
	assert_true(UiArt.has_art("UI_COMBO_LEGENDARY"))
