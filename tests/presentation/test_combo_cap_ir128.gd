# GUT tests for IR-128 (juice pass): a combo plays in 3.0 s or less, its fires and flights start at most 0.10 s apart and
# overlap, and Skip works on combos. Presentation only: every test also checks the MatchResolver events equal a logic-only run.
# New API (tests/API_CONTRACT.md, section 40): AnimationSteps.is_combo(steps), AnimationSteps.skip_at(steps, t).
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const AS_PATH: String = "res://src/presentation/animation_steps.gd"
const BB := preload("res://tests/helpers/board_builder.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const EV := preload("res://tests/helpers/event_utils.gd")
const EPS: float = 0.0001
const SEVEN: Array = [[0, 0], [2, 1], [6, 1], [8, 2], [1, 6], [7, 7], [3, 8]]
const TWELVE: Array = [[0, 0], [2, 0], [6, 0], [8, 0], [0, 2], [2, 2], [6, 2], [8, 2], [0, 6], [2, 6], [6, 6], [8, 6]]


func _orb_board(partner: String, cells: Array) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "O", [[4, 4]])
	BB.put(board, partner, [[5, 4]])
	BB.put(board, "R", cells)
	return board


func _swap(board: BoardModel) -> Dictionary:
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var sig_before: String = JM.sig(events)
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	assert_eq(JM.sig(events), sig_before, "building the plan does not change the events")
	return {"events": events, "steps": steps, "board": board}


func _same_events_twice(partner: String, cells: Array) -> void:
	var a: Array[BoardEvent] = MatchResolver.swap(_orb_board(partner, cells), Vector2i(4, 4), Vector2i(5, 4))
	var r: Dictionary = _swap(_orb_board(partner, cells))
	assert_eq(JM.sig(r.events), JM.sig(a), "events equal a logic-only run")


func test_IR128_orb_plus_rocket_7_pieces_fits_3_seconds_with_close_fire_starts() -> void:
	var r: Dictionary = _swap(_orb_board("B-", SEVEN))
	_same_events_twice("B-", SEVEN)
	assert_lte(JM.total(r.steps), 3.0 * AnimationSteps.PACE_FACTOR + EPS, "swap to still at most 3.0 s")
	var conv: Array = JM.of_type(r.steps, "convert")
	assert_eq(conv.size(), 1)
	if not conv.is_empty():
		assert_lte(float(conv[0].duration), 0.60 + EPS, "conversion at most 0.60 s (IR-128, owner round 5, was 0.30 s)")
	var fires: Array[int] = JM.fire_indexes(r.steps, "rocket_fire")
	assert_eq(fires.size(), 7, "no fire is dropped or merged")
	assert_lte(JM.max_start_gap(r.steps, fires), 0.10 + EPS, "each fire starts at most 0.10 s after the one before")
	assert_eq(EV.count(r.events, "rocket_fire"), 7, "the logic still fires 7 Rockets")


func test_IR128_orb_plus_firecracker_fits_3_seconds_with_close_blast_starts() -> void:
	var r: Dictionary = JM.run("orb_firecracker")
	JM.assert_events_unchanged(self, "orb_firecracker")
	assert_lte(JM.total(r.steps), 3.0 * AnimationSteps.PACE_FACTOR + EPS)
	var blasts: Array[int] = JM.fire_indexes(r.steps, "blast")
	assert_eq(blasts.size(), EV.count(r.events, "blast"), "one blast step per blast event")
	assert_gt(blasts.size(), 1)
	assert_lte(JM.max_start_gap(r.steps, blasts), 0.10 + EPS)


func test_IR128_orb_plus_crane_4_pieces_flights_overlap_and_fit() -> void:
	var cells: Array = [[0, 0], [2, 1], [6, 1], [8, 2]]
	var r: Dictionary = _swap(_orb_board("BC", cells))
	_same_events_twice("BC", cells)
	assert_lte(JM.total(r.steps), 3.0 * AnimationSteps.PACE_FACTOR + EPS, "was 19.01 s")
	var conv: Array = JM.of_type(r.steps, "convert")
	if not conv.is_empty():
		assert_lte(float(conv[0].duration), 0.60 + EPS, "conversion at most 0.60 s (owner round 5)")
	var offs: Array[int] = JM.fire_indexes(r.steps, "crane_takeoff")
	assert_eq(offs.size(), 4, "all 4 flights exist")
	var st: Array[float] = JM.starts(r.steps, offs)
	if offs.size() >= 2:
		assert_lt(st[1], st[0] + float(r.steps[offs[0]].duration), "the 2nd take-off is before the 1st landing")
	assert_lte(JM.max_start_gap(r.steps, offs), 0.10 + EPS)
	var landings: Array = EV.of_type(r.events, "crane_landing")
	for k in range(mini(offs.size(), landings.size())):
		var s: Dictionary = r.steps[offs[k]]
		assert_ne(s.get("from"), s.get("to"), "flight %d has its own from and to" % k)
		assert_eq(s.get("to"), landings[k].cell, "flight %d targets the logic's landing %d (IR-94 order)" % [k, k])


