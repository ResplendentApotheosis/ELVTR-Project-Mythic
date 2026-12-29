# GUT tests for IR-151 (playtest round 4 item 4): a Paper Crane set off by a Rocket line or a Firecracker blast REACTS: its picture hops up 12 px and back
# in 0.2 s (ease back), flaps once (scale x 1.0 -> 1.25 -> 1.0), waits on its cell (closed picture, not lifted), then flies its 0.5 s arc at its list turn.
# A flash alone never counts. Presentation only: the events, from, to and take-off times equal a logic-only run.
# NEW plan step (tests/API_CONTRACT.md section 42.13), one per set-off Crane per hit, plays "with" the hitting step (blocks: false):
#   {"type": "crane_react", "cell": Vector2i, "start": float (ABSOLUTE plan seconds the hit reaches the cell: a beam's front reaches it / a blast's start),
#    "hop_px": 12, "hop_time": 0.2, "hop_ease": "back", "flap_scale": [1.0, 1.25, 1.0], "flap_time": 0.15, "take_off": float (ABSOLUTE seconds of its take-off)}
#   OWNER ROUND 5 (OQ-243 (b) ANSWERED): the hop and flap are NEVER played faster: hop_time 0.2 and flap_time 0.15 always, take_off >= start + 0.35 s
#   (the take-off is the later of the Crane's list turn and the hit start + 0.35 s); set-off Cranes have no 0.10 s upper bound on take-off gaps;
#   the plan is at most 3.0 s (CHANGED 23 Dec 2026, IR-171: the 5.0 s hard maximum is gone, 3.0 s is the one cap); later reactions may overlap earlier ones
# A hit Crane gets a "special_bounce" (IR-331, it replaced IR-142 special_hop) and then reacts as IR-151. Check: run the GUT suite on res://tests/presentation.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const P := preload("res://tests/helpers/pace.gd")   # CHANGED 28 Dec 2026 (IR-285): hop 0.23, flap 0.17, reaction 0.40, arc 0.575, flight floor 0.46
const EPS: float = 0.0005


func _reacts(steps: Array) -> Array[int]:
	return R3.idx(steps, "crane_react")


func _react_at(steps: Array, cell: Vector2i) -> int:
	for i in _reacts(steps):
		if steps[i].cell == cell:
			return i
	return -1


func _takeoff_of(steps: Array, cell: Vector2i) -> int:
	for i in R3.idx(steps, "fire", "crane_takeoff"):
		if steps[i].from == cell:
			return i
	return -1


## The numbers of one crane_react step.
func _check_react(r: Dictionary, i: int, label: String) -> void:
	var s: Dictionary = r.steps[i]
	var st: Array[float] = R3.starts(r.steps)
	assert_almost_eq(float(s.get("start", -1.0)), st[i], 0.002, "%s: start is the step's absolute start time" % label)
	assert_eq(int(s.get("hop_px", 0)), 12, "%s: hops 12 px" % label)
	assert_eq(s.get("hop_ease", ""), "back", "%s: ease back" % label)
	assert_eq(s.get("flap_scale", []), [1.0, 1.25, 1.0], "%s: one flap, scale x 1.0 -> 1.25 -> 1.0" % label)
	# owner round 5 (OQ-243 (b) ANSWERED): never played faster; the take-off waits for the whole 0.35 s
	assert_gte(float(s.get("take_off", -1.0)), float(s.get("start", 0.0)) + P.s(0.35) - 0.004, "%s: take_off >= hit start + 0.35 s" % label)
	assert_almost_eq(float(s.get("hop_time", -1.0)), P.s(0.2), 0.004, "%s: hop 0.2 s, never played faster" % label)
	assert_almost_eq(float(s.get("flap_time", -1.0)), P.s(0.15), 0.004, "%s: flap 0.15 s, never played faster" % label)


## Eight Cranes in the 3x3 around a Firecracker at (4,4): its blast sets all of them off.
func _eight_under_blast() -> Dictionary:
	return {"RF": [[4, 4]], "RC": [[3, 3], [4, 3], [5, 3], [3, 4], [5, 4], [3, 5], [4, 5], [5, 5]]}


