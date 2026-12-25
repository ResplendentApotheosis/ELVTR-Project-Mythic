# The UI kit's look in one place: font, text colours, 9-slice boxes drawn at a smaller scale, and the Theme that
# styles every Label, red button, cream button, panel, plate and badge. Scaled copies of the pictures are made
# in memory at load time (Image.resize), never saved. Swap the font or tune a piece's scale here only.
# Check: F5 the greybox scene: buttons, pop-ups and plates use the kit pictures, with thin corners.
class_name UiKit
extends RefCounted

## Text colours (handoff section 17).
const BROWN: Color = Color("78461C")        # on cream pieces and panels
const CREAM: Color = Color("FFF4DC")        # on red buttons and badges
const DARK_RED: Color = Color("6E1020")     # outline of cream text on red
const NUMBER_RED: Color = Color("BE1E3C")   # numbers that matter: moves, prices
const DISABLED_TEXT: Color = Color("E8DCD0")

## What the player calls the water inside the water gourds (owner decision 20 Dec 2026). Use it in any text that names it.
const WATER_NAME: String = "Purifying Water"

## Font sizes in design pixels (1080 wide). PLACEHOLDER font: Godot's built-in one, made bolder. The real font
## is not chosen yet; change font() only.
const FONT_SMALL: int = 30
const FONT_BODY: int = 40
const FONT_BUTTON: int = 44
const FONT_TITLE: int = 60
const OUTLINE: int = 10       # outline thickness of cream text on red
const EMBOLDEN: float = 0.8   # how much bolder than the built-in font

## How big each stretchable picture is drawn: 0.5 = half its pixels. The 9-slice margins (UiArt.NINE_SLICE)
## shrink by the same amount, e.g. the frame's 60 px margin shows 30 px thick. Tune by eye here only.
const SCALES: Dictionary = {
	"UI_PANEL": 0.5,
	"UI_PLATE": 0.34,
	"UI_BTN_RED": 0.4,
	"UI_BTN_RED_PRESSED": 0.4,
	"UI_BTN_RED_DISABLED": 0.4,
	"UI_BTN_CREAM": 0.4,
	"UI_BTN_CREAM_PRESSED": 0.4,
	"UI_BADGE": 0.24,   # 266 px tall -> 64 px; the badge is never stretched up or down
	"UI_FRAME": 0.5,
}

static var _scaled: Dictionary = {}   # "key@size" -> ImageTexture
static var _font: Font = null
static var _theme: Theme = null


# ---------------------------------------------------------------- font

## The one UI font. PLACEHOLDER: Godot's built-in font, emboldened.
static func font() -> Font:
	if _font == null:
		var f: FontVariation = FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = EMBOLDEN
		_font = f
	return _font


# ---------------------------------------------------------------- scaled pictures

## A copy of picture `key` resized to `size` pixels (with mipmaps, so it stays smooth when the window is small).
## Null when the key has no picture. Made once per key and size.
static func resized(key: String, size: Vector2i) -> Texture2D:
	var id: String = "%s@%dx%d" % [key, size.x, size.y]
	if _scaled.has(id):
		return _scaled[id] as Texture2D
	var tex: Texture2D = UiArt.texture(key)
	if tex == null or size.x <= 0 or size.y <= 0:
		return null
	var img: Image = tex.get_image()
	if img == null:
		return tex
	img = img.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	var out: ImageTexture = ImageTexture.create_from_image(img)
	_scaled[id] = out
	return out


## Picture `key` scaled by `factor` (keeps its shape).
static func scaled(key: String, factor: float) -> Texture2D:
	var tex: Texture2D = UiArt.texture(key)
	if tex == null:
		return null
	return resized(key, Vector2i(roundi(tex.get_width() * factor), roundi(tex.get_height() * factor)))


## Picture `key` scaled to fit inside a `box` x `box` square (keeps its shape). For icons: coin, tick, slot…
static func icon(key: String, box: float) -> Texture2D:
	var tex: Texture2D = UiArt.texture(key)
	if tex == null:
		return null
	var f: float = box / maxf(tex.get_width(), tex.get_height())
	return scaled(key, f)


## The scale a stretchable piece is drawn at (1.0 if not listed).
static func scale_of(key: String) -> float:
	return float(SCALES.get(key, 1.0))


## A 9-slice box for picture `key`: the scaled picture with its margins scaled the same way.
## `pad` is extra room between the border and what is inside. Null when the picture is missing.
static func box(key: String, pad: Vector2 = Vector2.ZERO) -> StyleBoxTexture:
	var f: float = scale_of(key)
	var tex: Texture2D = scaled(key, f)
	if tex == null:
		return null
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = tex
	var m: Array = UiArt.NINE_SLICE.get(key, [0, 0, 0, 0])
	sb.texture_margin_left = roundf(float(m[0]) * f)
	sb.texture_margin_top = roundf(float(m[1]) * f)
	sb.texture_margin_right = roundf(float(m[2]) * f)
	sb.texture_margin_bottom = roundf(float(m[3]) * f)
	sb.content_margin_left = pad.x
	sb.content_margin_right = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_bottom = pad.y
	return sb


