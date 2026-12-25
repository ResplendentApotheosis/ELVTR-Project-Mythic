# GUT tests for IR-142 (playtest round 3 note E; round 4: a Paper Crane now follows IR-151 and gets NO special_hop): a Rocket, Firecracker or
# Jade Orb hit by a blast or beam hops up as its reaction (up about 0.3 cell, 115%, 0.12 s, ease-out-back) and then waits lifted. Presentation only.
# NEW plan step (tests/API_CONTRACT.md section 42.4), one per set-off special per hit, plays "with" the hitting step (blocks: false):
#   {"type": "special_hop", "cell": Vector2i, "kind": String (the board kind: "rocket_row", "rocket_col", "firecracker", "orb"; never "crane", IR-151),
#    "start": float (ABSOLUTE plan seconds the hit reaches the cell; equals the step's start time), "duration": <= 0.12,
#    "rise": about 0.3, "scale": about 1.15, "ease": "back"}
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const EPS: float = 0.0005


func _hops(steps: Array) -> Array[int]:
	return R3.idx(steps, "special_hop")


func _hop_at(steps: Array, cell: Vector2i) -> int:
	for i in _hops(steps):
		if steps[i].cell == cell:
			return i
	return -1


func _check_hop(r: Dictionary, i: int) -> void:
	var s: Dictionary = r.steps[i]
	var st: Array[float] = R3.starts(r.steps)
	assert_lte(float(s.get("duration", 9.0)), 0.12 + EPS, "a hop lasts at most 0.12 s")
	assert_between(float(s.get("rise", 0.0)), 0.25, 0.35, "it rises about 0.3 cell")
	assert_between(float(s.get("scale", 0.0)), 1.10, 1.20, "and grows to about 115%")
	assert_eq(s.get("ease", ""), "back", "ease-out-back")
	assert_almost_eq(float(s.get("start", -1.0)), st[i], 0.002, "start is the step's absolute start time")


func test_IR142_a_firecracker_in_a_rocket_line_hops_when_the_beam_front_reaches_it() -> void:
	var tokens: Dictionary = {"R-": [[1, 4]], "RF": [[3, 4], [6, 4]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.tap_move(Vector2i(1, 4)), "rocket over firecrackers")
	var fires: Array[int] = R3.idx(r.steps, "fire", "rocket_fire")
	assert_false(fires.is_empty())
	var st: Array[float] = R3.starts(r.steps)
	var near: int = _hop_at(r.steps, Vector2i(3, 4))
	var far: int = _hop_at(r.steps, Vector2i(6, 4))
	assert_gte(near, 0, "a hop at (3,4)")
	assert_gte(far, 0, "a hop at (6,4)")
	assert_eq(_hops(r.steps).size(), 2, "one hop per set-off special")
	if near < 0 or far < 0 or fires.is_empty():
		return
	_check_hop(r, far)
	_check_hop(r, near)
	assert_eq(r.steps[far].kind, "firecracker")
	assert_gt(st[far], st[fires[0]] + EPS, "the hop starts when the beam front reaches the Firecracker, not at the beam's start")
	assert_gt(st[far], st[near] + EPS, "a Firecracker farther along the line hops later")
	assert_lte(st[far], st[fires[0]] + float(r.steps[fires[0]].duration) + EPS, "while the beam is still running")
	for i in R3.idx(r.steps, "fire", "blast"):
		if r.steps[i].cell == Vector2i(6, 4):
			assert_gte(st[i], st[far] + float(r.steps[far].duration) - EPS, "the Firecracker blasts after its hop")


func test_IR142_a_crane_in_the_line_gets_no_special_hop_but_a_crane_reaction() -> void:
	var tokens: Dictionary = {"R-": [[1, 4]], "RC": [[6, 4]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.tap_move(Vector2i(1, 4)), "rocket over a crane")
	assert_eq(_hop_at(r.steps, Vector2i(6, 4)), -1, "a hit Crane follows IR-151: no special_hop")
	assert_eq(R3.idx(r.steps, "crane_react").size(), 1, "a crane_react step instead (IR-151)")


func test_IR142_a_firecracker_blast_over_three_specials_hops_all_at_the_blast_start() -> void:
	var tokens: Dictionary = {"RF": [[4, 4]], "YF": [[3, 3]], "Y-": [[5, 4]], "O": [[4, 3]], "R": [[0, 0], [2, 1], [6, 1], [8, 2]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.tap_move(Vector2i(4, 4)), "blast over three specials")
	var blasts: Array[int] = R3.idx(r.steps, "fire", "blast")
	assert_false(blasts.is_empty())
	if blasts.is_empty():
		return
	var st: Array[float] = R3.starts(r.steps)
	var kinds: Array = []
	var seen_cells: Dictionary = {}
	for i in _hops(r.steps):
		seen_cells[r.steps[i].cell] = int(seen_cells.get(r.steps[i].cell, 0)) + 1
		if absf(st[i] - st[blasts[0]]) <= 0.002:
			kinds.append(r.steps[i].kind)
			_check_hop(r, i)
	kinds.sort()
	assert_eq(kinds, ["firecracker", "orb", "rocket_row"], "three hops, one each, all at the first blast's start")
	for c in seen_cells:
		assert_eq(seen_cells[c], 1, "one hop per set-off special (one hit each, IR-45): %s" % c)


func test_IR142_a_covered_firecracker_in_the_line_does_not_hop() -> void:
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board({"R-": [[1, 4]], "RF": [[5, 4]]})
		b.set_overlay(5, 4, "OB03", 1)
		return b
	var r: Dictionary = R3.check_events(self, build, R3.tap_move(Vector2i(1, 4)), "covered firecracker")
	assert_eq(_hop_at(r.steps, Vector2i(5, 4)), -1, "a Firecracker under moss is not set off (IR-52), so it does not hop")


func test_IR142_a_plain_piece_never_hops() -> void:
	var r: Dictionary = R3.play(R3.builder({"R-": [[1, 4]]}), R3.tap_move(Vector2i(1, 4)))
	assert_true(_hops(r.steps).is_empty(), "no special in the line, no hop")


func test_IR142_hops_add_no_time_and_move_no_step() -> void:
	var tokens: Dictionary = {"R-": [[1, 4]], "RF": [[3, 4], [6, 4]]}
	var r: Dictionary = R3.play(R3.builder(tokens), R3.tap_move(Vector2i(1, 4)))
	assert_false(_hops(r.steps).is_empty(), "the plan holds hops")
	var stripped: Variant = NA.call_static(self, R3.AS_PATH, "without_bounce", [r.steps])
	if stripped == null:
		return
	assert_true(R3.idx(stripped, "special_hop").is_empty(), "without_bounce removes the hops")
	assert_almost_eq(JM.total(r.steps), JM.total(stripped), 0.0005, "the plan ends at the same time without the hops")
	var st_with: Array[float] = R3.starts(r.steps)
	var st_without: Array[float] = R3.starts(stripped)
	var k: int = 0
	for i in range(r.steps.size()):
		if r.steps[i].type == "special_hop":
			continue
		assert_eq(String(stripped[k].type), String(r.steps[i].type), "same step order")
		assert_almost_eq(st_with[i], st_without[k], 0.0005, "step %d starts at the same time" % i)
		k += 1
