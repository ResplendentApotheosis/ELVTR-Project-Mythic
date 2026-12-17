# The one place the screen asks "what does this look like?": pieces, floor, obstacles, the Hoof Tap icon and the
# background colour. Pieces and specials use the owner's final art; everything else is placeholder vector art
# (PieceArt, ObstacleArt). To add art, put a key -> image entry in TEXTURES; anything without art keeps its placeholder.
# Check: F5 the greybox scene; tests/greybox/test_obstacle_theme.gd and test_theme_art_slots.gd check the lookups.
class_name ObstacleTheme
extends RefCounted

const BACKGROUND: Color = Color(0.06, 0.16, 0.20)   # deep indigo-teal dusk forest, darker than the floor squares

## Breathing room: final piece art is drawn at 86% of its square, so neighbouring pieces don't touch.
## Placeholder pieces and obstacle/floor art are not scaled.
const ART_SCALE: float = 0.86

## Final art goes here: key -> "res://..." image path. Anything not listed keeps its placeholder.
## Today: board pieces and specials use the owner's art (made in Scenario with GPT Image 2.5, "Sunburst" style;
## source files in art/source/board/, logged in ASSET_LOG.md). Obstacles, floor and drop items still use placeholders.
## Key names:
##   Pieces: "R", "Y", "B", "G" = a plain piece of that colour. Specials have no colour (OQ-131): one image each,
##   "rocket_row", "rocket_col" (optional: without it the row image is turned sideways), "firecracker", "crane",
##   "orb" = Jade Orb. "drop" = any drop item; "drop_<item>" (e.g. "drop_fragment") wins.
##   Obstacles: the OB id ("OB02"). Add "_<hp>" for one hit-point level ("OB02_3" = bramble with 3 layers left);
##   the plain id is used when that level has no image. Pillar (OB06) is built from blocks: "OB06_cap" (top),
##   "OB06_mid" (middle), "OB06_base" (bottom); a sideways pillar shows them turned on their side.
##   Floor: "floor_light" and "floor_dark" make a checkerboard; "floor" is used for any square without its own.
const TEXTURES: Dictionary = {
	"R": "res://assets/board/piece_r.png",
	"Y": "res://assets/board/piece_y.png",
	"B": "res://assets/board/piece_b.png",
	"G": "res://assets/board/piece_g.png",
	"crane": "res://assets/board/special_crane.png",
	"firecracker": "res://assets/board/special_firecracker.png",
	"rocket_row": "res://assets/board/special_rocket_row.png",
	"rocket_col": "res://assets/board/special_rocket_col.png",
	"orb": "res://assets/board/special_orb.png",
}

const HOOF_SVG: String = '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">' \
	+ '<path d="M9 40 C6 27 11 12 22 7 C25 16 25 28 24 40 Z" fill="#f4e9d0" stroke="#3b2a1a" stroke-width="3" stroke-linejoin="round"/>' \
	+ '<path d="M27 40 C26 28 26 16 29 7 C40 12 45 27 42 40 Z" fill="#f4e9d0" stroke="#3b2a1a" stroke-width="3" stroke-linejoin="round"/></svg>'

## The table actually used: a copy of TEXTURES that tests (or a later art loader) may replace.
## A value is a "res://" path String or an already-made Texture2D.
static var textures: Dictionary = TEXTURES.duplicate()

static var _hoof_icon: Texture2D = null
static var _loaded: Dictionary = {}   # path -> Texture2D, so each image file is loaded once


## The colour of a plain piece ("R", "Y", "B", "G"); grey for anything else.
static func piece_color(color: String) -> Color:
	return PieceArt.COLORS.get(color, PieceArt.UNKNOWN)


# ---------------------------------------------------------------- lookups (no drawing)

## True when `key` has a usable image in the table.
static func has_art(key: String) -> bool:
	return _texture(key) != null


