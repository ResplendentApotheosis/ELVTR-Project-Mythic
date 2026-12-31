# The one place the screen asks "what does this look like?": pieces, floor, obstacles, drop items, the Hoof Tap icon
# and the background colour. Pieces, specials, obstacles (bramble, moss, dew, shrine, pillar, cocoon, lantern, goo,
# hatchling, frozen idol) and the soul fragment use final art; the floor and anything without an image keep the
# placeholder vector art (PieceArt, ObstacleArt). Check: F5 the greybox scene; run tests/greybox/test_board_art_keys.gd.
class_name ObstacleTheme
extends RefCounted

const WaterGourd: GDScript = preload("res://src/obstacles/ob17_water_gourd.gd")

const BACKGROUND: Color = Color(0.06, 0.16, 0.20)   # deep indigo-teal dusk forest, darker than the floor squares
## Owner decision, 20 Dec 2026 and IR-114 (21 Dec): every level screen is light beige behind the board, with the world's
## DECAYED picture over it at 30% (BackgroundChoice picks the picture; the restored one only once the world is won).
const LEVEL_BACKGROUND: Color = Color8(236, 224, 200)
const LEVEL_BG_PICTURE_STRENGTH: float = BackgroundChoice.STRENGTH   # 0.30
## Water gourd (OB17): when a special opens it, the open picture shows at the cell and fades out over this
## many seconds (owner decision 20 Dec 2026; looks only, the board view plays it).
const GOURD_OPEN_FADE: float = 0.3
const GOURD_SEALED_KEY: String = "OB17_sealed"
const GOURD_OPEN_KEY: String = "OB17_open"

## Breathing room: final piece art is drawn at 86% of its square, so neighbouring pieces don't touch.
## Placeholder pieces and obstacle/floor art are not scaled.
const ART_SCALE: float = 0.86

