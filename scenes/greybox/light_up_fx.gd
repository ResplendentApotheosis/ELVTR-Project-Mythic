# The float of a lit paper-screen lantern (IR-273): after the 0.12 s fade to its `lit` picture, a copy of that picture (the model has
# already removed the lantern) rises about one cell and fades out over about 0.4 s, then frees itself. It never blocks anything and
# is not part of the plan length. Pure looks, no randomness; the effects layer clears it on Skip.
# Check: F5 the greybox scene, press L, type 10, light a lantern with a match of its colour: its glowing picture drifts up and fades.
class_name LightUpFx
extends Node2D

var _rect: Rect2 = Rect2()       # the lantern's cell (inset), relative to this node's position
var _key: String = ""            # the `lit` picture
var _wait: float = 0.12          # the fade to `lit` is drawn by the board; the float starts after it
var _length: float = 0.4
var _rise_px: float = 0.0
var _alpha_from: float = 1.0
var _alpha_to: float = 0.0
var _time: float = 0.0


## `rect` = the lantern's picture rectangle in the parent's pixels; `float_spec` comes from the animation step ("start", "duration", "rise_cells", "alpha_from", "alpha_to").
func start(rect: Rect2, key: String, float_spec: Dictionary, cell_px: float) -> void:
	position = rect.position
	_rect = Rect2(Vector2.ZERO, rect.size)
	_key = key
	_wait = float(float_spec.get("start", 0.12))
	_length = maxf(float(float_spec.get("duration", 0.4)), 0.01)
	_rise_px = float(float_spec.get("rise_cells", 1.0)) * cell_px
	_alpha_from = float(float_spec.get("alpha_from", 1.0))
	_alpha_to = float(float_spec.get("alpha_to", 0.0))
	z_index = 5
	visible = false


func total_seconds() -> float:
	return _wait + _length


func _process(delta: float) -> void:
	_time += delta
	if _time >= total_seconds():
		queue_free()
		return
	visible = _time >= _wait
	queue_redraw()


func _draw() -> void:
	if _time < _wait:
		return
	var p: float = clampf((_time - _wait) / _length, 0.0, 1.0)
	var texture: Texture2D = ObstacleTheme.texture_for(_key)
	if texture == null:
		return
	var tint: Color = Color(1.0, 1.0, 1.0, lerpf(_alpha_from, _alpha_to, p))
	draw_texture_rect(texture, Rect2(_rect.position + Vector2(0.0, -_rise_px * p), _rect.size), false, tint)
