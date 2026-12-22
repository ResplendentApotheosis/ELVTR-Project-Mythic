# Spark and chunk pictures (FxArt) thrown by a Firecracker blast or a broken obstacle (IR-133). One Node2D draws every particle of a
# debris step; it moves them with AnimationSteps.debris_position and deletes itself when the last one has faded.
# Looks only. Check: F5 the greybox scene, set off a Firecracker: sparks fly out, some past the board edge.
class_name DebrisFx
extends Node2D

var _particles: Array = []
var _cell_px: float = 100.0
var _time: float = 0.0
var _last: float = 0.0


static func start(parent: Node, particles: Array, cell: float) -> DebrisFx:
	var fx: DebrisFx = DebrisFx.new()
	fx._particles = particles
	fx._cell_px = cell
	for p in particles:
		fx._last = maxf(fx._last, float(p["delay"]) + float(p["life"]))
	fx.z_index = 8
	parent.add_child(fx)
	return fx


func _process(delta: float) -> void:
	_time += delta
	if _time >= _last:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for p in _particles:
		var t: float = _time - float(p["delay"])
		if t < 0.0 or t > float(p["life"]):
			continue
		var pos: Vector2 = (AnimationSteps.debris_position(p, t) + Vector2(0.5, 0.5)) * _cell_px
		var fade: float = 1.0 - t / float(p["life"])
		var is_chunk: bool = String(p["source"]) != ""
		var size: float = _cell_px * (0.5 if is_chunk else 0.3) * (0.5 + fade * 0.5)
		var name: String = FxArt.break_name(String(p["source"])) if is_chunk else FxArt.kind_name(&"spark")
		var spin: float = t * (6.0 if int(pos.x) % 2 == 0 else -6.0)
		draw_set_transform(pos, spin, Vector2.ONE)
		draw_texture_rect(FxArt.texture_for_size(name, size), Rect2(Vector2(-size, -size) * 0.5, Vector2(size, size)), false, Color(1, 1, 1, minf(fade * 2.0, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