## Final art goes here: key -> "res://..." image path. Anything not listed keeps its placeholder.
## Today: board pieces and specials use the owner's art (made in Scenario with GPT Image 2.5, "Sunburst" style;
## source files in art/source/board/, logged in ASSET_LOG.md). Obstacles, the hatchling and the soul fragment use art
## from assets/board/ (handoffs/crew-task-board-art-keys.md); the floor still uses placeholders.
## Key names:
##   Pieces: "R", "Y", "B", "G" = a plain piece of that colour. Specials have no colour (OQ-131): one image each,
##   "rocket_row", "rocket_col" (optional: without it the row image is turned sideways), "firecracker", "crane",
##   "orb" = Jade Orb. "drop" = any drop item; "drop_<item>" (e.g. "drop_fragment") wins.
##   Obstacles: the OB id ("OB02"). Add "_<hp>" for one hit-point level ("OB02_3" = bramble with 3 layers left);
##   the plain id is used when that level has no image. Pillar (OB06) is built from blocks: "OB06_cap" (top),
##   "OB06_mid" (middle), "OB06_base" (bottom); a sideways pillar shows them turned on their side.
##   Paper-screen lantern (OB08) is named by colour and look: "OB08_<r|b|g|y>_<closed|open|lit>" (lantern_key). Pillar blocks add a stage: "OB06_cap_cracked", "OB06_mid_crumbling" ...
##   Drop items: "OB11" = the hatchling; "FRAGMENT" = the soul fragment, as a drop item and inside a cocoon alike.
##   Floor: "floor_light" and "floor_dark" make a checkerboard; "floor" is used for any square without its own.
const TEXTURES: Dictionary = {
	# pieces and specials
	"R": "res://assets/board/piece_r.png",
	"Y": "res://assets/board/piece_y.png",
	"B": "res://assets/board/piece_b.png",
	"G": "res://assets/board/piece_g.png",
	"crane": "res://assets/board/special_crane.png",
	"firecracker": "res://assets/board/special_firecracker.png",
	"rocket_row": "res://assets/board/special_rocket_row.png",
	"rocket_col": "res://assets/board/special_rocket_col.png",
	"orb": "res://assets/board/special_orb.png",
	# bramble (content) and moss (overlay), by layers left
	"OB02_3": "res://assets/board/obstacle_ob02_3.png",
	"OB02_2": "res://assets/board/obstacle_ob02_2.png",
	"OB02_1": "res://assets/board/obstacle_ob02_1.png",
	"OB03_3": "res://assets/board/overlay_ob03_3.png",
	"OB03_2": "res://assets/board/overlay_ob03_2.png",
	"OB03_1": "res://assets/board/overlay_ob03_1.png",
	# pillar blocks and lantern shrine
	"OB06_cap": "res://assets/board/obstacle_ob06_cap.png",
	"OB06_mid": "res://assets/board/obstacle_ob06_mid.png",
	"OB06_base": "res://assets/board/obstacle_ob06_base.png",
	"OB06_cap_cracked": "res://assets/board/obstacle_ob06_cap_cracked.png",
	"OB06_mid_cracked": "res://assets/board/obstacle_ob06_mid_cracked.png",
	"OB06_base_cracked": "res://assets/board/obstacle_ob06_base_cracked.png",
	"OB06_cap_crumbling": "res://assets/board/obstacle_ob06_cap_crumbling.png",
	"OB06_mid_crumbling": "res://assets/board/obstacle_ob06_mid_crumbling.png",
	"OB06_base_crumbling": "res://assets/board/obstacle_ob06_base_crumbling.png",
	"OB05": "res://assets/board/obstacle_ob05.png",   # the old shrine picture: a cart no longer draws it (kept for the file list)
	# harvest cart (IR-214): 640 px pictures whose middle 512 px is the 2 x 2 footprint (see CartView.draw_rect)
	"CART_tied": "res://assets/board/obstacle_cart_body_tied.png",
	"CART_open": "res://assets/board/obstacle_cart_body_open.png",
	# mummified creature / cocoon, by layers left
	"OB07_3": "res://assets/board/obstacle_ob07_3.png",
	"OB07_2": "res://assets/board/obstacle_ob07_2.png",
	"OB07_1": "res://assets/board/obstacle_ob07_1.png",
	# underlays: dew and goo
	"OB04": "res://assets/board/underlay_ob04.png",
	"OB10": "res://assets/board/underlay_ob10.png",
	# paper-screen lantern: colour and look (see lantern_key)
	"OB08_r_closed": "res://assets/board/obstacle_ob08_r_closed.png",
	"OB08_r_open": "res://assets/board/obstacle_ob08_r_open.png",
	"OB08_r_lit": "res://assets/board/obstacle_ob08_r_lit.png",
	"OB08_b_closed": "res://assets/board/obstacle_ob08_b_closed.png",
	"OB08_b_open": "res://assets/board/obstacle_ob08_b_open.png",
	"OB08_b_lit": "res://assets/board/obstacle_ob08_b_lit.png",
	"OB08_g_closed": "res://assets/board/obstacle_ob08_g_closed.png",
	"OB08_g_open": "res://assets/board/obstacle_ob08_g_open.png",
	"OB08_g_lit": "res://assets/board/obstacle_ob08_g_lit.png",
	"OB08_y_closed": "res://assets/board/obstacle_ob08_y_closed.png",
	"OB08_y_open": "res://assets/board/obstacle_ob08_y_open.png",
	"OB08_y_lit": "res://assets/board/obstacle_ob08_y_lit.png",
	# hatchling (drop item), frozen idol by hits left, soul fragment
	"OB11": "res://assets/board/obstacle_ob11.png",
	"OB12_2": "res://assets/board/obstacle_ob12_2.png",
	"OB12_1": "res://assets/board/obstacle_ob12_1.png",
	"FRAGMENT": "res://assets/board/item_soul_fragment.png",
	# water gourd: sealed (on the board) and open (the short fade when a special opens it). Not in the repo
	# yet: until they arrive has_art is false and the placeholder bulbs stay.
	"OB17_sealed": "res://assets/board/obstacle_ob17_sealed.png",
	"OB17_open": "res://assets/board/obstacle_ob17_open.png",
}

## Moss wash: a see-through rounded square drawn under the moss frame, so the piece below looks locked (section 2).
const MOSS_WASH: Color = Color(0.69, 0.67, 0.80)
const MOSS_WASH_INSET: float = 0.12   # share of the cell left clear at each edge (the frame covers it)

## Soul fragment glow: a soft pink-white halo drawn in code behind the fragment image, pulsing slowly.
const FRAGMENT_GLOW: Color = Color(1.0, 0.86, 0.95)
const FRAGMENT_PULSE_SECONDS: float = 2.0   # one slow breath in, one out (provisional look, not a rule)
const FRAGMENT_BADGE: float = 0.5           # a fragment in a cocoon: badge size as a share of the cell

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

