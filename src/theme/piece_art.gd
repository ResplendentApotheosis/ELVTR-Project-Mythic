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


# ---------------------------------------------------------------- Crane wings (IR-143, OQ-238)
# A flying Crane alternates two pictures. "crane_closed" is the art file's Crane (wings folded up); the art has no second picture yet,
# so "crane_open" (wings spread wide) is drawn here by code in the same cream-and-brown paper look. Replace it when the art arrives.

const CRANE_FILL: Color = Color(0.99, 0.94, 0.80)
const CRANE_SHADE: Color = Color(0.93, 0.83, 0.62)
const CRANE_LINE: Color = Color(0.62, 0.36, 0.14)
const CRANE_CLOSED_ART: String = "res://assets/board/special_crane.png"

static var _wing_pictures: Dictionary = {}


## The Crane picture for "crane_closed" or "crane_open" (made once, then kept).
static func wing_texture(name: String) -> Texture2D:
	var key: String = "crane_open" if name == "crane_open" else "crane_closed"
	if _wing_pictures.has(key):
		return _wing_pictures[key] as Texture2D
	var tex: Texture2D = null
	if key == "crane_closed" and ResourceLoader.exists(CRANE_CLOSED_ART):
		tex = load(CRANE_CLOSED_ART) as Texture2D
	if tex == null:
		tex = ImageTexture.create_from_image(_crane_image(key == "crane_open"))
	_wing_pictures[key] = tex
	return tex


## A 256 x 256 paper Crane drawn from flat facets (wings spread when `open`, folded up when not). Drawn at double size and shrunk, so the edges are smooth.
static func _crane_image(open: bool) -> Image:
	var img: Image = Image.create(512, 512, false, Image.FORMAT_RGBA8)
	img.fill(Color(CRANE_LINE.r, CRANE_LINE.g, CRANE_LINE.b, 0.0))
	var facets: Array = []   # [points, shaded]
	if open:
		facets = [
			[[Vector2(128, 126), Vector2(6, 60), Vector2(52, 112)], false], [[Vector2(128, 126), Vector2(52, 112), Vector2(116, 154)], true],
			[[Vector2(128, 126), Vector2(250, 60), Vector2(204, 112)], false], [[Vector2(128, 126), Vector2(204, 112), Vector2(140, 154)], true],
			[[Vector2(100, 150), Vector2(48, 198), Vector2(112, 176)], true],
			[[Vector2(100, 150), Vector2(128, 118), Vector2(156, 150)], false], [[Vector2(100, 150), Vector2(156, 150), Vector2(128, 198)], true],
			[[Vector2(150, 138), Vector2(196, 88), Vector2(212, 98), Vector2(164, 160)], false], [[Vector2(196, 88), Vector2(240, 108), Vector2(212, 98)], true],
		]
	else:
		facets = [
			[[Vector2(100, 150), Vector2(128, 118), Vector2(156, 150)], false], [[Vector2(100, 150), Vector2(156, 150), Vector2(128, 198)], true],
			[[Vector2(112, 140), Vector2(92, 40), Vector2(150, 126)], false], [[Vector2(120, 132), Vector2(150, 126), Vector2(160, 52)], true],
			[[Vector2(100, 150), Vector2(48, 198), Vector2(112, 176)], true],
			[[Vector2(150, 138), Vector2(196, 88), Vector2(212, 98), Vector2(164, 160)], false], [[Vector2(196, 88), Vector2(240, 108), Vector2(212, 98)], true],
		]
	for facet in facets:
		var pts: PackedVector2Array = PackedVector2Array()
		for p in (facet[0] as Array):
			pts.append((p as Vector2) * 2.0)
		for ring in Geometry2D.offset_polygon(pts, 3.0):
			_fill_polygon(img, ring, CRANE_LINE)
		_fill_polygon(img, pts, CRANE_SHADE if bool(facet[1]) else CRANE_FILL)
	img.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	return img


## Fills a polygon on `img` with straight scan lines (even-odd).
static func _fill_polygon(img: Image, pts: PackedVector2Array, color: Color) -> void:
	var low: float = 1.0e9
	var high: float = -1.0e9
	for p in pts:
		low = minf(low, p.y)
		high = maxf(high, p.y)
	for y in range(maxi(int(floor(low)), 0), mini(int(ceil(high)), img.get_height() - 1) + 1):
		var xs: Array[float] = []
		var cy: float = float(y) + 0.5
		for i in range(pts.size()):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % pts.size()]
			if (a.y <= cy and b.y > cy) or (b.y <= cy and a.y > cy):
				xs.append(a.x + (cy - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort()
		for k in range(0, xs.size() - 1, 2):
			for x in range(maxi(int(round(xs[k])), 0), mini(int(round(xs[k + 1])), img.get_width())):
				img.set_pixel(x, y, color)


const FLY_FRAMES: Array[String] = ["a", "b", "c", "b"]


## The picture of a flying Crane `frame` steps into its flap. With the art files assets/board/crane_fly_a/b/c.png it cycles a, b, c, b;
## without them it alternates the folded picture and the code-drawn open one.
static func fly_texture(frame: int) -> Texture2D:
	var key: String = FLY_FRAMES[posmod(frame, FLY_FRAMES.size())]
	var path: String = "res://assets/board/crane_fly_%s.png" % key
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path) as Texture2D
		if tex != null:
			return tex
	return wing_texture("crane_open" if posmod(frame, 2) == 0 else "crane_closed")
