# A hero's speech bubble (IR-123, IR-124, IR-126, IR-127): the hero's portrait from CharacterArt, a name ribbon in the colour the
# story scenes use for that speaker, and the words. Looks only: the words come from TutorialPrompts, the timing from LevelSession.
# Two layouts. CLASSIC (home page welcome): the hero stands ABOVE the box, feet 4% of the screen height clear of it (IR-150); place() puts it.
# TUTORIAL (the level screen, IR-325, IR-369, IR-260, IR-300): the banner (ribbon plus box) is about 90% of the screen width, on top or at the bottom (IR-369, chosen by the caller; it may lie over the hero,
# never over the move, the hand or a must-tap booster, never shrunk); the hero is drawn at the shared hero scale (IR-368) on the side away from the move; place_tutorial() puts both. The board never moves for them.
# The banner never takes a touch (mouse filter IGNORE all through): a touch on a cell under it reaches the cell.
# box_rect / ribbon_rect / hero_rect / prompt_rect speak in view pixels (the scale included). 
# Check: run tests/greybox/test_tutorial_hero_ir251_252.gd and test_prompt_band_ir161.gd; F5 the greybox scene, F2, Reset progress: level 1 shows the banner under the board.
class_name PromptBubble
extends Control

const MAX_WIDTH: float = 980.0
const HEIGHT: float = 250.0   # the dialogue box itself
const FEET_SHARE: float = 0.04   # IR-150 (classic layout): the hero's feet are this share of the viewport height above the box
const PORTRAIT: float = 315.0   # classic layout: the hero is drawn this big, standing over the box's left edge
const TEXT_LEFT: float = 244.0   # the words start here (the hero stands above the box, not beside the text)
const TEXT_SIZE: int = 34
const MIN_TEXT_SIZE: int = 18   # IR-161: the classic (home) bubble shrinks its words down to this before they would spill out of the box
const NAME_SIZE: int = 32
const TUTORIAL_TEXT_PX: float = 50.0   # IR-300: a tutorial banner's words are this high in view pixels: 18 px or more on a 390 px wide window (50 * 390 / 1080 = 18.05), at every window size
const LARGE_TEXT_LEFT: float = 40.0   # a large banner's words start near the box edge (the hero stands beside the board, not over the box)
const LARGE_PAD: float = 16.0   # IR-345: a tutorial banner: the same space above the first line (under the ribbon) and below the last line, inside the box
const FRAME_BORDER: float = 30.0   # the gold border of the UI_PANEL art inside the box, bottom edge (bubble px): the cream area ends this far above the box bottom. Tests: visible gap below the text = LARGE_PAD, measured to box bottom minus FRAME_BORDER * scale
const NAME_OUTLINE: Color = Color("2E1A0A")
const RIBBON_GREEN: Color = Color("38A36B")
const RIBBON_WIDTH: float = 330.0
const RIBBON_HEIGHT: float = RIBBON_WIDTH * 183.0 / 528.0
const BANNER_SHARE: float = 0.90      # IR-300: the banner's width as a share of the screen width (tolerance 0.87 to 0.93)
const HERO_EDGE_GAP: float = 8.0   # view px: the hero stands this far in from the screen edge, so its tail tip and the picture edge are never cut
const PORTRAITS: Dictionary = {
	"Kancil": "HERO_kancil_idle", "Binturong": "HERO_binturong_idle", "Red Panda": "HERO_red_panda_idle",
	"Peafowl": "HERO_peafowl_idle", "Monkey": "MENTOR_MONKEY_idle",
}