## Every set-off Crane of a plan: reacts, flies, full numbers, take-off >= hit + 0.35 s. Returns the react count.
func _check_all_reacts(r: Dictionary, n: int, label: String) -> void:
	var reacts: Array[int] = _reacts(r.steps)
	assert_eq(reacts.size(), n, "%s: %d crane_react steps" % [label, n])
	assert_eq(R3.idx(r.steps, "fire", "crane_takeoff").size(), n, "%s: all %d flights exist" % [label, n])
	var st: Array[float] = R3.starts(r.steps)
	for i in reacts:
		_check_react(r, i, "%s at %s" % [label, r.steps[i].cell])
		var off: int = _takeoff_of(r.steps, r.steps[i].cell)
		assert_gte(off, 0, "%s: the Crane at %s flies" % [label, r.steps[i].cell])
		if off >= 0:
			assert_gte(st[off], st[i] + P.s(0.35) - 0.004, "%s: the flight at %s starts at least 0.35 s after its hit" % [label, r.steps[i].cell])
			assert_almost_eq(st[off], float(r.steps[i].take_off), 0.002, "%s: take_off names the flight's start" % label)


func test_IR151_a_rocket_line_over_a_crane_makes_it_hop_flap_and_fly_a_0_5_s_arc() -> void:
	var tokens: Dictionary = {"R-": [[1, 4]], "RC": [[6, 4]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.tap_move(Vector2i(1, 4)), "rocket over a crane")
	var ri: int = _react_at(r.steps, Vector2i(6, 4))
	assert_gte(ri, 0, "a crane_react at (6,4)")
	assert_eq(_reacts(r.steps).size(), 1, "one reaction per set-off Crane (IR-45)")
	assert_eq(R3.idx(r.steps, "special_hop").size(), 0, "the old 0.3-cell hop no longer exists (IR-331)")
	var cb: Array[int] = R3.idx(r.steps, "special_bounce")   # IR-331: a Crane hit by a beam bounces away from it, then reacts as IR-151
	assert_eq(cb.size(), 1, "one special_bounce for the one touched Crane")
	if cb.size() == 1:
		assert_eq(r.steps[cb[0]].cell, Vector2i(6, 4), "the bounce is on the Crane")
		assert_eq(String(r.steps[cb[0]].kind), "crane", "of kind crane")
	if ri < 0:
		return
	var st: Array[float] = R3.starts(r.steps)
	var fires: Array[int] = R3.idx(r.steps, "fire", "rocket_fire")
	assert_false(fires.is_empty())
	if not fires.is_empty():
		assert_gt(st[ri], st[fires[0]] + EPS, "the hop starts when the beam front reaches the Crane, not at the beam's start")
		assert_lte(st[ri], st[fires[0]] + float(r.steps[fires[0]].duration) + EPS, "while the beam is still running")
	_check_react(r, ri, "rocket over crane")
	var off: int = _takeoff_of(r.steps, Vector2i(6, 4))
	assert_gte(off, 0, "the Crane flies")
	if off >= 0:
		assert_almost_eq(float(r.steps[ri].get("take_off", -1.0)), st[off], 0.002, "take_off names the flight's start")
		assert_gte(st[off], st[ri] + float(r.steps[ri].hop_time) + float(r.steps[ri].flap_time) - 0.002, "it takes off after its reaction")
		assert_gte(float(r.steps[off].duration), P.s(0.40) - EPS, "the flight is never under 0.46 s (IR-285)")
		assert_gte((r.steps[off].get("curve", []) as Array).size(), 3, "an arc: 3 or more positions")


func test_IR151_with_time_to_spare_the_crane_flies_exactly_0_5_s_and_the_reaction_has_its_full_numbers() -> void:
	# Rocket (1,4) sets off a Firecracker (5,4) and a Crane (7,4): the Crane's turn comes after the blast, so it has more than 0.35 s
	var tokens: Dictionary = {"R-": [[1, 4]], "RF": [[5, 4]], "RC": [[7, 4]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.tap_move(Vector2i(1, 4)), "rocket, firecracker, crane")
	var ri: int = _react_at(r.steps, Vector2i(7, 4))
	assert_gte(ri, 0, "a crane_react at (7,4)")
	if ri < 0:
		return
	var s: Dictionary = r.steps[ri]
	assert_gte(float(s.get("take_off", 0.0)) - float(s.get("start", 0.0)), P.s(0.35) - 0.004, "the Crane's turn comes at least 0.35 s after the hit")
	assert_almost_eq(float(s.get("hop_time", 0.0)), P.s(0.2), 0.004, "hop 0.2 s x PACE_FACTOR")
	assert_almost_eq(float(s.get("flap_time", 0.0)), P.s(0.15), 0.004, "flap 0.15 s x PACE_FACTOR")
	_check_react(r, ri, "full time")
	var off: int = _takeoff_of(r.steps, Vector2i(7, 4))
	assert_gte(off, 0)
	if off >= 0:
		assert_almost_eq(float(r.steps[off].duration), P.s(0.5), 0.01, "the flight lasts 0.5 s x PACE_FACTOR = 0.575 s (no cap shortens it here)")
	var hops: int = R3.idx(r.steps, "special_bounce").size()   # IR-331: the beam touches the Firecracker and the Crane
	assert_eq(hops, 2, "the Firecracker and the Crane each bounce once (IR-331)")


func test_IR151_a_firecracker_blast_over_two_cranes_gives_two_reactions_at_the_blast_start() -> void:
	var tokens: Dictionary = {"RF": [[4, 4]], "RC": [[3, 4], [5, 4]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.tap_move(Vector2i(4, 4)), "blast over two cranes")
	var blasts: Array[int] = R3.idx(r.steps, "fire", "blast")
	assert_false(blasts.is_empty())
	var reacts: Array[int] = _reacts(r.steps)
	assert_eq(reacts.size(), 2, "two crane_react steps")
	if blasts.is_empty() or reacts.size() != 2:
		return
	var st: Array[float] = R3.starts(r.steps)
	for i in reacts:
		assert_almost_eq(st[i], st[blasts[0]], 0.002, "both start at the blast's start")
		_check_react(r, i, "blast reaction at %s" % r.steps[i].cell)
	var offs: Array[int] = R3.idx(r.steps, "fire", "crane_takeoff")
	assert_eq(offs.size(), 2, "both Cranes fly")
	if offs.size() == 2:
		# owner round 5: no 0.10 s upper bound on take-off gaps of set-off Cranes (a target only); each waits for its own 0.35 s
		assert_gte(st[offs[1]], st[offs[0]] - EPS, "the take-offs follow the list order")
		for k in offs:
			assert_gte(st[k], st[blasts[0]] + P.s(0.35) - 0.004, "each take-off is at least 0.35 s after the blast's start")
		var order: Array = [r.steps[offs[0]].from, r.steps[offs[1]].from]
		assert_eq(order, [Vector2i(3, 4), Vector2i(5, 4)], "in list order: lowest, then left-most")


func test_IR151_a_covered_crane_in_the_line_does_not_react() -> void:
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board({"R-": [[1, 4]], "RC": [[5, 4]]})
		b.set_overlay(5, 4, "OB03", 1)
		return b
	var r: Dictionary = R3.check_events(self, build, R3.tap_move(Vector2i(1, 4)), "covered crane")
	assert_eq(_reacts(r.steps).size(), 0, "a Crane under moss is not set off (IR-52): no reaction")


func test_IR151_a_crane_that_is_not_hit_does_not_react() -> void:
	var r: Dictionary = R3.play(R3.builder({"RC": [[4, 4]]}), R3.tap_move(Vector2i(4, 4)))
	assert_eq(_reacts(r.steps).size(), 0, "a tapped Crane flies, it was not hit by a blast")


func test_IR151_taking_the_reactions_out_changes_no_event_no_flight_and_no_time() -> void:
	var tokens: Dictionary = {"R-": [[1, 4]], "RC": [[3, 4], [6, 4]]}
	var r: Dictionary = R3.play(R3.builder(tokens), R3.tap_move(Vector2i(1, 4)))
	assert_eq(_reacts(r.steps).size(), 2, "the plan holds two reactions")
	var stripped: Variant = NA.call_static(self, R3.AS_PATH, "without_bounce", [r.steps])
	if stripped == null:
		return
	assert_true(R3.idx(stripped, "crane_react").is_empty(), "without_bounce removes the reactions")
	assert_almost_eq(JM.total(r.steps), JM.total(stripped), EPS, "the plan ends at the same time")
	var a: Array[int] = R3.idx(r.steps, "fire", "crane_takeoff")
	var b: Array[int] = R3.idx(stripped, "fire", "crane_takeoff")
	assert_eq(a.size(), b.size(), "the same flights")
	var st_a: Array[float] = R3.starts(r.steps)
	var st_b: Array[float] = R3.starts(stripped)
	for k in range(mini(a.size(), b.size())):
		assert_eq(r.steps[a[k]].from, stripped[b[k]].from, "same from")
		assert_eq(r.steps[a[k]].to, stripped[b[k]].to, "same to")
		assert_almost_eq(st_a[a[k]], st_b[b[k]], 0.0005, "the take-off time equals the plan without reactions")


## Owner round 5: a Crane whose list turn comes 0.20 s after the hit still plays its whole hop and flap; the take-off is the hit's start + 0.35 s.
func test_IR151_a_crane_whose_turn_is_0_20_s_after_the_hit_waits_for_the_full_reaction() -> void:
	# Row Rocket at (1,4), Crane right next to it at (2,4): the beam front reaches it almost at once, its list turn comes earlier than hit + 0.35 s
	var r: Dictionary = R3.check_events(self, R3.builder({"R-": [[1, 4]], "RC": [[2, 4]]}), R3.tap_move(Vector2i(1, 4)), "crane next to a rocket")
	var ri: int = _react_at(r.steps, Vector2i(2, 4))
	assert_gte(ri, 0, "a crane_react at (2,4)")
	if ri < 0:
		return
	var s: Dictionary = r.steps[ri]
	_check_react(r, ri, "early turn")
	var off: int = _takeoff_of(r.steps, Vector2i(2, 4))
	assert_gte(off, 0)
	if off >= 0:
		var st: Array[float] = R3.starts(r.steps)
		assert_gte(st[off], float(s.start) + P.s(0.35) - 0.004, "the take-off is not earlier than hit start + 0.35 s")
		assert_almost_eq(float(s.hop_time) + float(s.flap_time), P.s(0.35), 0.004, "the reaction lasts its full 0.40 s, not shortened")


## Owner round 5, the 3.0 s target: 8 Cranes under one Firecracker blast.
func test_IR151_eight_cranes_under_a_firecracker_blast_fit_3_s_with_full_reactions() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder(_eight_under_blast()), R3.tap_move(Vector2i(4, 4)), "8 cranes under a blast")
	_check_all_reacts(r, 8, "8 cranes")
	assert_lte(JM.total(r.steps), 3.0 + EPS, "the plan ends by the 3.0 s target (other gaps shrink first)")
	var st: Array[float] = R3.starts(r.steps)
	var offs: Array[int] = R3.idx(r.steps, "fire", "crane_takeoff")
	var order: Array = []
	for i in offs:
		order.append(r.steps[i].from)
	var sorted_order: Array = order.duplicate()
	sorted_order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y > b.y or (a.y == b.y and a.x < b.x))
	assert_eq(order, sorted_order, "flights leave in the list order: lowest (bottom) row first, then left-most")
	for k in range(1, offs.size()):
		assert_gte(st[offs[k]], st[offs[k - 1]] - EPS, "take-off %d is not before take-off %d" % [k, k - 1])


## Owner round 5 (IR-171: at most 3.0 s, no 5.0 s maximum): a Rocket line over 8 Cranes in its row (the beam front reaches each at its own time).
func test_IR151_a_rocket_line_over_eight_cranes_never_passes_3_s_and_drops_no_flight() -> void:
	var tokens: Dictionary = {"R-": [[0, 4]], "RC": [[1, 4], [2, 4], [3, 4], [4, 4], [5, 4], [6, 4], [7, 4], [8, 4]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.tap_move(Vector2i(0, 4)), "rocket over 8 cranes")
	_check_all_reacts(r, 8, "row of 8")
	assert_lte(JM.total(r.steps), 3.0 + EPS, "the one 3.0 s cap holds (IR-171)")
