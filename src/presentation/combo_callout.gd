# The combo word over the board ("Great!" / "Amazing!" / "Legendary!" at 3 / 5 / 8 cascades, GDD Feel, handoff
# section 19). Static helpers count a move's cascade waves, pick the word and size it (one height, at most 85% of
# the view wide); the node pops the word in with a quick scale and fade, holds it, then fades it out. Until the
# Legendary picture exists that word is styled text. Presentation only. Check: tests/presentation/test_combo_callout.gd.
class_name ComboCallout
extends Control

signal word_hidden   # the word has faded out (or was cleared)

## Every word is drawn this tall in design pixels (1080 wide screen), so the letters look equally big.
## Owner decision, 20 Dec 2026: 20% bigger than the first 170.
const HEIGHT: float = 204.0
## Owner decision 20 Dec 2026 (second round): a word is never wider than 85% of the view (it shrinks, shape kept).
const MAX_WIDTH_SHARE: float = 0.85
## Cascades needed for each word, highest first.
const WORDS: Array[Dictionary] = [
	{"at": 8, "key": "UI_COMBO_LEGENDARY"},
	{"at": 5, "key": "UI_COMBO_AMAZING"},
	{"at": 3, "key": "UI_COMBO_GREAT"},
]
## A word whose picture is not in the game yet is drawn as text (only Legendary today).
const FALLBACK_TEXT: Dictionary = {"UI_COMBO_LEGENDARY": "Legendary!"}
## PROVISIONAL (AI, 20 Dec): the text fallback's look: gold letters, a red drop shadow, a dark outline.
const TEXT_GOLD: Color = Color("FFC83C")
const TEXT_RED: Color = Color("C8402E")
const TEXT_OUTLINE: Color = Color("3A1A08")
const TEXT_OUTLINE_SHARE: float = 0.12   # outline thickness as a share of the font size
const TEXT_SHADOW_SHARE: float = 0.06    # shadow drop as a share of the font size
## PROVISIONAL (AI, 20 Dec): pop-in, hold and fade-out times in seconds; the GDD gives no callout timings.
const POP_IN: float = 0.15
const HOLD: float = 0.6
const FADE_OUT: float = 0.25
const START_SCALE: float = 0.6   # the word grows from this size to full size while it fades in

var _picture: TextureRect = null
var _text: Label = null          # the styled-text fallback
var _shown: Control = null       # whichever of the two is showing now
var _tween: Tween = null


## How many cascade waves a move's events hold. A wave = the matches made after the board has fallen since
## the previous match. The player's own first match (no fall before it) is not a cascade, and nothing after
## a "win" event counts (the finale is not part of the move).
static func cascade_count(events: Array[BoardEvent]) -> int:
	var count: int = 0
	var fell: bool = false
	for e in events:
		if e.type == "win":
			break
		if e.type == "fall":
			fell = true
		elif e.type == "match" and fell:
			count += 1
			fell = false
	return count


## The word picture key for that many cascades, or "" for none (fewer than 3).
static func word_key(cascades: int) -> String:
	for w in WORDS:
		if cascades >= int(w.at):
			return String(w.key)
	return ""


## A picture of `picture_size` drawn `height` tall (shape kept), made smaller if it would be wider than 85% of
## `view_width`.
static func fit_size(picture_size: Vector2, height: float, view_width: float) -> Vector2:
	if picture_size.x <= 0.0 or picture_size.y <= 0.0:
		return Vector2.ZERO
	var s: Vector2 = Vector2(picture_size.x * height / picture_size.y, height)
	var max_w: float = view_width * MAX_WIDTH_SHARE
	if s.x > max_w:
		s = Vector2(max_w, max_w * picture_size.y / picture_size.x)
	return s


## The on-screen size of word picture `key` at `height` pixels tall on a view `view_width` wide (fit_size).
## Vector2.ZERO for an unknown key or a picture that is not in the game yet.
static func display_size(key: String, height: float, view_width: float) -> Vector2:
	var tex: Texture2D = UiArt.texture(key)
	if tex == null or tex.get_height() <= 0:
		return Vector2.ZERO
	return fit_size(Vector2(tex.get_size()), height, view_width)


## The font size that makes `text` `height` tall (the font's line height) and at most 85% of `view_width` wide.
static func text_font_size(text: String, height: float, view_width: float) -> int:
	var font: Font = UiKit.font()
	var s: int = maxi(roundi(height), 8)
	while s > 8 and font.get_height(s) > height:
		s -= 1
	while s > 8 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x + s * TEXT_OUTLINE_SHARE * 2.0 > view_width * MAX_WIDTH_SHARE:
		s -= 1
	return s


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # taps go straight through to the board
	_picture = TextureRect.new()
	_picture.name = "Word"
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.visible = false
	add_child(_picture)
	_text = UiKit.label("", int(HEIGHT))
	_text.name = "WordText"
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.add_theme_color_override("font_color", TEXT_GOLD)
	_text.add_theme_color_override("font_outline_color", TEXT_OUTLINE)
	_text.add_theme_color_override("font_shadow_color", TEXT_RED)
	_text.visible = false
	add_child(_text)


## Pops word `key` in, centred on `centre` (in this node's coordinates). An unknown key shows nothing.
func show_word(key: String, centre: Vector2) -> void:
	if _picture == null:
		return
	var view_w: float = size.x if size.x > 0.0 else UiLayout.DESIGN_SIZE.x
	var node: Control = null
	var s: Vector2 = display_size(key, HEIGHT, view_w)
	if s != Vector2.ZERO:
		_picture.texture = UiKit.resized(key, Vector2i(roundi(s.x), roundi(s.y)))   # smooth at this size
		node = _picture
	elif FALLBACK_TEXT.has(key):
		var words: String = String(FALLBACK_TEXT[key])
		var fs: int = text_font_size(words, HEIGHT, view_w)
		_text.text = words
		_text.add_theme_font_size_override("font_size", fs)
		_text.add_theme_constant_override("outline_size", roundi(fs * TEXT_OUTLINE_SHARE))
		_text.add_theme_constant_override("shadow_offset_x", 0)
		_text.add_theme_constant_override("shadow_offset_y", roundi(fs * TEXT_SHADOW_SHARE))
		_text.add_theme_constant_override("shadow_outline_size", roundi(fs * TEXT_OUTLINE_SHARE))
		s = Vector2(view_w * MAX_WIDTH_SHARE, HEIGHT)
		node = _text
	else:
		return
	if _tween != null:
		_tween.kill()
	if _shown != null and _shown != node:
		_shown.visible = false
	_shown = node
	node.size = s
	node.position = centre - s / 2.0
	node.pivot_offset = s / 2.0
	node.scale = Vector2.ONE * START_SCALE
	node.modulate.a = 0.0
	node.visible = true
	_tween = create_tween()
	_tween.tween_property(node, "scale", Vector2.ONE, POP_IN).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(node, "modulate:a", 1.0, POP_IN)
	_tween.tween_interval(HOLD)
	_tween.tween_property(node, "modulate:a", 0.0, FADE_OUT)
	_tween.tween_callback(_on_faded)


func _on_faded() -> void:
	if _shown != null:
		_shown.hide()
	word_hidden.emit()


## Hides the word at once (a new level, a pop-up).
func clear() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	if is_showing():
		_shown.visible = false
		word_hidden.emit()


func is_showing() -> bool:
	return _shown != null and _shown.visible
