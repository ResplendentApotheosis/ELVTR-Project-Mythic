# Short-lived effects drawn when a special fires: a Rocket streak along its line, a Firecracker explosion ring,
# a Crane flying along an arc with a trail, and the little flyers of the win finale. Looks only: each one is a
# Node2D that animates its own `progress` from 0 to 1 and then deletes itself. Pictures come from FxArt (assets/fx/).
# Check: F5 the greybox scene, level 4: swap into a Rocket and fire it; the streak crosses the whole row or column.
class_name FireFx
extends Node2D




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
	progress = value   # a flying Crane is placed once per frame, in _process
	queue_redraw()


## A FireFx with the two pictures a flying Crane needs, made once by FxPool.prepare (IR-165).
static func new_crane() -> FireFx:
	var fx: FireFx = FireFx.new()
	fx._spare_carried = GreyboxPieceTile.new()
	fx._spare_carried.visible = false
	fx.add_child(fx._spare_carried)
	fx.flyer = GreyboxPieceTile.new()
	fx.add_child(fx.flyer)
	return fx


## A plain FireFx from the pool, set to `new_kind`.
static func _make(new_kind: String, parent: Node, cell: float) -> FireFx:
	var fx: FireFx = FxPool.acquire("fire") as FireFx
	fx.kind = new_kind
	fx.cell_px = cell
	fx.z_index = 5
	fx.set_process(false)
	parent.add_child(fx)
	return fx


## Back to a blank effect when it returns to the pool.
func pool_reset() -> void:
	kind = ""
	progress = 0.0
	ends = [] as Array[Vector2]
	path_px = [] as Array[Vector2]
	vertical = false
	trail_share = 0.0
	smooth = false
	wave_rings = 0
	_landed = false
	_flap_time = 0.0
	carried = null
	set_process(false)
	if _spare_carried != null:
		_spare_carried.visible = false
		_spare_carried.position = Vector2.ZERO
		_spare_carried.scale = Vector2.ONE
		_spare_carried.modulate = Color.WHITE
	if flyer != null:
		flyer.set_override(null)
		flyer.position = Vector2.ZERO
		flyer.scale = Vector2.ONE
		flyer.skew = 0.0
		flyer.modulate = Color.WHITE
		FxPool.end_tweens(flyer)
	if _spare_carried != null:
		FxPool.end_tweens(_spare_carried)


## The Crane's two child pictures are kept between uses.
var _spare_carried: GreyboxPieceTile = null


## Rocket: a bright head leaves `origin` toward each end of the line and a beam fades behind. Ends when it has
## crossed the whole line.
static func rocket(parent: Node, origin_px: Vector2, end_a: Vector2, end_b: Vector2, is_vertical: bool, cell: float, seconds: float) -> FireFx:
	var fx: FireFx = _make("rocket", parent, cell)
	fx.origin = origin_px
	fx.ends = [end_a, end_b] as Array[Vector2]
	fx.vertical = is_vertical
	fx._run(seconds, 0.12)
	return fx


## Firecracker: a flash, an expanding ring and sparks around `center`; `cells_wide` is 3 or 5.
static func blast(parent: Node, center: Vector2, cells_wide: int, cell: float, seconds: float) -> FireFx:
	var fx: FireFx = _make("blast", parent, cell)
	fx.position = center
	fx.radius = cell * float(cells_wide) * 0.5
	fx._run(maxf(seconds, 0.35), 0.0)
	return fx


## A converted piece's pop ring (Jade Orb turning a piece into a special).
static func ring(parent: Node, center: Vector2, cell: float, seconds: float) -> FireFx:
	var fx: FireFx = _make("ring", parent, cell)
	fx.position = center
	fx.radius = cell * 0.7
	fx._run(seconds, 0.0)
	return fx


