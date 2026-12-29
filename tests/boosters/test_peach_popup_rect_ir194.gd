# GUT tests for IR-194 (8) and its test cases 7 to 9 (owner round 10 answer on OQ-275, 24 Dec 2026): the Peach Toss pop-up never intersects any of the four arrows.
# The owner: "Peach Toss pop-up must not cover an arrow; move the pop-up if it does".
# NEW API (tests/API_CONTRACT.md section 50.3): static func GreyboxPopups.peach_toss_popup_rect(cell: Vector2i, screen_size: Vector2) -> Rect2
#   (scenes/greybox/greybox_popups.gd). A pure function of the tapped cell and the VIEW size (the five viewports of IR-161: 1080x2337, 1080x2400, 1080x1920, 1334x1920, 1440x1920 for the windows
#   390x844, 360x800, 540x960, 820x1180, 768x1024); it uses the same layout as the built level screen (it may call UiLayout / the HUD maths), draws no random number and gives the same Rect2
#   for the same arguments. The rect is the pop-up's OUTER box (its 4 choices and frame). It must lie fully on screen, cover no booster button and no prompt band (IR-161: the band from the
#   board frame's bottom edge to the booster row's top), and not intersect any arrow of the four lines.
# The arrows are rebuilt HERE from BoosterService.peach_line_cells and the REAL scene's cell rectangles (so the test does not trust the function's own layout):
#   band = an oriented rectangle one cell wide along the line, running from the first covered cell's outer edge to the last covered cell's outer edge;
#   arrowheads = a triangle at each end: base on the band's end edge, half the cell wide each side, tip half a cell beyond; a line that covers one cell is a marked cell (one cell square) only.
#   Intersection is tested on exact convex polygons (separating axes), not on bounding boxes; touching along an edge (under 0.5 px of overlap) is not an intersection.
# OQ-281 (open, default): when NO spot on a screen avoids every arrow, the nearest spot with the least overlap is used and the test REPORTS the size instead of failing. The test finds out by
#   searching the screen on a 12 px grid for any valid spot when the function's own spot fails, so a function that gives up too early still fails.
# Check: run res://tests/boosters/test_peach_popup_rect_ir194.gd.
extends GutTest

const R9 := preload("res://tests/helpers/round9.gd")
const POPUPS: String = "res://scenes/greybox/greybox_popups.gd"
const SIZES: Array[Vector2] = [Vector2(1080, 1080.0 * 915.0 / 412.0), Vector2(1920.0 * 538.0 / 802.0, 1920), Vector2(1080, 1080.0 * 844.0 / 390.0), Vector2(1080, 2400), Vector2(1080, 1920), Vector2(1920.0 * 820.0 / 1180.0, 1920), Vector2(1920.0 * 768.0 / 1024.0, 1920)]   # 412x915 and 538x802 are the primary sizes (29 Dec 2026)
const NAMES: Array[String] = ["412x915", "538x802", "390x844", "360x800", "540x960", "820x1180", "768x1024"]
const DIRS: Dictionary = {"row": Vector2(1, 0), "col": Vector2(0, 1), "diag_down_right": Vector2(1, 1), "diag_down_left": Vector2(-1, 1)}
const BOOSTERS: Array[String] = ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]


func _popup_rect(cell: Vector2i, vp: Vector2) -> Variant:
	var script: Script = load(POPUPS) as Script
	if script == null or not script.has_script_method("peach_toss_popup_rect"):
		fail_test("missing API: GreyboxPopups.peach_toss_popup_rect(cell, screen_size) -> Rect2 (tests/API_CONTRACT.md section 50.3)")
		return null
	return script.call("peach_toss_popup_rect", cell, vp)


