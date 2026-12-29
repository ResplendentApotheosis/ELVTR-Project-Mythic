# GUT tests for IR-219 (26 Dec 2026, plan P1c, findings 6, 16, 20): a Jade Orb that fires alone glows (state "orb_glow") from lift or tap until its first ball,
# draws one ball per target nearest first, pops each target within 0.05 s of its ball landing, and its picture is the last to go; its step is at most 0.4 s.
# PRESENTATION ONLY. Numbers and readings PROVISIONAL (OQ-306 (b) 0.4 s counted from first launch, (c) straight-line nearest, (e) 0.15 / 0.22 / 0.05, (g) Orb removal).
# NEW API (tests/API_CONTRACT.md section 55): PictureTimeline.all_pictures_at (state), GreyboxBoardView.picture_states / ball_states. Glow tests use the STATE name, not the art.
# Check: run res://tests/presentation/test_orb_fire_ir219.gd
extends GutTest

const P := preload("res://tests/helpers/pace.gd")   # CHANGED 28 Dec 2026 (IR-285, IR-287): the 0.22 s ball is read 0.25 s, the 0.4 s step 0.46 s
const SF := preload("res://tests/helpers/specials_frames.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const EPS: float = 0.0005
const SEVEN: Array = [[4, 3], [6, 4], [1, 4], [2, 7], [8, 5], [1, 0], [0, 8]]   # distances from (4,4): 1, 2, 3, 3.61, 4.12, 5, 5.66 (all different)
const ORB: Vector2i = Vector2i(4, 4)


func _tap_seven() -> Dictionary:
	return R3.play(R3.builder({"O": [[4, 4]], "R": SEVEN}), R3.tap_move(ORB))


func _delay_of(step: Dictionary, cell: Vector2i) -> float:
	var cells: Array = step.get("cells", [])
	var delays: Array = step.get("delays", [])
	var k: int = cells.find(cell)
	if k < 0 or delays.size() != cells.size():
		return -1.0
	return float(delays[k])


## Shared plan checks: one ball per target, pop timing, removal order. `want_targets` null = do not compare the set.
func _check_fire(r: Dictionary, want_count: int, label: String) -> Dictionary:
	var balls: Array[Dictionary] = R3.projectiles(r.steps)
	balls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.at) < float(b.at))
	assert_eq(balls.size(), want_count, "%s: one ball per target (and no more)" % label)
	if balls.is_empty():
		return {"balls": balls}
	var st: Array[float] = R3.starts(r.steps)
	var first: float = float(balls[0].at)
	var last_launch: float = float(balls[balls.size() - 1].at)
	var last_land: float = 0.0
	var first_pop: float = INF
	for b in balls:
		last_land = maxf(last_land, float(b.end))
		assert_almost_eq(float(b.p.duration), P.s(0.22), 0.004, "%s: PROVISIONAL OQ-306 (e): flight 0.22 s x PACE_FACTOR" % label)
		var found: bool = false
		for i in R3.idx(r.steps, "clear"):
			var d: float = _delay_of(r.steps[i], b.p.to)
			if d >= 0.0:
				found = true
				var pop: float = st[i] + d
				first_pop = minf(first_pop, pop)
				assert_gte(pop, float(b.end) - EPS, "%s: the pop of %s never starts before its ball lands" % [label, b.p.to])
				assert_lte(pop, float(b.end) + 0.05 + EPS, "%s: PROVISIONAL OQ-306 (e): and starts within 0.05 s of the landing (%s)" % [label, b.p.to])
		assert_true(found, "%s: a clear step names %s with a delay" % [label, b.p.to])
	assert_lte(last_launch - first, 0.15 + EPS, "%s: PROVISIONAL OQ-306 (e): launches spread at most 0.15 s" % label)
	assert_lte(last_land - first, P.s(0.4) + EPS, "%s: PROVISIONAL OQ-306 (b): first launch to last landing at most 0.46 s (IR-285)" % label)
	var fire_start: float = st[int(balls[0].step)]
	assert_gte(first, fire_start + 0.15 - EPS, "%s: the 0.15 s pulse comes before the first ball" % label)
	assert_gte(first_pop, fire_start + 0.15 - EPS, "%s: the first pop is after the pulse" % label)
	return {"balls": balls, "first": first, "last_launch": last_launch, "last_land": last_land, "fire_start": fire_start}


