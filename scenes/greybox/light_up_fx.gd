# The light-up effect of a lantern shrine or paper-screen lantern (IR-121): the lantern's own picture (a copy, because the model
# has already removed it) glows warm, a few sparkles pop around it, then everything fades, about 0.6 s in all, drawn once over
# the whole footprint. It never blocks anything and frees itself. Pure looks, no randomness (sparkle spots come from the index).
# Check: F5 the greybox scene, press L, type 10, Enter, feed the shrine its colours: it glows, sparkles and fades.
class_name LightUpFx
extends Node2D

var _rect: Rect2 = Rect2()            # the footprint, relative to this node's position
var _content: Dictionary = {}         # the lantern as the view drew it
var _glow: float = 0.2
var _sparkles: float = 0.2
var _fade: float = 0.2
var _count: int = 5
var _time: float = 0.0


## `rect` = the footprint in the parent's pixels; the times and the sparkle count come from the animation step.
func start(rect: Rect2, content: Dictionary, glow: float, sparkles: float, fade: float, count: int) -> void:
	position = rect.position
	_rect = Rect2(Vector2.ZERO, rect.size)
	_content = content
	_glow = maxf(glow, 0.01)
	_sparkles = maxf(sparkles, 0.01)
	_fade = maxf(fade, 0.01)
	_count = clampi(count, 3, 8)
	z_index = 5


func total_seconds() -> float:
	return _glow + _sparkles + _fade


func _process(delta: float) -> void:
	_time += delta
	var fade_k: float = clampf(1.0 - (_time - _glow - _sparkles) / _fade, 0.0, 1.0)
	modulate.a = fade_k   # the whole effect, the lantern picture too, fades at the end
	if _time >= total_seconds():
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = _time
	var alpha: float = 1.0   # (the node itself fades in the last part, see _process)
	var c: Vector2 = _rect.get_center()
	var r: float = maxf(_rect.size.x, _rect.size.y) * 0.5
	if not _content.is_empty():
		ObstacleTheme.draw_content(self, _rect.grow(-3.0), _content, ThemeDB.fallback_font)
	var glow_strength: float = clampf(t / _glow, 0.0, 1.0) * alpha   # glow: rises in the first part, then goes with the fade
	var spark: String = FxArt.kind_name(&"spark")
	_pic(spark, c, r * 3.0, 0.0, Color(1, 1, 1, 0.45 * glow_strength))   # the warm glow: one big soft spark behind the lantern
	if t >= _glow:   # sparkles: each pops in turn, spread round the footprint
		var s_t: float = clampf((t - _glow) / _sparkles, 0.0, 1.0)
		for k in range(_count):
			var born: float = float(k) / float(_count) * 0.6
			if s_t < born:
				continue
			var grow: float = clampf((s_t - born) / 0.4, 0.0, 1.0)
			var angle: float = TAU * float(k) / float(_count) + 0.4
			var spot: Vector2 = c + Vector2.from_angle(angle) * r * (0.55 + 0.35 * float(k % 2))
			_pic(spark, spot, r * 0.7 * (0.4 + 0.6 * grow), 0.0, Color(1, 1, 1, alpha))


func _pic(name: String, at: Vector2, px: float, rot: float, tint: Color) -> void:
	draw_set_transform(at, rot, Vector2.ONE)
	draw_texture_rect(FxArt.texture_for_size(name, px), Rect2(Vector2(-px, -px) * 0.5, Vector2(px, px)), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
