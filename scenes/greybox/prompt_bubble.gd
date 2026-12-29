# A hero's speech bubble (IR-123, IR-124, IR-126, IR-127): the hero's portrait from CharacterArt, a name ribbon in the colour the
# story scenes use for that speaker, and the words. Looks only: the words come from TutorialPrompts, the timing from LevelSession.
# Two layouts. CLASSIC (home page welcome): the hero stands ABOVE the box, feet 4% of the screen height clear of it (IR-150); place() puts it.
# TUTORIAL (the level screen, IR-251, IR-252, IR-256, IR-260): the banner (ribbon plus box) sits in the band under the board and the hero is drawn
# at about 0.65 of the board's height on the side away from the target, facing the board; place_tutorial() puts both. The board never moves for it.
# set_large(true) (levels 11, 23, 29, 36, IR-300): the words are at least 18/390 of the view width high and the box grows to hold them.
# box_rect / ribbon_rect / hero_rect / prompt_rect speak in view pixels (the scale included). A touch on the banner sends `touched`; elsewhere passes through.
# Check: run tests/greybox/test_tutorial_hero_ir251_252.gd and test_prompt_band_ir161.gd; F5 the greybox scene, F2, Reset progress: level 1 shows the banner under the board.
class_name PromptBubble
extends Control

signal touched
var last_touch: Vector2 = Vector2.ZERO   # where the touch that sent `touched` landed (view pixels), so the scene can pass it on to a booster button under the banner

const MAX_WIDTH: float = 980.0
const HEIGHT: float = 250.0   # the dialogue box itself
const FEET_SHARE: float = 0.04   # IR-150 (classic layout): the hero's feet are this share of the viewport height above the box
const PORTRAIT: float = 315.0   # classic layout: the hero is drawn this big, standing over the box's left edge
const TEXT_LEFT: float = 244.0   # the words start here (the hero stands above the box, not beside the text)
const TEXT_SIZE: int = 34
const MIN_TEXT_SIZE: int = 18   # IR-161: a long line shrinks the words down to this before it would spill out of the box
const NAME_SIZE: int = 32
const LARGE_TEXT_SHARE: float = 18.0 / 390.0   # IR-300 (OQ-370 default A): a booster banner's words are at least 18 px high on a 390 px wide view, scaled with the width
const LARGE_TEXT_LEFT: float = 40.0   # a large banner's words start near the box edge (the hero stands beside the board, not over the box)
const LARGE_PAD_TOP: float = 34.0   # a large banner: space above the words inside the box ...
const LARGE_PAD: float = 48.0       # ... and above plus below together (the normal box uses 52 and 76)
const NAME_OUTLINE: Color = Color("2E1A0A")
const RIBBON_GREEN: Color = Color("38A36B")
const RIBBON_WIDTH: float = 330.0
const RIBBON_HEIGHT: float = RIBBON_WIDTH * 183.0 / 528.0
const HERO_RATIO: float = 0.65        # IR-251: the hero's opaque height as a share of the board's height
const HERO_FLOOR: float = 0.30        # the hero shrinks (never below this share) only to keep a target or the pointer in view
const HERO_GAP: float = 4.0           # view pixels between the hero's feet and the banner's top
# IR-252 says the hero may cover at most ONE board column sideways. With the shipped hero pictures (about 0.8 as wide as tall) that cannot hold together
# with 0.65 of the board's height on a phone (see the report). false = the height rule wins and the hero stands flush to the screen edge;
# true = the column rule wins and the hero is made smaller.
const HERO_CAP_ONE_COLUMN: bool = false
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
var _room_px: float = 100000.0         # the height the band gives the banner (view pixels), set by place_tutorial
var _tutorial: bool = false            # TUTORIAL layout (place_tutorial was called)
var _hero_side: String = "left"        # "left" or "right" of the board's centre line
var _hero_mirrored: bool = false
var _hero_rect: Rect2 = Rect2()        # the opaque pixels of the hero as drawn, in view pixels

static var _opaque_cache: Dictionary = {}   # portrait key -> {"x0", "y0", "x1", "y1" (the opaque box, inclusive), "w", "h"}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_input)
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
	var large: bool = _tutorial and _large
	var left: float = LARGE_TEXT_LEFT if large else TEXT_LEFT
	var text_w: float = size.x - left - 36.0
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
	_text.position = Vector2(left, _box_top + (LARGE_PAD_TOP if large else 52.0))
	_text.size = Vector2(maxf(text_w, 1.0), _box_h - (LARGE_PAD if large else 76.0))
	var ribbon_size: Vector2 = Vector2(RIBBON_WIDTH, RIBBON_HEIGHT)
	_ribbon.texture = UiKit.resized("UI_RIBBON", Vector2i(roundi(ribbon_size.x), roundi(ribbon_size.y)))
	_ribbon.position = Vector2(left - 6.0, _box_top - ribbon_size.y / 2.0)
	_ribbon.size = ribbon_size
	_name.position = _ribbon.position + Vector2(ribbon_size.x * 0.16, 0)
	_name.size = Vector2(ribbon_size.x * 0.68, ribbon_size.y)


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		last_touch = get_global_transform() * (event as InputEventMouse).position
		touched.emit()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		last_touch = get_global_transform() * (event as InputEventScreenTouch).position
		touched.emit()


