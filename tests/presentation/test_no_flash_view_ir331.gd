# GUT tests for IR-331 (widened 30 Dec 2026), IR-170, IR-142, OQ-382 defaults (a) flash = a change of the special's own picture or of an overlay on its cell tile to white or a bright tint;
# (b) the Orb glow (state "orb_glow") stays; (c) a Rocket may bounce then shoot or shoot at contact. Four specials (Rocket, Firecracker, Jade Orb, Paper Crane) in four cases (touched by
# another special's path, swapped, in a blast path, at its own fire), each played on a REAL GreyboxBoardView and judged frame by frame, and on the plan.
# Engineer contract (names): plan steps of type "flash", "hit_flash", "tint", "overlay" never target a special's cell (keys "cell" or "cells"); the view draws no bright ColorRect / pooled "flash"
# node over a special's cell centre; a special's picture keeps modulate = self_modulate = white (alpha may fade) and no material; a touched special has a plan step "special_bounce" (IR-331 fields).
# Check: run res://tests/presentation/test_no_flash_view_ir331.gd
extends GutTest

const NF := preload("res://tests/helpers/no_flash_view.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const EPS: float = 0.0005
const FLASH_TYPES: Array[String] = ["flash", "hit_flash", "tint", "overlay", "white"]


func _cases() -> Array:
	var out: Array = []
	for s in NF.SPECIALS:
		for c in NF.CASES:
			out.append([s[0], s[1], c])
	return out


func _plan_flashes(steps: Array, cells: Array[Vector2i]) -> Array[String]:
	var out: Array[String] = []
	for s in steps:
		var typ: String = String(s.type)
		var hit: bool = FLASH_TYPES.has(typ)
		for k in ["flash", "hit_flash", "tint", "white"]:
			if s.has(k) and s[k] is bool and bool(s[k]):
				hit = true
		if not hit:
			continue
		var targets: Array = []
		if s.has("cell"):
			targets.append(s.cell)
		if s.has("cells"):
			targets.append_array(s.cells)
		for c in cells:
			if targets.has(c) or targets.is_empty():
				out.append("%s step %s targets special cell %s" % [typ, s.get("name", ""), c])
				break
	return out


# ---------------------------------------------------------------- plan level: 4 specials x 4 cases

func test_IR331_6_plan_has_no_flash_or_hit_flash_step_on_a_special_cell_in_all_16_cases() -> void:
	for c in _cases():
		var cs: Dictionary = NF.case_of(c[2], c[1])
		var r: Dictionary = R3.check_events(self, R3.builder(cs.tokens), NF.move_of(cs), "%s %s" % [c[0], c[2]])
		assert_false(r.events.is_empty(), "%s %s: the move does something" % [c[0], c[2]])
		var cells: Array[Vector2i] = NF.special_cells(r.before)
		var bad: Array[String] = _plan_flashes(r.steps, cells)
		assert_eq(bad, [] as Array[String], "%s %s: no flash step on a special's cell" % [c[0], c[2]])


func _check_bounce(r: Dictionary, cell: Vector2i, label: String, rocket_may_skip: bool) -> void:
	var found: int = -1
	for i in R3.idx(r.steps, "special_bounce"):
		if r.steps[i].cell == cell:
			found = i
	if found < 0:
		assert_true(rocket_may_skip, "%s: a touched special has a special_bounce step" % label)
		return
	var s: Dictionary = r.steps[found]
	assert_between(float(s.distance), 0.15 - EPS, 0.25 + EPS, "%s: distance 0.15 to 0.25 cell" % label)
	assert_almost_eq(float(s.out), 0.15, EPS, "%s: out 0.15 s" % label)
	assert_almost_eq(float(s.back), 0.2, EPS, "%s: back 0.2 s" % label)
	assert_eq(int(s.overshoots), 1, "%s: one overshoot" % label)
	for k in ["flash", "hit_flash", "tint", "white", "modulate"]:
		assert_false(s.has(k), "%s: the bounce has no %s" % [label, k])


func test_IR331_7_every_touched_or_blast_path_special_has_a_special_bounce_a_rocket_may_shoot_at_contact_instead() -> void:
	for s in NF.SPECIALS:
		for case_name in ["touched", "blast"]:
			var cs: Dictionary = NF.case_of(case_name, s[1])
			var r: Dictionary = R3.play(R3.builder(cs.tokens), NF.move_of(cs))
			_check_bounce(r, cs.x, "%s %s" % [s[0], case_name], s[0] == "Rocket")


# ---------------------------------------------------------------- real view: 4 specials x 4 cases, frame by frame

func test_IR331_6_view_rocket_has_no_flash_overlay_or_tint_in_four_cases() -> void:
	await _view_special("Rocket", "Y-")


func test_IR331_6_view_firecracker_has_no_flash_overlay_or_tint_in_four_cases_including_its_own_blast() -> void:
	await _view_special("Firecracker", "YF")


func test_IR331_6_view_jade_orb_has_no_flash_overlay_or_tint_in_four_cases() -> void:
	await _view_special("Jade Orb", "O")


func test_IR331_6_view_paper_crane_has_no_flash_overlay_or_tint_in_four_cases() -> void:
	await _view_special("Paper Crane", "YC")


func _view_special(label: String, token: String) -> void:
	for case_name in NF.CASES:
		var cs: Dictionary = NF.case_of(case_name, token)
		var board: BoardModel = R3.board(cs.tokens)
		var rec: Dictionary = await NF.record(self, board, NF.move_of(cs))
		var logic: BoardModel = R3.board(cs.tokens)
		var logic_events: Array[BoardEvent] = NF.move_of(cs).call(logic)
		assert_eq(JM.sig(rec.events), JM.sig(logic_events), "%s %s: the events equal the logic-only result" % [label, case_name])
		assert_eq(BoardSnapshot.piece_grid(board), BoardSnapshot.piece_grid(logic), "%s %s: the board equals the logic-only result" % [label, case_name])
		var bad: Array[String] = NF.problems(rec, NF.special_cells(rec.before))
		var shown: Array = bad.slice(0, 3)
		assert_eq(bad.size(), 0, "%s %s: no flash in %d frames: %s" % [label, case_name, rec.frames.size(), shown])


# ---------------------------------------------------------------- effect art stays (not counted as flashes)

func test_IR331_6b_blast_beam_crane_and_orb_art_still_exist_in_the_view() -> void:
	var fc: Dictionary = NF.case_of("fire", "YF")
	var rec: Dictionary = await NF.record(self, R3.board(fc.tokens), NF.move_of(fc))
	var kinds: Dictionary = {}
	for f in rec.frames:
		for k in f.fx:
			kinds[k] = true
	assert_true(kinds.has("blast"), "a Firecracker's blast art still appears (fx kinds seen: %s)" % [kinds.keys()])
	var ro: Dictionary = NF.case_of("fire", "Y-")
	var rr: Dictionary = await NF.record(self, R3.board(ro.tokens), NF.move_of(ro))
	var any_fx: bool = false
	for f in rr.frames:
		if not (f.fx as Array).is_empty():
			any_fx = true
	assert_true(any_fx, "a Rocket's beam art still appears")
	var cr: Dictionary = NF.case_of("fire", "YC")
	var rc: Dictionary = await NF.record(self, R3.board(cr.tokens), NF.move_of(cr))
	var crane_seen: bool = false
	for f in rc.frames:
		if (f.fx as Array).has("crane"):
			crane_seen = true
	assert_true(crane_seen, "a Crane still takes off as a flying crane effect")


func test_IR331_8_an_orb_at_its_own_fire_keeps_its_orb_glow_state_and_its_balls() -> void:
	var oc: Dictionary = NF.case_of("fire", "O")
	var rec: Dictionary = await NF.record(self, R3.board(oc.tokens), NF.move_of(oc))
	var glow: bool = false
	var balls: bool = false
	for f in rec.frames:
		for p in f.pics:
			if String(p.state) == "orb_glow":
				glow = true
		if not (f.balls as Array).is_empty():
			balls = true
	assert_true(glow, "the Orb glow state (IR-219) is still shown and is not a flash")
	assert_true(balls, "the Orb balls still fly")


# ---------------------------------------------------------------- combos on the real view (IR-170 widened)

func test_IR170_view_rocket_firecracker_spin_crane_takeoff_and_orb_combos_show_no_flash() -> void:
	var combos: Array = [["R-", "RF"], ["RC", "YC"], ["O", "Y-"], ["O", "O"], ["RF", "YF"], ["RC", "Y|"]]
	for c in combos:
		var toks: Dictionary = {}
		toks[c[0]] = [[3, 4]]
		if toks.has(c[1]):
			(toks[c[1]] as Array).append([4, 4])
		else:
			toks[c[1]] = [[4, 4]]
		var board: BoardModel = R3.board(toks)
		var rec: Dictionary = await NF.record(self, board, R3.swap_move(Vector2i(3, 4), Vector2i(4, 4)), 8.0)
		var bad: Array[String] = NF.problems(rec, NF.special_cells(rec.before))
		var shown: Array = bad.slice(0, 3)
		assert_eq(bad.size(), 0, "%s + %s: no flash: %s" % [c[0], c[1], shown])
