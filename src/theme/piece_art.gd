# Placeholder vector art for pieces (drawn with polygons, no image files): four colour shapes that differ in
# outline as well as colour (so colour-blind players can tell them apart), the specials and drop items.
# Specials have no colour (OQ-131): each one is a single look, a cream disc with a gold ring and its own icon.
# The Jade Orb's icon is a colourless pearl gem with rainbow glints, so it never reads as a piece colour.
# Check: F5 the greybox scene, or run tests/greybox/test_obstacle_theme.gd and tests/greybox/test_placeholder_orb.gd.
class_name PieceArt
extends RefCounted

## Okabe-Ito colour-blind-safe palette. Red = circle, Yellow = diamond, Blue = rounded square, Green = triangle.
const COLORS: Dictionary = {
	"R": Color(0.84, 0.37, 0.0),
	"Y": Color(0.94, 0.89, 0.26),
	"B": Color(0.0, 0.45, 0.70),
	"G": Color(0.0, 0.62, 0.45),
}
const NEUTRAL: Color = Color(0.93, 0.90, 0.80)
const UNKNOWN: Color = Color(0.5, 0.5, 0.5)
const OUTLINE: Color = Color(0.10, 0.10, 0.12)
const GLYPH: Color = Color(1.0, 1.0, 1.0)
# The one neutral look shared by every special (Rockets, Firecracker, Crane, Jade Orb). None of these
# are piece colours, so a special is never mistaken for a plain piece.
const SPECIAL_BASE: Color = Color(0.99, 0.96, 0.88)   # cream disc
const GOLD: Color = Color(0.86, 0.64, 0.14)           # ring and icon details
const INK: Color = Color(0.22, 0.17, 0.12)            # dark icon lines
## Jade Orb: a pale pearl body, a slightly darker shade for the lower facets, soft lilac-grey facet lines,
## and rainbow glints (gold, sky blue, lilac, pink). None of these is close to a piece colour.
## The gem is drawn smaller than the piece so it sits inside the shared cream disc and gold ring.
const ORB_SCALE: float = 0.62
const ORB_BODY: Color = Color(0.95, 0.95, 0.98)
const ORB_SHADE: Color = Color(0.85, 0.85, 0.92)
const ORB_FACET: Color = Color(0.62, 0.60, 0.72)
const ORB_GLINTS: Array[Color] = [
	Color(1.0, 0.86, 0.55),
	Color(0.55, 0.82, 1.0),
	Color(0.80, 0.62, 1.0),
	Color(1.0, 0.55, 0.72),
]


## Draws one piece around the canvas origin; `size` is the piece's width in pixels.
static func draw(canvas: CanvasItem, look: Dictionary, size: float) -> void:
	var kind: String = String(look.get("kind", ""))
	var color: String = String(look.get("color", ""))
	var h: float = size / 2.0
	if kind == "drop":
		draw_drop(canvas, String(look.get("item", "")), h)
	elif BoardModel.SPECIAL_KINDS.has(kind):
		_draw_special_base(canvas, h)   # the colour in `look` is ignored: specials have none (OQ-131)
		_draw_glyph(canvas, kind, h)
	else:
		draw_shape(canvas, color, Vector2.ZERO, h, 2.5, false)
		if color == "?":
			canvas.draw_string(ThemeDB.fallback_font, Vector2(-h, h * 0.3), "?", HORIZONTAL_ALIGNMENT_CENTER, size, int(size * 0.6), GLYPH)


## The colour shape (also used small, for the shrine's needs). `special` adds a white ring.
static func draw_shape(canvas: CanvasItem, color: String, center: Vector2, h: float, line_w: float, special: bool) -> void:
	var pts: PackedVector2Array = _moved(shape_points(color, h), center)
	var fill: Color = COLORS.get(color, UNKNOWN if color == "?" else NEUTRAL)
	canvas.draw_colored_polygon(pts, fill)
	var ring: PackedVector2Array = pts.duplicate()
	ring.append(pts[0])
	if special:
		canvas.draw_polyline(ring, GLYPH, line_w + 3.0)
	canvas.draw_polyline(ring, OUTLINE, line_w)