func _check_orb_removal(r: Dictionary, info: Dictionary, label: String) -> void:
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	var gone: float = SF.gone_at(frames, "orb")
	assert_lt(gone, INF, "%s: the Orb's picture is removed" % label)
	if info.has("last_land") and gone < INF:
		assert_gte(gone, float(info.last_land) - EPS, "%s: PROVISIONAL OQ-306 (g): the Orb stays at least until the last ball has landed (gone at %.3f, landing %.3f)" % [label, gone, float(info.last_land)])
		assert_gte(gone, float(info.last_launch) + 0.15 - EPS, "%s: PROVISIONAL OQ-306 (g): and at least 0.15 s after the last launch" % label)


func _expected_order(r: Dictionary, balls: Array, from_cell: Vector2i) -> void:
	var targets: Array = []
	for b in balls:
		targets.append(b.p.to)
	var want: Array = SF.nearest_first(from_cell, targets)
	assert_eq(targets, want, "PROVISIONAL OQ-306 (c): balls leave nearest first (straight-line distance between cell centres; ties lowest, then left-most)")
	for k in range(1, balls.size()):
		assert_gt(float(balls[k].at), float(balls[k - 1].at) + 0.000001, "launch %d is later than launch %d (an order, not all at once)" % [k, k - 1])


# ---------------------------------------------------------------- 1
func test_IR219_T1_orb_tapped_seven_targets_seven_balls_nearest_first_with_pop_and_removal_times() -> void:
	var r: Dictionary = _tap_seven()
	var info: Dictionary = _check_fire(r, 7, "tapped Orb")
	var balls: Array = info.balls
	for b in balls:
		assert_eq(b.p.from, ORB, "every ball leaves the Orb's cell")
	_expected_order(r, balls, ORB)
	_check_orb_removal(r, info, "tapped Orb")


func test_IR219_T1_PROVISIONAL_OQ306c_nearest_first_is_straight_line_distance() -> void:
	var r: Dictionary = _tap_seven()
	var balls: Array[Dictionary] = R3.projectiles(r.steps)
	balls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.at) < float(b.at))
	var last: float = -1.0
	for b in balls:
		var d: float = (Vector2(b.p.to) - Vector2(ORB)).length()
		assert_gte(d, last - 0.0001, "target %s is not nearer than the one launched before it" % b.p.to)
		last = d


func test_IR219_T1_view_seven_balls_are_drawn_the_orb_glows_until_the_first_and_is_the_last_picture_to_go() -> void:
	var board: BoardModel = R3.board({"O": [[4, 4]], "R": SEVEN})
	var rec: Dictionary = await SF.record_view(self, board, R3.tap_move(ORB))
	if rec.is_empty():
		return
	var ids: Dictionary = {}
	var order: Array = []
	for f in rec.frames:
		for b in f.balls:
			if bool(b.get("visible", true)) and not ids.has(b.id):
				ids[b.id] = b
				order.append(b.to)
	assert_eq(ids.size(), 7, "the real view draws 7 balls (one per target), got %d" % ids.size())
	assert_eq(order, SF.nearest_first(ORB, order), "the balls first appear nearest first")
	var span: Vector2 = SF.ball_span(rec.frames)
	if span.x < INF:
		var problem: String = SF.glow_problem(rec.frames, "orb", 0.0, span.x)
		assert_eq(problem, "", "the Orb is in the glow state from the first frame to its first ball: " + problem)
		var gone: float = SF.gone_at(rec.frames, "orb")
		assert_gte(gone, span.y - 0.0001, "the Orb's picture is removed no earlier than the last ball is seen (last ball %.3f, Orb gone %.3f)" % [span.y, gone])
	else:
		fail_test("no ball was visible in the real view")


