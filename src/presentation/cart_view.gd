# The harvest cart's looks (IR-214), all numbers and no nodes: where its 640 px picture goes, where the tied pieces sit in the
# four compartments (smaller, a bit darker, a bit low), and the shake step for a tap. ObstacleTheme draws with these numbers.
# Check: run res://tests/presentation/test_cart_display_ir214.gd.
class_name CartView
extends RefCounted

const PICTURE_SCALE: float = 1.25      # the picture is 640 px and its middle 512 px is the footprint: 640 / 512
const PIECE_SHARE: float = 0.78        # a tied piece is this share of a normal piece's size (owner, handoff section 28)
const LOWER_SHARE: float = 0.08        # a tied piece sits this share of a cell lower than the compartment centre (looks only)
const TIED_TINT: Color = Color(0.82, 0.80, 0.80)   # a little darker than a free piece (white)
const SHAKE_SECONDS: float = 0.3
const SHAKE_PX: float = 4.0
const FREE_SECONDS: float = 0.5        # a freed piece flies out for about this long
const ROLL_SECONDS: float = 0.9        # the finished cart rolls off the board for about this long

## Where each compartment's bars, ropes and bolts are in the 640 px picture (x, y, width, height). The bars are not a separate
## picture: they are what the tied picture has and the open picture lacks (see ObstacleTheme.cart_bars_texture).
const SLOT_BARS: Array[Rect2] = [Rect2(100, 100, 205, 185), Rect2(335, 100, 210, 185), Rect2(100, 345, 205, 155), Rect2(335, 345, 210, 155)]
const KNOT: Rect2 = Rect2(290, 285, 60, 60)   # the rope cross in the middle: it stays while any piece is tied


## The rectangle the 640 px picture is drawn into: 1.25 x the footprint, same centre, so the wheels and handles are not clipped.
static func draw_rect(footprint: Rect2) -> Rect2:
	var size: Vector2 = footprint.size * PICTURE_SCALE
	return Rect2(footprint.get_center() - size / 2.0, size)


## Compartment `slot` (0 to 3, reading order: column slot % 2, row slot / 2) as a rectangle inside the footprint.
static func compartment_rect(footprint: Rect2, slot: int) -> Rect2:
	var half: Vector2 = footprint.size / 2.0
	return Rect2(footprint.position + Vector2(slot % 2, slot / 2) * half, half)


## The picture rectangle `part` (pixels of the 640 px picture) lands on inside the footprint's draw_rect.
static func picture_part_rect(footprint: Rect2, part: Rect2) -> Rect2:
	var whole: Rect2 = draw_rect(footprint)
	var k: float = whole.size.x / 640.0
	return Rect2(whole.position + part.position * k, part.size * k)


## The tied pieces, one per compartment that is still tied, in slot order:
## {"slot", "color", "center", "size", "tint"}. `piece_size` is a normal piece's drawn size.
static func trapped(content: Dictionary, footprint: Rect2, piece_size: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var slots: Array = content.get("slots", []) as Array
	for i in range(mini(slots.size(), 4)):
		var color: String = String(slots[i])
		if color == "":
			continue
		var room: Rect2 = compartment_rect(footprint, i)
		out.append({"slot": i, "color": color, "center": room.get_center() + Vector2(0.0, room.size.y * LOWER_SHARE),
			"size": piece_size * PIECE_SHARE, "tint": TIED_TINT})
	return out


## True while at least one compartment still holds a tied piece.
static func any_tied(content: Dictionary) -> bool:
	for color in content.get("slots", []) as Array:
		if String(color) != "":
			return true
	return false


## A tap on any cell of a cart that still holds a piece: a shake step for the tied pieces. Presentation only (no move is
## spent, no event is made). Any other cell, or a cart that is gone: an empty Dictionary.
static func tap_step(obstacles: Dictionary, cell: Vector2i) -> Dictionary:
	var key: Variant = BoardSnapshot.content_key_at(obstacles, cell)
	if key == null:
		return {}
	var content: Dictionary = obstacles.content[key]
	if String(content.get("id", "")) != "OB05" or not any_tied(content):
		return {}
	var tied: Array[int] = []
	var slots: Array = content.get("slots", []) as Array
	for i in range(slots.size()):
		if String(slots[i]) != "":
			tied.append(i)
	return {"type": "cart_shake", "id": "OB05", "cell": key, "slots": tied, "duration": SHAKE_SECONDS, "px": SHAKE_PX, "blocks": false}


## How far a shaking piece is moved sideways `seconds` into the shake: a few quick wobbles that die away.
static func shake_offset(seconds: float, px: float, duration: float) -> float:
	var k: float = clampf(seconds / maxf(duration, 0.01), 0.0, 1.0)
	return sin(k * TAU * 4.0) * px * (1.0 - k)