## The loaded picture for `key`, or null (the lantern float draws it).
static func texture_for(key: String) -> Texture2D:
	return _texture(key)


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


## How see-through the moss wash is, by moss layers left: 3 -> 0.62, 2 -> 0.42, 1 -> 0.22, anything else 0.
static func moss_wash_alpha(hp: int) -> float:
	match hp:
		3:
			return 0.62
		2:
			return 0.42
		1:
			return 0.22
	return 0.0


## The paper-screen lantern's image key by colour letter and stage (IR-275): "OB08_<r|b|g|y>_<closed|open|lit>". A colour that is not
## R, B, G or Y (either case) or a stage that is not one of the three gives "" (the placeholder).
static func lantern_key(colour: String, stage: String) -> String:
	var letter: String = colour.to_lower()
	if colour.length() != 1 or not ["r", "b", "g", "y"].has(letter) or not ["closed", "open", "lit"].has(stage):
		return ""
	return "OB08_%s_%s" % [letter, stage]


## Which lantern picture shows (IR-270). `h` = hits still needed (screen hp + 1 while the lantern stands):
## "closed" (3 or more), "open" (2), "lit" (1), "" (0: the lantern has floated away).
static func lantern_stage(h: int) -> String:
	if h <= 0:
		return ""
	if h == 1:
		return "lit"
	if h == 2:
		return "open"
	return "closed"


## The picture key for a colour letter and the hits still needed, e.g. ("r", 2) -> "OB08_r_open".
static func lantern_key_for_hits(colour: String, h: int) -> String:
	return lantern_key(colour, lantern_stage(h))