## The best key for an obstacle at this hp: "<base>_<hp>", else "<base>", else "" (no art: use the placeholder).
static func art_key(base: String, hp: int) -> String:
	var with_hp: String = "%s_%d" % [base, hp]
	if has_art(with_hp):
		return with_hp
	if has_art(base):
		return base
	return ""


## The images that make up one piece, bottom first: [{"key", "rotate"}]. Empty = draw the placeholder piece.
static func piece_plan(look: Dictionary) -> Array[Dictionary]:
	var plan: Array[Dictionary] = []
	var kind: String = String(look.get("kind", ""))
	var color: String = String(look.get("color", ""))
	match kind:
		"plain":
			if has_art(color):
				plan.append({"key": color, "rotate": false})
		"rocket_row", "rocket_col", "firecracker", "crane":
			var badge: String = kind
			var turn: bool = false
			if kind == "rocket_col" and not has_art("rocket_col"):
				badge = "rocket_row"
				turn = true
			# Specials have no colour (OQ-131): one image per special; any colour in `look` is ignored.
			if has_art(badge):
				plan.append({"key": badge, "rotate": turn})
		"orb":
			if has_art("orb"):
				plan.append({"key": "orb", "rotate": false})
		"drop":
			var item_key: String = "drop_%s" % String(look.get("item", ""))
			if has_art(item_key):
				plan.append({"key": item_key, "rotate": false})
			elif has_art("drop"):
				plan.append({"key": "drop", "rotate": false})
	return plan


## A pillar cut into max(hp, 1) equal blocks along its long side: [{"key", "rect", "rotate"}], first block first
## (top for a tall pillar, left for a wide one, whose blocks are turned). Keys: cap, mids, base (one block = cap).
## Empty when any needed image is missing, so the whole pillar stays a placeholder.
static func pillar_plan(rect: Rect2, hp: int) -> Array[Dictionary]:
	var plan: Array[Dictionary] = []
	var n: int = maxi(hp, 1)
	var tall: bool = rect.size.y >= rect.size.x
	for i in range(n):
		var key: String = "OB06_mid"
		if i == 0:
			key = "OB06_cap"
		elif i == n - 1:
			key = "OB06_base"
		if not has_art(key):
			plan.clear()
			return plan
		var block: Rect2
		if tall:
			var h: float = rect.size.y / n
			block = Rect2(rect.position.x, rect.position.y + h * i, rect.size.x, h)
		else:
			var w: float = rect.size.x / n
			block = Rect2(rect.position.x + w * i, rect.position.y, w, rect.size.y)
		plan.append({"key": key, "rect": block, "rotate": not tall})
	return plan


## The floor image for square (x, y): "floor_light" / "floor_dark" in a checkerboard, else "floor", else "".
static func floor_key(x: int, y: int) -> String:
	var checker: String = "floor_light" if (x + y) % 2 == 0 else "floor_dark"
	if has_art(checker):
		return checker
	if has_art("floor"):
		return "floor"
	return ""


# ---------------------------------------------------------------- drawing

## The square that final piece art fills: side size * ART_SCALE, centred on the origin.
static func art_rect(size: float) -> Rect2:
	var side: float = size * ART_SCALE
	return Rect2(-side / 2.0, -side / 2.0, side, side)


## Draws one piece around the canvas origin. `look` is a BoardSnapshot look: {"kind", "color", "item"}.
## Final art is drawn a little smaller (art_rect); placeholder pieces keep their full size.
## `facing` (from RocketFacing) turns a Rocket's image: the row image points right and the column image points up,
## so "left" and "down" turn it half a circle. Other kinds ignore it.
static func draw_piece(canvas: CanvasItem, look: Dictionary, size: float, facing: String = "") -> void:
	var plan: Array[Dictionary] = piece_plan(look)
	if plan.is_empty():
		PieceArt.draw(canvas, look, size)
		return
	var square: Rect2 = art_rect(size)
	var extra: float = PI if facing == "left" or facing == "down" else 0.0
	for layer in plan:
		_draw_art(canvas, String(layer["key"]), square, bool(layer["rotate"]), extra)