var _panel: Panel
var _portrait: TextureRect
var _ribbon: TextureRect
var _ribbon_material: ShaderMaterial
var _name: Label
var _text: Label
var _speaker: String = ""
var _viewport: Vector2 = Vector2(1080.0, 1920.0)   # IR-150: the screen the bubble is drawn in (set_viewport_size)
var _box_top: float = 0.0
var _k: float = 1.0   # the whole bubble is drawn at this scale (1.0 = normal)
var _font_size: int = TEXT_SIZE
var _large: bool = false               # IR-300: booster banner (big words, a box tall enough for them)
var _box_h: float = HEIGHT             # the dialogue box height now (HEIGHT, or taller for a large banner)
var _tutorial: bool = false            # TUTORIAL layout (place_tutorial was called)
var _hero_side: String = "left"        # "left" or "right" of the board's centre line
var _hero_mirrored: bool = false
var _at_top: bool = false              # IR-369: the tutorial banner is on top of the screen (demo item low) instead of at the bottom
var _line_count: int = 1               # IR-345: the wrapped lines of the words (tutorial layout)
var _line_h: float = 0.0               # the height of one line in bubble pixels
var _hero_rect: Rect2 = Rect2()        # the opaque pixels of the hero as drawn, in view pixels

static var _opaque_cache: Dictionary = {}   # portrait key -> {"x0", "y0", "x1", "y1" (the opaque box, inclusive), "w", "h"}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # IR-300: the banner never blocks a touch on a cell under it
	_panel = Panel.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: StyleBoxTexture = UiKit.box("UI_PANEL")
	_panel.add_theme_stylebox_override("panel", box if box != null else StyleBoxEmpty.new())
	_panel.self_modulate = Color(1, 1, 1, 0.96)
	add_child(_panel)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_portrait)
	_text = UiKit.label("", TEXT_SIZE)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(600, 0)   # wide from the start: a label that wraps while narrow keeps a huge height
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_text)
	_ribbon = TextureRect.new()
	_ribbon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ribbon.stretch_mode = TextureRect.STRETCH_SCALE
	_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon_material = ShaderMaterial.new()
	_ribbon_material.shader = load("res://src/presentation/hue_shift.gdshader") as Shader
	_ribbon.material = _ribbon_material
	add_child(_ribbon)
	_name = UiKit.label("", NAME_SIZE)
	_name.add_theme_color_override("font_color", UiKit.CREAM)
	_name.add_theme_color_override("font_outline_color", NAME_OUTLINE)
	_name.add_theme_constant_override("outline_size", 8)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name)
	visible = false


## The portrait key of a speaker ("" for an unknown one).
static func portrait_key(speaker: String) -> String:
	return String(PORTRAITS.get(speaker, ""))


## The name ribbon's colour for a speaker (the story scenes' colour; WHITE = the ribbon's own green).
static func ribbon_colour(speaker: String) -> Color:
	return StoryLine.ribbon_tint(speaker)


## Shows `speaker` saying `text`. Place it with place() or place_tutorial() as well.
func show_line(speaker: String, text: String) -> void:
	_speaker = speaker
	_name.text = speaker
	_text.text = text
	_portrait.texture = CharacterArt.texture(portrait_key(speaker))
	var tint: Color = ribbon_colour(speaker)
	_ribbon_material.set_shader_parameter("enabled", tint != Color.WHITE)
	if tint != Color.WHITE:
		_ribbon_material.set_shader_parameter("target_hue", tint.h)
		_ribbon_material.set_shader_parameter("sat_scale", tint.s / maxf(RIBBON_GREEN.s, 0.01))
		_ribbon_material.set_shader_parameter("val_scale", tint.v / maxf(RIBBON_GREEN.v, 0.01))
	visible = true
	_layout()


func hide_line() -> void:
	visible = false
	_speaker = ""
	_hero_rect = Rect2()


func speaker() -> String:
	return _speaker


## The words on the banner now.
func shown_text() -> String:
	return _text.text if _text != null else ""


## Tells the bubble which screen it is drawn in (IR-150): in the classic layout the hero stands 4% of that screen's height above the box. Call before show_line / place.
func set_viewport_size(new_size: Vector2) -> void:
	_viewport = new_size
	_layout()


## Classic layout: draws the whole bubble at scale `k` (1.0 = normal). Call before place().
func set_view_scale(k: float) -> void:
	_k = clampf(k, 0.02, 1.0)
	scale = Vector2(_k, _k)
	_layout()


func view_scale() -> float:
	return _k


## The portrait picture's rectangle, in bubble pixels (the picture is drawn keep-aspect, centred in it). Classic layout.
func portrait_rect() -> Rect2:
	return Rect2(0.0, 0.0, PORTRAIT, PORTRAIT)


