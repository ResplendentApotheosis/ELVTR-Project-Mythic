# The story dialogue box (handoff section 18) for every story beat: a UI_PANEL box at the bottom of the view,
# the words in brown, a name ribbon (hue-shifted per speaker) when someone speaks, and a Skip button on the box's
# top edge, opposite the ribbon. Level 1's comic panels show their full-screen picture behind the box; a story
# scene (level 25) shows its background picture (darkened per panel) and the characters' sprites standing above a
# bigger box (StoryScene); other beats show the box over a light dark wash. Tap anywhere = next panel, Skip = close.
# Check: F5 the greybox scene, F2, "Forget seen story beats", press L, type 1, Enter.
class_name GreyboxStoryView
extends Control

signal tapped
signal skip_pressed

const WASH: Color = Color(0.03, 0.02, 0.05, 0.35)   # behind the box when there is no picture
const BOX_ALPHA: float = 0.95        # the box is about 5% see-through
const MIN_TEXT_SIZE: int = 34        # long narration shrinks down to this size...
const MAX_BOX_HEIGHT: float = 660.0  # ...and the box grows upward to at most this height
const PAD_TOP_SPEAKER: float = 60.0  # more room under the name ribbon
const PAD_BOTTOM: float = 44.0
const NAME_SIZE: int = 40
const NAME_MIN_SIZE: int = 26
const NAME_BAND: float = 0.68        # the ribbon's flat front band is about 68% of its width
const NAME_OUTLINE: Color = Color("2E1A0A")
const NAME_OUTLINE_SIZE: int = 10
## The ribbon picture's main green, measured from ui_ribbon.png. The shader moves it to the speaker's colour.
const RIBBON_GREEN: Color = Color("38A36B")
const SKIP_SIZE: Vector2 = Vector2(200, 92)
const SKIP_FONT: int = 34
const EDGE: float = 28.0             # the box never grows closer than this to the view's top (plus the notch)
## PROVISIONAL (AI, 20 Dec): owner asked for Skip on the box's top edge, opposite the ribbon; it sits the same
## RIBBON_INSET in from the box's corner, and the page hint ("3 / 12") just inside it on the same edge.
const PAGE_SIZE: Vector2 = Vector2(150, 92)
const PAGE_GAP: float = 14.0

var _wash: ColorRect
var _comic: TextureRect              # the comic picture or the scene's background, covering the view
var _darken: ColorRect               # a scene panel's "darken": black at that see-through amount
var _sprites: Control                # a scene panel's character sprites
var _scene: bool = false             # the beat is a full-screen story scene (StoryScene)
var _scene_sprites: Array = []       # the current panel's "sprites" entries
var _shadow: Panel
var _box: Panel
var _words: Label
var _ribbon: TextureRect
var _ribbon_material: ShaderMaterial
var _name: Label
var _page: Label
var _skip: Button
var _safe_top: float = 0.0
var _has_speaker: bool = false
var _right_side: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # a tap anywhere is "next"; nothing under the story can be tapped
	gui_input.connect(_on_input)
	resized.connect(_layout)
	_wash = ColorRect.new()
	_wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wash)
	_comic = TextureRect.new()
	_comic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_comic.stretch_mode = TextureRect.STRETCH_SCALE
	_comic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_comic)
	_darken = ColorRect.new()
	_darken.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_darken.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_darken.color = Color(0, 0, 0, 0)
	add_child(_darken)
	_sprites = Control.new()
	_sprites.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sprites.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sprites)
	_shadow = Panel.new()
	_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadow.add_theme_stylebox_override("panel", _shadow_box())
	add_child(_shadow)
	_box = Panel.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_box: StyleBoxTexture = UiKit.box("UI_PANEL")
	_box.add_theme_stylebox_override("panel", panel_box if panel_box != null else StyleBoxEmpty.new())
	_box.self_modulate = Color(1, 1, 1, BOX_ALPHA)
	add_child(_box)
	_words = UiKit.label("", StoryLine.TEXT_SIZE)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.add_theme_color_override("font_color", UiKit.BROWN)
	_words.size = Vector2(StoryLine.text_width(), 10)   # wrap at the right width from the start, or its first height is huge
	add_child(_words)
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
	_name.add_theme_constant_override("outline_size", NAME_OUTLINE_SIZE)
	add_child(_name)
	_page = UiKit.label("", UiKit.FONT_SMALL, "RedLabel")
	_page.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_page)
	_skip = UiKit.button("Skip", true, SKIP_SIZE)
	_skip.add_theme_font_size_override("font_size", SKIP_FONT)
	_skip.pressed.connect(func() -> void: skip_pressed.emit())
	add_child(_skip)
	visible = false


