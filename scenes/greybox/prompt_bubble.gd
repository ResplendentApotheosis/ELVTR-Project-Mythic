# A hero's speech bubble (IR-123, IR-124, IR-126, IR-127): the hero's portrait from CharacterArt, a name ribbon in the colour the
# story scenes use for that speaker, and the words. Looks only: the words come from TutorialPrompts, the timing from LevelSession.
# The hero stands ABOVE the box, feet at least 4% of the screen height clear of it (IR-150). A touch on the bubble sends `touched` (the scene then dismisses the prompt); a touch anywhere else passes through.
# Check: F5 the greybox scene, F2, Reset progress: level 1 shows Red Panda's bubble over the board; touch it and it goes.
class_name PromptBubble
extends Control

signal touched

const MAX_WIDTH: float = 980.0
const HEIGHT: float = 250.0   # the dialogue box itself; the hero stands above it (see total_height)
const FEET_SHARE: float = 0.04   # IR-150: the hero's feet are at least this share of the viewport height above the box
const PORTRAIT: float = 210.0
const TEXT_SIZE: int = 34
const NAME_SIZE: int = 32
const NAME_OUTLINE: Color = Color("2E1A0A")
const RIBBON_GREEN: Color = Color("38A36B")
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

static var _feet_cache: Dictionary = {}   # portrait key -> {"row": lowest opaque pixel row, "w", "h"}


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


## The portrait picture's rectangle, in bubble pixels (the picture is drawn keep-aspect, centred in it).
func portrait_rect() -> Rect2:
	return Rect2(14.0, 0.0, PORTRAIT, PORTRAIT)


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
	var w: float = minf(view_width - 48.0, MAX_WIDTH)
	_compute_box_top()
	size = Vector2(w, total_height())
	position = Vector2(clampf(center_x - w / 2.0, 24.0, maxf(view_width - w - 24.0, 24.0)), top)
	_layout()


## The box starts below the hero's lowest opaque pixel plus the gap (4% of the viewport height).
func _compute_box_top() -> void:
	var rect: Rect2 = portrait_rect()
	var feet: Dictionary = _feet_of(portrait_key(_speaker))
	var bottom: float = rect.end.y
	if not feet.is_empty():
		var k: float = minf(rect.size.x / float(feet.w), rect.size.y / float(feet.h))
		bottom = rect.position.y + (rect.size.y - float(feet.h) * k) / 2.0 + float(int(feet.row) + 1) * k
	_box_top = bottom + FEET_SHARE * _viewport.y + 0.5


func _layout() -> void:
	_compute_box_top()
	if _panel == null or size.x < 100.0:   # not placed yet: place() lays it out
		return
	size.y = total_height()
	_panel.position = Vector2(0.0, _box_top)
	_panel.size = Vector2(size.x, HEIGHT)
	_portrait.position = portrait_rect().position
	_portrait.size = portrait_rect().size
	var left: float = PORTRAIT + 34.0
	_text.position = Vector2(left, _box_top + 52.0)
	var text_w: float = size.x - left - 36.0
	_text.custom_minimum_size = Vector2(maxf(text_w, 1.0), 0.0)
	_text.size = Vector2(maxf(text_w, 1.0), HEIGHT - 76.0)
	var ribbon_w: float = 330.0
	var ribbon_size: Vector2 = Vector2(ribbon_w, ribbon_w * 183.0 / 528.0)
	_ribbon.texture = UiKit.resized("UI_RIBBON", Vector2i(roundi(ribbon_size.x), roundi(ribbon_size.y)))
	_ribbon.position = Vector2(left - 6.0, _box_top - ribbon_size.y / 2.0)
	_ribbon.size = ribbon_size
	_name.position = _ribbon.position + Vector2(ribbon_size.x * 0.16, 0)
	_name.size = Vector2(ribbon_size.x * 0.68, ribbon_size.y)


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		touched.emit()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		touched.emit()