## Where the dialogue box's top edge is (bubble pixels, border included): under the hero's feet and the required gap (classic), or under the ribbon's top half (tutorial).
func box_top() -> float:
	return _box_top


## The bubble's whole height in bubble pixels: classic = the hero, the gap, then the box; tutorial = the ribbon's top half, then the box.
func total_height() -> float:
	return _box_top + _box_h


## The opaque box of a portrait (cached): {"x0", "y0", "x1", "y1" (inclusive), "w", "h"}, or {} when it has no picture.
static func _opaque_of(key: String) -> Dictionary:
	if _opaque_cache.has(key):
		return _opaque_cache[key] as Dictionary
	var tex: Texture2D = CharacterArt.texture(key)
	var out: Dictionary = {}
	if tex != null:
		var img: Image = tex.get_image()
		if img != null:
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
				out = {"x0": x0, "y0": y0, "x1": x1, "y1": y1, "w": img.get_width(), "h": img.get_height()}
	_opaque_cache[key] = out
	return out


## Classic layout: puts the bubble centred on `center_x`, its top edge (the hero's head) at `top`, for a view that is `view_width` wide.
func place(view_width: float, center_x: float, top: float) -> void:
	_tutorial = false
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var w: float = minf(view_width / _k - 48.0, MAX_WIDTH)
	var w_view: float = w * _k
	_compute_box_top()
	size = Vector2(w, total_height())
	position = Vector2(clampf(center_x - w_view / 2.0, 24.0, maxf(view_width - w_view - 24.0, 24.0)), top)
	_layout()


## The box starts below the hero's lowest opaque pixel plus the gap (classic: 4% of the viewport height, in VIEW pixels, so it is bigger here when the bubble is scaled down).
func _compute_box_top() -> void:
	if _tutorial:
		_box_top = RIBBON_HEIGHT / 2.0
		return
	var opaque: Dictionary = _opaque_of(portrait_key(_speaker))
	var feet: float = PORTRAIT
	if not opaque.is_empty():
		var k: float = minf(PORTRAIT / float(opaque.w), PORTRAIT / float(opaque.h))
		feet = (PORTRAIT - float(opaque.h) * k) / 2.0 + float(int(opaque.y1) + 1) * k
	_box_top = feet + FEET_SHARE * _viewport.y / _k + 0.1


func _layout() -> void:
	_compute_box_top()
	if _panel == null or size.x < 100.0:   # not placed yet: place() lays it out
		return
	var large: bool = _tutorial   # IR-300: every tutorial banner has the big words
	var left: float = LARGE_TEXT_LEFT if large else TEXT_LEFT
	var text_w: float = size.x - 2.0 * left if large else size.x - left - 36.0   # a tutorial banner's words are centred: equal space left and right
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if large else HORIZONTAL_ALIGNMENT_LEFT
	_text.custom_minimum_size = Vector2(maxf(text_w, 1.0), 0.0)
	if large:
		_fit_large(text_w)
	else:
		_box_h = HEIGHT
		_fit_text(text_w)
	size.y = total_height()
	_panel.position = Vector2(0.0, _box_top)
	_panel.size = Vector2(size.x, _box_h)
	if not _tutorial:
		_portrait.position = portrait_rect().position
		_portrait.size = portrait_rect().size
		_portrait.flip_h = false
	if large:
		_text.position = Vector2(left, _box_top + RIBBON_HEIGHT / 2.0 + LARGE_PAD)   # just under the ribbon's bottom edge plus the padding
		_text.size = Vector2(maxf(text_w, 1.0), float(_line_count) * _line_h)
	else:
		_text.position = Vector2(left, _box_top + 52.0)
		_text.size = Vector2(maxf(text_w, 1.0), _box_h - 76.0)
	var ribbon_size: Vector2 = Vector2(RIBBON_WIDTH, RIBBON_HEIGHT)
	_ribbon.texture = UiKit.resized("UI_RIBBON", Vector2i(roundi(ribbon_size.x), roundi(ribbon_size.y)))
	_ribbon.position = Vector2(left - 6.0, _box_top - ribbon_size.y / 2.0)
	_ribbon.size = ribbon_size
	_name.position = _ribbon.position + Vector2(ribbon_size.x * 0.16, 0)
	_name.size = Vector2(ribbon_size.x * 0.68, ribbon_size.y)