## Shows one story panel. `index` 0 = first of `count`; `panel` is the panel from the data file;
## `delivered_as` "comic" shows the comic picture for that panel (if there is one) behind the box; "scene" shows
## picture `background` (a CharacterArt key), the panel's "darken" and its "sprites".
func show_panel(level: int, delivered_as: String, index: int, count: int, panel: Dictionary, background: String = "") -> void:
	var line: Dictionary = StoryLine.panel_line(panel)
	var speaker: String = String(line.speaker)
	_has_speaker = speaker != ""
	_right_side = StoryLine.is_right_side(panel)
	_words.text = String(line.words)
	_name.text = speaker
	_set_ribbon_tint(StoryLine.ribbon_tint(speaker))
	_scene = delivered_as == "scene"
	if _scene:
		_comic.texture = CharacterArt.texture(background)
		_darken.color = Color(0, 0, 0, clampf(float(panel.get("darken", 0.0)), 0.0, 1.0))
		var sprites: Variant = panel.get("sprites", [])
		_scene_sprites = sprites as Array if sprites is Array else []
	else:
		var key: String = StoryArt.comic_key(level, index) if delivered_as == "comic" else ""
		_comic.texture = StoryArt.texture(key)
		_darken.color = Color(0, 0, 0, 0)
		_scene_sprites = []
	_make_sprites()
	_page.text = "%d / %d" % [index + 1, count] if count > 1 else ""
	visible = true
	_layout()


func hide_story() -> void:
	visible = false


## Top safe-area margin (notch) in view pixels; the box never grows up under it.
func set_safe_top(top: float) -> void:
	_safe_top = top
	_layout()


func _on_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	var click: InputEventMouseButton = event
	if click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		tapped.emit()


## One TextureRect per sprite of the current scene panel (flipped sideways when "mirror" is true); placed in _layout.
func _make_sprites() -> void:
	for c in _sprites.get_children():
		c.queue_free()
		_sprites.remove_child(c)
	for s in _scene_sprites:
		if not s is Dictionary:
			continue
		var r: TextureRect = TextureRect.new()
		r.texture = CharacterArt.texture(String((s as Dictionary).get("key", "")))
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.flip_h = bool((s as Dictionary).get("mirror", false))
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.set_meta("x", float((s as Dictionary).get("x", UiLayout.DESIGN_SIZE.x / 2.0)))
		_sprites.add_child(r)


# ---------------------------------------------------------------- layout

