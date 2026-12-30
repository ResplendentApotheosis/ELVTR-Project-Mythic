# GUT tests for IR-296 (NEW 28 Dec 2026, owner playtest section 3 note on row S11, "a bell came out before the red lantern had left its place"): in a cell where a lantern has just been lit the order is
# the lantern's picture begins to lift away first, then a piece may start moving into the cell, and at no frame does a piece picture overlap the floating lantern by more than a quarter of a cell.
# CHANGES IR-273 (2) and its test 2 (see test_lantern_v2_plan_ir271.gd). PRESENTATION ONLY: events, goal count and removal from the model are unchanged. Default OQ-376 (a) option A.
# API (existing): PictureTimeline.lantern_floats_at(steps, t) -> [{cell, key, alpha, scale, rise_cells}], PictureTimeline.all_pictures_at(steps, t, before) -> [{id, kind, layer, cell, home, scale ...}].
# CHANGED 30 Dec 2026 (IR-367 (3a), OQ-393 option A, owner confirmed): the piece may start early; it overlaps the cell by 25 percent or less ONLY while the lantern is at full alpha (measured at the piece's centre);
# no "drawn over 25 percent in the frame after the float's last frame"; instead `bare` is 0 in every frame of the cell. (Was 29 Dec: a piece enters no earlier than the float's LAST frame; the float rises at most 0.25 cell; no piece in the lantern cell while it draws; overlap with the float <= 0.25 (+0.02) at every frame.
# Check: run res://tests/presentation/test_lantern_order_ir296.gd.
extends GutTest