# ---------------------------------------------------------------- IR-251, IR-252, IR-256, IR-260: the tutorial layout

## Lays the bubble out as a tutorial banner (IR-325, IR-326, IR-369). `board` = the cells' rectangle, `anchor_y` = the banner's BOTTOM edge (the same in every bottom banner at one screen size),
## or its TOP edge when `at_top` is true (the box then grows downward; the same top edge in every top banner), `side` = "left" or "right" of the board's centre line (where the hero stands),
## `hero_clear` = rectangles the hero must not cover (the move), `banner_clear` = rectangles the banner must not cover (the move, the hand, a must-tap booster). The banner is BANNER_SHARE of the
## screen width and never shrinks. Only when it would cover a rectangle of `banner_clear` does it slide away from its place (up for a bottom banner, down for a top one), just enough to clear it.
func place_tutorial(view: Vector2, board: Rect2, anchor_y: float, side: String, hero_clear: Array[Rect2] = [], banner_clear: Array[Rect2] = [], at_top: bool = false) -> void:
	_tutorial = true
	_at_top = at_top
	_viewport = view
	_hero_side = side
	_hero_mirrored = HeroFacing.tutorial_mirror(_speaker, side)
	_k = TUTORIAL_TEXT_PX / float(TEXT_SIZE)   # the whole bubble is drawn this much bigger, so the words are TUTORIAL_TEXT_PX high
	scale = Vector2(_k, _k)
	_compute_box_top()
	var w: float = view.x * BANNER_SHARE / _k
	size = Vector2(w, total_height())
	position = Vector2((view.x - w * _k) / 2.0, anchor_y)
	_layout()
	var h: float = total_height() * _k
	position.y = _clear_top_down(anchor_y, h, banner_clear) if at_top else _clear_top(anchor_y - h, h, banner_clear)
	_place_hero(view, board, hero_clear)


## "top" or "bottom": where the banner that shows now stands (IR-369).
func banner_place() -> String:
	return "top" if _at_top else "bottom"


## The banner rectangle (view pixels) if it were placed with `anchor_y` and `at_top`, ignoring every clear rectangle. Used to compare the two places before choosing.
func banner_rect_at(view: Vector2, anchor_y: float, at_top: bool) -> Rect2:
	var k: float = TUTORIAL_TEXT_PX / float(TEXT_SIZE)
	var h: float = total_height() * k
	var w: float = view.x * BANNER_SHARE
	return Rect2((view.x - w) / 2.0, anchor_y if at_top else anchor_y - h, w, h)


## A top banner's top edge: `y0` (the standard place) unless that covers a rectangle of `clear`; then it moves down just below the lowest one it covers, and so on until nothing is covered.
func _clear_top_down(y0: float, h: float, clear: Array[Rect2]) -> float:
	var y: float = y0
	for i in range(clear.size() + 1):
		var bottom: float = -INF
		for r in clear:
			if r.size.x > 0.0 and _banner_at(y, h).intersects(r):
				bottom = maxf(bottom, r.end.y)
		if bottom == -INF:
			return y
		y = bottom + 1.0
	return y


## The banner's top edge: `y0` (the standard place) unless that covers a rectangle of `clear`; then it moves up just above the highest one it covers, and so on until nothing is covered.
func _clear_top(y0: float, h: float, clear: Array[Rect2]) -> float:
	var y: float = y0
	for i in range(clear.size() + 1):
		var top: float = INF
		for r in clear:
			if r.size.x > 0.0 and _banner_at(y, h).intersects(r):
				top = minf(top, r.position.y)
		if top == INF:
			return y
		y = top - h - 1.0
	return y


func _banner_at(y: float, h: float) -> Rect2:
	return Rect2(position.x, y, size.x * _k, h)


