# GUT tests for IR-367 (30 Dec 2026, OWNER DECISION: "no cell is ever drawn bare while a level is played"), with IR-363 (group a|b, classes), IR-364 (lantern rows), IR-366 (dead cells) and IR-349 (Orb + Orb blast).
# A cell is DRAWN when a live picture or a HELD picture (PictureTimeline.held_pictures_at, alpha >= 0.50) covers more than 25 percent of it. Needs the new API of tests/API_CONTRACT_d.md; every test that needs it FAILS today.
# Helper: tests/helpers/picture_bare.gd (judge, measure, EXEMPTIONS). Synthetic cases use PB.judge (spec test cases 6, 7, 12, 13); real cases replay plans. Check: -gselect=test_bare_rules_ir367 (about 3 minutes).
extends GutTest

const PB := preload("res://tests/helpers/picture_bare.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const L := preload("res://tests/helpers/lantern_v2.gd")
const FRAME: float = 1.0 / 60.0

# The ten rows of tests/data/holding_step_handcheck.md (level, seed, move, cell x, cell y, class of the holding step). Each is a "logic wait": live_bare 0.43 s to 0.99 s in the old reading.
const SAMPLED: Array[Array] = [
	[3, 7, 5, 6, 2, "other_visible"], [4, 5, 2, 2, 6, "setoff_step"], [4, 6, 2, 1, 6, "slide_only"], [10, 3, 2, 6, 4, "lantern"], [7, 6, 3, 3, 7, "crane_flight"],
	[8, 5, 18, 0, 7, "crane_flight"], [8, 7, 12, 7, 3, "crane_clears_first"], [15, 5, 17, 2, 7, "special_fire"], [35, 1, 3, 6, 3, "crane_flight"], [10, 1, 4, 0, 3, "other_visible"],
]


func _need_api() -> bool:
	if PB.held_api():
		return true
	fail_test("PictureTimeline.held_pictures_at(steps, t, before) is missing (tests/API_CONTRACT_d.md)")
	return false


func _lantern_move() -> Dictionary:
	var b: BoardModel = L.board_with([[4, 4, 0, "R"]])
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = L.match_beside(b, "R")
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	return {"events": events, "steps": steps, "before": before, "board": b}


func _orb_orb() -> Dictionary:
	var board: BoardModel = JM.board_for("orb_orb", 1)
	board.set_piece(4, 4, "plain", "R")
	board.set_piece(5, 4, "plain", "R")
	board.set_piece(4, 4, "orb", "")
	board.set_piece(5, 4, "orb", "")
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	return {"events": events, "steps": steps, "before": before, "board": board}


# ---------------------------------------------------------------- the API itself (IR-367 (1), (2), (3b))
func test_IR367_API_held_list_entries_have_cell_class_alpha_kind_alpha_floor_and_never_share_a_cell() -> void:
	pending("SUPERSEDED 1 Jan 2027 by IR-380 (held ghosts and the alpha floor 0.50 are gone); the new rules are in test_flow_ir380_382.gd")
	return
	if not _need_api():
		return
	var seen_kinds: Dictionary = {}
	var plans: Array[Dictionary] = [_lantern_move(), _orb_orb()]
	for sm in [SAMPLED[4], SAMPLED[6], SAMPLED[0]]:
		var m: Dictionary = PB.move_of(int(sm[0]), int(sm[1]), int(sm[2]))
		if not m.is_empty():
			plans.append(m)
	for p in plans:
		var t: float = 0.0
		var total: float = AnimationSteps.total_duration(p.steps)
		while t <= total:
			var cells: Dictionary = {}
			for h in PB.held_at(p.steps, t, p.before):
				assert_true(h.has("cell") and h.has("class") and h.has("alpha") and h.has("kind"), "an entry has cell, class, alpha, kind: %s" % str(h))
				assert_true(PB.HELD_KINDS.has(String(h.kind)), "kind is one of %s (got %s)" % [str(PB.HELD_KINDS), h.kind])
				assert_true(PB.CLASSES.has(String(h.get("class", ""))) or String(h.get("class", "")) == "", "class is one of the IR-363 (3) names (got %s)" % h.get("class", ""))
				assert_gte(float(h.alpha), PB.ALPHA_FLOOR - 0.0001, "a held picture is held at alpha 0.50 or more (OQ-391 (a)); got %.3f (%s at %s, t %.3f)" % [h.alpha, h.kind, str(h.cell), t])
				assert_false(cells.has(h.cell), "two held pictures never share a cell (IR-367 (3b)): %s at t %.3f" % [str(h.cell), t])
				cells[h.cell] = true
				seen_kinds[String(h.kind)] = true
			t += FRAME * 3.0
	print("IR367 held kinds seen over the sample plans: %s" % str(seen_kinds.keys()))
	assert_true(seen_kinds.has("lantern"), "the lantern move holds a lantern")
	assert_true(seen_kinds.has("fading"), "cleared pieces are held as fading")


func test_IR367_12_alpha_floor_a_held_picture_below_0_50_is_not_drawn() -> void:
	pending("SUPERSEDED 1 Jan 2027 by IR-380 (no held picture, no alpha floor)")
	return
	assert_false(PB.counts_as_drawn(0.40), "alpha 0.40 is not drawn")
	assert_true(PB.counts_as_drawn(0.50), "alpha 0.50 is drawn")
	assert_true(bool(PB.judge(3).fails), "alpha 0.40 for 3 frames: 3 bare frames FAIL (more than 2)")
	assert_false(bool(PB.judge(2).fails), "2 bare frames pass the 2-frame check")


# ---------------------------------------------------------------- IR-367 test 1 and IR-364 test 1: the lantern
func test_IR367_1_lantern_is_drawn_from_lighting_until_the_bell_is_drawn_bare_0_and_the_bell_starts_early_enough() -> void:
	pending("SUPERSEDED 1 Jan 2027 by IR-382 (5): the lantern floats at alpha 1.0, then the plain floor tile, no held lantern")
	return
	if not _need_api():
		return
	var mv: Dictionary = _lantern_move()
	var steps: Array[Dictionary] = mv.steps
	var cell: Vector2i = Vector2i(4, 4)
	assert_eq(L.count(mv.events, "lantern_lit"), 1, "precondition: the lantern is lit")
	var end: float = AnimationSteps.total_duration(steps) + 0.5
	var span: Dictionary = L.float_span(steps, cell, end)
	assert_lt(float(span.first), INF, "the float is drawn")
	var r: Dictionary = PB.measure(steps, mv.before, BoardSnapshot.piece_grid(mv.board))
	assert_almost_eq(PB.bare_of(r, cell), 0.0, 0.0001, "the lantern cell is never bare (`bare` 0)")
	assert_true(((r.held_by_cell as Dictionary).get(cell, []) as Array).has("lantern"), "the held kind of the lantern cell is lantern (report column `held`)")
	assert_gt(float((r.live_by_cell as Dictionary).get(cell, 0.0)), 0.20, "`live_bare` is printed and is the float time at least (it may be up to about 0.37 s)")
	assert_lte(float((r.live_by_cell as Dictionary).get(cell, 0.0)), 0.40 + 0.02, "`live_bare` is about 0.37 s or less (IR-296 ceiling)")
	# every frame from the float's first frame until a live piece covers the cell: a held lantern is in the list
	var t: float = float(span.first)
	var entered: float = -1.0
	var frames: int = 0
	while t <= end:
		var d: Dictionary = PB.drawn_at(steps, t, mv.before)
		if (d.live as Dictionary).has(cell):
			if entered < 0.0:
				entered = t
			break
		assert_true((d.held as Dictionary).has(cell) and String(d.held[cell]) == "lantern", "t %.3f s: the lantern is held in (4,4) while no piece is drawn there" % t)
		frames += 1
		t += FRAME
	assert_gt(entered, 0.0, "a piece is drawn in the lantern cell")
	# (3a) CHANGED 30 Dec 2026 (OQ-393 option A, owner confirmed): no "drawn in the frame after the float's last frame"; the piece overlaps the cell by 25 percent or less ONLY while the lantern is at full alpha
	# (measured at the piece's centre); `bare` is 0 in every frame (asserted above); the held lantern stays in the list until a piece is drawn (loop above).
	var w: Dictionary = L.worst_centre_depth_full_alpha(steps, mv.before, cell, end)
	assert_gt(int(w.frames), 0, "the full-alpha phase has frames to measure")
	assert_lte(float(w.in_cell), 0.25 + 0.02, "while the lantern is at full alpha no piece's centre is inside its cell by more than 0.25 (got %.3f)" % w.in_cell)
	assert_lte(float(w.with_float), 0.25 + 0.02, "while the lantern is at full alpha no piece's centre is inside the floating box by more than 0.25 (got %.3f)" % w.with_float)


func test_IR364_1_a_lantern_move_passes_and_its_row_is_information_the_same_wait_without_a_held_lantern_fails() -> void:
	pending("SUPERSEDED 1 Jan 2027 by IR-382 (5) and test 2 of IR-382: a lantern wait is a rule wait (information), no held lantern")
	return
	if not _need_api():
		return
	var mv: Dictionary = _lantern_move()
	var r: Dictionary = PB.measure(mv.steps, mv.before, BoardSnapshot.piece_grid(mv.board))
	assert_false(PB.fails_move(r), "the lantern move passes the gate: %s" % str(PB.failing_runs(r)))
	# the lantern picture removed at the float's last frame while the piece is 0.2 s away: 12 bare frames FAIL the 2-frame check; the same on a non-lantern cell with nothing held fails too
	assert_true(bool(PB.judge(12).fails), "0.2 s bare after the float fails (IR-367 (5), strict default OQ-391 (b))")
	assert_eq(String(PB.judge(12).why), "two_frames")
	assert_true(bool(PB.judge(int(round(0.37 / FRAME))).fails), "the 0.37 s wait on a non-lantern cell with nothing held fails")


func test_IR364_2_no_other_column_waits_on_the_lantern() -> void:
	if not _need_api():
		return
	var mv: Dictionary = _lantern_move()
	var r: Dictionary = PB.measure(mv.steps, mv.before, BoardSnapshot.piece_grid(mv.board))
	var bad: Array[String] = []
	for c in (r.live_by_cell as Dictionary):
		if (c as Vector2i).x != 4 and float(r.live_by_cell[c]) >= PB.LIMIT:
			bad.append("%s live_bare %.2f s" % [str(c), r.live_by_cell[c]])
	assert_eq(bad.size(), 0, "no cell outside the lantern's column is without a live picture 0.50 s or more because of the lantern: %s" % str(bad))


# ---------------------------------------------------------------- IR-363: groups, classes, held pictures carry the logic waits
func test_IR363_1_the_ten_sampled_logic_waits_are_drawn_the_whole_time_bare_at_most_2_frames() -> void:
	pending("SUPERSEDED 1 Jan 2027 by IR-380 / IR-382 (4): waits show the plain floor tile and are reported, the 2-frame fail is gone")
	return
	if not _need_api():
		return
	var bad: Array[String] = []
	var info: int = 0
	for row in SAMPLED:
		var m: Dictionary = PB.move_of(int(row[0]), int(row[1]), int(row[2]))
		var tag: String = "L%d seed %d move %d" % [row[0], row[1], row[2]]
		if m.is_empty():
			bad.append("%s: not reproduced" % tag)
			continue
		var r: Dictionary = PB.of_move(m)
		var cell: Vector2i = Vector2i(int(row[3]), int(row[4]))
		var live: float = float((r.live_by_cell as Dictionary).get(cell, 0.0))
		var bare: float = PB.bare_of(r, cell)
		print("IR363 %s col %d row %d bare %.3f live_bare %.3f held %s class %s" % [tag, cell.x, cell.y, bare, live, str((r.held_by_cell as Dictionary).get(cell, [])), row[5]])
		if live >= PB.LIMIT:
			info += 1
		if PB.fails_move(r):
			bad.append("%s: %s" % [tag, str(PB.failing_runs(r)[0])])
		elif live >= PB.LIMIT and ((r.held_by_cell as Dictionary).get(cell, []) as Array).is_empty():
			bad.append("%s: live_bare %.2f s with no held picture named in the report" % [tag, live])
	assert_eq(bad.size(), 0, "%d sampled rows fail: %s" % [bad.size(), "; ".join(bad)])
	assert_gt(info, 0, "at least one sampled row is a group a row covered by a held picture (live_bare 0.50 s or more, bare 0)")


func test_IR363_1_a_crane_flight_wait_of_0_80_s_with_the_held_picture_removed_fails() -> void:
	pending("SUPERSEDED 1 Jan 2027 by IR-382 (4): a rule wait has no time limit of its own")
	return
	# synthetic (IR-363 test 1, second half): bare 0.80 s = 48 frames
	assert_true(bool(PB.judge(48).fails))
	assert_eq(String(PB.judge(48).why), "limit", "0.80 s is over the 0.50 s limit")


func test_IR367_7_group_a_with_nothing_drawn_fails_with_a_fading_piece_held_it_passes() -> void:
	pending("SUPERSEDED 1 Jan 2027 by IR-380 (no fading piece is held) and IR-382 (a rule wait is information)")
	return
	assert_true(bool(PB.judge(36).fails), "a cell bare 0.60 s fails (also IR-363 (2))")
	assert_true(bool(PB.judge(12).fails), "the cell with the fading picture removed at the end of its pop and the filler 0.2 s away: bare 0.2 s FAILS (IR-367 test 6)")


func test_IR367_classes_are_the_closed_list_of_IR363_3() -> void:
	assert_eq(PB.CLASSES, ["lantern", "crane_clears_first", "slide_only", "setoff_step", "crane_flight", "special_fire", "other_visible", "hang"] as Array[String])


# ---------------------------------------------------------------- IR-367 (5a), test 13: the closed named-exemption list
func test_IR367_13_named_exemption_the_list_is_closed_one_entry_crane_lift_frame_and_never_lifts_0_50_s() -> void:
	assert_eq(PB.EXEMPTIONS.size(), 1, "the list has exactly one entry today")
	assert_eq(String(PB.EXEMPTIONS[0].name), "crane_lift_frame")
	assert_eq(int(PB.EXEMPTIONS[0].frames), 1, "at most 1 frame")
	assert_true(PB.EXEMPTIONS[0].has("cell") and PB.EXEMPTIONS[0].has("reason"), "an entry has name, cell, frames, reason")
	assert_false(bool(PB.judge(1, "crane_lift_frame").fails), "the Crane's slot bare 1 frame at take-off passes")
	assert_true(bool(PB.judge(2, "crane_lift_frame").fails), "bare 2 frames there fails")
	assert_true(bool(PB.judge(30, "crane_lift_frame").fails), "a crane_lift_frame of 0.50 s fails: the limit is never lifted")
	assert_true(bool(PB.judge(1, "made_up_name").fails), "a name that is not in the list lifts nothing")


func test_IR367_13_a_crane_takeoff_move_lists_its_exempted_frames_by_name_and_has_no_other_bare_frame() -> void:
	if not _need_api():
		return
	var m: Dictionary = PB.move_of(7, 6, 3)   # a Crane takes off from (4,7)
	assert_false(m.is_empty(), "L7 seed 6 move 3 exists (a Crane takes off)")
	if m.is_empty():
		return
	var r: Dictionary = PB.of_move(m)
	for e in (r.exempted as Array):
		print("IR367 exempted frame: %s cell %s frames %d at %.3f s" % [e.name, str(e.cell), int(e.frames), float(e.t)])
		assert_eq(String(e.name), "crane_lift_frame", "only the listed name appears")
		assert_lte(int(e.frames), 1, "at most 1 frame")
	assert_false(PB.fails_move(r), "the Crane move passes: %s" % str(PB.failing_runs(r)))
	var slot: Vector2i = Vector2i(4, 7)
	assert_lte(PB.bare_of(r, slot), 1.0 * FRAME + 0.0001, "the Crane's slot is bare at most 1 frame (IR-353 (1))")


func test_IR367_13_crane_lift_frame_matches_only_the_slot_at_take_off_neighbours_must_be_drawn_no_spread() -> void:
	var tks: Array[Dictionary] = [{"cell": Vector2i(4, 7), "t": 1.0}]
	assert_eq(PB.crane_match(Vector2i(4, 7), 1.0, 1, tks).kind, "slot", "slot cell, run starts at take-off")
	assert_eq(PB.crane_match(Vector2i(4, 7), 1.0 + FRAME, 1, tks).kind, "slot", "within 1 frame")
	assert_eq(PB.crane_match(Vector2i(4, 7), 1.0 + 3.0 * FRAME, 1, tks).kind, "", "a later run on the slot is not exempt (no spread)")
	assert_eq(PB.crane_match(Vector2i(4, 7), 1.0 - 3.0 * FRAME, 1, tks).kind, "", "an earlier run on the slot is not exempt")
	assert_eq(PB.crane_match(Vector2i(5, 7), 1.0, 1, tks).kind, "", "another column is not exempt")
	assert_eq(PB.crane_match(Vector2i(4, 6), 1.0, 1, tks).kind, "neighbour", "the cell above must be drawn: a bare frame there fails")
	assert_eq(PB.crane_match(Vector2i(4, 8), 1.0, 1, tks).kind, "neighbour", "the cell below must be drawn: a bare frame there fails")
	assert_eq(PB.crane_match(Vector2i(4, 5), 1.0, 1, tks).kind, "", "two cells away is a normal run")
	assert_true(bool(PB.judge(2, "crane_lift_frame").fails), "a 2-frame run at take-off is not exempt and fails")


func test_IR367_13_crane_takeoff_report_counts_crane_lift_frames_per_level_and_flags_bug_rows() -> void:
	var fake: Array = [{"runs": [{"exempt": "crane_lift_frame", "frames": 2, "cell": Vector2i(1, 1), "from": 0.5}, {"exempt": "crane_lift_frame", "frames": 1, "cell": Vector2i(2, 1), "from": 0.6},
		{"exempt": "", "neighbour": true, "frames": 1, "cell": Vector2i(2, 0), "from": 0.6}]}]
	var fs: Dictionary = PB.crane_lift_summary(fake)
	assert_eq(int(fs.count), 1, "one clean crane_lift_frame")
	assert_eq((fs.bug_rows as Array).size(), 2, "a take-off over 1 frame and a bare neighbour are BUG rows")
	if not _need_api():
		return
	var ms: Array = []
	for n in range(1, 9):
		var m: Dictionary = PB.move_of(7, 6, n)
		if not m.is_empty():
			ms.append(PB.of_move(m))
	var sum: Dictionary = PB.crane_lift_summary(ms)
	print("IR367 level 7: crane_lift_frame count %d, BUG rows %s" % [int(sum.count), str(sum.bug_rows)])
	assert_eq((sum.bug_rows as Array).size(), 0, "no Crane take-off shows more than 1 frame and no neighbour is bare: %s" % str(sum.bug_rows))


# ---------------------------------------------------------------- IR-367 (6), test 8, IR-349, IR-352 test 5: Orb + Orb
func test_IR367_8_orb_orb_nothing_is_measured_before_the_refill_start_and_no_ghost_is_held_in_a_blast_cell() -> void:
	if not _need_api():
		return
	var mv: Dictionary = _orb_orb()
	var steps: Array[Dictionary] = mv.steps
	var rs: float = PB.refill_start(steps)
	assert_gt(rs, 0.0, "the plan has a blast and a refill start (PictureTimeline.blast_refill_start, tests/API_CONTRACT_d.md)")
	var whirl_end: float = 0.0
	var st: Array[float] = AnimationSteps.start_times(steps)
	var whirl_found: bool = false
	for i in range(steps.size()):
		if String(steps[i].get("hold_rule", "")) == "IR-332":
			whirl_found = true
			whirl_end = st[i] + float(steps[i].duration)
	assert_true(whirl_found, "the whirl stays a named hold (hold_rule IR-332)")
	assert_gte(rs, whirl_end - 0.0001, "the refill starts at or after the whirl's end")
	var r: Dictionary = PB.measure(steps, mv.before, BoardSnapshot.piece_grid(mv.board))
	for run in (r.runs as Array):
		if float(run.from) > 0.16:
			assert_gte(float(run.from), rs - FRAME, "nothing is measured before the refill start (%.3f s): run at %s from %.3f s" % [rs, str(run.cell), run.from])
	# no ghost: from the refill start no held `fading` entry in any cell of the board
	var t: float = rs
	var total: float = AnimationSteps.total_duration(steps)
	var ghosts: int = 0
	while t <= total:
		for h in PB.held_at(steps, t, mv.before):
			if String(h.kind) == "fading":
				ghosts += 1
		t += FRAME
	assert_eq(ghosts, 0, "no ghost of a blasted piece is held in a blast cell (IR-367 (6)): %d fading entries" % ghosts)
	# 0.50 s limit only, no 2-frame rule: runs of blast cells are judged by the limit alone
	for run in (r.runs as Array):
		if bool(run.blast):
			assert_eq(bool(run.fails), float(run.len) >= PB.LIMIT - 0.0005, "a blast cell fails only at 0.50 s (run %s, %d frames)" % [str(run.cell), run.frames])
	assert_false(PB.fails_move(r), "no blast cell is bare 0.50 s or more from the refill start (longest %.2f s at %s)" % [r.worst, str(r.cell)])
	assert_true(bool(PB.judge(6, "", true).fails) == false, "a blast cell bare 0.20 s (6 frames) passes")
	assert_true(bool(PB.judge(30, "", true).fails), "a blast cell bare 0.50 s fails")


# ---------------------------------------------------------------- IR-367 (7), test 9 and 14, IR-366: a cell the logic never fills
func test_IR367_9_a_cell_the_logic_never_fills_is_held_floor_and_not_a_breach() -> void:
	if not _need_api():
		return
	var found: Array[String] = []
	for level in [2, 3, 6, 10, 15, 18, 20, 21, 25]:
		for m in PB.replay(level, 1, 30):
			if bool(m.win):
				continue
			var after: Dictionary = BoardSnapshot.piece_grid(m.after_board)
			var dead: Array[Vector2i] = []
			for c in m.before:
				if not after.has(c) and (m.after_board as BoardModel).is_playable(c.x, c.y):
					dead.append(c)
			if dead.is_empty():
				continue
			var r: Dictionary = PB.of_move(m)
			for c in dead:
				found.append("%s %s" % [PB.tag(m), str(c)])
				assert_true((r.floors as Array).has(c), "%s: dead cell %s is listed as held floor" % [PB.tag(m), str(c)])
			assert_false(PB.fails_move(r), "%s: a dead cell is not a breach" % PB.tag(m))
	if found.is_empty():
		pending("IR-367 (7), OQ-390: no dead cell occurs in the seeded sample (levels 2 to 25, seed 1, 30 moves); a built case needs a level with a blocker that both the fall and the slide miss")
	else:
		print("IR367 dead cells found: %s" % str(found.slice(0, 6)))


func test_IR367_14_the_dead_cell_floor_tint_is_a_darker_modulate_when_the_engineer_calls_it_simple() -> void:
	pending("SUPERSEDED 1 Jan 2027 by IR-382 (1): the darker dead-cell modulate is REMOVED (plain floor tile)")
	return
	var s: GDScript = load("res://src/theme/obstacle_theme.gd")
	var has_it: bool = false
	for m in s.get_script_method_list():
		if String(m.name) == "dead_cell_tint":
			has_it = true
	if not has_it:
		pending("ObstacleTheme.dead_cell_tint() -> Color not exposed yet (IR-367 (7), OQ-391 (d)); pending until the engineer exposes it or reports that the tint is not simple")
		return
	var c: Color = s.call("dead_cell_tint")
	assert_lt(c.r + c.g + c.b, 3.0 - 0.05, "the tint multiplies the floor tile darker than white")
	assert_gt(c.r + c.g + c.b, 1.0, "but not black")
	assert_almost_eq(c.a, 1.0, 0.0001, "the tint does not change the alpha")