## The one picture a lantern draws, as [{key, alpha}] (empty for an unknown colour). `h` = hits still needed.
static func lantern_picture(colour: String, h: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var key: String = lantern_key_for_hits(colour, h)
	if key != "":
		out.append({"key": key, "alpha": 1.0})
	return out


## IR-318: the lantern art is drawn this many times the cell side (about 24 percent bigger).
## Each of the four neighbours is overlapped by (scale - 1) / 2 of a cell, so 0.12 at 48, 64 and 96 px.
const LANTERN_SPRITE_SCALE: float = 1.116


static func lantern_sprite_scale() -> float:
	return LANTERN_SPRITE_SCALE


## The box the lantern picture is drawn in for a lantern on `cell`: centred on the cell, the same for every colour and stage.
static func lantern_rect(cell: Rect2) -> Rect2:
	var size: Vector2 = cell.size * LANTERN_SPRITE_SCALE
	return Rect2(cell.get_center() - size / 2.0, size)


## The pillar's damage stage (IR-200): "fresh" while hp is what it started with, "crumbling" when 1 hp is left, else "cracked".
static func pillar_stage(hp: int, hp_start: int) -> String:
	if hp >= hp_start:
		return "fresh"
	if hp <= 1:
		return "crumbling"
	return "cracked"


## The picture keys draw_content draws for one content entry (a BoardSnapshot content entry: id, hp, hp_start, color), so tests
## see what the view draws. Pillar: the blocks' keys; lantern: exactly one key; anything else: its art key, or [] when it has none.
static func content_keys(content: Dictionary, rect: Rect2) -> Array[String]:
	var out: Array[String] = []
	var id: String = String(content.get("id", ""))
	var hp: int = int(content.get("hp", 1))
	if id == "OB06":
		for block in pillar_plan(rect, hp, int(content.get("hp_start", hp))):
			out.append(String(block["key"]))
	elif id == "OB08":
		for layer in lantern_picture(String(content.get("color", "")), hp + 1):
			if has_art(String(layer.key)):
				out.append(String(layer.key))
	elif id == "OB05":
		out.append("CART_tied" if CartView.any_tied(content) else "CART_open")   # IR-214: never the old shrine picture
	else:
		var key: String = art_key(id, hp)
		if key != "":
			out.append(key)
	return out


## IR-214 / OQ-297: a cart has no needs row of piece pictures and counts (and nothing else has one any more).
static func draws_needs_row(_id: String) -> bool:
	return false


## The soul fragment's image key, used for a fragment drop item and a fragment inside a cocoon.
static func fragment_key() -> String:
	return "FRAGMENT"


## The fragment glow's pulse, 0..1, at `seconds` since the view started. Looks only; the board view calls it.
static func fragment_pulse(seconds: float) -> float:
	return 0.5 + 0.5 * sin(seconds * TAU / FRAGMENT_PULSE_SECONDS)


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
			var item: String = String(look.get("item", ""))
			var item_key: String = "drop_%s" % item
			if item == "fragment" and has_art(fragment_key()):
				plan.append({"key": fragment_key(), "rotate": false})
			elif has_art(item_key):
				plan.append({"key": item_key, "rotate": false})
			elif item == "OB11" and has_art("OB11"):   # the hatchling image
				plan.append({"key": "OB11", "rotate": false})
			elif has_art("drop"):
				plan.append({"key": "drop", "rotate": false})
	return plan


## A pillar cut into max(hp, 1) equal blocks along its long side: [{"key", "rect", "rotate"}], first block first
## (top for a tall pillar, left for a wide one, whose blocks are turned). Keys: cap, mids, base (one block = cap).
## Empty when any needed image is missing, so the whole pillar stays a placeholder.
## `hp_start` (-1 = same as hp) picks the damage stage (IR-200); every block uses the same stage.
static func pillar_plan(rect: Rect2, hp: int, hp_start: int = -1) -> Array[Dictionary]:
	var plan: Array[Dictionary] = []
	var n: int = maxi(hp, 1)
	var tall: bool = rect.size.y >= rect.size.x
	var stage: String = pillar_stage(hp, hp if hp_start < 0 else hp_start)
	var suffix: String = "" if stage == "fresh" else "_" + stage
	for i in range(n):
		var key: String = "OB06_mid"
		if i == 0:
			key = "OB06_cap"
		elif i == n - 1:
			key = "OB06_base"
		key += suffix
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
## Drop-item images (hatchling, fragment) already leave a margin in the picture, so they fill the whole square.
## `pulse` (0..1, from fragment_pulse) sizes the glow behind a fragment.
static func draw_piece(canvas: CanvasItem, look: Dictionary, size: float, facing: String = "", pulse: float = 0.5) -> void:
	var plan: Array[Dictionary] = piece_plan(look)
	if plan.is_empty():
		PieceArt.draw(canvas, look, size)
		return
	var square: Rect2 = art_rect(size)
	if String(look.get("kind", "")) == "drop":
		square = Rect2(-size / 2.0, -size / 2.0, size, size)
	if String(plan[0]["key"]) == fragment_key():
		draw_fragment_glow(canvas, Vector2.ZERO, size * 0.5, pulse)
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


## Draws a content blocker filling `rect`. A blocker holding a fragment (a cocoon) also shows the fragment image as
## a glowing badge in its top-right corner; `pulse` (0..1, from fragment_pulse) sizes that glow.
static func draw_content(canvas: CanvasItem, rect: Rect2, content: Dictionary, font: Font, pulse: float = 0.5) -> void:
	var id: String = String(content.get("id", ""))
	var hp: int = int(content.get("hp", 1))
	var fragment_art: bool = bool(content.get("fragment", false)) and has_art(fragment_key())
	if id == "OB06":
		var plan: Array[Dictionary] = pillar_plan(rect, hp, int(content.get("hp_start", hp)))
		if plan.is_empty():
			_draw_content_placeholder(canvas, rect, content, font, fragment_art)
		else:
			for block in plan:
				_draw_art(canvas, String(block["key"]), block["rect"] as Rect2, bool(block["rotate"]))
	elif id == "OB08":
		var lantern: Array[Dictionary] = lantern_picture(String(content.get("color", "")), hp + 1)
		if not lantern.is_empty() and has_art(String(lantern[0].key)):
			for layer in lantern:
				var tex: Texture2D = _texture(String(layer.key))
				if tex != null:
					canvas.draw_texture_rect(tex, lantern_rect(rect), false, Color(1, 1, 1, float(layer.alpha)))
		else:
			_draw_content_placeholder(canvas, rect, content, font, fragment_art)
	elif id == "OB05" and has_art("CART_open"):
		draw_cart(canvas, rect.grow(3.0), content)   # the view passes the footprint shrunk by 3 px; the cart wants the exact footprint
	elif id == WaterGourd.WATER_GOURD_ID and has_art(GOURD_SEALED_KEY):
		_draw_art(canvas, GOURD_SEALED_KEY, gourd_rect(rect.grow(3.0), GOURD_SEALED_KEY), false)   # IR-185: centred in its cell
	else:
		var key: String = art_key(id, hp)
		if key == "":
			_draw_content_placeholder(canvas, rect, content, font, fragment_art)
		else:
			_draw_art(canvas, key, rect, false)
			if bool(content.get("fragment", false)) and not fragment_art:
				ObstacleArt.draw_fragment_marker(canvas, rect)
	if fragment_art:
		draw_fragment_badge(canvas, rect, pulse)


## The soft pink-white glow behind a fragment: a few see-through circles around `center`; `pulse` 0..1 makes it
## breathe a little in size and strength.
static func draw_fragment_glow(canvas: CanvasItem, center: Vector2, radius: float, pulse: float) -> void:
	var p: float = clampf(pulse, 0.0, 1.0)
	var outer: float = radius * (0.92 + 0.14 * p)
	for i in range(4):
		var t: float = float(i) / 4.0
		canvas.draw_circle(center, outer * (1.0 - 0.22 * i), Color(FRAGMENT_GLOW, (0.14 + 0.10 * p) * (0.6 + t)))


## A fragment inside a cocoon: the fragment image with its glow, as a badge in the top-right corner of `rect`.
static func draw_fragment_badge(canvas: CanvasItem, rect: Rect2, pulse: float) -> void:
	var side: float = minf(rect.size.x, rect.size.y) * FRAGMENT_BADGE
	var badge: Rect2 = Rect2(Vector2(rect.end.x - side, rect.position.y), Vector2(side, side))
	draw_fragment_glow(canvas, badge.get_center(), side * 0.5, pulse)
	_draw_art(canvas, fragment_key(), badge, false)


## The overlay over a piece. Moss (OB03) with art: the see-through wash first (moss_wash_alpha), then the frame.
static func draw_overlay(canvas: CanvasItem, rect: Rect2, id: String, hp: int, font: Font) -> void:
	var key: String = art_key(id, hp)
	if key == "":
		ObstacleArt.draw_overlay(canvas, rect, id, hp, font)
		return
	if id == "OB03":
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color(MOSS_WASH, moss_wash_alpha(hp))
		box.set_corner_radius_all(int(rect.size.x * 0.12))
		canvas.draw_style_box(box, rect.grow(-rect.size.x * MOSS_WASH_INSET))
	_draw_art(canvas, key, rect, false)


## IR-214: draws a harvest cart on its exact footprint. Order: the open picture (the base), the tied pieces in their compartments
## (smaller, a bit darker, a bit low), then the bars, ropes and bolts of every compartment that is still tied over the pieces, then
## the middle rope cross while any piece is tied. `content.shake` ({slot: pixels sideways}, set by the view while a tap shakes
## the pieces) moves tied pieces. A cart without "slots" is drawn as an open cart.
static func draw_cart(canvas: CanvasItem, footprint: Rect2, content: Dictionary) -> void:
	draw_wheels(canvas, CartView.wheel_layout(CartView.draw_rect(footprint)), Transform2D.IDENTITY)   # behind the body, standing still
	_draw_art(canvas, "CART_open", CartView.draw_rect(footprint), false)
	var slots: Array = content.get("slots", []) as Array
	var shake: Dictionary = content.get("shake", {}) as Dictionary
	var bars: Texture2D = cart_bars_texture()
	var piece_size: float = footprint.size.x / 2.0 * ART_SCALE   # a normal piece's drawn size
	for p in CartView.trapped(content, footprint, piece_size):
		var at: Vector2 = (p.center as Vector2) + Vector2(float(shake.get(int(p.slot), 0.0)), 0.0)
		var half: float = float(p.size) / 2.0
		var square: Rect2 = Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0)
		var tex: Texture2D = _texture(String(p.color))
		if tex != null:
			canvas.draw_texture_rect(tex, square, false, p.tint as Color)
		else:
			PieceArt.draw_shape(canvas, String(p.color), at, half, 1.5, false)
	if bars == null:
		return
	var any: bool = false
	for i in range(mini(slots.size(), 4)):
		if String(slots[i]) != "":
			any = true
			_draw_cart_part(canvas, bars, footprint, CartView.SLOT_BARS[i])
	if any:
		_draw_cart_part(canvas, bars, footprint, CartView.KNOT)