## The scene at viewport `vp` on level 29 with Peach Toss unlocked. Returns {"scene", "path", "board", "grid", "cs", "band", "boosters", "screen"}.
func _open(vp: Vector2) -> Dictionary:
	var extra: Dictionary = {"coins": 1000, "hero_unlocked": ["hoof_tap", "tail_slam", "peach_toss"], "booster_uses": {"hoof_tap": 2, "tail_slam": 2, "peach_toss": 0},
		"booster_tutorial_done": ["hoof_tap", "tail_slam", "peach_toss"]}
	var made: Dictionary = await R9.open_scene(self, 29, vp, extra)
	var scene: Control = made.scene
	var session: LevelSession = scene.get("session")
	var grid: Node2D = scene.get("board_grid") as Node2D
	var hud: Object = scene.get("hud")
	var frame: Rect2 = (scene.get("board_frame") as Control).get_global_rect()
	var top: float = float(hud.call("booster_bar_top"))
	var buttons: Array[Rect2] = []
	for b in BOOSTERS:
		var r: Rect2 = hud.call("booster_rect", b)
		if r.size.x > 0.0 and r.size.y > 0.0:
			buttons.append(r)
	return {"scene": scene, "path": made.path, "board": session.board(), "grid": grid, "cs": float(grid.get("cell_size")),
		"band": Rect2(0.0, frame.end.y, vp.x, maxf(top - frame.end.y, 0.0)), "boosters": buttons, "screen": Rect2(Vector2.ZERO, vp)}


func _cell_centre(o: Dictionary, c: Vector2i) -> Vector2:
	var grid: Node2D = o.grid
	return grid.to_global((Vector2(c) + Vector2(0.5, 0.5)) * float(o.cs))


## The arrows of the four lines through `cell` as an Array of {"line", "polys": Array[PackedVector2Array], "marked": bool}.
func _arrows(o: Dictionary, cell: Vector2i) -> Array:
	var out: Array = []
	var cs: float = float(o.cs)
	for line in BoosterService.PEACH_LINES:
		var d: Vector2 = (DIRS[line] as Vector2).normalized()
		var cells: Array[Vector2i] = BoosterService.peach_line_cells(o.board, cell, line)
		var first: Vector2 = Vector2.ZERO
		var last: Vector2 = Vector2.ZERO
		var lo: float = INF
		var hi: float = -INF
		for c in cells:
			var p: Vector2 = _cell_centre(o, c)
			var t: float = p.dot(d)
			if t < lo:
				lo = t
				first = p
			if t > hi:
				hi = t
				last = p
		var polys: Array[PackedVector2Array] = []
		if cells.size() <= 1:
			var m: Vector2 = _cell_centre(o, cell)
			polys.append(_oriented(m, m, Vector2(1, 0), cs * 0.5, cs * 0.5))
			out.append({"line": line, "polys": polys, "marked": true})
			continue
		polys.append(_oriented(first, last, d, cs * 0.5, cs * 0.5))
		var n: Vector2 = Vector2(-d.y, d.x)
		for sgn in [-1.0, 1.0]:
			var end: Vector2 = last if sgn > 0.0 else first
			var base: Vector2 = end + d * sgn * (cs * 0.5)
			polys.append(PackedVector2Array([base + n * cs * 0.5, base - n * cs * 0.5, base + d * sgn * cs * 0.5]))
		out.append({"line": line, "polys": polys, "marked": false})
	return out


## A rectangle along d from `a` to `b`, `ext` longer at each end, `half_w` each side.
func _oriented(a: Vector2, b: Vector2, d: Vector2, ext: float, half_w: float) -> PackedVector2Array:
	var n: Vector2 = Vector2(-d.y, d.x)
	var p0: Vector2 = a - d * ext
	var p1: Vector2 = b + d * ext
	return PackedVector2Array([p0 + n * half_w, p1 + n * half_w, p1 - n * half_w, p0 - n * half_w])


