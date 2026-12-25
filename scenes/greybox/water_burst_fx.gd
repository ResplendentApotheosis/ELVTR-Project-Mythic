# The water burst when a water gourd opens (IR-203): a blue-tinted spark flash plus a dozen drops thrown out and falling.
# There is no burst picture in assets/fx, so it is built from the spark picture (FxArt) and code-drawn drops. Looks only.
# Check: F5 the greybox scene on a level with a water gourd and open it with a special: blue drops spray from its cell.
class_name WaterBurstFx
extends Node2D

const DROPS: int = 12
const WATER: Color = Color(0.35, 0.72, 1.0)
const WATER_LIGHT: Color = Color(0.82, 0.95, 1.0)

var _cell_px: float = 100.0
var _life: float = 0.4
var _time: float = 0.0


## Starts a burst centred on `center` (pixels in `parent`), lasting `life` seconds. Deletes itself when done.
static func start(parent: Node, center: Vector2, cell: float, life: float) -> WaterBurstFx:
	var fx: WaterBurstFx = WaterBurstFx.new()
	fx._cell_px = cell
	fx._life = maxf(life, 0.05)
	fx.position = center
	fx.z_index = 8
	parent.add_child(fx)
	return fx


func _process(delta: float) -> void:
	_time += delta
	if _time >= _life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var p: float = clampf(_time / _life, 0.0, 1.0)
	var flash: float = _cell_px * (0.7 + 0.8 * p)
	draw_texture_rect(FxArt.texture_for_size(FxArt.kind_name(&"spark"), flash), Rect2(Vector2(-flash, -flash) * 0.5, Vector2(flash, flash)), false, Color(WATER, 0.85 * (1.0 - p)))
	for k in range(DROPS):
		var angle: float = TAU * (float(k) + 0.35 * sin(float(k) * 3.7)) / float(DROPS) - PI / 2.0
		var speed: float = _cell_px * (1.5 + 0.9 * fposmod(sin(float(k) * 12.9898) * 43758.5453, 1.0))
		var t: float = p * _life
		var pos: Vector2 = Vector2.from_angle(angle) * speed * t + Vector2(0.0, _cell_px * 4.0) * 0.5 * t * t
		var r: float = _cell_px * 0.075 * (1.0 - 0.5 * p)
		var alpha: float = clampf(2.0 * (1.0 - p), 0.0, 1.0)
		draw_circle(pos, r, Color(WATER, alpha))
		draw_circle(pos + Vector2(-r * 0.3, -r * 0.3), r * 0.4, Color(WATER_LIGHT, alpha))