## IR-249: draws wheel poses (CartView.wheel_layout). The squash is applied after the turn: matrix = base * move+squash * turn+size.
## `base` moves the whole set (the roll-off's tilt).
static func draw_wheels(canvas: CanvasItem, poses: Array[Dictionary], base: Transform2D) -> void:
	var tex: Texture2D = load(CartView.WHEEL_TEXTURE) as Texture2D
	if tex == null:
		return
	for p in poses:
		var squash: Transform2D = Transform2D(float(p.parent_rotation), p.parent_scale as Vector2, 0.0, p.center as Vector2)
		var turn: Transform2D = Transform2D(float(p.child_rotation), p.child_scale as Vector2, 0.0, Vector2.ZERO)
		canvas.draw_set_transform_matrix(base * squash * turn)
		canvas.draw_texture_rect(tex, Rect2(-tex.get_size() / 2.0, tex.get_size()), false)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


## The part `part` (pixels of the 640 px picture) of `texture` drawn exactly over the same part of the cart's picture.
static func _draw_cart_part(canvas: CanvasItem, texture: Texture2D, footprint: Rect2, part: Rect2) -> void:
	canvas.draw_texture_rect_region(texture, CartView.picture_part_rect(footprint, part), part)


static var _cart_bars: Texture2D = null
static var _cart_bars_source: Texture2D = null   # the tied picture the cached bars came from (rebuilt if the table changes)