## The hero's drawn scale on the 512 px canvas, without the view factor (IR-346): the tutorial factor (1.0, IR-368) x HERO_PICTURE_SCALE, the Monkey 1.4 times that.
func hero_scale() -> float:
	return HeroScale.screen_scale("tutorial", _speaker == "Monkey")


## The hero stands at the screen edge on its side, feet near the board's bottom edge. It may cover cells, never `keep_clear` (the move): when the first spot covers it, the hero
## moves up or down along the edge to the nearest spot that does not. Its picture stays inside the screen and never changes size.
func _place_hero(view: Vector2, board: Rect2, keep_clear: Array[Rect2]) -> void:
	_hero_rect = Rect2()
	var opaque: Dictionary = _opaque_of(portrait_key(_speaker))
	if opaque.is_empty() or _portrait.texture == null:
		_portrait.visible = false
		return
	_portrait.visible = true
	_portrait.stretch_mode = TextureRect.STRETCH_SCALE
	_portrait.flip_h = _hero_mirrored
	var ow: float = float(int(opaque.x1) - int(opaque.x0) + 1)
	var oh: float = float(int(opaque.y1) - int(opaque.y0) + 1)
	var s: float = hero_scale() * HeroScale.view_factor(view)   # IR-346: from the 512 px canvas, not from the opaque part
	s = minf(s, minf(view.y / oh, view.x / ow))   # the whole hero stays inside the screen
	var step: float = board.size.y / 16.0
	var best: Rect2 = _hero_rect_at(s, ow, oh, board.end.y, view.x)
	var best_hit: float = INF
	var feet_list: Array[float] = []
	var up: float = board.end.y
	while up - oh * s >= board.position.y - 0.5:   # the hero is never above the board (IR-325)
		feet_list.append(up)
		up -= step
	var down: float = board.end.y + step
	while down <= view.y:
		feet_list.append(down)
		down += step
	for feet in feet_list:
		var rect: Rect2 = _hero_rect_at(s, ow, oh, feet, view.x)
		var hit: float = _hit_area(rect, keep_clear)
		if hit < best_hit:
			best = rect
			best_hit = hit
		if hit <= 0.0:
			break
	_hero_rect = best
	# the picture (the whole canvas) is drawn so that its opaque box lands on _hero_rect
	var opaque_left: float = float(int(opaque.x0)) * s
	if _hero_mirrored:
		opaque_left = float(int(opaque.w) - 1 - int(opaque.x1)) * s
	var origin: Vector2 = Vector2(best.position.x - opaque_left, best.position.y - float(int(opaque.y0)) * s)
	_portrait.position = (origin - position) / _k
	_portrait.size = Vector2(float(opaque.w) * s, float(opaque.h) * s) / _k


func _hero_rect_at(s: float, ow: float, oh: float, feet_y: float, view_width: float) -> Rect2:
	var x: float = HERO_EDGE_GAP if _hero_side == "left" else view_width - ow * s - HERO_EDGE_GAP
	return Rect2(x, feet_y - oh * s, ow * s, oh * s)


## The area of `rect` that lies over rectangles of `list` (0 = clear).
func _hit_area(rect: Rect2, list: Array[Rect2]) -> float:
	var total: float = 0.0
	for r in list:
		if r.size.x > 0.0 and r.intersects(rect):
			var o: Rect2 = r.intersection(rect)
			total += o.size.x * o.size.y + 1.0
	return total


## The hero's opaque pixels as drawn, in view pixels (Rect2() while no tutorial hero shows).
func hero_rect() -> Rect2:
	return _hero_rect if _tutorial else portrait_view_rect()


## "left" or "right": the side of the board's centre line the hero stands on (IR-252).
func hero_side() -> String:
	return _hero_side


## True when the hero picture is drawn mirrored (IR-260); it only changes between two prompts.
func hero_mirrored() -> bool:
	return _hero_mirrored


# ---------------------------------------------------------------- IR-161: the words and the view-pixel rects

## The height the words need at `font_size` when wrapped to `width`.
func _words_height(width: float, font_size: int) -> float:
	var font: Font = _text.get_theme_font("font")
	if font == null:
		return 0.0
	var flags: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	return font.get_multiline_string_size(_text.text, HORIZONTAL_ALIGNMENT_LEFT, maxf(width, 1.0), font_size, -1, flags).y


