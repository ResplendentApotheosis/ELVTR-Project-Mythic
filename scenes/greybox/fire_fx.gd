# Short-lived effects drawn when a special fires: a Rocket streak along its line, a Firecracker explosion ring,
# a Crane flying along an arc with a trail, and the little flyers of the win finale. Looks only: each one is a
# Node2D that animates its own `progress` from 0 to 1 and then deletes itself.
# Check: F5 the greybox scene, level 4: swap into a Rocket and fire it; the streak crosses the whole row or column.
class_name FireFx
extends Node2D

const HOT: Color = Color(1.0, 0.75, 0.25)
const WHITE_HOT: Color = Color(1.0, 0.97, 0.85)

var kind: String = ""
var cell_px: float = 100.0
var progress: float = 0.0: set = _set_progress
# rocket
var origin: Vector2 = Vector2.ZERO
var ends: Array[Vector2] = []
var vertical: bool = false
# blast
var radius: float = 150.0
# crane
var path_px: Array[Vector2] = []
var flyer: GreyboxPieceTile = null
var carried: GreyboxPieceTile = null
var trail_share: float = 0.0   # IR-132: how much of the flight the trail covers (0 = the old short trail)
var smooth: bool = false       # the path is already a smooth curve: no extra lift
const FLAP_HZ: float = 8.0        # IR-136: same rate as the plan's "flap_hz"
const CARRIED_STAY: float = 0.4   # IR-137: a carried special waits this long after the landing, then the real fire step replaces it
var _flap_time: float = 0.0
var _landed: bool = false
var wave_rings: int = 0       # IR-129: how many rings the Orb + Orb wave runs through


func _set_progress(value: float) -> void:
	progress = value
	if kind == "crane":
		_place_flyer()
	queue_redraw()


## Rocket: a bright head leaves `origin` toward each end of the line and a beam fades behind. Ends when it has
## crossed the whole line.
static func rocket(parent: Node, origin_px: Vector2, end_a: Vector2, end_b: Vector2, is_vertical: bool, cell: float, seconds: float) -> FireFx:
	var fx: FireFx = FireFx.new()
	fx.kind = "rocket"
	fx.cell_px = cell
	fx.origin = origin_px
	fx.ends = [end_a, end_b] as Array[Vector2]
	fx.vertical = is_vertical
	fx.z_index = 5
	parent.add_child(fx)
	fx._run(seconds, 0.12)
	return fx


## Firecracker: a flash, an expanding ring and sparks around `center`; `cells_wide` is 3 or 5.
static func blast(parent: Node, center: Vector2, cells_wide: int, cell: float, seconds: float) -> FireFx:
	var fx: FireFx = FireFx.new()
	fx.kind = "blast"
	fx.cell_px = cell
	fx.position = center
	fx.radius = cell * float(cells_wide) * 0.5
	fx.z_index = 5
	parent.add_child(fx)
	fx._run(maxf(seconds, 0.35), 0.0)
	return fx


## A converted piece's pop ring (Jade Orb turning a piece into a special).
static func ring(parent: Node, center: Vector2, cell: float, seconds: float) -> FireFx:
	var fx: FireFx = FireFx.new()
	fx.kind = "ring"
	fx.cell_px = cell
	fx.position = center
	fx.radius = cell * 0.7
	fx.z_index = 5
	parent.add_child(fx)
	fx._run(seconds, 0.0)
	return fx