## The tied cart's bars, ropes and bolts as their own see-through picture: every pixel where the tied picture differs from the open
## one (everything else is see-through). Made once, only inside the compartment area. Null when either picture is missing.
static func cart_bars_texture() -> Texture2D:
	var tied: Texture2D = _texture("CART_tied")
	var open: Texture2D = _texture("CART_open")
	if tied == null or open == null:
		return null
	if _cart_bars != null and _cart_bars_source == tied:
		return _cart_bars
	var a: Image = tied.get_image()
	var b: Image = open.get_image()
	if a == null or b == null or a.get_size() != b.get_size():
		return null
	a.convert(Image.FORMAT_RGBA8)
	b.convert(Image.FORMAT_RGBA8)
	var out: Image = Image.create(a.get_width(), a.get_height(), false, Image.FORMAT_RGBA8)
	var da: PackedByteArray = a.get_data()
	var db: PackedByteArray = b.get_data()
	var w: int = a.get_width()
	for y in range(90, mini(510, a.get_height())):
		for x in range(90, mini(555, w)):
			var i: int = (y * w + x) * 4
			if absi(da[i] - db[i]) + absi(da[i + 1] - db[i + 1]) + absi(da[i + 2] - db[i + 2]) > 24:
				out.set_pixel(x, y, a.get_pixel(x, y))
	_cart_bars = ImageTexture.create_from_image(out)
	_cart_bars_source = tied
	return _cart_bars


## The placeholder blocker; when the fragment has art, the placeholder's own small gem is left out (the badge
## is drawn instead).
static func _draw_content_placeholder(canvas: CanvasItem, rect: Rect2, content: Dictionary, font: Font, fragment_art: bool) -> void:
	if fragment_art:
		var plain: Dictionary = content.duplicate()
		plain["fragment"] = false
		ObstacleArt.draw_content(canvas, rect, plain, font)
	else:
		ObstacleArt.draw_content(canvas, rect, content, font)


## The Hoof Tap button's picture: the booster PNG (UiArt "booster_hoof_tap", handoff section 9); if that file is
## missing, a hoof print rasterised once from HOOF_SVG. Null if neither works.
static func hoof_icon() -> Texture2D:
	var png: Texture2D = UiArt.texture("booster_hoof_tap")
	if png != null:
		return png
	if _hoof_icon == null:
		var image: Image = Image.new()
		if image.load_svg_from_string(HOOF_SVG, 0.75) == OK:
			_hoof_icon = ImageTexture.create_from_image(image)
	return _hoof_icon


# ---------------------------------------------------------------- helpers

## The image for `key`, or null when there is none. Public, so a goal icon can draw the same board art.
static func art_texture(key: String) -> Texture2D:
	return _texture(key)