## Crane: a Crane picture flies along `points` (pixels) in an arc, bigger in the middle, with a trail. It does NOT
## delete itself at the end: it waits at the landing point for `land()`. `carried_look` = a small special riding on it.
static func crane(parent: Node, points: Array[Vector2], color: String, carried_look: Dictionary, cell: float, seconds: float) -> FireFx:
	var fx: FireFx = FxPool.acquire("crane") as FireFx
	fx.kind = "crane"
	fx.cell_px = cell
	fx.path_px = points
	fx.z_index = 6
	if not carried_look.is_empty():   # IR-137 / IR-163: a small item under the Crane, drawn first, for the whole flight
		fx.carried = fx._spare_carried
		fx.carried.size = cell - 6.0
		fx.carried.set_look(carried_look)
		fx.carried.visible = true
	fx.flyer.size = cell - 6.0
	fx.flyer.set_look({"kind": "crane", "color": color, "item": ""})
	parent.add_child(fx)
	if fx.carried != null:
		fx.move_child(fx.carried, 0)   # under the Crane
	fx.set_process(true)
	fx._place_flyer()
	var tw: Tween = fx.create_tween()
	FxPool.track(fx, tw)
	tw.tween_property(fx, "progress", 1.0, seconds).set_trans(Tween.TRANS_LINEAR)   # IR-386: one even speed from take-off to landing (no slow start or stop); the plan model is linear too
	return fx


## A leftover move flying to the board in the win finale: a Rocket picture that grows on the way and then waits
## on its cell until `free()` (the special's own picture replaces it).
static func flyer_to(parent: Node, look: Dictionary, from_px: Vector2, to_px: Vector2, cell: float, delay: float, seconds: float) -> GreyboxPieceTile:
	var t: GreyboxPieceTile = FxPool.acquire("tile") as GreyboxPieceTile
	t.size = cell - 6.0
	t.set_look(look)
	t.position = from_px
	t.scale = Vector2.ONE   # IR-168: drawn at its standing size, no growing and no bounce
	t.modulate.a = 0.0
	t.z_index = 6
	parent.add_child(t)
	var tw: Tween = t.create_tween()
	FxPool.track(t, tw)
	for property in [&"position", &"modulate"]:
		MotionRegistry.claim(t, property, tw)
	tw.tween_interval(delay)
	tw.tween_property(t, "modulate:a", 1.0, 0.05)
	tw.set_parallel(true)
	tw.tween_property(t, "position", to_px, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)   # IR-168: never past the target
	return t


