# A hero's speech bubble (IR-123, IR-124, IR-126, IR-127): the hero's portrait from CharacterArt, a name ribbon in the colour the
# story scenes use for that speaker, and the words. Looks only: the words come from TutorialPrompts, the timing from LevelSession.
# The hero stands ABOVE the box, feet 4% of the screen height clear of it (IR-150). A touch on the bubble sends `touched` (the scene then dismisses the prompt); a touch anywhere else passes through.
# IR-161: in a level the bubble sits in a fixed band UNDER the board (it never covers a cell). plan() works out the board size and the bubble's scale so both fit;
# box_rect / ribbon_rect / portrait_view_rect / prompt_rect speak in view pixels (the scale included).
# Check: run tests/greybox/test_prompt_band_ir161.gd; F5 the greybox scene, F2, Reset progress: level 1 shows Red Panda's bubble under the board; touch it and it goes.
class_name PromptBubble
extends Control

signal touched
var last_touch: Vector2 = Vector2.ZERO   # where the touch that sent `touched` landed (view pixels), so the scene can pass it on to a booster button under the banner

const MAX_WIDTH: float = 980.0
const HEIGHT: float = 250.0   # the dialogue box itself; the hero stands above it (see total_height)
const FEET_SHARE: float = 0.04   # IR-150: the hero's feet are this share of the viewport height above the box
const PORTRAIT: float = 315.0   # the hero is drawn this big, standing over the box's left edge
const TEXT_LEFT: float = 244.0   # the words start here (the hero stands above the box, not beside the text)
const TEXT_SIZE: int = 34
const MIN_TEXT_SIZE: int = 18   # IR-161: a long line shrinks the words down to this before it would spill out of the box
const NAME_SIZE: int = 32
const NAME_OUTLINE: Color = Color("2E1A0A")
const RIBBON_GREEN: Color = Color("38A36B")
const BOARD_FLOOR: float = 0.75   # IR-161: on a short phone the board shrinks to this share of its normal size first ...
const BUBBLE_FLOOR: float = 0.6   # ... then the bubble to this share of its normal scale, then both together
const BAND_PAD: float = 8.0       # view pixels between the board frame and the bubble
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
var _k: float = 1.0   # IR-161: the whole bubble is drawn at this scale (1.0 = normal)
var _font_size: int = TEXT_SIZE

static var _feet_cache: Dictionary = {}   # portrait key -> {"row": lowest opaque pixel row, "w", "h"}
static var _max_feet_cache: float = -1.0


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


## Shows `speaker` saying `text`. Place it with place() as well.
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


func speaker() -> String:
	return _speaker


## Tells the bubble which screen it is drawn in (IR-150): the hero stands 4% of that screen's height above the box. Call before show_line / place.
func set_viewport_size(new_size: Vector2) -> void:
	_viewport = new_size
	_layout()


## IR-161: draws the whole bubble at scale `k` (1.0 = normal). Call before place().
func set_view_scale(k: float) -> void:
	_k = clampf(k, 0.02, 1.0)
	scale = Vector2(_k, _k)
	_layout()


func view_scale() -> float:
	return _k


## The portrait picture's rectangle, in bubble pixels (the picture is drawn keep-aspect, centred in it).
func portrait_rect() -> Rect2:
	return Rect2(0.0, 0.0, PORTRAIT, PORTRAIT)


## Where the dialogue box's top edge is (bubble pixels, border included): under the hero's feet and the required gap.
func box_top() -> float:
	return _box_top


## The bubble's whole height: the hero, the gap, then the box. Place it with this, not with HEIGHT.
func total_height() -> float:
	return _box_top + HEIGHT


## The lowest opaque pixel row of a portrait (cached): {"row", "w", "h"}, or {} when it has no picture.
static func _feet_of(key: String) -> Dictionary:
	if _feet_cache.has(key):
		return _feet_cache[key] as Dictionary
	var tex: Texture2D = CharacterArt.texture(key)
	var out: Dictionary = {}
	if tex != null:
		var img: Image = tex.get_image()
		if img != null:
			var row: int = 0
			var found: bool = false
			for y in range(img.get_height() - 1, -1, -1):
				for x in range(img.get_width()):
					if img.get_pixel(x, y).a > 0.1:
						row = y
						found = true
						break
				if found:
					break
			out = {"row": row, "w": img.get_width(), "h": img.get_height()}
	_feet_cache[key] = out
	return out


## Puts the bubble centred on `center_x`, its top edge (the hero's head) at `top`, for a view that is `view_width` wide.
func place(view_width: float, center_x: float, top: float) -> void:
	var w: float = minf(view_width / _k - 48.0, MAX_WIDTH)
	var w_view: float = w * _k
	_compute_box_top()
	size = Vector2(w, total_height())
	position = Vector2(clampf(center_x - w_view / 2.0, 24.0, maxf(view_width - w_view - 24.0, 24.0)), top)
	_layout()


## The box starts below the hero's lowest opaque pixel plus the gap (4% of the viewport height, in VIEW pixels, so it is bigger here when the bubble is scaled down).
func _compute_box_top() -> void:
	_box_top = _feet_bottom(portrait_key(_speaker)) + FEET_SHARE * _viewport.y / _k + 0.1


func _layout() -> void:
	_compute_box_top()
	if _panel == null or size.x < 100.0:   # not placed yet: place() lays it out
		return
	size.y = total_height()
	_panel.position = Vector2(0.0, _box_top)
	_panel.size = Vector2(size.x, HEIGHT)
	_portrait.position = portrait_rect().position
	_portrait.size = portrait_rect().size
	var left: float = TEXT_LEFT
	_text.position = Vector2(left, _box_top + 52.0)
	var text_w: float = size.x - left - 36.0
	_text.custom_minimum_size = Vector2(maxf(text_w, 1.0), 0.0)
	_text.size = Vector2(maxf(text_w, 1.0), HEIGHT - 76.0)
	_fit_text(text_w)
	var ribbon_w: float = 330.0
	var ribbon_size: Vector2 = Vector2(ribbon_w, ribbon_w * 183.0 / 528.0)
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


