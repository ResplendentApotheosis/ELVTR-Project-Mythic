# The story dialogue box (handoff section 18) for every story beat: a UI_PANEL box at the bottom of the view,
# the words in brown, a name ribbon (hue-shifted per speaker) when someone speaks, and a Skip button with the
# "n / N" page count just above the box, opposite the ribbon. Level 1's comic panels show their full-screen picture
# behind the box; a story scene (level 25) shows its background picture
# (darkened per panel) and the characters' sprites standing above the box (StoryScene.page_sprite_rects); other
# beats show the box over a light dark wash. Tap anywhere = next panel, Skip = close.
# Check: F5 the greybox scene, F2, "Forget seen story beats", press L, type 1, Enter.
class_name GreyboxStoryView
extends Control

signal tapped
signal skip_pressed

const WASH: Color = Color(0.03, 0.02, 0.05, 0.35)   # behind the box when there is no picture
const BOX_ALPHA: float = 0.95        # the box is about 5% see-through
## PROVISIONAL (AI, 20 Dec): the speaker name starts at 48 (the ribbon is now 38% of the box) and shrinks
## in 1 px steps to 28 until it fits the ribbon's front band.
const NAME_SIZE: int = 48
const NAME_MIN_SIZE: int = 28
const NAME_BAND: float = 0.68        # the ribbon's flat front band is about 68% of its width
const NAME_OUTLINE: Color = Color("2E1A0A")
const NAME_OUTLINE_SIZE: int = 10
## The ribbon picture's main green, measured from ui_ribbon.png. The shader moves it to the speaker's colour.
const RIBBON_GREEN: Color = Color("38A36B")
const SKIP_SIZE: Vector2 = Vector2(200, 92)
const SKIP_FONT: int = 34
## Owner decision 20 Dec 2026 (second round): Skip sits above the box, opposite the ribbon (StoryLine.skip_rect).
## PROVISIONAL (AI, 20 Dec): the page hint ("3 / 12") sits next to Skip, toward the middle, on the same line.
const PAGE_SIZE: Vector2 = Vector2(150, 92)
const PAGE_GAP: float = 14.0

var _wash: ColorRect
var _comic: TextureRect              # the comic picture or the scene's background, covering the view
var _darken: ColorRect               # a scene panel's "darken": black at that see-through amount
var _sprites: Control                # a scene panel's character sprites
var _scene: bool = false             # the beat is a full-screen story scene (StoryScene)
var _scene_sprites: Array = []       # the current panel's "sprites" entries
var _sprite_keys: Array[String] = [] # their picture keys, in the same order as the _sprites children
var _sprite_entries: Array = []      # the sprite dictionaries that have a picture (key, scale...), same order
var _shadow: Panel
var _box: Panel
var _words: Control                  # draws the words itself (_draw_words), so they wrap exactly like StoryLine measures
var _words_text: String = ""
var _words_size: int = 0             # StoryLine.fit_text_size for the current box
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
	_words = Control.new()
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.draw.connect(_draw_words)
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
	_words_text = String(line.words)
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


## IR-236: a key scene shows no Skip until it has been seen.
func set_skip_visible(value: bool) -> void:
	_skip.visible = value


func hide_story() -> void:
	visible = false


## Top safe-area margin (notch) in view pixels. Kept for the caller; the box no longer grows upward, so the
## layout does not need it today.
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
	_sprite_keys.clear()
	_sprite_entries.clear()
	var kept: Array = []
	for s in _scene_sprites:
		if s is Dictionary and StoryScene.sprite_texture(String((s as Dictionary).get("key", ""))) != null:   # a missing picture is left out, so the others keep their places
			kept.append(s)
	var mirrors: Array[bool] = HeroFacing.story_mirrors(kept)   # IR-260 and IR-261: each hero faces the other sprite, or the screen centre
	for n in range(kept.size()):
		var s: Dictionary = kept[n]
		var key: String = String(s.get("key", ""))
		_sprite_keys.append(key)
		_sprite_entries.append(s)
		var r: TextureRect = TextureRect.new()
		r.texture = StoryScene.sprite_texture(key)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.flip_h = mirrors[n]
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	# the box: UiLayout's fixed place at the bottom; the words get the biggest size that fits (StoryLine)
	var box: Rect2 = UiLayout.scene_box_rect(view) if _scene else UiLayout.dialogue_box_rect(view)
	_box.position = box.position
	_box.size = box.size
	var shade: Rect2 = box.grow(-22.0)
	_shadow.position = shade.position
	_shadow.size = shade.size
	_words_size = StoryLine.fit_text_size(_words_text, box)
	if _words_size == 0:   # too long even at the smallest size; tests/story/test_story_lines_fit.gd catches this
		_words_size = StoryLine.min_text_size(box.size.x)
	var area: Rect2 = StoryLine.text_rect(box)
	_words.position = area.position
	_words.size = area.size
	_words.queue_redraw()
	# scene sprites stand on a line above the box (StoryScene); a mirrored one is shifted so its visible part
	# still lands where page_sprite_rects means it to
	var rects: Array[Rect2] = StoryScene.page_sprites_rects(_sprite_entries, view, box)
	var kids: Array[Node] = _sprites.get_children()
	for i in mini(kids.size(), rects.size()):
		var r: TextureRect = kids[i] as TextureRect
		var at: Rect2 = StoryScene.mirrored_rect(_sprite_keys[i], rects[i]) if r.flip_h else rects[i]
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
	# Skip above the box, at the corner opposite the ribbon; the page hint next to it, toward the middle
	var skip: Rect2 = StoryLine.skip_rect(box, SKIP_SIZE, _right_side)
	var skip_left: bool = _right_side
	_skip.size = skip.size
	_skip.position = skip.position
	_page.size = PAGE_SIZE
	_page.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if skip_left else HORIZONTAL_ALIGNMENT_RIGHT
	var page_x: float = _skip.position.x + SKIP_SIZE.x + PAGE_GAP if skip_left else _skip.position.x - PAGE_GAP - PAGE_SIZE.x
	_page.position = Vector2(page_x, _skip.position.y)


## Draws the words at _words_size, wrapped and measured exactly as StoryLine.fit_text_size does, the block
## centred up-down and each line centred sideways in the text area.
func _draw_words() -> void:
	if _words_text == "" or _words_size <= 0:
		return
	var font: Font = UiKit.font()
	var w: float = _words.size.x
	var need: Vector2 = StoryLine.text_size(_words_text, w, _words_size)
	var top: float = (_words.size.y - need.y) / 2.0
	var at: Vector2 = Vector2(0.0, top + font.get_ascent(_words_size))   # the first line's baseline
	_words.draw_multiline_string(font, at, _words_text, HORIZONTAL_ALIGNMENT_CENTER, w, _words_size, -1,
		UiKit.BROWN, StoryLine.WRAP_FLAGS)


## The biggest name size (NAME_SIZE down to NAME_MIN_SIZE, 1 px steps) that fits `width`.
func _fit_name(width: float) -> int:
	var font: Font = UiKit.font()
	var s: int = NAME_SIZE
	while s > NAME_MIN_SIZE and font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > width:
		s -= 1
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
