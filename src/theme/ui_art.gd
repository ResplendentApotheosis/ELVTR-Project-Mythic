# The UI kit's pictures (handoff sections 9, 17 and 19): key -> "res://" path, the 9-slice margins of the pieces
# that stretch, and a cached loader. Pictures only; how they are scaled and drawn lives in UiKit.
# Check: run tests/greybox/test_ui_art_keys.gd; F5 the greybox scene and look at the buttons and pop-ups.
class_name UiArt
extends RefCounted

const TEXTURES: Dictionary = {
	# pop-ups, plates, buttons (normal, pressed, disabled), price badge, board frame
	"UI_PANEL": "res://assets/ui/kit/ui_panel.png",
	"UI_PLATE": "res://assets/ui/kit/ui_plate.png",
	"UI_BTN_RED": "res://assets/ui/kit/ui_btn_red.png",
	"UI_BTN_RED_PRESSED": "res://assets/ui/kit/ui_btn_red_pressed.png",
	"UI_BTN_RED_DISABLED": "res://assets/ui/kit/ui_btn_red_disabled.png",
	"UI_BTN_CREAM": "res://assets/ui/kit/ui_btn_cream.png",
	"UI_BTN_CREAM_PRESSED": "res://assets/ui/kit/ui_btn_cream_pressed.png",
	"UI_BADGE": "res://assets/ui/kit/ui_badge.png",
	"UI_FRAME": "res://assets/ui/kit/ui_frame.png",
	# pieces drawn whole (never stretched)
	"UI_SLOT": "res://assets/ui/kit/ui_slot.png",
	"UI_PAUSE": "res://assets/ui/kit/ui_pause.png",
	"UI_COIN": "res://assets/ui/kit/ui_coin.png",
	"UI_PLUS": "res://assets/ui/kit/ui_plus.png",   # IR-375: the "+" between two pictures on the Combos tab
	"UI_HEART": "res://assets/ui/kit/ui_heart.png",
	"UI_LOCK": "res://assets/ui/kit/ui_lock.png",
	"UI_TICK": "res://assets/ui/kit/ui_tick.png",
	"UI_HAND": "res://assets/ui/kit/ui_hand.png",
	"UI_RIBBON": "res://assets/ui/kit/ui_ribbon.png",
	"UI_BUBBLE": "res://assets/ui/kit/ui_bubble.png",
	# Peach Toss pop-up arrows (section 19)
	"UI_ARROW_ROW": "res://assets/ui/kit/ui_arrow_row.png",
	"UI_ARROW_COL": "res://assets/ui/kit/ui_arrow_col.png",
	"UI_ARROW_DIAG_UP": "res://assets/ui/kit/ui_arrow_diag_up.png",
	"UI_ARROW_DIAG_DOWN": "res://assets/ui/kit/ui_arrow_diag_down.png",
	# combo callout words over the board (section 19); drawn whole, all at one height (ComboCallout)
	"UI_COMBO_GREAT": "res://assets/ui/kit/ui_combo_great.png",
	"UI_COMBO_AMAZING": "res://assets/ui/kit/ui_combo_amazing.png",
	"UI_COMBO_LEGENDARY": "res://assets/ui/kit/ui_combo_legendary.png",   # not in the repo yet: ComboCallout shows text
	# hero booster button icons (section 9); the gold ring is part of the picture
	"booster_hoof_tap": "res://assets/ui/booster_hoof_tap.png",
	"booster_tail_slam": "res://assets/ui/booster_tail_slam.png",
	"booster_peach_toss": "res://assets/ui/booster_peach_toss.png",
	"booster_feather_fan": "res://assets/ui/booster_feather_fan.png",
}

## 9-slice margins [left, top, right, bottom] in pixels of the picture (handoff section 17). Only the pieces
## that stretch are listed. UiKit draws them smaller (UiKit.SCALES), so the corners don't look huge.
const NINE_SLICE: Dictionary = {
	"UI_PANEL": [100, 100, 100, 100],
	"UI_PLATE": [90, 90, 90, 90],
	"UI_BTN_RED": [110, 110, 110, 110],
	"UI_BTN_RED_PRESSED": [110, 110, 110, 110],
	"UI_BTN_RED_DISABLED": [110, 110, 110, 110],
	"UI_BTN_CREAM": [100, 100, 100, 100],
	"UI_BTN_CREAM_PRESSED": [100, 100, 100, 100],
	"UI_BADGE": [130, 0, 130, 0],   # sideways only, or the rounded ends go pointed
	"UI_FRAME": [60, 60, 60, 60],
}

## Peach Toss line (BoosterService.PEACH_LINES, IR-99) -> the arrow that points along it. "diag_down_right"
## runs top-left to bottom-right; "diag_down_left" runs top-right to bottom-left (= bottom-left to top-right).
const LINE_ARROWS: Dictionary = {
	"row": "UI_ARROW_ROW", "col": "UI_ARROW_COL",
	"diag_down_right": "UI_ARROW_DIAG_DOWN", "diag_down_left": "UI_ARROW_DIAG_UP",
}

static var _loaded: Dictionary = {}   # key -> Texture2D, so each file is loaded once


static func has_art(key: String) -> bool:
	return texture(key) != null


## The arrow key for a Peach Toss line, or "" for an unknown line.
static func arrow_key(line: String) -> String:
	return String(LINE_ARROWS.get(line, ""))


## IR-253: the arrow between two neighbouring cells: the row arrow for a horizontal pair, the column arrow for a vertical one ("" otherwise).
static func arrow_key_for_cells(a: Vector2i, b: Vector2i) -> String:
	if a.y == b.y and absi(a.x - b.x) == 1:
		return "UI_ARROW_ROW"
	if a.x == b.x and absi(a.y - b.y) == 1:
		return "UI_ARROW_COL"
	return ""


## The picture for `key`, or null for an unknown key or a missing file.
static func texture(key: String) -> Texture2D:
	if key == "" or not TEXTURES.has(key):
		return null
	if _loaded.has(key):
		return _loaded[key] as Texture2D
	var path: String = String(TEXTURES[key])
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path) as Texture2D
	if tex != null:
		_loaded[key] = tex
	return tex
