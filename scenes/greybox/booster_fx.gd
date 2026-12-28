# One pooled picture of a hero booster's effect (IR-226 to IR-230): the icon announcement, one frame sequence (hoof, tail, peach, fan) or the shockwave ring. It follows the real clock, shows the picture
# of the sequence entry that is current, moves along a path if it has one, fades out at the end, and puts itself back into the FxPool when done. Looks only.
# Check: run res://tests/presentation/test_booster_ir226.gd (the group "booster_fx" holds the playing nodes).
class_name BoosterFx
extends Node2D

signal finished

var _spec: Dictionary = {}
var _t0: float = 0.0
var _live: bool = false


func _init() -> void:
	add_to_group("booster_fx")
	set_process(false)
	visible = false


## `spec`: {
##   "seq": [{"tex": Texture2D, "start", "end" (seconds after the call), "size" (px), "centre" (Vector2, optional), "top_fade" ({alpha_top, rise_share}, optional)}],
##   "path": {"points": [Vector2], "times": [float]}  (optional: the centre follows it, linearly; before the first time it sits on the first point),
##   "pop": {"from", "to", "grow", "shrink"} (optional: the icon's scale, grows with a back ease, holds, then shrinks away over its last `shrink` seconds),
##   "grow_size": {"from", "to"} (optional: the size multiplier of a ring), "rotation": degrees, "tint": Color,
##   "fade": {"start", "duration"} (optional: alpha 1 to 0), "end": seconds after the call when the node is done }
func play(spec: Dictionary) -> void:
	_spec = spec
	_t0 = float(Time.get_ticks_msec()) / 1000.0
	rotation = deg_to_rad(float(spec.get("rotation", 0.0)))
	modulate = spec.get("tint", Color.WHITE)
	_live = true
	set_process(true)
	_update(0.0)


func pool_reset() -> void:
	_spec = {}
	_live = false
	set_process(false)
	visible = false
	queue_redraw()


func _process(_delta: float) -> void:
	if not _live:
		return
	var el: float = float(Time.get_ticks_msec()) / 1000.0 - _t0
	if el >= float(_spec.get("end", 0.0)):
		_live = false
		finished.emit()
		FxPool.release(self)
		return
	_update(el)


func _entry_at(el: float) -> Dictionary:
	for e in (_spec.get("seq", []) as Array):
		if el >= float(e.start) and el < float(e.end):
			return e
	return {}


func _update(el: float) -> void:
	var e: Dictionary = _entry_at(el)
	visible = not e.is_empty()
	if e.is_empty():
		return
	var centre: Vector2 = e.get("centre", Vector2.ZERO)
	var path: Dictionary = _spec.get("path", {})
	if not path.is_empty() and not e.has("centre"):
		centre = _path_at(path, el)
	position = centre
	var s: float = 1.0
	var pop: Dictionary = _spec.get("pop", {})
	if not pop.is_empty():
		var grow: float = float(pop.grow)
		var shrink: float = float(pop.shrink)
		var life: float = float(_spec.get("end", 0.0))
		if el < grow:
			var k: float = el / grow
			s = lerpf(float(pop.from), float(pop.to), _back_out(k))
		elif el > life - shrink:
			s = lerpf(float(pop.to), 0.0, clampf((el - (life - shrink)) / shrink, 0.0, 1.0))
		else:
			s = float(pop.to)
	var grow_size: Dictionary = _spec.get("grow_size", {})
	if not grow_size.is_empty():
		var g: float = clampf((el - float(e.start)) / maxf(float(e.end) - float(e.start), 0.0001), 0.0, 1.0)
		s = lerpf(float(grow_size.from), float(grow_size.to), 1.0 - (1.0 - g) * (1.0 - g))
	scale = Vector2(s, s)
	var alpha: float = 1.0
	var fade: Dictionary = _spec.get("fade", {})
	if not fade.is_empty() and el >= float(fade.start):
		alpha = 1.0 - clampf((el - float(fade.start)) / maxf(float(fade.duration), 0.0001), 0.0, 1.0)
	if grow_size.has("alpha"):
		alpha *= 1.0 - clampf((el - float(e.start)) / maxf(float(e.end) - float(e.start), 0.0001), 0.0, 1.0)
	var tint: Color = _spec.get("tint", Color.WHITE)
	modulate = Color(tint.r, tint.g, tint.b, tint.a * alpha)
	queue_redraw()


static func _back_out(k: float) -> float:
	var c1: float = 1.70158
	var c3: float = c1 + 1.0
	var x: float = clampf(k, 0.0, 1.0) - 1.0
	return 1.0 + c3 * x * x * x + c1 * x * x


func _path_at(path: Dictionary, el: float) -> Vector2:
	var pts: Array = path.points
	var times: Array = path.times
	if pts.is_empty():
		return Vector2.ZERO
	if el <= float(times[0]):
		return pts[0]
	for i in range(1, pts.size()):
		if el <= float(times[i]):
			var span: float = maxf(float(times[i]) - float(times[i - 1]), 0.0001)
			return (pts[i - 1] as Vector2).lerp(pts[i], (el - float(times[i - 1])) / span)
	return pts[pts.size() - 1]


## What is drawn now, for the tests and probes: {"key" (the entry's name), "size", "alpha"}; {} when nothing shows.
func shown() -> Dictionary:
	var el: float = float(Time.get_ticks_msec()) / 1000.0 - _t0
	var e: Dictionary = _entry_at(el)
	if e.is_empty():
		return {}
	return {"key": String(e.get("name", "")), "size": float(e.size), "alpha": modulate.a}


func _draw() -> void:
	if not _live:
		return
	var el: float = float(Time.get_ticks_msec()) / 1000.0 - _t0
	var e: Dictionary = _entry_at(el)
	if e.is_empty():
		return
	var tex: Texture2D = e.tex
	var side: float = float(e.size)
	var half: float = side / 2.0
	var fade: Dictionary = e.get("top_fade", {})
	if fade.is_empty():
		draw_texture_rect(tex, Rect2(-half, -half, side, side), false)
		return
	# IR-227: the top of the picture fades in over its top `rise_share`, so a flat cut is never opaque over the board
	var rise: float = clampf(float(fade.rise_share), 0.01, 0.9)
	var a: float = float(fade.alpha_top)
	var r_px: float = rise * side
	var pts: PackedVector2Array = PackedVector2Array([Vector2(-half, -half), Vector2(half, -half), Vector2(half, -half + r_px), Vector2(-half, -half + r_px)])
	var cols: PackedColorArray = PackedColorArray([Color(1, 1, 1, a), Color(1, 1, 1, a), Color.WHITE, Color.WHITE])
	var uvs: PackedVector2Array = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, rise), Vector2(0, rise)])
	draw_polygon(pts, cols, uvs, tex)
	var th: float = float(tex.get_height())
	var tw: float = float(tex.get_width())
	draw_texture_rect_region(tex, Rect2(-half, -half + r_px, side, side - r_px), Rect2(0.0, rise * th, tw, th * (1.0 - rise)))
