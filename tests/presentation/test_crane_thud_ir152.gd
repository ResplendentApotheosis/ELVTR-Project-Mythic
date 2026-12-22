# GUT tests for IR-152 (playtest round 4 item 7, CHANGED 22 Dec 2026 by owner round 5b / IR-166): whenever a Paper Crane LANDS, the 4 neighbours of its landing cell push outward 3 px (was 6)
# and settle back in 0.18 s with ONE single overshoot (TRANS_BACK, was elastic), a dust puff shows at the landing cell and the screen does NOT shake (was 3 px for 0.1 s). This is the CRANE LANDING THUD; it is NOT
# the Crane bump (IR-157, IR-144: "crane_knock"). Presentation only: events unchanged, no time added (IR-148).
# NEW plan step (tests/API_CONTRACT.md section 42.14), one per Crane landing, starting with that landing step (blocks: false):
#   {"type": "crane_thud", "cell": Vector2i (the landing cell), "neighbours": Array[Vector2i] (the playable up/down/left/right cells), "push_px": 3,
#    "duration": 0.18, "ease": "back", "start": float (ABSOLUTE plan seconds = the start of that Crane's "crane_landing" fire step),
#    "dust": {"cell": Vector2i, "source": "code"|"file", "life": 0.4..0.8}, (NO shake_px or shake_time fields: removed 22 Dec 2026)}
#   AnimationSteps.thud_offset(t: float, direction: Vector2) -> Vector2   the push of a neighbour lying in `direction` (a unit vector away from the landing cell)
#       t seconds after the thud starts: 3 px along `direction` at its largest, ONE overshoot past the rest position (TRANS_BACK), (0, 0) from 0.18 s on
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const EPS: float = 0.0005


## A board whose only goal is one bramble at `target`, with a Crane at (2,6) (a 9 wide, h tall board).
func _build(target: Vector2i, extra: Dictionary = {}, w: int = 9, h: int = 9) -> Callable:
	return func() -> BoardModel:
		var tokens: Dictionary = {"RC": [[2, 6]]}
		for k in extra:
			tokens[k] = extra[k]
		var b: BoardModel = R3.board(tokens, w, h)
		b.add_content("OB02", target.x, target.y, 1)
		b.goals = ["OB02"]
		return b


func _thuds(steps: Array) -> Array[int]:
	return R3.idx(steps, "crane_thud")


func _landing_step_start(r: Dictionary, cell: Vector2i) -> float:
	var st: Array[float] = R3.starts(r.steps)
	for i in R3.idx(r.steps, "fire", "crane_landing"):
		if r.steps[i].cell == cell:
			return st[i]
	return -1.0


func _sorted(cells: Array) -> Array:
	var out: Array = cells.duplicate()
	out.sort()
	return out


func test_IR152_a_crane_landing_on_4_4_pushes_its_four_neighbours() -> void:
	var r: Dictionary = R3.check_events(self, _build(Vector2i(4, 4), {}, 9, 8), R3.tap_move(Vector2i(2, 6)), "crane lands on (4,4)")
	var landings: Array = R3.of_type(r.events, "crane_landing")
	assert_eq(landings.size(), 1)
	if landings.is_empty():
		return
	var land: Vector2i = (landings[0] as BoardEvent).cell
	assert_eq(land, Vector2i(4, 4), "the Crane lands on the bramble at (4,4)")
	var thuds: Array[int] = _thuds(r.steps)
	assert_eq(thuds.size(), 1, "one thud per landing")
	if thuds.is_empty():
		return
	var s: Dictionary = r.steps[thuds[0]]
	assert_eq(s.cell, land)
	assert_eq(_sorted(s.get("neighbours", [])), _sorted([Vector2i(3, 4), Vector2i(5, 4), Vector2i(4, 3), Vector2i(4, 5)]), "up, down, left and right; the landing cell itself is not moved")
	assert_eq(int(s.get("push_px", 0)), 3, "3 px (was 6)")
	assert_almost_eq(float(s.get("duration", 0.0)), 0.18, EPS, "0.18 s")
	assert_eq(s.get("ease", ""), "back", "TRANS_BACK: one single overshoot, not an elastic oscillation")
	for key in s:
		assert_false(String(key).begins_with("shake"), "no shake_* field in the thud step (got %s): the screen does not shake" % key)
	var dust: Dictionary = s.get("dust", {})
	assert_eq(dust.get("cell", Vector2i(-9, -9)), land, "a dust puff at the landing cell")
	assert_between(float(dust.get("life", 0.0)), 0.4 - EPS, 0.8 + EPS, "it lives 0.4 to 0.8 s")
	assert_almost_eq(float(s.get("start", -1.0)), _landing_step_start(r, land), 0.002, "the thud starts with the landing step")