# ---------------------------------------------------------------- IR-161: the words, the view-pixel rects and the band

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
	while _font_size > MIN_TEXT_SIZE and _words_height(text_w, _font_size) > HEIGHT - 76.0:
		_font_size -= 1
	_text.add_theme_font_size_override("font_size", _font_size)


## The size of the words now (at most TEXT_SIZE).
func text_size() -> int:
	return _font_size


## True when every line of the words fits inside the dialogue box.
func text_fits() -> bool:
	return _words_height(_text.size.x, _font_size) <= HEIGHT - 76.0 + 0.5


func _view_rect(local: Rect2) -> Rect2:
	return get_global_transform() * local


## The dialogue box, in view pixels.
func box_rect() -> Rect2:
	return _view_rect(Rect2(0.0, _box_top, size.x, HEIGHT))


## The name ribbon, in view pixels.
func ribbon_rect() -> Rect2:
	return _view_rect(Rect2(_ribbon.position, _ribbon.size))


## The portrait picture's rectangle, in view pixels.
func portrait_view_rect() -> Rect2:
	return _view_rect(portrait_rect())


## The box, ribbon and portrait together (the tail is not in it).
func prompt_rect() -> Rect2:
	return box_rect().merge(ribbon_rect()).merge(portrait_view_rect())


## The tail (a thin pointer into the board, OQ-248 c). This bubble draws none, so the size is zero.
func tail_rect() -> Rect2:
	return Rect2()


## OQ-248 A: the band a prompt lives in runs from the board's bottom edge to the booster row (on levels 1 to 10 the caller passes the view's height).
static func band_rect(viewport: Vector2, board_rect: Rect2, booster_top: float) -> Rect2:
	var top: float = clampf(board_rect.end.y, 0.0, viewport.y)
	var bottom: float = clampf(booster_top, top, viewport.y)
	return Rect2(0.0, top, viewport.x, bottom - top)


## The portrait's lowest opaque pixel, in bubble pixels, for one portrait key.
static func _feet_bottom(key: String) -> float:
	var feet: Dictionary = _feet_of(key)
	if feet.is_empty():
		return PORTRAIT
	var k: float = minf(PORTRAIT / float(feet.w), PORTRAIT / float(feet.h))
	return (PORTRAIT - float(feet.h) * k) / 2.0 + float(int(feet.row) + 1) * k


## The lowest foot of any hero, in bubble pixels (so the band is the same whoever speaks).
static func max_feet() -> float:
	if _max_feet_cache < 0.0:
		var worst: float = 0.0
		for key in PORTRAITS.values():
			worst = maxf(worst, _feet_bottom(String(key)))
		_max_feet_cache = worst
	return _max_feet_cache


## How tall the bubble is in view pixels at scale `k` for the tallest hero: the hero, the 4% gap, then the box.
static func band_height(viewport: Vector2, k: float) -> float:
	return k * (max_feet() + 0.1 + HEIGHT) + FEET_SHARE * viewport.y


## Works out a level screen that holds the board AND the prompt band (IR-161). `top_y` / `bottom_y` are the room between the goal row and the
## booster row (or the bottom edge). Short screen: the board shrinks first (to BOARD_FLOOR), then the bubble (to BUBBLE_FLOOR), then both together.
## Returns {"cell": cell size, "board_top": y of the first cell row, "k": bubble scale, "bubble_top": y of the tallest bubble's top}.
static func plan(view: Vector2, top_y: float, bottom_y: float, width: int, height: int, board_first: bool = true) -> Dictionary:
	var cell0: float = UiLayout.board_rect(view, width, height).size.x / float(maxi(width, 1))
	var frame2: float = 2.0 * UiLayout.FRAME_THICKNESS
	var k0: float = clampf(minf(view.x / UiLayout.DESIGN_SIZE.x, view.y / UiLayout.DESIGN_SIZE.y), 0.05, 1.0)
	var room: float = bottom_y - top_y - 12.0
	var a: float = max_feet() + 0.1 + HEIGHT
	var left: float = room - frame2 - BAND_PAD - FEET_SHARE * view.y   # what the cells and the bubble's scaled body share
	var h: float = float(maxi(height, 1))
	var cell: float = cell0
	var k: float = k0
	if h * cell + k * a > left:
		if board_first:   # the booster row is needed: the board shrinks first, then the bubble
			cell = clampf((left - k * a) / h, cell0 * BOARD_FLOOR, cell0)
			if h * cell + k * a > left:
				k = clampf((left - h * cell) / a, k0 * BUBBLE_FLOOR, k0)
		else:   # IR-161 relaxed: the board stays full size while the bubble can still shrink (to its floor), then the board
			k = clampf((left - h * cell) / a, k0 * BUBBLE_FLOOR, k0)
			if h * cell + k * a > left:
				cell = clampf((left - k * a) / h, cell0 * BOARD_FLOOR, cell0)
		if h * cell + k * a > left:
			var f: float = clampf(left / (h * cell + k * a), 0.05, 1.0)
			cell *= f
			k *= f
	var total: float = h * cell + frame2 + BAND_PAD + band_height(view, k)
	var frame_top: float = top_y + 6.0 + maxf(room - total, 0.0) / 2.0
	return {
		"cell": cell,
		"board_top": frame_top + UiLayout.FRAME_THICKNESS,
		"k": k,
		"bubble_top": frame_top + h * cell + frame2 + BAND_PAD,
	}