# ---------------------------------------------------------------- 2
func test_IR219_T2_a_row_rocket_beam_over_an_orb_the_orb_glows_from_contact_and_the_balls_leave_the_orbs_cell() -> void:
	var tokens: Dictionary = {"R-": [[0, 4]], "O": [[4, 4]], "R": [[1, 1], [3, 1], [6, 6], [8, 2]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.tap_move(Vector2i(0, 4)), "rocket sets off an orb")
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	var balls: Array[Dictionary] = R3.projectiles(r.steps)
	assert_eq(balls.size(), 4, "four targets, four balls")
	if balls.is_empty():
		return
	var first: float = INF
	for b in balls:
		first = minf(first, float(b.at))
		assert_eq(b.p.from, ORB, "the balls leave from the Orb's cell, not from the Rocket")
	var lifted: float = SF.first_layer(frames, "orb", "waiting")
	assert_lt(lifted, INF, "the set-off Orb is lifted (layer 'waiting')")
	var problem: String = SF.glow_problem(frames, "orb", lifted, first)
	assert_eq(problem, "", "from the contact frame to the first launch the Orb is never plain: " + problem)


# ---------------------------------------------------------------- 3
func test_IR219_T3_orb_swapped_with_a_red_piece_same_checks_and_no_flash_on_all_targets() -> void:
	var tokens: Dictionary = {"O": [[4, 4]], "R": [[5, 4]] + SEVEN.slice(0, 6)}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(ORB, Vector2i(5, 4)), "orb + red")
	var info: Dictionary = _check_fire(r, 7, "Orb + red")
	if info.balls.is_empty() or not SF.need_plan(self, "all_pictures_at"):
		return
	_check_orb_removal(r, info, "Orb + red")
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	var problem: String = SF.glow_problem(frames, "orb", 0.0, float(info.first))
	assert_eq(problem, "", "swapped Orb: glow state from the move's first frame to the first ball: " + problem)
	var first_pop: float = INF
	var st: Array[float] = R3.starts(r.steps)
	for i in R3.idx(r.steps, "clear"):
		for d in r.steps[i].get("delays", []):
			first_pop = minf(first_pop, st[i] + float(d))
	assert_gte(first_pop, float(info.balls[0].end) - EPS, "no target flashes or pops before the first ball has landed")


# ---------------------------------------------------------------- 4
func test_IR219_T4_one_target_one_ball_and_the_orb_leaves_after_it_lands() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"O": [[4, 4]], "R": [[5, 4]]}), R3.swap_move(ORB, Vector2i(5, 4)), "orb + one red")
	var info: Dictionary = _check_fire(r, 1, "one target")
	_check_orb_removal(r, info, "one target")


func test_IR219_T4_no_target_no_ball_no_error_and_the_orb_dissolves() -> void:
	var build: Callable = func() -> BoardModel:
		var b: BoardModel = R3.board({"O": [[0, 0]], "R": [[1, 0], [2, 0]]}, 3, 1)
		b.set_overlay(1, 0, "OB03", 1)
		b.set_overlay(2, 0, "OB03", 1)
		return b
	var r: Dictionary = R3.check_events(self, build, R3.tap_move(Vector2i(0, 0)), "orb with no target")
	assert_eq(R3.projectiles(r.steps).size(), 0, "no ball")
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	assert_lt(SF.gone_at(frames, "orb"), INF, "the Orb pulses and dissolves")
	var problem: String = SF.glow_problem(frames, "orb", 0.0, SF.step_start(r.steps, "fire", "orb_fire") + 0.15)
	assert_eq(problem, "", "it glows through its wait even with nothing to hit: " + problem)


# ---------------------------------------------------------------- 5
func test_IR219_T5_PROVISIONAL_OQ306c_two_targets_equally_far_the_lowest_then_left_most_goes_first() -> void:
	var tokens: Dictionary = {"O": [[4, 4]], "R": [[4, 6], [2, 4], [6, 4], [4, 2], [0, 0], [8, 8]]}
	var r: Dictionary = R3.play(R3.builder(tokens), R3.tap_move(ORB))
	var balls: Array[Dictionary] = R3.projectiles(r.steps)
	balls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.at) < float(b.at))
	assert_eq(balls.size(), 6)
	if balls.size() < 4:
		return
	var got: Array = []
	for k in range(4):
		got.append(balls[k].p.to)
	assert_eq(got, [Vector2i(4, 6), Vector2i(2, 4), Vector2i(6, 4), Vector2i(4, 2)], "the four targets at distance 2 leave lowest first, then left-most")
	for k in range(1, 4):
		assert_gt(float(balls[k].at), float(balls[k - 1].at), "tied targets still leave one after another")