## Crane: a Crane picture flies along `points` (pixels) in an arc, bigger in the middle, with a trail. It does NOT
## delete itself at the end: it waits at the landing point for `land()`. `carried_look` = a small special riding on it.
static func crane(parent: Node, points: Array[Vector2], color: String, carried_look: Dictionary, cell: float, seconds: float) -> FireFx:
	var fx: FireFx = FireFx.new()
	fx.kind = "crane"
	fx.cell_px = cell
	fx.path_px = points
	fx.z_index = 6
	if not carried_look.is_empty():   # IR-137: drawn first, so it sits UNDER the Crane for the whole flight
		fx.carried = GreyboxPieceTile.new()
		fx.carried.size = (cell - 6.0) * 0.7
		fx.carried.set_look(carried_look)
		fx.add_child(fx.carried)
	fx.flyer = GreyboxPieceTile.new()
	fx.flyer.size = cell - 6.0
	fx.flyer.set_look({"kind": "crane", "color": color, "item": ""})
	fx.add_child(fx.flyer)
	parent.add_child(fx)
	fx.set_process(true)
	fx._place_flyer()
	var tw: Tween = fx.create_tween()
	tw.tween_property(fx, "progress", 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return fx


## A leftover move flying to the board in the win finale: a Rocket picture that grows on the way and then waits
## on its cell until `free()` (the special's own picture replaces it).
static func flyer_to(parent: Node, look: Dictionary, from_px: Vector2, to_px: Vector2, cell: float, delay: float, seconds: float) -> GreyboxPieceTile:
	var t: GreyboxPieceTile = GreyboxPieceTile.new()
	t.size = cell - 6.0
	t.set_look(look)
	t.position = from_px
	t.scale = Vector2(0.4, 0.4)
	t.modulate.a = 0.0
	t.z_index = 6
	parent.add_child(t)
	var tw: Tween = t.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(t, "modulate:a", 1.0, 0.05)
	tw.set_parallel(true)
	tw.tween_property(t, "position", to_px, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(t, "scale", Vector2.ONE, seconds)
	return t


## The Crane arrives: it pops (grows, then shrinks away), then deletes itself.
func land(seconds: float) -> void:
	var tw: Tween = create_tween().set_parallel(true)
	_landed = true
	flyer.set_override(PieceArt.wing_texture("crane_closed"))   # IR-143: wings fold on landing
	flyer.skew = 0.0
	flyer.scale = Vector2.ONE
	for t in [flyer]:   # IR-137: the carried special stays until the Crane's target is cleared and it fires
		var tile: GreyboxPieceTile = t
		var base: float = tile.scale.x
		var pop: Tween = tile.create_tween()
		pop.tween_property(tile, "scale", Vector2(base, base) * 1.35, seconds * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_property(tile, "scale", Vector2.ZERO, seconds * 0.6)
	tw.tween_interval(seconds + (CARRIED_STAY if carried != null else 0.0))
	tw.chain().tween_callback(queue_free)


func _run(seconds: float, linger: float) -> void:
	var tw: Tween = create_tween()
	tw.tween_property(self, "progress", 1.0, seconds)
	if linger > 0.0:
		tw.tween_interval(linger)
	tw.tween_callback(queue_free)


# ---------------------------------------------------------------- crane path

## The point `t` (0..1) of the way along the flight, with the arc lifted up.
func _flight_point(t: float) -> Vector2:
	var tt: float = clampf(t, 0.0, 1.0)
	var count: int = path_px.size()
	if count == 0:
		return Vector2.ZERO
	if count == 1:
		return path_px[0]
	var f: float = tt * float(count - 1)
	var i: int = mini(int(f), count - 2)
	var base: Vector2 = path_px[i].lerp(path_px[i + 1], f - float(i))
	if smooth:
		return base
	return base + Vector2(0.0, -sin(tt * PI) * cell_px * 0.9)


func _place_flyer() -> void:
	if flyer == null:
		return
	var here: Vector2 = _flight_point(progress)
	flyer.position = here
	var grow: float = 1.0 + 0.45 * sin(clampf(progress, 0.0, 1.0) * PI)
	if _landed:
		return   # land() shrinks the pictures now
	# IR-136 / IR-143: the wing pictures alternate (crane_fly a, b, c, b when the art exists, else folded / code-drawn open)
	var frame: int = int(floor(_flap_time * FLAP_HZ * 4.0))
	flyer.set_override(PieceArt.fly_texture(frame))
	flyer.scale = Vector2(grow, grow)
	flyer.skew = 0.0
	if carried != null:   # IR-137: it hangs under the Crane the whole way
		carried.position = here + Vector2(cell_px * 0.18, cell_px * 0.26) * grow
		carried.scale = Vector2(grow, grow)


## Wings flap on real time, whatever the easing of the flight.
func _process(delta: float) -> void:
	if kind == "crane" and not _landed:
		_flap_time += delta
		_place_flyer()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	match kind:
		"rocket":
			_draw_rocket()
		"blast":
			_draw_blast()
		"ring":
			_draw_ring()
		"crane":
			_draw_trail()
		"wave":
			_draw_wave()
		"ball":
			_draw_ball()
		"dust":
			_draw_dust()


func _draw_rocket() -> void:
	var p: float = clampf(progress, 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - p, 2.0)
	var fade: float = 1.0 - smoothstep(0.7, 1.0, p)
	for e in ends:
		# the beam the head leaves behind, fading from the start
		var head: Vector2 = origin.lerp(e, eased)
		draw_line(origin, head, Color(1.0, 0.6, 0.2, 0.35 * fade), cell_px * 0.5)
		draw_line(origin, head, Color(1.0, 0.9, 0.6, 0.7 * fade), cell_px * 0.2)
		# a short, brighter trail right behind the head
		var back: Vector2 = origin.lerp(e, maxf(eased - 0.25, 0.0))
		draw_line(back, head, Color(WHITE_HOT.r, WHITE_HOT.g, WHITE_HOT.b, fade), cell_px * 0.3)
		draw_circle(head, cell_px * 0.42, Color(HOT.r, HOT.g, HOT.b, 0.45 * fade))
		draw_circle(head, cell_px * 0.26, Color(WHITE_HOT.r, WHITE_HOT.g, WHITE_HOT.b, fade))
	draw_circle(origin, cell_px * 0.5 * (1.0 - p), Color(1.0, 0.9, 0.5, 0.6 * (1.0 - p)))


func _draw_blast() -> void:
	var p: float = clampf(progress, 0.0, 1.0)
	var out: float = 1.0 - pow(1.0 - p, 3.0)
	var alpha: float = 1.0 - p * p
	draw_circle(Vector2.ZERO, radius * (0.4 + 0.5 * out), Color(1.0, 0.85, 0.4, 0.6 * alpha * alpha))
	draw_circle(Vector2.ZERO, radius * 0.45 * (1.0 - p * 0.6), Color(1.0, 1.0, 0.9, 0.9 * alpha))
	draw_arc(Vector2.ZERO, radius * out, 0.0, TAU, 48, Color(1.0, 0.55, 0.15, alpha), maxf(cell_px * 0.22 * alpha, 2.0))
	draw_arc(Vector2.ZERO, radius * out * 0.75, 0.0, TAU, 40, Color(1.0, 0.95, 0.7, alpha * 0.8), maxf(cell_px * 0.1 * alpha, 1.0))
	for i in range(12):
		var dir: Vector2 = Vector2.from_angle(TAU * float(i) / 12.0)
		draw_line(dir * radius * out * 0.55, dir * radius * out * 1.05, Color(1.0, 0.8, 0.3, alpha), 4.0)


func _draw_ring() -> void:
	var p: float = clampf(progress, 0.0, 1.0)
	draw_arc(Vector2.ZERO, radius * (0.4 + 0.8 * p), 0.0, TAU, 32, Color(1.0, 1.0, 0.8, 1.0 - p), maxf(cell_px * 0.1 * (1.0 - p), 1.0))


## A fading line of dots behind the flying Crane.
func _draw_trail() -> void:
	for i in range(1, 9):
		var step: float = trail_share / 9.0 if trail_share > 0.0 else 0.04
		var t: float = progress - float(i) * step
		if t <= 0.0:
			break
		var a: float = 0.6 * (1.0 - float(i) / 9.0)
		draw_circle(_flight_point(t), cell_px * 0.22 * (1.0 - float(i) / 12.0), Color(0.9, 0.97, 1.0, a))


## IR-129: Jade Orb + Jade Orb. A bright ring runs out from `center` through `rings` cells in `seconds`.
static func wave(parent: Node, center: Vector2, cell: float, seconds: float, rings: int) -> FireFx:
	var fx: FireFx = FireFx.new()
	fx.kind = "wave"
	fx.cell_px = cell
	fx.position = center
	fx.wave_rings = rings
	fx.z_index = 5
	parent.add_child(fx)
	fx._run(maxf(seconds, 0.3), 0.05)
	return fx


func _draw_wave() -> void:
	var p: float = clampf(progress, 0.0, 1.0)
	var radius: float = cell_px * (0.5 + float(wave_rings) * p)
	var alpha: float = 1.0 - p * 0.6
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(1.0, 0.95, 0.6, alpha), maxf(cell_px * 0.25, 3.0))
	draw_arc(Vector2.ZERO, radius * 0.9, 0.0, TAU, 64, Color(1.0, 0.7, 0.3, alpha * 0.6), maxf(cell_px * 0.15, 2.0))


# ---------------------------------------------------------------- Jade Orb balls and dust (IR-139, IR-152)

var ball_delay: float = 0.0

## IR-139: a glowing ball flies along `points` (pixels) after `delay`, 0.25 s, slow start and fast end; a ring shows where it lands.
static func ball(parent: Node, points: Array[Vector2], delay: float, seconds: float, cell: float) -> FireFx:
	var fx: FireFx = FireFx.new()
	fx.kind = "ball"
	fx.cell_px = cell
	fx.path_px = points
	fx.smooth = true
	fx.trail_share = 0.3
	fx.visible = false
	fx.z_index = 6
	parent.add_child(fx)
	var tw: Tween = fx.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_callback(func() -> void: fx.visible = true)
	var curve: Dictionary = AnimationSteps.tween_curve("in")
	tw.tween_property(fx, "progress", 1.0, seconds).set_trans(curve.trans).set_ease(curve.ease)
	tw.tween_callback(func() -> void:
		FireFx.ring(parent, points[points.size() - 1], cell, 0.25)
		fx.queue_free())
	return fx


func _draw_ball() -> void:
	for i in range(1, 7):
		var t: float = progress - float(i) * trail_share / 7.0
		if t <= 0.0:
			break
		var k: float = 1.0 - float(i) / 7.0
		draw_circle(_flight_point(t), cell_px * 0.2 * k, Color(0.6, 1.0, 0.85, 0.45 * k))
	var head: Vector2 = _flight_point(progress)
	draw_circle(head, cell_px * 0.36, Color(0.5, 1.0, 0.8, 0.35))
	draw_circle(head, cell_px * 0.22, Color(0.8, 1.0, 0.95, 0.8))
	draw_circle(head, cell_px * 0.11, Color(1.0, 1.0, 1.0, 1.0))


## IR-152: a dust puff made of code (assets/fx has no picture): small grey-beige circles drift out and fade over `life` seconds.
static func dust(parent: Node, center: Vector2, cell: float, life: float) -> FireFx:
	var fx: FireFx = FireFx.new()
	fx.kind = "dust"
	fx.cell_px = cell
	fx.position = center
	fx.z_index = 5
	parent.add_child(fx)
	fx._run(life, 0.0)
	return fx


func _draw_dust() -> void:
	var p: float = clampf(progress, 0.0, 1.0)
	for i in range(8):
		var dir: Vector2 = Vector2.from_angle(TAU * float(i) / 8.0 + 0.3)
		var out: float = cell_px * (0.25 + 0.4 * (1.0 - pow(1.0 - p, 2.0)))
		draw_circle(dir * out + Vector2(0.0, -p * cell_px * 0.15), cell_px * (0.10 + 0.10 * p), Color(0.82, 0.76, 0.66, 0.6 * (1.0 - p)))