# ---------------------------------------------------------------- IR-251, IR-252, IR-256, IR-260: the tutorial layout

## Lays the bubble out as a tutorial banner. `board` = the cells' rectangle and `cell` one cell's width, `band_top` / `band_bottom` = the room for the banner
## under the board (view pixels), `side` = "left" or "right" of the board's centre line (where the hero stands), `keep_clear` = rectangles the hero must not cover.
## The banner gets the biggest scale that fits the band (so it never lies over the board); the hero is HERO_RATIO of the board's height unless that would cover a rectangle of `keep_clear`.
func place_tutorial(view: Vector2, board: Rect2, cell: float, band_top: float, band_bottom: float, side: String, keep_clear: Array[Rect2] = []) -> void:
	_tutorial = true
	_viewport = view
	_hero_side = side
	_hero_mirrored = HeroFacing.tutorial_mirror(_speaker, side)
	var base: float = clampf(minf(view.x / UiLayout.DESIGN_SIZE.x, view.y / UiLayout.DESIGN_SIZE.y), 0.05, 1.0)
	var room: float = maxf(band_bottom - band_top, 1.0)
	_k = clampf(room / (RIBBON_HEIGHT / 2.0 + HEIGHT), 0.05, base)
	_room_px = room
	scale = Vector2(_k, _k)
	_compute_box_top()
	var w: float = (view.x / _k - 48.0) if _large else minf(view.x / _k - 48.0, MAX_WIDTH)   # IR-300: a large banner spans the screen
	size = Vector2(w, total_height())
	position = Vector2(clampf((view.x - w * _k) / 2.0, 0.0, maxf(view.x - w * _k, 0.0)), band_top)
	_layout()
	_place_hero(view, board, cell, keep_clear)


func _place_hero(view: Vector2, board: Rect2, cell: float, keep_clear: Array[Rect2]) -> void:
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
	var feet_y: float = position.y - HERO_GAP
	var s: float = HERO_RATIO * board.size.y / oh
	if HERO_CAP_ONE_COLUMN:   # the hero may cover one column of the board and the strip beside it
		var strip: float = (board.position.x if _hero_side == "left" else view.x - board.end.x) + cell
		s = minf(s, strip / ow)
	s = minf(s, minf(feet_y / oh, view.x / ow))   # the whole hero stays inside the screen
	var floor_s: float = HERO_FLOOR * board.size.y / oh
	var rect: Rect2 = _hero_rect_at(s, ow, oh, feet_y, view.x)
	while s > floor_s and _hits_any(rect, keep_clear):
		s *= 0.95
		rect = _hero_rect_at(s, ow, oh, feet_y, view.x)
	_hero_rect = rect
	# the picture (the whole canvas) is drawn so that its opaque box lands on _hero_rect
	var opaque_left: float = float(int(opaque.x0)) * s
	if _hero_mirrored:
		opaque_left = float(int(opaque.w) - 1 - int(opaque.x1)) * s
	var origin: Vector2 = Vector2(rect.position.x - opaque_left, rect.position.y - float(int(opaque.y0)) * s)
	_portrait.position = (origin - position) / _k
	_portrait.size = Vector2(float(opaque.w) * s, float(opaque.h) * s) / _k


func _hero_rect_at(s: float, ow: float, oh: float, feet_y: float, view_width: float) -> Rect2:
	var x: float = 0.0 if _hero_side == "left" else view_width - ow * s
	return Rect2(x, feet_y - oh * s, ow * s, oh * s)


func _hits_any(rect: Rect2, list: Array[Rect2]) -> bool:
	for r in list:
		if r.size.x > 0.0 and r.intersects(rect):
			return true
	return false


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


## IR-300: the words are at least LARGE_TEXT_SHARE of the view width high (on screen), and the box grows until every line fits.
func _fit_large(text_w: float) -> void:
	_font_size = maxi(TEXT_SIZE, ceili(LARGE_TEXT_SHARE * _viewport.x / _k))
	_box_h = _words_height(text_w, _font_size) + LARGE_PAD
	# The band between the board and the booster row is fixed (IR-161, IR-256): when words this big do not fit it, they shrink to the biggest size that does (never below the normal size).
	while _font_size > TEXT_SIZE and (_box_top + _box_h) * _k > _room_px:
		_font_size -= 1
		_box_h = _words_height(text_w, _font_size) + LARGE_PAD
	_text.add_theme_font_size_override("font_size", _font_size)

## Marks the banner as a booster tutorial banner (levels 11, 23, 29, 36): bigger words, a taller box (IR-300). Call before place_tutorial().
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
