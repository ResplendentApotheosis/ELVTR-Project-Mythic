# Spark and chunk pictures (FxArt) thrown by a Firecracker blast or a broken obstacle (IR-133). One Node2D draws every particle of a
# debris step; it moves them with AnimationSteps.debris_position and deletes itself when the last one has faded.
# Looks only. Check: F5 the greybox scene, set off a Firecracker: sparks fly out, some past the board edge.
class_name DebrisFx
extends Node2D

var _particles: Array = []
var _cell_px: float = 100.0
var _time: float = 0.0
var _last: float = 0.0
var _spins: Array[float] = []   # one turning speed per particle, fixed for its whole life (never flips with its position)


static func start(parent: Node, particles: Array, cell: float) -> DebrisFx:
	var fx: DebrisFx = FxPool.acquire("debris") as DebrisFx
	fx._particles = particles
	fx._cell_px = cell
	fx._time = 0.0
	fx._last = 0.0
	fx._spins.clear()
	for i in range(particles.size()):
		var p: Dictionary = particles[i]
		fx._last = maxf(fx._last, float(p["delay"]) + float(p["life"]))
	for i in range(particles.size()):
		fx._spins.append(6.0 if i % 2 == 0 else -6.0)
	fx.z_index = 8
	fx.set_process(true)
	parent.add_child(fx)
	return fx


func pool_reset() -> void:
	_particles = []
	_time = 0.0
	_last = 0.0
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	if _time >= _last:
		FxPool.release(self)
		return
	queue_redraw()


func _draw() -> void:
	for i in range(_particles.size()):
		var p: Dictionary = _particles[i]
		var t: float = _time - float(p["delay"])
		if t < 0.0 or t > float(p["life"]):
			continue
		var pos: Vector2 = (AnimationSteps.debris_position(p, t) + Vector2(0.5, 0.5)) * _cell_px
		var fade: float = 1.0 - t / float(p["life"])
		var is_chunk: bool = String(p["source"]) != ""
		var size: float = _cell_px * (0.5 if is_chunk else 0.3) * (0.5 + fade * 0.5)
		var name: String = FxArt.break_name(String(p["source"])) if is_chunk else FxArt.kind_name(&"spark")
		var spin: float = t * _spins[i]   # IR-165: the sign is the particle's own, so it never flips as it moves
		draw_set_transform(pos, spin, Vector2.ONE)
		draw_texture_rect(FxArt.texture_for_size(name, size), Rect2(Vector2(-size, -size) * 0.5, Vector2(size, size)), false, Color(1, 1, 1, minf(fade * 2.0, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
