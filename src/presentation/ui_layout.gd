# Pure layout maths for a portrait phone that also works on an iPad: where the board goes, how a full-screen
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