func test_IR152_the_dust_is_drawn_by_code_while_assets_fx_has_no_picture() -> void:
	var pics: int = 0
	var dir: DirAccess = DirAccess.open("res://assets/fx")
	if dir != null:
		for f in dir.get_files():
			if f.ends_with(".png") or f.ends_with(".webp") or f.ends_with(".svg"):
				pics += 1
	var r: Dictionary = R3.play(_build(Vector2i(4, 4)), R3.tap_move(Vector2i(2, 6)))
	var thuds: Array[int] = _thuds(r.steps)
	assert_false(thuds.is_empty())
	if thuds.is_empty():
		return
	var dust: Dictionary = r.steps[thuds[0]].get("dust", {})
	if pics == 0:
		assert_eq(dust.get("source", ""), "code", "no picture in assets/fx: the puff is made by code")
	assert_between(float(dust.get("life", 0.0)), 0.4 - EPS, 0.8 + EPS, "and is gone within 0.8 s")
	for e in r.events:
		assert_false(String(e.type).contains("dust") or String(e.type).contains("thud"), "the events never list the puff or the thud")


func test_IR152_the_push_points_away_from_the_landing_cell_is_3_px_at_most_and_settles_with_one_overshoot() -> void:
	if not R3.need(self, "thud_offset"):
		return
	var f: Callable = func(t: float, d: Vector2) -> Vector2: return NA.script(R3.AS_PATH).call("thud_offset", t, d)
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var best: float = -999.0
		var worst: float = 999.0
		var side: float = 0.0
		var crossings: int = 0
		var last_sign: int = 0
		for i in range(0, 181):
			var o: Vector2 = f.call(float(i) / 1000.0, d)
			var along: float = o.dot(d)
			best = maxf(best, along)
			worst = minf(worst, along)
			side = maxf(side, absf(o.cross(d)))
			if absf(along) > 0.001:
				var now: int = 1 if along > 0.0 else -1
				if last_sign != 0 and now != last_sign:
					crossings += 1
				last_sign = now
		assert_almost_eq(best, 3.0, 0.3, "%s: pushed 3 px outward at its largest (within 0.3 px)" % d)
		assert_lte(crossings, 1, "%s: the position crosses rest at most once (one overshoot, never an oscillation)" % d)
		assert_gt(worst, -3.0 * 0.35, "%s: the pass beyond rest is small" % d)
		assert_lt(side, 0.001, "%s: only along the direction away from the landing cell" % d)
		for t in [0.18, 0.2, 1.0]:
			assert_almost_eq((f.call(t, d) as Vector2).length(), 0.0, 0.01, "%s: the rest offset at %s s is 0" % [d, t])


func test_IR152_a_landing_in_the_corner_pushes_only_the_two_neighbours_that_exist() -> void:
	var r: Dictionary = R3.check_events(self, _build(Vector2i(0, 0)), R3.tap_move(Vector2i(2, 6)), "crane lands on (0,0)")
	var thuds: Array[int] = _thuds(r.steps)
	assert_eq(thuds.size(), 1)
	if thuds.is_empty():
		return
	assert_eq(_sorted(r.steps[thuds[0]].get("neighbours", [])), _sorted([Vector2i(1, 0), Vector2i(0, 1)]), "only (1,0) and (0,1)")


