# A freed pangolin (IR-122): it stands on its cell with a small speech bubble for about 0.8 s, then curls up and rolls along its row
# to the nearest side of the board (the left on a tie) and is gone. A picture copy kept by the view; it never changes the board.
# Check: F5 the greybox scene, press L, type 17, Enter: match next to a pangolin; it says "Thank you!" and rolls off.
class_name AllyFx
extends Node2D

var _cell: float = 100.0
var _line: String = ""
var _bubble: float = 0.8
var _roll: float = 0.9
var _target_x: float = 0.0
var _start_x: float = 0.0
var _time: float = 0.0
var _standing: Texture2D = null
var _ball: Texture2D = null


## `from` = the cell's centre (board pixels); `edge_x` = where the roll ends (just off the board's side).
func start(from: Vector2, edge_x: float, cell: float, line: String, bubble: float, roll: float) -> void:
	position = from
	_start_x = from.x
	_target_x = edge_x
	_cell = cell
	_line = line
	_bubble = bubble
	_roll = roll
	_standing = CharacterArt.texture("PANGOLIN_freed")
	_ball = CharacterArt.texture("PANGOLIN_BALL")
	z_index = 6


func _process(delta: float) -> void:
	_time += delta
	if _time >= _bubble + _roll:
		queue_free()
		return
	if _time > _bubble:
		var k: float = (_time - _bubble) / _roll
		position.x = lerpf(_start_x, _target_x, k * k)   # starts slowly, speeds up
	queue_redraw()


func _draw() -> void:
	var rolling: bool = _time > _bubble
	var tex: Texture2D = _ball if rolling and _ball != null else _standing
	if tex != null:
		var h: float = _cell * 0.9
		var w: float = h * tex.get_width() / maxf(float(tex.get_height()), 1.0)
		if rolling:
			var turned: float = (_time - _bubble) / _roll * TAU * 3.0 * (-1.0 if _target_x < _start_x else 1.0)
			draw_set_transform(Vector2.ZERO, turned)
		draw_texture_rect(tex, Rect2(-w / 2.0, -h / 2.0, w, h), false)
		draw_set_transform(Vector2.ZERO)
	if not rolling and _line != "":
		var font: Font = UiKit.font()
		var size_px: int = int(maxf(_cell * 0.3, 16.0))
		var text_w: float = font.get_string_size(_line, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
		var box: Rect2 = Rect2(-text_w / 2.0 - 12.0, -_cell * 1.2, text_w + 24.0, size_px + 18.0)
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(1.0, 0.96, 0.86, 0.96)
		style.border_color = UiKit.BROWN
		style.set_border_width_all(3)
		style.set_corner_radius_all(14)
		draw_style_box(style, box)
		draw_colored_polygon(PackedVector2Array([Vector2(-10, box.end.y - 2.0), Vector2(10, box.end.y - 2.0), Vector2(0, box.end.y + 14.0)]), Color(1.0, 0.96, 0.86, 0.96))
		draw_string(font, Vector2(box.position.x + 12.0, box.end.y - 11.0), _line, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, UiKit.BROWN)