# ---------------------------------------------------------------- 6
func test_IR219_T6_a_drop_item_on_the_board_gets_no_ball_and_the_orb_is_still_the_last_picture_removed() -> void:
	var tokens: Dictionary = {"O": [[4, 4]], "R": SEVEN, "Q": [[7, 7]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.tap_move(ORB), "orb with a drop item on the board")
	var info: Dictionary = _check_fire(r, 7, "drop item on board")
	for b in info.balls:
		assert_ne(b.p.to, Vector2i(7, 7), "no ball to the drop item")
	_check_orb_removal(r, info, "drop item on board")


# ---------------------------------------------------------------- 7
func test_IR219_T7_events_board_and_coins_equal_the_logic_only_result_and_the_move_ends_by_3_s() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"O": [[4, 4]], "R": SEVEN}), R3.tap_move(ORB), "tapped Orb")
	assert_lte(JM.total(r.steps), 3.0 + EPS, "the move ends by 3.0 s")


# ---------------------------------------------------------------- 8 (ADDED 26 Dec 2026: the art has arrived)
## NEW API (tests/API_CONTRACT.md section 56.5): picture_states() entries carry "glow_texture" (the glow node's texture resource_path, "" when not glowing) and "glow_tint" (Color).
func test_IR219_T8_the_glow_is_the_fx_orb_glow_picture_tinted_and_warmed_up_not_two_drawn_circles() -> void:
	assert_true(FxArt.KINDS.has(&"orb_glow"), "FxArt.KINDS holds orb_glow")
	assert_eq(String(FxArt.KINDS.get(&"orb_glow", "")), "fx_orb_glow", "-> fx_orb_glow")
	assert_true(ResourceLoader.exists("res://assets/fx/fx_orb_glow.png"), "the 256 file exists")
	assert_true(ResourceLoader.exists("res://assets/fx/fx_orb_glow_128.png"), "the 128 file exists")
	FxArt.clear_cache()
	FxArt.warm_up()
	assert_true(FxArt.is_cached("fx_orb_glow"), "FxArt.warm_up() has loaded it before move 1 (IR-197)")


func test_IR219_T8_no_draw_circle_in_the_glow_branch_of_the_piece_tile() -> void:
	var lines: PackedStringArray = FileAccess.get_file_as_string("res://scenes/greybox/piece_tile.gd").split("\n")
	var in_glow: bool = false
	var bad: Array[int] = []
	for i in range(lines.size()):
		var l: String = lines[i]
		if l.strip_edges().begins_with("if glow"):
			in_glow = true
			continue
		if in_glow:
			if l.begins_with("\t\t") or l.strip_edges() == "":
				if l.contains("draw_circle"):
					bad.append(i + 1)
			else:
				in_glow = false
	assert_eq(bad, [] as Array[int], "the code-drawn placeholder (two tinted circles) is removed: draw_circle lines in the glow branch %s" % [bad])


func test_IR219_T8_view_the_glowing_orb_has_the_fx_orb_glow_texture_tinted_never_null() -> void:
	var board: BoardModel = R3.board({"O": [[4, 4]], "R": SEVEN})
	var rec: Dictionary = await SF.record_view(self, board, R3.tap_move(ORB))
	if rec.is_empty():
		return
	var checked: int = 0
	for f in rec.frames:
		for p in f.pics:
			if String(p.kind) != "orb" or String(p.state) != SF.GLOW or not bool(p.get("visible", true)):
				continue
			checked += 1
			var path: String = String(p.get("glow_texture", ""))
			assert_true(path.ends_with("fx_orb_glow.png") or path.ends_with("fx_orb_glow_128.png"), "t=%.3f: the glow node's texture is the fx_orb_glow picture (got '%s')" % [float(f.t), path])
			var tint: Variant = p.get("glow_tint", null)
			assert_true(tint is Color and (tint as Color).a > 0.0, "t=%.3f: and it is tinted (a Color with alpha above 0)" % float(f.t))
			if checked >= 3:
				break
		if checked >= 3:
			break
	assert_gt(checked, 0, "some frame shows the Orb in the glow state")
