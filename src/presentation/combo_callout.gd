# The combo word over the board ("Great!" / "Amazing!" / "Festival!" at 3 / 5 / 8 cascades, GDD Feel, handoff
# section 19). Static helpers count a move's cascade waves and pick the word; the node pops the picture in with
# a quick scale and fade, holds it, then fades it out. Presentation only: it reads events, it changes nothing.
# Check: run tests/presentation/test_combo_callout.gd; F5 the greybox scene and make a move with 3+ cascades.
class_name ComboCallout
extends Control

signal word_hidden   # the word has faded out (or was cleared)

## Every word is drawn this tall in design pixels (1080 wide screen), so the letters look equally big.
## Owner decision, 20 Dec 2026: 20% bigger than the first 170.
const HEIGHT: float = 204.0
## Cascades needed for each word, highest first.
const WORDS: Array[Dictionary] = [
	{"at": 8, "key": "UI_COMBO_FESTIVAL"},
	{"at": 5, "key": "UI_COMBO_AMAZING"},
	{"at": 3, "key": "UI_COMBO_GREAT"},
]
## PROVISIONAL (AI, 20 Dec): pop-in, hold and fade-out times in seconds; the GDD gives no callout timings.
const POP_IN: float = 0.15
const HOLD: float = 0.6
const FADE_OUT: float = 0.25
const START_SCALE: float = 0.6   # the word grows from this size to full size while it fades in

var _picture: TextureRect = null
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


## The on-screen size of word `key` at `height` pixels tall (keeps its shape). Vector2.ZERO for an unknown key.
static func display_size(key: String, height: float) -> Vector2:
	var tex: Texture2D = UiArt.texture(key)
	if tex == null or tex.get_height() <= 0:
		return Vector2.ZERO
	return Vector2(tex.get_width() * height / tex.get_height(), height)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # taps go straight through to the board
	_picture = TextureRect.new()
	_picture.name = "Word"
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.visible = false
	add_child(_picture)


## Pops word `key` in, centred on `centre` (in this node's coordinates). An unknown key shows nothing.
func show_word(key: String, centre: Vector2) -> void:
	var s: Vector2 = display_size(key, HEIGHT)
	if s == Vector2.ZERO or _picture == null:
		return
	if _tween != null:
		_tween.kill()
	_picture.texture = UiKit.resized(key, Vector2i(roundi(s.x), roundi(s.y)))   # smooth at this size
	_picture.size = s
	_picture.position = centre - s / 2.0
	_picture.pivot_offset = s / 2.0
	_picture.scale = Vector2.ONE * START_SCALE
	_picture.modulate.a = 0.0
	_picture.visible = true
	_tween = create_tween()
	_tween.tween_property(_picture, "scale", Vector2.ONE, POP_IN).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_picture, "modulate:a", 1.0, POP_IN)
	_tween.tween_interval(HOLD)
	_tween.tween_property(_picture, "modulate:a", 0.0, FADE_OUT)
	_tween.tween_callback(_on_faded)


func _on_faded() -> void:
	_picture.hide()
	word_hidden.emit()


## Hides the word at once (a new level, a pop-up).
func clear() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	if _picture != null and _picture.visible:
		_picture.visible = false
		word_hidden.emit()


func is_showing() -> bool:
	return _picture != null and _picture.visible