const L := preload("res://tests/helpers/lantern_v2.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const ST := preload("res://tests/helpers/stuck.gd")
const PB := preload("res://tests/helpers/picture_bare.gd")
const FRAME: float = 1.0 / 60.0


## First time (in half frames) the float of the lantern on `cell` is drawn, or INF.
func _float_first(steps: Array, cell: Vector2i, until: float) -> float:
	var t: float = 0.0
	while t <= until:
		for p in PictureTimeline.lantern_floats_at(steps, t):
			if (p.cell as Vector2i) == cell:
				return t
		t += FRAME / 2.0
	return INF


## First time a live piece picture is on its way INTO `cell` (layer moving, home = the cell), or INF.
func _piece_enter(steps: Array, before: Dictionary, cell: Vector2i, until: float) -> float:
	var t: float = 0.0
	while t <= until:
		for p in PictureTimeline.all_pictures_at(steps, t, before):
			if String(p.layer) == "moving" and (p.home as Vector2i) == cell:
				return t
		t += FRAME / 2.0
	return INF


## Worst overlap share between a live piece picture and any floating lantern picture over the whole plan.
func _worst_overlap(steps: Array, before: Dictionary, until: float, only_entering: bool = false, from: float = 0.0) -> float:
	var worst: float = 0.0
	var t: float = from
	while t <= until:
		for f in PictureTimeline.lantern_floats_at(steps, t):
			var at: Vector2 = Vector2(f.cell) - Vector2(0.0, float(f.rise_cells))
			for p in PictureTimeline.all_pictures_at(steps, t, before):
				var layer: String = String(p.layer)
				if (layer == "standing" or layer == "moving") and (not only_entering or (layer == "moving" and (p.home as Vector2i) == (f.cell as Vector2i))) and not bool(p.get("hidden", false)) and float(p.scale) > 0.5:
					worst = maxf(worst, ST.overlap(p.cell, at))
		t += FRAME
	return worst


func _play_top_row() -> Dictionary:
	var b: BoardModel = L.board_with([[4, 0, 0, "R"]])
	b.set_piece(3, 0, "plain", "P1")
	BB.put(b, "R", [[3, 0], [3, 1], [2, 2]])
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = MatchResolver.swap(b, Vector2i(2, 2), Vector2i(3, 2))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	return {"events": events, "steps": steps, "before": before, "board": b}


func test_IR296_T1_S11_a_red_lantern_lit_with_a_bell_above_it_lifts_before_the_bell_falls_in_and_they_never_overlap() -> void:
	var b: BoardModel = L.board_with([[4, 4, 0, "R"]])
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = L.match_beside(b, "R")
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	assert_eq(L.count(events, "lantern_lit"), 1, "precondition: the lantern is lit")
	var end: float = AnimationSteps.total_duration(steps) + 0.8
	_check_cell(steps, before, C44(), end, "S11", BoardSnapshot.piece_grid(b))


func test_IR296_T2_a_lantern_lit_in_the_top_row_lifts_before_the_refill_spawns_into_its_cell() -> void:
	var r: Dictionary = _play_top_row()
	assert_eq(L.count(r.events, "lantern_lit"), 1, "precondition: the top-row lantern is lit")
	var end: float = AnimationSteps.total_duration(r.steps) + 0.8
	_check_cell(r.steps, r.before, Vector2i(4, 0), end, "top row", BoardSnapshot.piece_grid(r.board))


func test_IR296_T3_two_lanterns_lit_by_one_match_each_lift_before_the_piece_into_their_own_cell() -> void:
	var b: BoardModel = L.board_with([[4, 4, 0, "R"], [4, 5, 0, "R"]])
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = L.match_beside(b, "R")
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	assert_eq(L.count(events, "lantern_lit"), 2, "precondition: both lanterns are lit")
	var end: float = AnimationSteps.total_duration(steps) + 0.8
	for cell in [Vector2i(4, 4), Vector2i(4, 5)]:
		_check_cell(steps, before, cell, end, str(cell), BoardSnapshot.piece_grid(b))


func test_IR296_T4_the_goal_count_removal_and_events_are_unchanged() -> void:
	var b: BoardModel = L.board_with([[4, 4, 0, "R"]])
	var events: Array[BoardEvent] = L.match_beside(b, "R")
	var again_board: BoardModel = L.board_with([[4, 4, 0, "R"]])
	var again: Array[BoardEvent] = L.match_beside(again_board, "R")
	assert_eq(events.size(), again.size(), "the same events with the plan built or not")
	assert_null(b.get_content(4, 4), "the model removed the lantern as soon as it was lit (IR-74)")
	var before: Dictionary = BoardSnapshot.piece_grid(again_board)
	AnimationSteps.build(again, before, again_board)
	assert_null(again_board.get_content(4, 4), "building the plan changes nothing")


func C44() -> Vector2i:
	return Vector2i(4, 4)


## CHANGED 30 Dec 2026 (IR-367 (3a), IR-296, OQ-393 option A): the float is drawn and rises at most 0.25 cell for 0.22 to 0.25 s; while the lantern is at FULL ALPHA no piece's centre is inside the cell (or the
## floating box) by more than 0.25 of a cell; afterwards the piece may enter and overlap the fading lantern; `bare` is 0 in every frame of the cell. (Dropped: "a piece covers over 25 percent in the frame after the float's last frame".)
func _check_cell(steps: Array, before: Dictionary, cell: Vector2i, end: float, tag: String, after: Dictionary) -> void:
	var span: Dictionary = L.float_span(steps, cell, end)
	var enter: float = L.piece_enter(steps, before, cell, end)
	assert_lt(float(span.first), INF, "%s: the float is drawn" % tag)
	assert_lt(enter, INF, "%s: a piece comes into the cell" % tag)
	assert_lte(float(span.worst_rise), 0.25 + 0.0001, "%s: the float rises at most 0.25 cell (got %.3f)" % [tag, span.worst_rise])
	var dur: float = float(span.last) - float(span.first)
	assert_between(dur, 0.22 - 0.02, 0.25 + 0.02, "%s: the float lasts 0.22 s to 0.25 s (OWNER DECISION 29 Dec 2026; got %.3f)" % [tag, dur])
	var w: Dictionary = L.worst_centre_depth_full_alpha(steps, before, cell, end)
	assert_gt(int(w.frames), 0, "%s: the full-alpha phase has frames to measure" % tag)
	assert_lte(float(w.in_cell), 0.25 + 0.02, "%s: at full alpha no piece's centre is inside the cell by more than 0.25 (got %.3f)" % [tag, w.in_cell])
	assert_lte(float(w.with_float), 0.25 + 0.02, "%s: at full alpha no piece's centre is inside the floating box by more than 0.25 (got %.3f)" % [tag, w.with_float])
	var m: Dictionary = PB.measure(steps, before, after)
	assert_almost_eq(PB.bare_of(m, cell), 0.0, 0.0001, "%s: `bare` is 0 in every frame of the lantern's cell (IR-367)" % tag)
