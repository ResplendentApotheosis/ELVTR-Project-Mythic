# GUT tests for IR-132 (juice pass): several Cranes fly at the same time, each on a curved path with its own trail.
# Presentation only; every test checks the events equal a logic-only run. New fields on "crane_takeoff" fire steps
# (tests/API_CONTRACT.md, section 40.4): "curve": Array[Vector2] (cell units, 3 or more), "trail": float seconds >= 0.15.
# New function: AnimationSteps.flight_curve(from: Vector2i, to: Vector2i) -> Array[Vector2].
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const P := preload("res://tests/helpers/pace.gd")   # CHANGED 28 Dec 2026 (IR-285): flight 0.40-0.80 s is 0.46-0.92 s, launch gap 0.10 s is 0.115 s
const AS_PATH: String = "res://src/presentation/animation_steps.gd"
const EPS: float = 0.0001


## Distance of point p from the straight line through a and b.
func _off_line(p: Vector2, a: Vector2, b: Vector2) -> float:
	var d: Vector2 = b - a
	if d.length() < EPS:
		return p.distance_to(a)
	return absf(d.cross(p - a)) / d.length()


func _check_flight(s: Dictionary, label: String) -> void:
	assert_between(float(s.duration), P.s(0.40) - EPS, P.s(0.80) + EPS, "%s lasts 0.46 to 0.92 s (IR-132 x PACE_FACTOR)" % label)
	assert_gte(float(s.get("trail", 0.0)), 0.15 - EPS, "%s has a trail of at least 0.15 s" % label)
	var curve: Array = s.get("curve", [])
	assert_gte(curve.size(), 3, "%s is drawn at 3 or more positions" % label)
	if curve.size() < 3:
		return
	var from: Vector2 = Vector2(s.from)
	var to: Vector2 = Vector2(s.to)
	assert_eq(curve[0], from, "%s starts at from" % label)
	assert_eq(curve[curve.size() - 1], to, "%s ends at to" % label)
	var cells: int = maxi(absi(s.to.x - s.from.x), absi(s.to.y - s.from.y))
	if cells > 1:
		var worst: float = 0.0
		for p in curve:
			worst = maxf(worst, _off_line(p, from, to))
		assert_gte(worst, 0.25 - EPS, "%s is curved (some position is 0.25 cell off the straight line)" % label)


func test_IR132_crane_plus_crane_three_flights_overlap_with_trails_and_curves() -> void:
	var r: Dictionary = JM.run("crane_crane")
	JM.assert_events_unchanged(self, "crane_crane")
	var offs: Array[int] = JM.fire_indexes(r.steps, "crane_takeoff")
	assert_eq(offs.size(), 3)
	var st: Array[float] = JM.starts(r.steps, offs)
	for k in range(offs.size()):
		_check_flight(r.steps[offs[k]], "flight %d" % k)
		if k > 0:
			assert_lte(st[k] - st[k - 1], P.s(0.10) + EPS, "flight %d starts at most 0.115 s after flight %d" % [k, k - 1])
			assert_lt(st[k], st[k - 1] + float(r.steps[offs[k - 1]].duration), "flight %d starts while flight %d is still in the air" % [k, k - 1])
	var takeoffs: Array = JM.of_type(r.events, "crane_takeoff")
	var landings: Array = JM.of_type(r.events, "crane_landing")
	for k in range(mini(offs.size(), landings.size())):
		assert_eq(r.steps[offs[k]].from, takeoffs[k].cell, "from equals the logic event")
		assert_eq(r.steps[offs[k]].to, landings[k].cell, "to equals the logic event")


func test_IR132_orb_plus_crane_shows_4_trails_at_once_and_lands_in_logic_order() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "O", [[4, 4]])
	BB.put(board, "BC", [[5, 4]])
	BB.put(board, "R", [[0, 0], [2, 1], [6, 1], [8, 2]])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var offs: Array[int] = JM.fire_indexes(steps, "crane_takeoff")
	assert_eq(offs.size(), 4)
	var st: Array[float] = JM.starts(steps, offs)
	var best: int = 0
	for t_i in range(0, 300):
		var t: float = float(t_i) * 0.01
		var n: int = 0
		for k in range(offs.size()):
			if st[k] <= t and t < st[k] + float(steps[offs[k]].duration):
				n += 1
		best = maxi(best, n)
	assert_eq(best, 4, "at some moment all 4 Cranes are in the air")
	var lands: Array[float] = []
	for k in range(offs.size()):
		lands.append(st[k] + float(steps[offs[k]].duration))
		_check_flight(steps[offs[k]], "flight %d" % k)
	for k in range(1, lands.size()):
		assert_gte(lands[k], lands[k - 1] - EPS, "flight %d lands after flight %d (logic order)" % [k, k - 1])


func test_IR132_one_cell_flight_has_distinct_ends_and_three_positions() -> void:
	var c: Variant = NA.call_static(self, AS_PATH, "flight_curve", [Vector2i(2, 2), Vector2i(2, 3)])
	if c == null:
		return
	assert_gte((c as Array).size(), 3)
	assert_eq(c[0], Vector2(2, 2))
	assert_eq(c[(c as Array).size() - 1], Vector2(2, 3))


func test_IR132_long_flight_curve_bends_by_at_least_a_quarter_cell() -> void:
	var c: Variant = NA.call_static(self, AS_PATH, "flight_curve", [Vector2i(1, 1), Vector2i(7, 5)])
	if c == null:
		return
	assert_gte((c as Array).size(), 3)
	var worst: float = 0.0
	for p in c:
		worst = maxf(worst, _off_line(p, Vector2(1, 1), Vector2(7, 5)))
	assert_gte(worst, 0.25 - EPS)
	assert_eq(c[0], Vector2(1, 1))
	assert_eq(c[(c as Array).size() - 1], Vector2(7, 5))


func test_IR132_two_cranes_landing_on_the_same_cell_are_both_drawn() -> void:
	var board: BoardModel = BoardModel.new(9, 9, 1)
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = []
	for from_cell in [Vector2i(1, 1), Vector2i(7, 2)]:
		var tg: BoardEvent = BoardEvent.new("crane_target")
		tg.cell = Vector2i(4, 6)
		var off: BoardEvent = BoardEvent.new("crane_takeoff")
		off.cell = from_cell
		var land: BoardEvent = BoardEvent.new("crane_landing")
		land.cell = Vector2i(4, 6)
		events.append_array([tg, off, land])
	var sig_before: String = JM.sig(events)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	assert_eq(JM.sig(events), sig_before, "events untouched")
	var offs: Array[int] = JM.fire_indexes(steps, "crane_takeoff")
	assert_eq(offs.size(), 2, "both pictures are drawn")
	if offs.size() == 2:
		assert_eq(steps[offs[0]].to, steps[offs[1]].to)
		assert_ne(steps[offs[0]].from, steps[offs[1]].from)
		_check_flight(steps[offs[0]], "first")
		_check_flight(steps[offs[1]], "second")


func test_IR132_dotted_previews_of_a_combo_show_together_and_last_at_most_0_3_s() -> void:
	var r: Dictionary = JM.run("crane_crane")
	var targets: Array[int] = JM.fire_indexes(r.steps, "crane_target")
	if targets.is_empty():
		return
	var st: Array[float] = JM.starts(r.steps, targets)
	for k in range(targets.size()):
		assert_lte(float(r.steps[targets[k]].duration), 0.30 + EPS, "each preview lasts at most 0.3 s")
	assert_lte(JM.max_start_gap(r.steps, targets), P.s(0.10) + EPS, "previews start together (launch gap 0.115 s, IR-285)")