static func draw_floor(canvas: CanvasItem, rect: Rect2, x: int, y: int) -> void:
	var key: String = floor_key(x, y)
	if key == "":
		ObstacleArt.draw_floor(canvas, rect, x, y)
	else:
		_draw_art(canvas, key, rect, false)


static func draw_underlay(canvas: CanvasItem, rect: Rect2, id: String, hp: int) -> void:
	var key: String = art_key(id, hp)
	if key == "":
		ObstacleArt.draw_underlay(canvas, rect, id, hp)
	else:
		_draw_art(canvas, key, rect, false)


static func draw_content(canvas: CanvasItem, rect: Rect2, content: Dictionary, font: Font) -> void:
	var id: String = String(content.get("id", ""))
	var hp: int = int(content.get("hp", 1))
	if id == "OB06":
		var plan: Array[Dictionary] = pillar_plan(rect, hp)
		if plan.is_empty():
			ObstacleArt.draw_content(canvas, rect, content, font)
			return
		for block in plan:
			_draw_art(canvas, String(block["key"]), block["rect"] as Rect2, bool(block["rotate"]))
	else:
		var key: String = art_key(id, hp)
		if key == "":
			ObstacleArt.draw_content(canvas, rect, content, font)   # placeholder draws its own marks
			return
		_draw_art(canvas, key, rect, false)
		if id == "OB05":
			ObstacleArt.draw_shrine_needs(canvas, rect, content, hp, font)
	if bool(content.get("fragment", false)):
		ObstacleArt.draw_fragment_marker(canvas, rect)


static func draw_overlay(canvas: CanvasItem, rect: Rect2, id: String, hp: int, font: Font) -> void:
	var key: String = art_key(id, hp)
	if key == "":
		ObstacleArt.draw_overlay(canvas, rect, id, hp, font)
	else:
		_draw_art(canvas, key, rect, false)


## The Hoof Tap button's picture: a hoof print, rasterised once from HOOF_SVG. Null if the engine can't do it.
static func hoof_icon() -> Texture2D:
	if _hoof_icon == null:
		var image: Image = Image.new()
		if image.load_svg_from_string(HOOF_SVG, 0.75) == OK:
			_hoof_icon = ImageTexture.create_from_image(image)
	return _hoof_icon


# ---------------------------------------------------------------- helpers

## The image for `key`, or null when the table has none (or its path doesn't load).
static func _texture(key: String) -> Texture2D:
	if key == "" or not textures.has(key):
		return null
	var value: Variant = textures[key]
	if value is Texture2D:
		return value as Texture2D
	var path: String = String(value)
	if _loaded.has(path):
		return _loaded[path] as Texture2D
	if path == "" or not ResourceLoader.exists(path):
		return null
	var texture: Texture2D = load(path) as Texture2D
	if texture != null:
		_loaded[path] = texture
	return texture


## Draws the image for `key` filling `rect`. With `turned`, the image is turned 90 degrees about the rect's centre
## (so a tall picture lies on its side across a wide rect).
static func _draw_art(canvas: CanvasItem, key: String, rect: Rect2, turned: bool, extra_angle: float = 0.0) -> void:
	var texture: Texture2D = _texture(key)
	if texture == null:
		return
	if not turned:
		if extra_angle == 0.0:
			canvas.draw_texture_rect(texture, rect, false)
		else:
			canvas.draw_set_transform(rect.get_center(), extra_angle)
			canvas.draw_texture_rect(texture, Rect2(-rect.size / 2.0, rect.size), false)
			canvas.draw_set_transform(Vector2.ZERO)
		return
	canvas.draw_set_transform(rect.get_center(), -PI / 2.0 + extra_angle)
	canvas.draw_texture_rect(texture, Rect2(-rect.size.y / 2.0, -rect.size.x / 2.0, rect.size.y, rect.size.x), false)
	canvas.draw_set_transform(Vector2.ZERO)