func test_IR152_a_neighbour_that_is_not_playable_is_skipped_without_an_error() -> void:
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = _build(Vector2i(1, 0)).call()
		b.set_playable(0, 0, false)
		return b
	var r: Dictionary = R3.check_events(self, build, R3.tap_move(Vector2i(2, 6)), "crane lands next to a hole")
	var thuds: Array[int] = _thuds(r.steps)
	assert_eq(thuds.size(), 1)
	if thuds.is_empty():
		return
	assert_eq(_sorted(r.steps[thuds[0]].get("neighbours", [])), _sorted([Vector2i(2, 0), Vector2i(1, 1)]), "(0,0) is not playable and (1,-1) is off the board")


func test_IR152_orb_plus_crane_four_flights_give_four_thuds_and_no_shake() -> void:
	var tokens: Dictionary = {"O": [[4, 4]], "RC": [[5, 4]], "R": [[0, 0], [2, 1], [6, 1], [8, 2]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "orb + crane")
	assert_eq(R3.idx(r.steps, "fire", "crane_takeoff").size(), 4)
	assert_eq(_thuds(r.steps).size(), 4, "one thud per landing")
	assert_eq(JM.of_type(r.steps, "shake").size(), 0, "no shake step at all: four Crane landings never shake the screen (IR-166)")
	var stripped: Variant = NA.call_static(self, R3.AS_PATH, "without_bounce", [r.steps])
	if stripped != null:
		assert_almost_eq(JM.total(r.steps), JM.total(stripped), EPS, "the thuds add no time to the plan (IR-148)")


func test_IR152_crane_plus_firecracker_the_thud_starts_with_the_landing_and_the_blast_does_not_wait_for_it() -> void:
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board({"RC": [[2, 6]], "YF": [[2, 7]]})
		b.add_content("OB02", 6, 2, 1)
		b.goals = ["OB02"]
		return b
	var r: Dictionary = R3.check_events(self, build, R3.swap_move(Vector2i(2, 7), Vector2i(2, 6)), "crane + firecracker")
	var thuds: Array[int] = _thuds(r.steps)
	assert_eq(thuds.size(), 1)
	var blasts: Array[int] = R3.idx(r.steps, "fire", "blast")
	assert_false(blasts.is_empty())
	if thuds.is_empty() or blasts.is_empty():
		return
	var st: Array[float] = R3.starts(r.steps)
	assert_almost_eq(st[thuds[0]], _landing_step_start(r, Vector2i(6, 2)), 0.002, "the thud starts with the landing step")
	var landing_end: float = -1.0
	for i in range(r.steps.size()):
		if r.steps[i].type == "fire" and r.steps[i].name == "crane_landing":
			landing_end = maxf(landing_end, st[i] + float(r.steps[i].duration))
	assert_gte(st[blasts[0]], landing_end - EPS, "the blast starts at or after the landing step's end (IR-137)")
	assert_lte(st[blasts[0]] - landing_end, 0.10 + EPS, "and does not wait for the 0.18 s thud")


func test_IR152_a_pulled_bump_is_a_different_effect_and_never_uses_thud_steps() -> void:
	var tokens: Dictionary = {"RC": [[1, 4]], "YC": [[2, 4]], "Y": [[3, 4]], "BC": [[4, 4]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(4, 4), Vector2i(3, 4), true), "owner's bump example")
	var landings: Array = R3.of_type(r.events, "crane_landing")
	var thuds: Array[int] = _thuds(r.steps)
	assert_eq(thuds.size(), landings.size(), "a thud for each landing and for nothing else (the bump has none of its own)")
	var landed: Dictionary = {}
	for e in landings:
		landed[(e as BoardEvent).cell] = true
	for i in thuds:
		assert_true(landed.has(r.steps[i].cell), "a thud only at a landing cell: %s" % r.steps[i].cell)
		assert_false(r.steps[i].has("from_cell"), "no knock field in a thud step")
	for i in R3.idx(r.steps, "crane_knock"):
		assert_false(r.steps[i].has("push_px"), "no thud field in a knock step")
		assert_false(r.steps[i].has("neighbours"))
	assert_gt(R3.idx(r.steps, "crane_knock").size(), 0, "the bump keeps its own knock steps (IR-144)")
