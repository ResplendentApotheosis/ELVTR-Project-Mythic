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
var _owned: bool = true               # roll: the move still owns it (kind "roll"); after the move it plays on alone (kind "free")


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
	var about: Vector2 = rect.get_center()
	# the whole cart tilts round the picture's middle; the wheels go first (behind the body) and really turn
	var tilt: Transform2D = Transform2D(0.0, about) * Transform2D(float(f.rotation), Vector2.ZERO) * Transform2D(0.0, -about)
	ObstacleTheme.draw_wheels(self, CartView.wheel_layout(rect, float(f.wheel_rotation)), tilt)
	draw_set_transform(about, float(f.rotation), Vector2.ONE)
	if tex != null:
		draw_texture_rect(tex, Rect2(-rect.size * 0.5, rect.size), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_dust()


## Dust at the wheel bases while the cart rolls: puffs that grow and fade. Looks only; never blocks input.
func _draw_dust() -> void:
	var rb: Dictionary = CartView.beats()[2]
	var local: float = clampf((_time - float(rb.start)) / float(rb.duration), 0.0, 1.0)
	for d in CartView.dust_puffs(_footprint, _board, _roll_to, _time):
		var tex: Texture2D = load(String(d.texture)) as Texture2D
		if tex == null:
			continue
		var px: float = _cell * (0.5 + 0.5 * local)
		var c: Vector2 = d.center
		draw_texture_rect(tex, Rect2(c - Vector2(px, px) * 0.5, Vector2(px, px)), false, Color(1, 1, 1, 0.7 * (1.0 - local * 0.6)))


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


## IR-297: what this node draws now: "roll" (the finished cart rolling off) or "free" (a freed piece flying out). Looks only; read by the tests and the probes.
func kind() -> String:
	if _kind == "roll" and not _owned:
		return "free"
	return _kind


## IR-297: the turning of the cart's wheels now, in radians (0 for a freed piece).
func wheel_rotation() -> float:
	if _kind != "roll":
		return 0.0
	return float(CartView.roll_frame(_footprint, _board, _roll_to, _time).wheel_rotation)


## IR-297: the centre of the picture now, in the parent's pixels (the footprint's centre for a freed piece).
func center_x() -> float:
	if _kind != "roll":
		return _footprint.get_center().x
	return float(CartView.roll_frame(_footprint, _board, _roll_to, _time).center_x)


## IR-243 (iv): true only for the finished cart's roll (a freed piece's CartFx also has kind "free" once the move is over).
func is_cart_roll() -> bool:
	return _kind == "roll"


## IR-243 (iv): the move that started this roll is over; it goes on alone and frees itself when it ends.
func let_go() -> void:
	_owned = false
