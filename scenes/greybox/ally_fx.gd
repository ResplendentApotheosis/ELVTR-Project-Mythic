# A freed pangolin (IR-122): it stands on its cell for `bubble` seconds (0 = none; the one speech bubble is a Label of the board view, IR-174), then curls up and rolls along its row
# to the nearest side of the board (the left on a tie) and is gone. A picture copy kept by the view; it never changes the board.
# Check: F5 the greybox scene, press L, type 17, Enter: match next to a pangolin; it says "Thank you!" and rolls off.
class_name AllyFx
extends Node2D

var _cell: float = 100.0
var _bubble: float = 0.8
var _roll: float = 0.9
var _target_x: float = 0.0
var _start_x: float = 0.0
var _time: float = 0.0
var _standing: Texture2D = null
var _ball: Texture2D = null


## `from` = the cell's centre (board pixels); `edge_x` = where the roll ends (just off the board's side).
func start(from: Vector2, edge_x: float, cell: float, bubble: float, roll: float) -> void:
	position = from
	_start_x = from.x
	_target_x = edge_x
	_cell = cell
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
