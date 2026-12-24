# The combo word over the board is REMOVED (IR-191, owner round 10 item 5): "Great!", "Amazing!" and "Legendary!" never show.
# What stays: the cascade counter (logic) and the size helpers. show_word() shows nothing and word_key() is always "".
# Presentation only. Check: tests/presentation/test_no_callouts_ir191.gd and tests/presentation/test_combo_callout.gd.
class_name ComboCallout
extends Control

signal word_hidden   # kept so older code compiles; never emitted any more

## Every word was drawn this tall in design pixels (1080 wide screen); kept for the size helpers.
const HEIGHT: float = 204.0
## A word is never wider than 85% of the view (it shrinks, shape kept).
const MAX_WIDTH_SHARE: float = 0.85
const TEXT_OUTLINE_SHARE: float = 0.12   # outline thickness as a share of the font size

## How many words were ever made visible. IR-191: stays 0.
static var shown_total: int = 0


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


## IR-191: no combo word at any cascade count, so the key is always "".
static func word_key(_cascades: int) -> String:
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


## IR-191: shows nothing, whatever the key.
func show_word(_key: String, _centre: Vector2) -> void:
	return


## Nothing to hide any more; kept for the callers.
func clear() -> void:
	return


func is_showing() -> bool:
	return false