func _layout() -> void:
	if _box == null or not visible:
		return
	var view: Vector2 = size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	# the comic picture or scene background covers the whole view (top and bottom cut off on wider screens)
	var tex: Texture2D = _comic.texture
	_comic.visible = tex != null
	_wash.color = Color.BLACK if tex != null or _scene else WASH
	if tex != null:
		var cover: Rect2 = UiLayout.cover_rect(tex.get_size(), view)
		_comic.position = cover.position
		_comic.size = cover.size
	_darken.visible = _scene
	# the box: UiLayout's place at the bottom; long narration uses smaller words and a taller box
	var base: Rect2 = UiLayout.scene_box_rect(view) if _scene else UiLayout.dialogue_box_rect(view)
	var pad_top: float = PAD_TOP_SPEAKER   # the ribbon and Skip both sit on the top edge
	var fit: Vector2 = _fit_words(pad_top, minf(MAX_BOX_HEIGHT, base.end.y - _safe_top - SKIP_SIZE.y - EDGE), base.size.y)
	var font_size: int = int(fit.x)
	var box_h: float = fit.y
	var box: Rect2 = Rect2(Vector2(base.position.x, base.end.y - box_h), Vector2(base.size.x, box_h))
	_box.position = box.position
	_box.size = box.size
	var shade: Rect2 = box.grow(-22.0)
	_shadow.position = shade.position
	_shadow.size = shade.size
	_words.add_theme_font_size_override("font_size", font_size)
	var text_w: float = StoryLine.text_width()
	_words.position = Vector2(box.position.x + (box.size.x - text_w) / 2.0, box.position.y + pad_top)
	_words.size = Vector2(text_w, box.size.y - pad_top - PAD_BOTTOM)
	# scene sprites stand on a line above the box (StoryScene)
	for c in _sprites.get_children():
		var r: TextureRect = c as TextureRect
		var at: Rect2 = StoryScene.sprite_rect(float(r.get_meta("x")), view, box)
		r.position = at.position
		r.size = at.size
	# the name ribbon, only when someone speaks
	_ribbon.visible = _has_speaker
	_name.visible = _has_speaker
	if _has_speaker:
		var r: Rect2 = StoryLine.ribbon_rect(box, _right_side)
		_ribbon.texture = UiKit.resized("UI_RIBBON", Vector2i(roundi(r.size.x), roundi(r.size.y)))
		_ribbon.position = r.position
		_ribbon.size = r.size
		_ribbon.flip_h = _right_side
		_name.add_theme_font_size_override("font_size", _fit_name(r.size.x * NAME_BAND))
		_name.position = r.position
		_name.size = Vector2(r.size.x, r.size.y * 0.84)   # the front band sits a little above the tails
	# Skip on the box's top edge, at the corner opposite the ribbon; the page hint next to it, toward the middle
	_skip.size = SKIP_SIZE
	var skip_left: bool = _right_side
	var skip_x: float = box.position.x + StoryLine.RIBBON_INSET if skip_left else box.end.x - StoryLine.RIBBON_INSET - SKIP_SIZE.x
	_skip.position = Vector2(skip_x, box.position.y - SKIP_SIZE.y / 2.0)
	_page.size = PAGE_SIZE
	_page.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if skip_left else HORIZONTAL_ALIGNMENT_RIGHT
	var page_x: float = _skip.position.x + SKIP_SIZE.x + PAGE_GAP if skip_left else _skip.position.x - PAGE_GAP - PAGE_SIZE.x
	_page.position = Vector2(page_x, _skip.position.y)


## Picks the words' font size and the box height: the biggest size (46 down to 34) whose wrapped text fits a box
## no taller than `max_h`; the box is at least `min_h` tall. Returns Vector2(font size, box height).
func _fit_words(pad_top: float, max_h: float, min_h: float) -> Vector2:
	var size_now: int = StoryLine.TEXT_SIZE
	var box_h: float = min_h
	while true:
		var text_h: float = _text_height(size_now)
		box_h = maxf(min_h, ceilf(text_h + pad_top + PAD_BOTTOM))
		if box_h <= max_h or size_now <= MIN_TEXT_SIZE:
			break
		size_now -= 2
	return Vector2(size_now, box_h)


## How tall the words are at `font_size` when wrapped to StoryLine.text_width(). Asks the Label itself, so the
## count of lines is exactly what it will draw.
func _text_height(font_size: int) -> float:
	_words.add_theme_font_size_override("font_size", font_size)
	_words.size = Vector2(StoryLine.text_width(), _words.size.y)
	var gap: int = _words.get_theme_constant("line_spacing")
	return _words.get_line_count() * (_words.get_line_height() + gap)


## The biggest name size (40 down to 26) that fits `width`.
func _fit_name(width: float) -> int:
	var font: Font = UiKit.font()
	var s: int = NAME_SIZE
	while s > NAME_MIN_SIZE and font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > width:
		s -= 2
	return s


## Hue-shifts the green ribbon to `tint`; WHITE leaves the picture as it is.
func _set_ribbon_tint(tint: Color) -> void:
	var on: bool = tint != Color.WHITE
	_ribbon_material.set_shader_parameter("enabled", on)
	if on:
		_ribbon_material.set_shader_parameter("target_hue", tint.h)
		_ribbon_material.set_shader_parameter("sat_scale", tint.s / maxf(RIBBON_GREEN.s, 0.01))
		_ribbon_material.set_shader_parameter("val_scale", tint.v / maxf(RIBBON_GREEN.v, 0.01))


## A soft dark shadow under the box (drawn a little smaller than the box so only the blur shows below it).
func _shadow_box() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.3)
	sb.set_corner_radius_all(48)
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 30
	sb.shadow_offset = Vector2(0, 18)
	return sb