## The pressed look of a button: drawn over the same rectangle but, when the pressed picture is shorter than the
## normal one, lined up at the top (the bottom edge moves up), so the button looks pushed down.
static func pressed_box(key: String, normal_key: String, pad: Vector2) -> StyleBoxTexture:
	var sb: StyleBoxTexture = box(key, pad)
	var a: Texture2D = UiArt.texture(normal_key)
	var b: Texture2D = UiArt.texture(key)
	if sb == null or a == null or b == null:
		return sb
	var shorter: float = float(a.get_height() - b.get_height()) * scale_of(key)
	if shorter > 0.0:
		sb.expand_margin_bottom = -shorter
		sb.content_margin_top = pad.y + shorter * 0.5
	return sb


# ---------------------------------------------------------------- theme

## The Theme for the whole screen: plain Button = red kit button; type variations "CreamButton",
## "KitPanel", "PlatePanel", "BadgePanel", "RedLabel" (cream text, dark-red outline), "NumberLabel" (red numbers).
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t: Theme = Theme.new()
	t.default_font = font()
	t.default_font_size = FONT_BODY
	t.set_color("font_color", "Label", BROWN)
	# red button (the main one)
	var pad: Vector2 = Vector2(36, 18)
	_button_styles(t, "Button", "UI_BTN_RED", "UI_BTN_RED_PRESSED", "UI_BTN_RED_DISABLED", pad)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", CREAM)
	t.set_color("font_disabled_color", "Button", DISABLED_TEXT)
	t.set_color("font_outline_color", "Button", DARK_RED)
	t.set_constant("outline_size", "Button", OUTLINE)
	t.set_font_size("font_size", "Button", FONT_BUTTON)
	t.set_constant("icon_max_width", "Button", 64)
	t.set_constant("h_separation", "Button", 12)
	# cream button (the second one: Decline, Resume, Check lives again)
	t.set_type_variation("CreamButton", "Button")
	_button_styles(t, "CreamButton", "UI_BTN_CREAM", "UI_BTN_CREAM_PRESSED", "UI_BTN_CREAM", pad)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "CreamButton", BROWN)
	t.set_color("font_disabled_color", "CreamButton", Color(BROWN, 0.5))
	t.set_constant("outline_size", "CreamButton", 0)
	# panels
	t.set_type_variation("KitPanel", "PanelContainer")
	_set_box(t, "panel", "KitPanel", box("UI_PANEL", Vector2(70, 64)))
	t.set_type_variation("PlatePanel", "PanelContainer")
	_set_box(t, "panel", "PlatePanel", box("UI_PLATE", Vector2(26, 8)))
	t.set_type_variation("BadgePanel", "PanelContainer")
	_set_box(t, "panel", "BadgePanel", box("UI_BADGE", Vector2(28, 0)))
	# labels
	t.set_type_variation("RedLabel", "Label")   # cream with a dark-red outline: on red buttons and badges
	t.set_color("font_color", "RedLabel", CREAM)
	t.set_color("font_outline_color", "RedLabel", DARK_RED)
	t.set_constant("outline_size", "RedLabel", OUTLINE)
	t.set_type_variation("NumberLabel", "Label")   # numbers that matter on cream
	t.set_color("font_color", "NumberLabel", NUMBER_RED)
	t.set_type_variation("TitleLabel", "Label")
	t.set_font_size("font_size", "TitleLabel", FONT_TITLE)
	_theme = t
	return t


static func _button_styles(t: Theme, type: String, normal: String, pressed: String, disabled: String, pad: Vector2) -> void:
	var n: StyleBoxTexture = box(normal, pad)
	_set_box(t, "normal", type, n)
	_set_box(t, "hover", type, n)
	_set_box(t, "pressed", type, pressed_box(pressed, normal, pad))
	_set_box(t, "hover_pressed", type, pressed_box(pressed, normal, pad))
	_set_box(t, "disabled", type, box(disabled, pad))
	t.set_stylebox("focus", type, StyleBoxEmpty.new())


static func _set_box(t: Theme, item: String, type: String, sb: StyleBox) -> void:
	t.set_stylebox(item, type, sb if sb != null else StyleBoxEmpty.new())


# ---------------------------------------------------------------- small builders

## A Label with the theme's look; `variation` is "" (brown), "RedLabel", "NumberLabel" or "TitleLabel".
static func label(text: String, size: int = 0, variation: String = "") -> Label:
	var l: Label = Label.new()
	l.text = text
	l.theme_type_variation = variation
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A picture that never takes clicks, `box` px square (keeps its shape).
static func picture(key: String, box_px: float) -> TextureRect:
	var r: TextureRect = TextureRect.new()
	r.texture = icon(key, box_px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(box_px, box_px)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A row "[coin] 300": the coin picture and a number. `variation` styles the number (e.g. "NumberLabel").
static func coin_row(text: String, size: int = FONT_BODY, variation: String = "NumberLabel") -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(picture("UI_COIN", size * 1.2))
	var l: Label = label(text, size, variation)
	l.name = "Value"
	row.add_child(l)
	return row


## Owner decision, 20 Dec 2026: hero boosters are named by the booster, never by the hero.
const BOOSTER_LABELS: Dictionary = {
	"hoof_tap": "Hoof Tap", "tail_slam": "Tail Slam", "peach_toss": "Peach Toss", "feather_fan": "Feather Fan",
}


## The name a hero booster shows everywhere ("hoof_tap" -> "Hoof Tap"); "" for anything else.
static func booster_label(booster: String) -> String:
	return String(BOOSTER_LABELS.get(booster, ""))


## A main (red) or second (cream) button with `text`, at least `min_size` big.
static func button(text: String, cream: bool = false, min_size: Vector2 = Vector2(420, 120)) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.theme_type_variation = "CreamButton" if cream else ""
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	return b