## The words shrink (never below MIN_TEXT_SIZE) until every line fits inside the box.
func _fit_text(text_w: float) -> void:
	_font_size = TEXT_SIZE
	while _font_size > MIN_TEXT_SIZE and _words_height(text_w, _font_size) > _box_h - 76.0:
		_font_size -= 1
	_text.add_theme_font_size_override("font_size", _font_size)


## IR-345: the words keep the normal size (the whole bubble is drawn bigger, TUTORIAL_TEXT_PX high on screen). The box is the ribbon's lower half, the padding, the wrapped lines and the padding again,
## so it is exactly as tall as the text needs: equal line counts give equal heights, one more line is one line taller.
func _fit_large(text_w: float) -> void:
	_font_size = TEXT_SIZE
	_text.add_theme_font_size_override("font_size", _font_size)
	_text.size = Vector2(maxf(text_w, 1.0), 1.0)
	_line_count = maxi(_text.get_line_count(), 1)
	_line_h = float(_text.get_line_height())
	_box_h = RIBBON_HEIGHT / 2.0 + 2.0 * LARGE_PAD + FRAME_BORDER + float(_line_count) * _line_h


## The wrapped lines the words really take at the current placement and font (IR-345).
func line_count() -> int:
	return _line_count


## The words as drawn, in view pixels: the first line's top to the last line's bottom, as wide as the widest line, centred on the box (IR-345).
func text_block_rect() -> Rect2:
	var font: Font = _text.get_theme_font("font")
	var width: float = _text.size.x
	if font != null:
		var flags: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		width = minf(font.get_multiline_string_size(_text.text, HORIZONTAL_ALIGNMENT_LEFT, maxf(_text.size.x, 1.0), _font_size, -1, flags).x, _text.size.x)
	var cx: float = _text.position.x + _text.size.x / 2.0
	return _view_rect(Rect2(cx - width / 2.0, _text.position.y, width, float(_line_count) * _line_h))

## Kept for older callers: every tutorial banner is large now (IR-300, 29 Dec 2026).
func set_large(on: bool) -> void:
	_large = on


## The height of the words as drawn, in view pixels: the font size times the bubble's scale (IR-300).
func text_px() -> float:
	return float(_font_size) * _k


## The size of the words now (at most TEXT_SIZE).
func text_size() -> int:
	return _font_size


## True when every line of the words fits inside the dialogue box.
func text_fits() -> bool:
	return _words_height(_text.size.x, _font_size) <= _text.size.y + 0.5


func _view_rect(local: Rect2) -> Rect2:
	return get_global_transform() * local


## The dialogue box, in view pixels.
func box_rect() -> Rect2:
	return _view_rect(Rect2(0.0, _box_top, size.x, _box_h))


## The name ribbon, in view pixels.
func ribbon_rect() -> Rect2:
	return _view_rect(Rect2(_ribbon.position, _ribbon.size))


## The hero picture's rectangle, in view pixels: the opaque pixels in the tutorial layout, the whole picture box in the classic one.
func portrait_view_rect() -> Rect2:
	if _tutorial:
		return _hero_rect
	return _view_rect(portrait_rect())


## The banner (box and ribbon), plus the classic layout's portrait. The tutorial hero is not in it (it may overlap the board's edge, IR-252).
func prompt_rect() -> Rect2:
	var banner: Rect2 = box_rect().merge(ribbon_rect())
	return banner if _tutorial else banner.merge(portrait_view_rect())


## The tail (a thin pointer into the board, OQ-248 c). This bubble draws none, so the size is zero.
func tail_rect() -> Rect2:
	return Rect2()


## OQ-248 A: the band a prompt lives in runs from the board's bottom edge to the booster row (on levels 1 to 10 the caller passes the view's height).
static func band_rect(viewport: Vector2, board_rect: Rect2, booster_top: float) -> Rect2:
	var top: float = clampf(board_rect.end.y, 0.0, viewport.y)
	var bottom: float = clampf(booster_top, top, viewport.y)
	return Rect2(0.0, top, viewport.x, bottom - top)
