# Draws one goal's icon inside its round slot: the same board art the obstacle has on the board (through
# ObstacleTheme), the soul fragment for a fragment goal, or the goal id as text when there is no art.
# Check: F5 the greybox scene, press L, type 30, Enter: four goal slots show board pictures (one is the fragment).
class_name GoalIcon
extends Control

var goal_id: String = ""
var fragment: bool = false
var icon_lantern_color: String = ""   # board letter of the level's first lantern (OB08 goal icon, IR-204)

## The picture used for each goal id (one hit-point look, chosen to read well small). Provisional look.
const KEYS: Dictionary = {
	"OB02": "OB02_2", "OB03": "OB03_3", "OB04": "OB04", "OB05": "CART_tied", "OB07": "OB07_2",
	"OB10": "OB10", "OB11": "OB11", "OB12": "OB12_2",
}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_goal(id: String, is_fragment: bool, lantern: String = "") -> void:
	goal_id = id
	fragment = is_fragment
	icon_lantern_color = lantern
	queue_redraw()


## The image key this goal draws, or "" when it has no art (the pillar is drawn in blocks: "OB06").
static func key_for(id: String, is_fragment: bool, lantern_color: String = "") -> String:
	if is_fragment:
		return ObstacleTheme.fragment_key() if ObstacleTheme.has_art(ObstacleTheme.fragment_key()) else ""
	if id == "OB06":
		return "OB06" if not ObstacleTheme.pillar_plan(Rect2(0, 0, 1, 2), 2).is_empty() else ""
	if id == "OB08":   # a lantern goal shows the closed lantern in the colour of the level's first lantern (OQ-300)
		var lantern: String = ObstacleTheme.lantern_key(lantern_color, "closed")
		return lantern if ObstacleTheme.has_art(lantern) else ""
	var key: String = String(KEYS.get(id, id))
	if ObstacleTheme.has_art(key):
		return key
	return ObstacleTheme.art_key(id, 1)


func _draw() -> void:
	var side: float = minf(size.x, size.y)
	var square: Rect2 = Rect2((size - Vector2(side, side)) / 2.0, Vector2(side, side))
	var key: String = key_for(goal_id, fragment, icon_lantern_color)
	if key == "":
		var f: Font = UiKit.font()
		var fs: int = int(side * 0.32)
		var text: String = "Frag" if fragment else goal_id
		var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2((size.x - w) / 2.0, size.y / 2.0 + fs * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.BROWN)
		return
	if fragment:
		draw_set_transform(size / 2.0)   # draw_piece draws around the origin
		ObstacleTheme.draw_piece(self, {"kind": "drop", "item": "fragment"}, side)
		draw_set_transform(Vector2.ZERO)
		return
	if key == "OB06":   # pillar: two blocks (cap and base) in a tall half-width strip
		var strip: Rect2 = Rect2(square.position + Vector2(side * 0.25, 0), Vector2(side * 0.5, side))
		for block in ObstacleTheme.pillar_plan(strip, 2):
			draw_texture_rect(ObstacleTheme.art_texture(String(block["key"])), block["rect"] as Rect2, false)
		return
	draw_texture_rect(ObstacleTheme.art_texture(key), square, false)


## The board letter ("R", "B", "G" or "Y") of the first paper-screen lantern (OB08) in the level's "objects", "" when there is none.
static func first_lantern_color(level: Dictionary) -> String:
	for o in level.get("objects", []) as Array:
		var d: Dictionary = o as Dictionary
		if String(d.get("type", "")) == "OB08":
			return String(LevelLoader.COLOR_LETTERS.get(String(d.get("color", "")), ""))
	return ""