## The image for `key`, or null when the table has none (or its path doesn't load).
static func _texture(key: String) -> Texture2D:
	if key == "" or not textures.has(key):
		return null
	var value: Variant = textures[key]
	if value is Texture2D:
		return MipTextures.for_texture(value as Texture2D)
	var path: String = String(value)
	if _loaded.has(path):
		return MipTextures.for_texture(_loaded[path] as Texture2D)
	if path == "" or not ResourceLoader.exists(path):
		return null
	var texture: Texture2D = load(path) as Texture2D
	if texture != null:
		_loaded[path] = texture
	return MipTextures.for_texture(texture)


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


# ---------------------------------------------------------------- the gourd, centred (IR-185)

static var _gourd_shift: Dictionary = {}   # key -> the picture's opaque-pixel centre as a share of its size (0..1), measured once


## The rectangle the gourd picture (GOURD_SEALED_KEY or GOURD_OPEN_KEY) is drawn into: a square of the usual one-cell obstacle size
## (the cell minus 6 px), moved so the centre of the picture's visible (opaque) pixels is on the cell's centre. The same for both
## pictures, so closed to open never jumps. A picture that is already centred is not moved.
static func gourd_rect(cell_rect: Rect2, key: String) -> Rect2:
	var side: float = minf(cell_rect.size.x, cell_rect.size.y) - 6.0
	var centre: Vector2 = cell_rect.get_center()
	var share: Vector2 = _opaque_centre_share(key)
	var rect: Rect2 = Rect2(centre - Vector2(side, side) / 2.0, Vector2(side, side))
	rect.position -= (share - Vector2(0.5, 0.5)) * side
	return rect


## Centre of the bounding box of the pixels with alpha above 0.1, as a share of the picture (0.5, 0.5 when it cannot be read).
static func _opaque_centre_share(key: String) -> Vector2:
	if _gourd_shift.has(key):
		return _gourd_shift[key]
	var share: Vector2 = Vector2(0.5, 0.5)
	var value: Variant = textures.get(key, "")
	var img: Image = null
	if value is String and String(value) != "":
		img = Image.load_from_file(ProjectSettings.globalize_path(String(value)))
	if (img == null or img.is_empty()) and _texture(key) != null:
		img = _texture(key).get_image()
	if img != null and not img.is_empty():
		var x0: int = img.get_width()
		var y0: int = img.get_height()
		var x1: int = -1
		var y1: int = -1
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				if img.get_pixel(x, y).a > 0.1:
					x0 = mini(x0, x)
					x1 = maxi(x1, x)
					y0 = mini(y0, y)
					y1 = maxi(y1, y)
		if x1 >= 0:
			share = Vector2(float(x0 + x1 + 1) / 2.0 / float(img.get_width()), float(y0 + y1 + 1) / 2.0 / float(img.get_height()))
	_gourd_shift[key] = share
	return share


## IR-225: draws the image for `key` filling `rect` (pixels) at `alpha`, grown by `scale` about `pivot`; `turned` lies it on its side as a wide pillar block does.
static func draw_faded(canvas: CanvasItem, key: String, rect: Rect2, turned: bool, alpha: float, scale: float, pivot: Vector2) -> void:
	var texture: Texture2D = _texture(key)
	if texture == null or alpha <= 0.0:
		return
	var tint: Color = Color(1.0, 1.0, 1.0, clampf(alpha, 0.0, 1.0))
	var base: Transform2D = Transform2D(0.0, Vector2(scale, scale), 0.0, pivot)
	if not turned:
		canvas.draw_set_transform_matrix(base)
		canvas.draw_texture_rect(texture, Rect2(rect.position - pivot, rect.size), false, tint)
	else:
		canvas.draw_set_transform_matrix(base * Transform2D(-PI / 2.0, Vector2.ONE, 0.0, rect.get_center() - pivot))
		canvas.draw_texture_rect(texture, Rect2(-rect.size.y / 2.0, -rect.size.x / 2.0, rect.size.y, rect.size.x), false, tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


## IR-367 (7), OQ-391 (d): the tint of the floor tile of a cell nothing can fill (a dead cell): a plain colour multiply, so it is simple. The board view draws the same darkening as a black layer of alpha 1 - tint.
static func dead_cell_tint() -> Color:
	return Color(0.72, 0.72, 0.72, 1.0)
