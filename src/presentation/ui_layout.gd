# Pure layout maths for a portrait phone that also works on an iPad: where the board and the one-line top bar go, how a full-screen
# picture covers the view, and where the story dialogue box sits. Sizes are in design pixels (base 1080 x 1920).
# Check: run tests/greybox/test_ui_layout.gd; F5 the greybox scene and resize the window.
class_name UiLayout
extends RefCounted

const DESIGN_SIZE: Vector2 = Vector2(1080, 1920)
const BOARD_CELLS: int = 9            # the widest board the layout is made for
const CELL_SIZE: float = 112.0        # 9 x 112 = 1008 px, about 1068 with the frame
const FRAME_THICKNESS: float = 30.0   # UI_FRAME's 60 px margin drawn at half size

const DIALOGUE_SIZE: Vector2 = Vector2(940, 320)   # handoff section 18
const DIALOGUE_BOTTOM: float = 110.0      # gap under the box on the 1080 x 1920 picture
const DIALOGUE_MIN_BOTTOM: float = 40.0   # never closer to the view's bottom edge than this
const SCENE_BOX_SIZE: Vector2 = Vector2(940, 420)   # story scenes (level 25), owner decision 20 Dec 2026
const SCENE_BOX_BOTTOM: float = 60.0      # gap under the scene box on the 1080 x 1920 picture

## PROVISIONAL (AI, 20 Dec): top bar sizes. Each text plate gets 29% of the room left after the pause button
## and gaps, the coin plate the rest (about 42%), so a 6-digit balance fits.
const BAR_HEIGHT: float = 116.0
const BAR_MARGIN: float = 24.0
const BAR_GAP: float = 14.0
const BAR_TEXT_SHARE: float = 0.29


## The board's square-celled rectangle, centred in the view. Cells are CELL_SIZE, made smaller only when the
## board plus its frame would not fit the view's width.
static func board_rect(view: Vector2, width: int, height: int) -> Rect2:
	var w: int = maxi(width, 1)
	var h: int = maxi(height, 1)
	var cell: float = minf(CELL_SIZE, (view.x - 2.0 * FRAME_THICKNESS) / float(w))
	var size: Vector2 = Vector2(w, h) * cell
	return Rect2((view - size) / 2.0, size)


## Where a full-screen picture of size `picture` goes so it covers the whole view, keeping its shape:
## on a wider view the top and bottom are cut off, on a taller view the sides.
static func cover_rect(picture: Vector2, view: Vector2) -> Rect2:
	var scale: float = maxf(view.x / picture.x, view.y / picture.y)
	var size: Vector2 = picture * scale
	return Rect2((view - size) / 2.0, size)


## The story dialogue box: 940 x 320, centred sideways, 110 px above the bottom of the background picture,
## but never closer than 40 px to the bottom of the view (on an iPad the picture's bottom is cut off).
static func dialogue_box_rect(view: Vector2) -> Rect2:
	var picture: Rect2 = cover_rect(DESIGN_SIZE, view)
	var cut_off: float = maxf(picture.end.y - view.y, 0.0)
	var gap: float = maxf(DIALOGUE_BOTTOM - cut_off, DIALOGUE_MIN_BOTTOM)
	var x: float = (view.x - DIALOGUE_SIZE.x) / 2.0
	return Rect2(Vector2(x, view.y - gap - DIALOGUE_SIZE.y), DIALOGUE_SIZE)


## The box of a full-screen story scene (level 25, owner decision 20 Dec 2026): 940 x 420, centred sideways,
## 60 px above the bottom of the background picture, never closer than 40 px to the view's bottom edge.
static func scene_box_rect(view: Vector2) -> Rect2:
	var picture: Rect2 = cover_rect(DESIGN_SIZE, view)
	var cut_off: float = maxf(picture.end.y - view.y, 0.0)
	var gap: float = maxf(SCENE_BOX_BOTTOM - cut_off, DIALOGUE_MIN_BOTTOM)
	var x: float = (view.x - SCENE_BOX_SIZE.x) / 2.0
	return Rect2(Vector2(x, view.y - gap - SCENE_BOX_SIZE.y), SCENE_BOX_SIZE)


## The one-line top bar (owner decision, 20 Dec 2026), left to right: "pause" (square), "level" and "moves"
## (same width), "coins" (wider). All rects sit at y = 0 and share one height. `width` is the view's width; on a
## view wider than the 1080 design the bar keeps the design width, centred (PROVISIONAL, AI 20 Dec: lines it up
## with the board on an iPad).
static func top_bar(width: float) -> Dictionary:
	var bar_w: float = minf(width, DESIGN_SIZE.x)
	var left: float = (width - bar_w) / 2.0 + BAR_MARGIN
	var h: float = BAR_HEIGHT
	var room: float = bar_w - 2.0 * BAR_MARGIN - h - 3.0 * BAR_GAP   # what the three plates share
	var plate_w: float = floorf(room * BAR_TEXT_SHARE)
	var coins_w: float = room - 2.0 * plate_w
	var pause: Rect2 = Rect2(left, 0.0, h, h)
	var level: Rect2 = Rect2(pause.end.x + BAR_GAP, 0.0, plate_w, h)
	var moves: Rect2 = Rect2(level.end.x + BAR_GAP, 0.0, plate_w, h)
	var coins: Rect2 = Rect2(moves.end.x + BAR_GAP, 0.0, coins_w, h)
	return {"pause": pause, "level": level, "moves": moves, "coins": coins}