func _rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## Convex polygons overlap by more than 0.5 px on every separating axis (so an edge touch is not a hit).
func _hit(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for poly in [a, b]:
		for i in range(poly.size()):
			var e: Vector2 = poly[(i + 1) % poly.size()] - poly[i]
			var axis: Vector2 = Vector2(-e.y, e.x).normalized()
			var amin: float = INF
			var amax: float = -INF
			var bmin: float = INF
			var bmax: float = -INF
			for p in a:
				amin = minf(amin, p.dot(axis))
				amax = maxf(amax, p.dot(axis))
			for p in b:
				bmin = minf(bmin, p.dot(axis))
				bmax = maxf(bmax, p.dot(axis))
			if minf(amax, bmax) - maxf(amin, bmin) <= 0.5:
				return false
	return true


## "" when `r` is a valid spot: fully on screen, off the booster buttons and the prompt band, and clear of every arrow; else the first problem.
func _problem(o: Dictionary, arrows: Array, r: Rect2) -> String:
	var screen: Rect2 = o.screen
	if r.position.x < screen.position.x - 0.5 or r.position.y < screen.position.y - 0.5 or r.end.x > screen.end.x + 0.5 or r.end.y > screen.end.y + 0.5:
		return "not fully on screen %s" % r
	for b in o.boosters:
		if r.intersection(b).get_area() > 1.0:
			return "covers a booster button %s" % b
	var band: Rect2 = o.band
	if band.size.y > 0.0 and r.intersection(band).get_area() > 1.0:
		return "covers the prompt band %s" % band
	var poly: PackedVector2Array = _rect_poly(r)
	for a in arrows:
		for p in a.polys:
			if _hit(poly, p):
				return "intersects the %s arrow" % a.line
	return ""


## True when ANY valid spot of the same size exists (12 px grid over the screen). Only called when the function's own spot failed.
func _any_spot(o: Dictionary, arrows: Array, size: Vector2) -> bool:
	var screen: Rect2 = o.screen
	var y: float = 0.0
	while y + size.y <= screen.end.y:
		var x: float = 0.0
		while x + size.x <= screen.end.x:
			if _problem(o, arrows, Rect2(Vector2(x, y), size)) == "":
				return true
			x += 12.0
		y += 12.0
	return false


func _playable(board: BoardModel) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(board.height):
		for x in range(board.width):
			if board.is_playable(x, y):
				cells.append(Vector2i(x, y))
	return cells


# ---------------------------------------------------------------- IR-194 test 7

func test_IR194_T7_for_every_playable_cell_and_each_of_the_five_sizes_the_popup_rect_clears_all_four_arrows() -> void:
	var moved_report: Array[String] = []
	var impossible: Array[String] = []
	var checked_total: int = 0
	for i in range(SIZES.size()):
		var o: Dictionary = await _open(SIZES[i])
		var moved: int = 0
		for cell in _playable(o.board):
			var got: Variant = _popup_rect(cell, SIZES[i])
			if got == null:
				R9.cleanup(o.path)
				return
			var r: Rect2 = got
			var arrows: Array = _arrows(o, cell)
			var why: String = _problem(o, arrows, r)
			if why != "":
				if _any_spot(o, arrows, r.size):
					assert_eq(why, "", "%s cell %s: a clear spot exists but the function gave %s" % [NAMES[i], cell, r])
				else:
					impossible.append("%s %s" % [NAMES[i], cell])   # OQ-281 default: reported, not failed
			moved += 1
			checked_total += 1
		moved_report.append("%s: %d cells checked" % [NAMES[i], moved])
		R9.cleanup(o.path)
		if get_fail_count() > 8:
			return
	gut.p("IR-194 (8) cells checked per size: %s" % " | ".join(PackedStringArray(moved_report)))
	assert_gt(checked_total, 0, "cells were checked (the test is not vacuous)")
	assert_eq(impossible, [] as Array[String], "CHANGED 24 Dec 2026: the build finds a clear spot for every cell on every size, so no size needed the OQ-281 fallback")
	if not impossible.is_empty():
		gut.p("OQ-281: no arrow-free spot exists for %d (size, cell) pairs, the nearest least-overlap spot is used: %s" % [impossible.size(), ", ".join(PackedStringArray(impossible.slice(0, 20)))])


# ---------------------------------------------------------------- IR-194 test 8

func test_IR194_T8_tapping_the_middle_cell_moves_the_popup_off_its_default_spot_deterministically() -> void:
	for i in range(SIZES.size()):
		var o: Dictionary = await _open(SIZES[i])
		var cell: Vector2i = Vector2i(4, 4)
		var a: Variant = _popup_rect(cell, SIZES[i])
		var b: Variant = _popup_rect(cell, SIZES[i])
		if a == null:
			R9.cleanup(o.path)
			return
		var r: Rect2 = a
		assert_eq(r, b, "%s: the same call twice gives the same rect" % NAMES[i])
		# The default spot as built: right of the tapped cell, centred on it (the old _show_line_popup); it lies on the row band.
		var cs: float = float(o.cs)
		var c: Vector2 = _cell_centre(o, cell)
		var default_rect: Rect2 = Rect2(Vector2(c.x + cs * 0.5, c.y - r.size.y * 0.5), r.size)
		var arrows: Array = _arrows(o, cell)
		var on_row: bool = false
		for p in (arrows[0].polys as Array):
			if _hit(_rect_poly(default_rect), p):
				on_row = true
		assert_true(on_row, "%s: precondition: the default spot lies on the row band" % NAMES[i])
		assert_ne(r, default_rect, "%s: so the pop-up has been moved" % NAMES[i])
		var why: String = _problem(o, arrows, r)
		if why != "" and not _any_spot(o, arrows, r.size):
			gut.p("OQ-281: %s middle cell: no arrow-free spot exists, nearest least-overlap spot used (%s)" % [NAMES[i], why])
		else:
			assert_eq(why, "", "%s: fully on screen, off the booster row and the prompt band, clear of the arrows" % NAMES[i])
		R9.cleanup(o.path)


# ---------------------------------------------------------------- IR-194 test 9

func test_IR194_T9_tapping_the_corner_the_slash_line_is_a_marked_cell_and_the_popup_clears_it_and_the_other_three() -> void:
	for i in range(SIZES.size()):
		var o: Dictionary = await _open(SIZES[i])
		var board: BoardModel = o.board
		var corner: Vector2i = Vector2i(8, 8)
		if not board.is_playable(8, 8):
			R9.cleanup(o.path)
			continue
		assert_eq(BoosterService.peach_line_cells(board, corner, "diag_down_left").size(), 1, "%s: the / line through (8,8) covers only (8,8)" % NAMES[i])
		var arrows: Array = _arrows(o, corner)
		var marked: int = 0
		for a in arrows:
			if bool(a.marked):
				marked += 1
		assert_eq(marked, 1, "%s: that line is drawn as a marked cell" % NAMES[i])
		var got: Variant = _popup_rect(corner, SIZES[i])
		if got == null:
			R9.cleanup(o.path)
			return
		var r: Rect2 = got
		var why: String = _problem(o, arrows, r)
		if why != "" and not _any_spot(o, arrows, r.size):
			gut.p("OQ-281: %s corner: no arrow-free spot exists (%s)" % [NAMES[i], why])
		else:
			assert_eq(why, "", "%s: clear of the marked cell and the other three arrows" % NAMES[i])
		R9.cleanup(o.path)


# ---------------------------------------------------------------- the built scene uses the function

func test_IR194_T9b_the_open_popup_of_the_built_scene_sits_where_the_function_says() -> void:
	var o: Dictionary = await _open(SIZES[4])
	var scene: Control = o.scene
	var session: LevelSession = scene.get("session")
	var cell: Vector2i = Vector2i(4, 4)
	assert_true(session.arm_hero_booster("peach_toss"))
	session.use_hero_booster(cell)
	scene.call("_show_line_popup")
	var popup: Control = (scene.get("popups") as Object).get("line_popup") as Control
	var want: Variant = _popup_rect(cell, SIZES[4])
	if want != null and popup != null:
		var r: Rect2 = want
		assert_true(popup.visible, "the pop-up is open")
		assert_almost_eq(popup.get_global_rect().position.x, r.position.x, 1.0, "x as the function says")
		assert_almost_eq(popup.get_global_rect().position.y, r.position.y, 1.0, "y as the function says")
		assert_almost_eq(popup.get_global_rect().size.x, r.size.x, 1.0, "width as the function says")
		assert_almost_eq(popup.get_global_rect().size.y, r.size.y, 1.0, "height as the function says")
	R9.cleanup(o.path)
