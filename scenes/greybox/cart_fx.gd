# The harvest cart's two effects (IR-214), each a small node that frees itself: a freed piece (its bar drops away and fades, a gold
# sparkle pops at the rope, the piece flies up and out of the board shrinking), and the finished cart rolling off to a side edge.
# Pure looks: the board model is already done. Check: F5 the greybox scene, open a level with a cart (13 on the new order),
# match next to it: pieces fly out; free the last one: the cart rolls off.
class_name CartFx
extends Node2D

var _kind: String = "free"
var _time: float = 0.0
var _span: float = 0.5
var _cell: float = 64.0
var _footprint: Rect2 = Rect2()       # the cart's footprint in the parent's pixels
var _slot: int = 0
var _color: String = ""
var _to: Vector2 = Vector2.ZERO       # free: where the piece flies to (parent pixels); roll: the end x offset in .x
var _from: Vector2 = Vector2.ZERO
var _board: Rect2 = Rect2()           # roll: the board's box in the parent's pixels
var _roll_to: String = "left"


## A freed piece: `footprint` = the cart's footprint, `slot` = the compartment, `to` = where the piece flies (a point above the board).
static func free_piece(parent: Node, footprint: Rect2, slot: int, color: String, to: Vector2, cell: float, seconds: float) -> CartFx:
	var fx: CartFx = CartFx.new()
	fx._kind = "free"
	fx._footprint = footprint
	fx._slot = slot
	fx._color = color
	fx._cell = cell
	fx._span = maxf(seconds, 0.05)
	fx._from = CartView.compartment_rect(footprint, slot).get_center()
	fx._to = to
	fx.z_index = 6
	parent.add_child(fx)
	return fx


## The finished cart (IR-243): settles, tips back, rolls sideways with turning wheels and fades past the board edge. `board_rect` is the board in the parent's pixels.
static func roll_off(parent: Node, footprint: Rect2, board_rect: Rect2, roll_to: String, cell: float, seconds: float) -> CartFx:
	var fx: CartFx = CartFx.new()
	fx._kind = "roll"
	fx._footprint = footprint
	fx._board = board_rect
	fx._roll_to = roll_to
	fx._cell = cell
	fx._span = maxf(seconds, 0.05)
	fx.z_index = 5
	parent.add_child(fx)
	return fx


func _process(delta: float) -> void:
	_time += delta
	if _time >= _span:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k: float = clampf(_time / _span, 0.0, 1.0)
	if _kind == "roll":
		_draw_roll(k)
	else:
		_draw_free(k)


func _draw_roll(_k: float) -> void:
	var f: Dictionary = CartView.roll_frame(_footprint, _board, _roll_to, _time)
	modulate.a = float(f.alpha)
	var tex: Texture2D = ObstacleTheme.art_texture("CART_open")
	var rect: Rect2 = f.rect
	draw_set_transform(rect.get_center(), float(f.rotation), Vector2.ONE)
	if tex != null:
		draw_texture_rect(tex, Rect2(-rect.size * 0.5, rect.size), false)
		_draw_wheels(rect.size, float(f.wheel_rotation))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The wheels are baked into the picture (edge on, left and right middle): a few dark tread marks slide round them so they look like they turn.
## A separate wheel picture from the art chat would let them really spin.
func _draw_wheels(size: Vector2, turn: float) -> void:
	var k: float = size.x / 640.0
	for side in [0, 1]:
		var cx: float = (46.0 if side == 0 else 594.0) - 320.0
		for m in range(3):
			var phase: float = fposmod(turn / TAU + float(m) / 3.0, 1.0)
			var y: float = (315.0 + cos(phase * PI) * 84.0) - 320.0   # a mark rises round the wheel and goes behind it
			var w: float = sin(phase * PI)
			if w > 0.1:
				draw_rect(Rect2(Vector2(cx - 12.0, y - 2.0 * w) * k, Vector2(24.0, 4.0 * w) * k), Color(0.2, 0.15, 0.12, 0.8))


func _draw_free(k: float) -> void:
	var part: Rect2 = CartView.SLOT_BARS[clampi(_slot, 0, 3)]
	# the bar drops away: it falls a little and fades in the first 0.4 of the effect
	var bar_k: float = clampf(k / 0.4, 0.0, 1.0)
	var bars: Texture2D = ObstacleTheme.cart_bars_texture()
	if bars != null and bar_k < 1.0:
		var r: Rect2 = CartView.picture_part_rect(_footprint, part)
		r.position.y += bar_k * bar_k * _cell * 0.5
		draw_texture_rect_region(bars, r, part, Color(1, 1, 1, 1.0 - bar_k))
	var spark: String = FxArt.kind_name(&"spark")
	var side: float = _cell * 0.86 * CartView.PIECE_SHARE
	# the rope pops: one gold sparkle at the compartment, growing then gone
	if k < 0.5:
		var pop: float = k / 0.5
		_pic(spark, _from + Vector2(0.0, -_cell * 0.1), _cell * (0.5 + 0.9 * pop), Color(1, 1, 1, 1.0 - pop))
	# the piece: it starts where it was tied, grows back to a full piece, then flies up and out, shrinking, with a sparkle trail
	var fly: float = clampf((k - 0.1) / 0.9, 0.0, 1.0)
	var e: float = fly * fly * (3.0 - 2.0 * fly)
	var at: Vector2 = _from.lerp(_to, e) + Vector2(sin(fly * PI) * _cell * 0.5 * (1.0 if _slot % 2 == 1 else -1.0), 0.0)
	var size: float = lerpf(side, _cell * 0.86, minf(fly * 4.0, 1.0)) * (1.0 - 0.5 * fly)
	var tex: Texture2D = ObstacleTheme.art_texture(_color)
	if tex != null:
		draw_texture_rect(tex, Rect2(at - Vector2(size, size) / 2.0, Vector2(size, size)), false, Color(1, 1, 1, 1.0 - 0.6 * fly))
	else:
		PieceArt.draw_shape(self, _color, at, size / 2.0, 1.5, false)
	if fly > 0.0 and fly < 1.0:
		_pic(spark, at, size * 0.9, Color(1, 1, 1, 0.8 * (1.0 - fly)))


func _pic(name: String, at: Vector2, px: float, tint: Color) -> void:
	draw_texture_rect(FxArt.texture_for_size(name, px), Rect2(at - Vector2(px, px) * 0.5, Vector2(px, px)), false, tint)