func test_IR128_orb_plus_crane_12_pieces_still_fits_3_seconds_and_drops_nothing() -> void:
	var r: Dictionary = _swap(_orb_board("BC", TWELVE))
	_same_events_twice("BC", TWELVE)
	var offs: Array[int] = JM.fire_indexes(r.steps, "crane_takeoff")
	assert_eq(offs.size(), 12, "all 12 flights exist")
	assert_lte(JM.total(r.steps), 3.0 * AnimationSteps.PACE_FACTOR + EPS, "the gaps shrink so that the plan ends by 3.0 s")
	assert_lte(JM.max_start_gap(r.steps, offs), 0.10 + EPS)
	var seen: Dictionary = {}
	for i in offs:
		assert_ne(r.steps[i].get("from"), r.steps[i].get("to"))
		seen[i] = true
	assert_eq(EV.count(r.events, "crane_takeoff"), 12)


func test_IR128_crane_plus_crane_worst_seed_fits_3_seconds_and_flights_overlap() -> void:
	var worst: float = 0.0
	for seed_value in range(1, 16):
		var r: Dictionary = JM.run("crane_crane", seed_value)
		worst = maxf(worst, JM.total(r.steps))
		var offs: Array[int] = JM.fire_indexes(r.steps, "crane_takeoff")
		assert_eq(offs.size(), EV.count(r.events, "crane_takeoff"), "seed %d: every flight is planned" % seed_value)
		if offs.size() >= 3:
			var st: Array[float] = JM.starts(r.steps, offs)
			assert_lt(st[1], st[0] + float(r.steps[offs[0]].duration), "seed %d: 2nd takes off before the 1st lands" % seed_value)
			assert_lt(st[2], st[1] + float(r.steps[offs[1]].duration), "seed %d: 3rd takes off before the 2nd lands" % seed_value)
	assert_lte(worst, 3.0 * AnimationSteps.PACE_FACTOR + EPS, "worst seed at most 3.0 s (was 7.04 s)")
	JM.assert_events_unchanged(self, "crane_crane", 1)


func test_IR128_skip_during_an_orb_firecracker_combo_jumps_to_the_finished_board() -> void:
	var r: Dictionary = JM.run("orb_firecracker")
	JM.assert_events_unchanged(self, "orb_firecracker")
	var is_combo: Variant = NA.call_static(self, AS_PATH, "is_combo", [r.steps])
	assert_eq(is_combo, true, "AnimationSteps.is_combo(steps): the Skip button shows during a combo")
	if not NA.has_fn(AS_PATH, "skip_at"):
		fail_test("missing API: AnimationSteps.skip_at(steps, t) (tests/API_CONTRACT.md section 40)")
		return
	var s: Dictionary = NA.script(AS_PATH).skip_at(r.steps, 0.5)
	assert_almost_eq(float(s.result_at), 0.5, EPS, "the result shows at once")
	assert_eq(int(s.applied), r.steps.size(), "every step of the plan is applied")
	assert_eq(s.get("grid"), BoardSnapshot.piece_grid(r.board), "the board shown equals the logic board")


func test_IR128_no_skip_button_when_no_combo_plays() -> void:
	for id in ["plain", "rocket", "firecracker", "crane", "invalid"]:
		var r: Dictionary = JM.run(id)
		var is_combo: Variant = NA.call_static(self, AS_PATH, "is_combo", [r.steps])
		assert_eq(is_combo, false, "no Skip for %s" % id)
	JM.assert_events_unchanged(self, "plain")


func test_IR128_other_swapped_combos_also_fit() -> void:
	# Orb + Orb has its own rule (IR-129); Firecracker + Firecracker, Crane + Rocket and Rocket + Rocket stay short.
	var cases: Array = [["RF", "YF"], ["RC", "Y-"], ["R-", "Y|"], ["RC", "YF"]]
	for c in cases:
		var board: BoardModel = BB.blank()
		board.palette = BB.spread_palette()
		BB.put(board, c[0], [[4, 4]])
		BB.put(board, c[1], [[5, 4]])
		var r: Dictionary = _swap(board)
		assert_lte(JM.total(r.steps), 3.0 * AnimationSteps.PACE_FACTOR + EPS, "%s + %s at most 3.0 s" % [c[0], c[1]])


## ADDED 31 Dec 2026 (IR-371, IR-171): two Rocket beams (a row and a column, each visible 0.15 s or more) still fit the 3.0 s combo cap.
func test_IR128_rocket_plus_rocket_with_two_visible_beams_fits_the_cap() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.put(board, "R-", [[4, 4]])
	BB.put(board, "Y|", [[5, 4]])
	var r: Dictionary = _swap(board)
	assert_eq(R3.idx(r.steps, "fire", "rocket_fire").size(), 2, "two rocket_fire steps (IR-371)")
	assert_lte(JM.total(r.steps), 3.0 * AnimationSteps.PACE_FACTOR + EPS, "still at most 3.0 s")
