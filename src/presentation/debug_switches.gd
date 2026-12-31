# The four DRAWING-ONLY debug switches of IR-360, all off by default. They never touch the rules, the events or the plan; the view and the
# project settings read them. The owner can tick them in the debug panel (Settings screen of a debug build).
# Check: run tests/presentation/test_shiver_tool_ir360.gd in GUT.
class_name DebugSwitches
extends RefCounted

## Piece pictures are drawn with trilinear filtering and mipmaps (smoother when a piece is drawn smaller than its picture).
static var PIECE_MIPMAPS: bool = true
## A piece is drawn on a whole screen pixel, so a slow slide does not shimmer between pixels.
static var PIECE_PIXEL_SNAP: bool = false
## A piece that lands and falls again continues from where it is (see LandingGuard), never jumps back to a stale start.
static var LANDING_SETTLE_GUARD: bool = false
## The game draws at most 60 frames a second, so a 120 Hz phone does not alternate frame lengths.
static var FPS_CAP_60: bool = false
## Counts every change of a switch, so a view can notice (it polls this number) and redraw.
static var version: int = 0


## The texture filter a piece picture uses with the current switch (mipmaps need the trilinear one).
static func piece_filter() -> int:
	return CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if PIECE_MIPMAPS else CanvasItem.TEXTURE_FILTER_LINEAR


## A position as drawn: rounded to a whole pixel when PIECE_PIXEL_SNAP is on.
static func snapped_position(p: Vector2) -> Vector2:
	return p.round() if PIECE_PIXEL_SNAP else p


## Applies FPS_CAP_60 to the engine (60 when on; 0 = no cap when off). Called when the switch is ticked and at start.
static func apply_fps_cap() -> void:
	Engine.max_fps = 60 if FPS_CAP_60 else 0


## Applies the switches that live on the window: the 60 fps cap and snapping 2D drawing to whole pixels (PIECE_PIXEL_SNAP). `viewport` may be null.
static func apply_to(viewport: Viewport) -> void:
	apply_fps_cap()
	if viewport != null:
		viewport.snap_2d_transforms_to_pixel = PIECE_PIXEL_SNAP
		viewport.snap_2d_vertices_to_pixel = PIECE_PIXEL_SNAP