## The Crane arrives: it pops (grows, then shrinks away), then deletes itself. Pictures come from FxArt (assets/fx/).
func land(seconds: float) -> void:
	var tw: Tween = create_tween().set_parallel(true)
	FxPool.track(self, tw)
	_landed = true
	flyer.set_override(PieceArt.wing_texture("crane_closed"))   # IR-143: wings fold on landing
	flyer.skew = 0.0
	flyer.scale = Vector2.ONE
	for t in [flyer]:   # IR-137: the carried special stays until the Crane's target is cleared and it fires
		var tile: GreyboxPieceTile = t
		var base: float = tile.scale.x
		var pop: Tween = tile.create_tween()
		MotionRegistry.claim(tile, &"scale", pop)
		FxPool.track(tile, pop)
		pop.tween_property(tile, "scale", Vector2(base, base) * 1.35, seconds * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_property(tile, "scale", Vector2.ZERO, seconds * 0.6)
	tw.tween_interval(seconds + (CARRIED_STAY if carried != null else 0.0))
	tw.chain().tween_callback(func() -> void: FxPool.release(self))


## The flight is over: the Crane sits exactly on its landing point (called before land()).
func finish_flight() -> void:
	progress = 1.0
	_place_flyer()


## IR-163: the carried item grows from its small size to full size at the landing cell over `seconds`, then this effect is done.
func grow_carried(seconds: float, to_scale: float) -> void:
	if carried == null:
		FxPool.release(self)
		return
	var item: GreyboxPieceTile = carried
	var tw: Tween = item.create_tween().set_parallel(true)
	MotionRegistry.claim(item, &"scale", tw)
	FxPool.track(item, tw)
	tw.tween_property(item, "scale", Vector2.ONE * to_scale, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not path_px.is_empty():
		MotionRegistry.claim(item, &"position", tw)
		tw.tween_property(item, "position", path_px[path_px.size() - 1], seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void: FxPool.release(self))


func _run(seconds: float, linger: float) -> void:
	var tw: Tween = create_tween()
	FxPool.track(self, tw)
	tw.tween_property(self, "progress", 1.0, seconds)
	if linger > 0.0:
		tw.tween_interval(linger)
	tw.tween_callback(func() -> void: FxPool.release(self))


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
	if carried != null:   # IR-163: the item hangs small under the Crane the whole way; the wing flap never resizes it
		carried.position = here + Vector2(0.0, cell_px * grow * (0.5 + AnimationSteps.CARRY_SCALE * 0.4))   # hangs from the Crane's claws (10% overlap)
		carried.scale = Vector2.ONE * AnimationSteps.CARRY_SCALE * grow
	# IR-136 / IR-143: the wing pictures alternate (crane_fly a, b, c, b when the art exists, else folded / code-drawn open)
	var frame: int = int(floor(_flap_time * FLAP_HZ * 4.0))
	flyer.set_override(PieceArt.fly_texture(frame))
	flyer.scale = Vector2(grow, grow)
	flyer.skew = 0.0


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
		"glow":
			_draw_glow()


## Draws one effect picture centred on `at`, `px` wide, turned by `rot` radians.
func _pic(name: String, at: Vector2, px: float, rot: float = 0.0, tint: Color = Color.WHITE) -> void:
	draw_set_transform(at, rot, Vector2.ONE)
	draw_texture_rect(FxArt.texture_for_size(name, px), Rect2(Vector2(-px, -px) * 0.5, Vector2(px, px)), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Rocket: a flame picture leaves `origin` toward each end of the line, with fainter flames behind it. The flame
## picture points down, so FxArt turns it to point the way the flame trails (backwards).
func _draw_rocket() -> void:
	var p: float = clampf(progress, 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - p, 2.0)
	var fade: float = 1.0 - smoothstep(0.7, 1.0, p)
	var flame: String = FxArt.kind_name(&"rocket_flame")
	for e in ends:
		var travel: Vector2 = (e - origin).normalized()
		var rot: float = FxArt.flame_rotation(-travel)
		var head: Vector2 = origin.lerp(e, eased)
		var size: float = cell_px * 1.3
		for k in range(4, 0, -1):   # the trail: smaller, fainter flames left behind
			var back: Vector2 = head - travel * cell_px * 0.55 * float(k)
			if (back - origin).dot(travel) < 0.0:
				continue
			_pic(flame, back - travel * size * 0.4, size * (1.0 - 0.15 * float(k)), rot, Color(1, 1, 1, 0.55 * fade * (1.0 - 0.2 * float(k))))
		_pic(flame, head - travel * size * 0.4, size, rot, Color(1, 1, 1, fade))
	_pic(FxArt.kind_name(&"spark"), origin, cell_px * 1.1 * (1.0 - p), p * 2.0, Color(1, 1, 1, 1.0 - p))   # take-off flash


## Firecracker (and Rocket + Firecracker): the burst picture grows out from the centre and fades. Never drawn under 48 px.
func _draw_blast() -> void:
	var p: float = clampf(progress, 0.0, 1.0)
	var out: float = 1.0 - pow(1.0 - p, 3.0)
	var full: float = FxArt.burst_draw_size(cell_px, int(round(radius * 2.0 / cell_px)))
	_pic(FxArt.kind_name(&"firecracker_burst"), Vector2.ZERO, full * (0.55 + 0.45 * out), 0.0, Color(1, 1, 1, 1.0 - p * p))


## A converted piece's pop: a gold spark grows and fades.
func _draw_ring() -> void:
	var p: float = clampf(progress, 0.0, 1.0)
	_pic(FxArt.kind_name(&"spark"), Vector2.ZERO, radius * 2.0 * (0.5 + 0.7 * p), p * 1.2, Color(1, 1, 1, 1.0 - p))


## A wing swish behind the flying Crane: a darker strip first (cream on the beige board is nearly invisible), then the
## brightened swish picture turned to the way the Crane is flying.
func _draw_trail() -> void:
	var span: float = trail_share if trail_share > 0.0 else 0.2
	var head: Vector2 = _flight_point(progress)
	var tail: Vector2 = _flight_point(maxf(progress - span, 0.0))
	var travel: Vector2 = head - tail
	if travel.length() < 2.0:
		return
	var back: Color = FxArt.swish_backdrop()
	var fade: float = 1.0 - smoothstep(0.85, 1.0, progress)
	draw_line(tail, head, Color(back.r, back.g, back.b, back.a * fade), cell_px * 0.55, true)
	var size: float = maxf(cell_px * 2.2, travel.length() * 0.9)
	var tint: Color = FxArt.swish_tint()
	_pic(FxArt.kind_name(&"wing_swish"), tail.lerp(head, 0.5), size, travel.angle(), Color(tint.r, tint.g, tint.b, fade))


## IR-129: Jade Orb + Jade Orb. A bright ring runs out from `center` through `rings` cells in `seconds`.
static func wave(parent: Node, center: Vector2, cell: float, seconds: float, rings: int) -> FireFx:
	var fx: FireFx = _make("wave", parent, cell)
	fx.position = center
	fx.wave_rings = rings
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
	var fx: FireFx = _make("ball", parent, cell)
	fx.path_px = points
	fx.smooth = true
	fx.trail_share = 0.3
	fx.visible = false
	fx.z_index = 6
	var tw: Tween = fx.create_tween()
	FxPool.track(fx, tw)
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_callback(func() -> void: fx.visible = true)
	var curve: Dictionary = AnimationSteps.tween_curve("in")
	tw.tween_property(fx, "progress", 1.0, seconds).set_trans(curve.trans).set_ease(curve.ease)
	tw.tween_callback(func() -> void:
		FireFx.ring(parent, points[points.size() - 1], cell, 0.25)
		FxPool.release(fx))
	return fx


func _draw_ball() -> void:
	var name: String = FxArt.kind_name(&"orb_ball")
	for i in range(1, 7):
		var t: float = progress - float(i) * trail_share / 7.0
		if t <= 0.0:
			break
		var k: float = 1.0 - float(i) / 7.0
		_pic(name, _flight_point(t), cell_px * 1.0 * k, 0.0, Color(1, 1, 1, 0.5 * k))
	_pic(name, _flight_point(progress), cell_px * 1.4)


## IR-152: a dust puff: dust pictures drift out and fade over `life` seconds.
static func dust(parent: Node, center: Vector2, cell: float, life: float) -> FireFx:
	var fx: FireFx = _make("dust", parent, cell)
	fx.position = center
	fx._run(life, 0.0)
	return fx


func _draw_dust() -> void:
	var p: float = clampf(progress, 0.0, 1.0)
	var out: float = 1.0 - pow(1.0 - p, 2.0)
	var name: String = FxArt.kind_name(&"dust_puff")
	for i in range(3):
		var dir: float = float(i - 1)   # left, middle, right
		_pic(name, Vector2(dir * cell_px * (0.15 + 0.4 * out), cell_px * 0.3 - p * cell_px * 0.2 - absf(dir) * cell_px * 0.1), cell_px * (0.8 + 0.4 * p), 0.0, Color(1, 1, 1, 0.9 * (1.0 - p)))


## IR-187: the brief glow of a new special: the fx_spark picture swells a little and fades over `life` seconds (at most 0.35 s).
static func glow(parent: Node, center: Vector2, cell: float, life: float) -> FireFx:
	var fx: FireFx = _make("glow", parent, cell)
	fx.position = center
	fx._run(minf(life, 0.35), 0.0)
	return fx


func _draw_glow() -> void:
	var p: float = clampf(progress, 0.0, 1.0)
	_pic(FxArt.kind_name(&"spark"), Vector2.ZERO, cell_px * (0.9 + 0.5 * p), 0.0, Color(1, 1, 1, 0.9 * (1.0 - p)))