## The outline of a colour: R circle, Y diamond, B rounded square, G triangle, anything else a circle.
static func shape_points(color: String, h: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	match color:
		"Y":
			pts = PackedVector2Array([Vector2(0, -h), Vector2(h, 0), Vector2(0, h), Vector2(-h, 0)])
		"B":
			var a: float = h * 0.80
			var c: float = h * 0.22
			pts = PackedVector2Array([
				Vector2(-a + c, -a), Vector2(a - c, -a), Vector2(a, -a + c), Vector2(a, a - c),
				Vector2(a - c, a), Vector2(-a + c, a), Vector2(-a, a - c), Vector2(-a, -a + c),
			])
		"G":
			pts = PackedVector2Array([Vector2(0, -h * 0.92), Vector2(h * 0.98, h * 0.78), Vector2(-h * 0.98, h * 0.78)])
		_:
			for i in range(24):
				pts.append(Vector2.from_angle(TAU * i / 24.0) * h * 0.90)
	return pts


# ---------------------------------------------------------------- specials

## The neutral base under every special: a cream disc, a gold ring and a dark outline.
static func _draw_special_base(canvas: CanvasItem, h: float) -> void:
	canvas.draw_circle(Vector2.ZERO, h * 0.92, SPECIAL_BASE)
	canvas.draw_arc(Vector2.ZERO, h * 0.80, 0.0, TAU, 32, GOLD, 3.0)
	canvas.draw_arc(Vector2.ZERO, h * 0.92, 0.0, TAU, 32, OUTLINE, 2.5)


static func _draw_glyph(canvas: CanvasItem, kind: String, h: float) -> void:
	match kind:
		"rocket_row":
			_poly(canvas, _arrow(h * 0.95, false), GOLD)
		"rocket_col":
			_poly(canvas, _arrow(h * 0.95, true), GOLD)
		"firecracker":
			_draw_firecracker(canvas, h)
		"crane":
			_draw_crane(canvas, h)
		"orb":
			_draw_orb(canvas, h)


## A double-headed arrow: it points the way the Rocket flies (sideways for a row, up and down for a column).
static func _arrow(s: float, vertical: bool) -> PackedVector2Array:
	var unit: Array[Vector2] = [
		Vector2(-0.70, 0), Vector2(-0.30, -0.38), Vector2(-0.30, -0.14), Vector2(0.30, -0.14), Vector2(0.30, -0.38),
		Vector2(0.70, 0), Vector2(0.30, 0.38), Vector2(0.30, 0.14), Vector2(-0.30, 0.14), Vector2(-0.30, 0.38),
	]
	var pts: PackedVector2Array = PackedVector2Array()
	for p in unit:
		pts.append(Vector2(p.y, p.x) * s if vertical else p * s)
	return pts


static func _draw_firecracker(canvas: CanvasItem, h: float) -> void:
	var s: float = h * 0.9
	_poly(canvas, _scaled([Vector2(-0.26, -0.30), Vector2(0.26, -0.30), Vector2(0.26, 0.62), Vector2(-0.26, 0.62)], s), INK)      # tube
	_poly(canvas, _scaled([Vector2(-0.26, 0.05), Vector2(0.26, 0.05), Vector2(0.26, 0.22), Vector2(-0.26, 0.22)], s), GOLD)       # band
	var fuse: PackedVector2Array = _scaled([Vector2(0, -0.30), Vector2(0.05, -0.50), Vector2(0.22, -0.60)], s)
	canvas.draw_polyline(fuse, INK, 3.0)
	var spark: PackedVector2Array = PackedVector2Array()
	for i in range(8):
		spark.append(Vector2.from_angle(TAU * i / 8.0) * (0.24 if i % 2 == 0 else 0.10) * s + Vector2(0.28, -0.66) * s)
	_poly(canvas, spark, GOLD)


static func _draw_crane(canvas: CanvasItem, h: float) -> void:
	var s: float = h * 0.95
	_poly(canvas, _scaled([Vector2(-0.70, 0.12), Vector2(0.0, 0.52), Vector2(0.48, 0.10), Vector2(0.0, -0.06)], s), GLYPH)                  # body
	_poly(canvas, _scaled([Vector2(-0.20, -0.02), Vector2(0.18, -0.66), Vector2(0.36, 0.02)], s), GOLD)                                    # wing
	_poly(canvas, _scaled([Vector2(0.40, 0.04), Vector2(0.66, -0.48), Vector2(0.80, -0.42), Vector2(0.54, 0.14)], s), GLYPH)                 # neck and head


# ---------------------------------------------------------------- Jade Orb
# The Jade Orb has no colour, so it is drawn as a colourless pearl gem with small rainbow glints and its own
# six-sided gem cut. That way it never looks like a red, yellow, blue or green piece.

## Every colour _draw_orb uses (tests check that none is close to a piece colour).
static func orb_colors() -> Array[Color]:
	var cols: Array[Color] = [ORB_BODY, ORB_SHADE, ORB_FACET, OUTLINE, GLYPH]
	cols.append_array(ORB_GLINTS)
	return cols


## The gem-cut outline: a flat-topped hexagon (6 points, unlike any piece shape).
static func orb_points(h: float) -> PackedVector2Array:
	return _gem_ring(h * ORB_SCALE * 0.95)


## Six corners of a hexagon with flat top and bottom, `r` from the centre.
static func _gem_ring(r: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in range(6):
		pts.append(Vector2.from_angle(TAU * i / 6.0) * r)
	return pts


static func _draw_orb(canvas: CanvasItem, h: float) -> void:
	var outer: PackedVector2Array = orb_points(h)
	var table: PackedVector2Array = _gem_ring(h * ORB_SCALE * 0.48)    # the flat top face in the middle
	# Pearl body, with the lower three facets a touch darker so it looks cut.
	canvas.draw_colored_polygon(outer, ORB_BODY)
	for i in range(3):
		var j: int = (i + 1) % 6
		canvas.draw_colored_polygon(PackedVector2Array([outer[i], outer[j], table[j], table[i]]), ORB_SHADE)
	# Facet lines: the table, plus a line from each table corner to the outer corner.
	var table_ring: PackedVector2Array = table.duplicate()
	table_ring.append(table[0])
	canvas.draw_polyline(table_ring, ORB_FACET, 2.0)
	for i in range(6):
		canvas.draw_line(table[i], outer[i], ORB_FACET, 2.0)
	# Clear dark outline so it reads at small sizes.
	var ring: PackedVector2Array = outer.duplicate()
	ring.append(outer[0])
	canvas.draw_polyline(ring, OUTLINE, 3.0)
	# Small rainbow glints around the gem.
	var spots: Array[Vector2] = [Vector2(0.42, -0.30), Vector2(0.20, 0.52), Vector2(-0.48, 0.26), Vector2(0.62, 0.18)]
	for i in range(ORB_GLINTS.size()):
		_draw_star(canvas, spots[i % spots.size()] * h * ORB_SCALE, h * ORB_SCALE * 0.15, ORB_GLINTS[i])
	# White sparkle on the top-left, outlined so it shows on the pale body.
	_draw_star(canvas, Vector2(-0.30, -0.36) * h * ORB_SCALE, h * ORB_SCALE * 0.30, GLYPH)


## A small four-pointed star, outlined in the facet colour.
static func _draw_star(canvas: CanvasItem, center: Vector2, r: float, fill: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in range(8):
		pts.append(center + Vector2.from_angle(TAU * i / 8.0 - PI / 2.0) * (r if i % 2 == 0 else r * 0.30))
	canvas.draw_colored_polygon(pts, fill)
	var ring: PackedVector2Array = pts.duplicate()
	ring.append(pts[0])
	canvas.draw_polyline(ring, ORB_FACET, 1.0)


# ---------------------------------------------------------------- drop items

## A drop item (acorn, or the Rat fragment) around the canvas origin; `h` is half its width.
static func draw_drop(canvas: CanvasItem, item: String, h: float) -> void:
	if item == "fragment":
		# A faceted purple shard: a piece of the Rat.
		_poly(canvas, _scaled([Vector2(0, -0.95), Vector2(0.75, -0.25), Vector2(0.45, 0.85), Vector2(-0.45, 0.85), Vector2(-0.75, -0.25)], h), Color(0.62, 0.35, 0.80))
		canvas.draw_polyline(_scaled([Vector2(-0.75, -0.25), Vector2(0.75, -0.25)], h), GLYPH, 2.0)
		canvas.draw_polyline(_scaled([Vector2(0, -0.95), Vector2(-0.2, -0.25), Vector2(-0.45, 0.85)], h), GLYPH, 2.0)
		return
	# Any other drop item: a brown acorn with a down arrow.
	canvas.draw_circle(Vector2(0, h * 0.15), h * 0.72, Color(0.70, 0.45, 0.22))
	canvas.draw_arc(Vector2(0, h * 0.15), h * 0.72, 0.0, TAU, 28, OUTLINE, 2.5)
	_poly(canvas, _scaled([Vector2(-0.8, -0.18), Vector2(0, -0.78), Vector2(0.8, -0.18)], h), Color(0.45, 0.28, 0.14))
	_poly(canvas, _scaled([Vector2(-0.22, 0.0), Vector2(0.22, 0.0), Vector2(0.22, 0.30), Vector2(0.4, 0.30), Vector2(0, 0.72), Vector2(-0.4, 0.30), Vector2(-0.22, 0.30)], h), GLYPH)


## Fills a polygon and outlines it dark (the outline is what keeps white symbols readable on yellow).
static func _poly(canvas: CanvasItem, pts: PackedVector2Array, fill: Color) -> void:
	canvas.draw_colored_polygon(pts, fill)
	var ring: PackedVector2Array = pts.duplicate()
	ring.append(pts[0])
	canvas.draw_polyline(ring, OUTLINE, 2.0)


static func _scaled(unit: Array[Vector2], s: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for p in unit:
		pts.append(p * s)
	return pts


static func _moved(pts: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for p in pts:
		out.append(p + by)
	return out


# ---------------------------------------------------------------- Crane pictures (IR-136, IR-143, IR-151)
# A flying Crane cycles the real pictures crane_fly_a (wings up), _b (level), _c (down), _b. crane_fly_hit (wings flung wide) shows
# during the hop when a blast hits a Crane. All are 256 x 256 with the beak at the same point, so swapping them does not jump.

const CRANE_CLOSED_ART: String = "res://assets/board/special_crane.png"
const FLY_FRAMES: Array[String] = ["a", "b", "c", "b"]


static var _crane_cache: Dictionary = {}   # IR-165: each wing picture is loaded once, never again on a frame


## Loads every Crane picture now (called by FxPool.prepare), so nothing loads while a move plays.
static func warm_up() -> void:
	for key in ["a", "b", "c", "hit"]:
		_fly_file(key)
	_closed()


static func _closed() -> Texture2D:
	if not _crane_cache.has("closed"):
		FxPool.note_load()
		_crane_cache["closed"] = load(CRANE_CLOSED_ART) as Texture2D
	return _crane_cache["closed"]


static func _fly_file(key: String) -> Texture2D:
	if _crane_cache.has(key):
		return _crane_cache[key]
	FxPool.note_load()
	var path: String = "res://assets/board/crane_fly_%s.png" % key
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	else:
		tex = _closed()   # plain fallback if a picture is missing
	_crane_cache[key] = tex
	return tex


## "crane_closed" = the Crane sitting on the board; any other name = wings level (crane_fly_b).
static func wing_texture(name: String) -> Texture2D:
	if name == "crane_closed":
		return _closed()
	return _fly_file("b")


## The picture of a flying Crane `frame` steps into its flap: a, b, c, b, then round again.
static func fly_texture(frame: int) -> Texture2D:
	return _fly_file(FLY_FRAMES[posmod(frame, FLY_FRAMES.size())])


## The wings-flung-wide picture for the hop when a blast hits a Crane.
static func hit_texture() -> Texture2D:
	return _fly_file("hit")


## Where to draw a Crane picture in a cell of `cell_size` px (top-left of the cell at 0,0): the whole picture scaled to the cell, centred.
static func fit_rect(_tex: Texture2D, cell_size: float) -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(cell_size, cell_size))
