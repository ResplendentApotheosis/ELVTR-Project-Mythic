# GUT tests for IR-221 (26 Dec 2026, plan P1): a Rocket, Firecracker, Crane or Jade Orb made this move (IR-217) is drawn visibly on its cell in every frame from the start
# of its growth to the end of the move, never hidden under another picture; and no picture leaves the screen without a visible cause within 0.05 s of its removal.
# PRESENTATION ONLY. PROVISIONAL: OQ-306 (d) (a made Orb keeps no armed glow once it has settled; default A).
# NEW API (tests/API_CONTRACT.md section 55): PictureTimeline.all_pictures_at (state, layer, z, hidden) and PictureTimeline.removals(steps, before).
# Check: run res://tests/presentation/test_made_special_stays_ir221.gd
extends GutTest

const SF := preload("res://tests/helpers/specials_frames.gd")
const MS := preload("res://tests/helpers/made_special.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const FRAME: float = 1.0 / 60.0
const CAUSE_WINDOW: float = 0.05


func _crane_orb() -> Dictionary:
	return R3.play(func() -> BoardModel: return MS.crane_orb(), R3.swap_move(Vector2i(2, 6), Vector2i(2, 7)))


func _rocket_orb() -> Dictionary:
	return R3.play(func() -> BoardModel: return MS.rocket_orb(), R3.swap_move(Vector2i(2, 6), Vector2i(2, 7)))


## From the start of the growth ("special" step with a grow) to the plan's end: the made picture of `kind` is seen in every frame, never hidden.
## Returns the list of the frames' pictures of that kind (one per frame) for follow-up checks.
func _assert_always_visible(r: Dictionary, kind: String, label: String) -> Array[Dictionary]:
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	var made: float = -1.0
	var st: Array[float] = R3.starts(r.steps)
	for i in range(r.steps.size()):
		if r.steps[i].type == "special" and String((r.steps[i].look as Dictionary).get("kind", "")) == kind:
			made = st[i]
			break
	assert_gte(made, 0.0, "%s: the plan has the growth of the made %s" % [label, kind])
	var out: Array[Dictionary] = []
	if made < 0.0:
		return out
	for f in frames:
		if float(f.t) < made + SF.EPS:
			continue
		var list: Array[Dictionary] = SF.seen(f.pics, kind)
		assert_false(list.is_empty(), "%s: t=%.3f: the made %s is on screen (drawn, alpha 1, not hidden under a falling piece)" % [label, float(f.t), kind])
		if list.is_empty():
			if get_fail_count() > 5:
				return out
			continue
		assert_gte(float(list[0].get("alpha", 1.0)), 0.999, "%s: t=%.3f: opaque" % [label, float(f.t)])
		assert_gte(float(list[0].get("scale", 1.0)), 0.39, "%s: t=%.3f: at least the growth's start size 0.4x" % [label, float(f.t)])
		out.append(list[0])
		if get_fail_count() > 8:
			return out
	return out


# ---------------------------------------------------------------- 1
func test_IR221_T1_the_made_orb_is_visible_in_every_frame_at_2_6_then_2_7_never_under_the_cranes_copy_and_never_fires() -> void:
	var r: Dictionary = R3.check_events(self, func() -> BoardModel: return MS.crane_orb(), R3.swap_move(Vector2i(2, 6), Vector2i(2, 7)), "crane makes an orb")
	for e in r.events:
		assert_ne(e.type, "orb_fire", "the made Orb never fires (IR-217)")
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var orbs: Array[Dictionary] = _assert_always_visible(r, "orb", "made Orb")
	var cells: Dictionary = {}
	for p in orbs:
		cells[Vector2i(roundi((p.cell as Vector2).x), roundi((p.cell as Vector2).y))] = true
		assert_ne(String(p.get("layer", "")), "fading", "the made Orb is never popped or dissolved")
	assert_true(cells.has(Vector2i(2, 6)), "it is seen at (2,6)")
	assert_true(cells.has(Vector2i(2, 7)), "and then at (2,7)")
	# never under the Crane's lifted copy
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	var fell_in: int = 0
	for f in frames:
		var o: Array[Dictionary] = SF.seen(f.pics, "orb")
		var c: Array[Dictionary] = SF.seen(f.pics, "crane")
		for oc in o:
			for cr in c:
				if String(cr.get("layer", "")) != "waiting":
					continue
				var d: Vector2 = (cr.cell as Vector2) - (oc.cell as Vector2)
				var covers: bool = absf(d.x) < 0.5 * float(cr.scale) and absf(d.y) < 0.5 * float(cr.scale)
				if covers:
					fell_in += 1
					assert_gt(int(oc.get("z", 0)), int(cr.get("z", 0)), "t=%.3f: if the lifted Crane copy overlaps the Orb's centre, the Orb is drawn above it" % float(f.t))
		if get_fail_count() > 6:
			return
	# the take-off frame removes only the Crane's copy
	var take: float = SF.first_layer(frames, "crane", "flying")
	var k: int = int(round(take / FRAME))
	if take < INF and k >= 1:
		var before_ids: Dictionary = {}
		for p in frames[k - 1].pics:
			before_ids[p.id] = String(p.kind)
		var now_ids: Dictionary = {}
		for p in frames[k].pics:
			now_ids[p.id] = true
		for id in before_ids:
			if not now_ids.has(id):
				assert_eq(before_ids[id], "crane", "the take-off frame removes only a Crane picture (%s went)" % str(id))


func test_IR221_T1_PROVISIONAL_OQ306d_a_made_orb_shows_no_armed_glow_once_it_has_settled() -> void:
	var r: Dictionary = _crane_orb()
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	var made: float = SF.step_start(r.steps, "special")
	for f in frames:
		if float(f.t) < made + 0.25 + SF.EPS:   # the 0.25 s merge glow of the GDD row "Special created" may show
			continue
		for p in SF.seen(f.pics, "orb"):
			assert_ne(String(p.get("state", "")), SF.GLOW, "t=%.3f: the made Orb is not in the armed glow state (it will not fire)" % float(f.t))
		if get_fail_count() > 3:
			return


func test_IR221_T1_view_the_built_scene_shows_the_made_orb_in_every_frame_after_its_creation() -> void:
	var rec: Dictionary = await SF.record_view(self, MS.crane_orb(), R3.swap_move(Vector2i(2, 6), Vector2i(2, 7)))
	if rec.is_empty():
		return
	var first: float = INF
	for f in rec.frames:
		if not SF.seen(f.pics, "orb").is_empty():
			first = float(f.t)
			break
	assert_lt(first, INF, "an Orb is drawn in the real view")
	var missing: int = 0
	for f in rec.frames:
		if float(f.t) >= first and SF.seen(f.pics, "orb").is_empty():
			missing += 1
	assert_eq(missing, 0, "from its first frame to the end of the move the made Orb is visible in %d frames lacking it" % missing)


# ---------------------------------------------------------------- 2
func test_IR221_T2_a_made_orb_beside_a_firing_column_rocket_falls_two_cells_visibly_and_is_never_removed() -> void:
	var r: Dictionary = R3.check_events(self, func() -> BoardModel: return MS.rocket_orb(), R3.swap_move(Vector2i(2, 6), Vector2i(2, 7)), "rocket makes an orb")
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var orbs: Array[Dictionary] = _assert_always_visible(r, "orb", "made Orb beside a Rocket")
	var cells: Dictionary = {}
	for p in orbs:
		cells[Vector2i(roundi((p.cell as Vector2).x), roundi((p.cell as Vector2).y))] = true
	for c in [Vector2i(2, 6), Vector2i(2, 7), Vector2i(2, 8)]:
		assert_true(cells.has(c), "the Orb is seen at %s on its way down" % str(c))
	var frames: Array[Dictionary] = SF.plan_frames(r.steps, r.before)
	assert_eq(SF.gone_at(frames, "orb"), INF, "the Orb is never removed")


# ---------------------------------------------------------------- 3
func test_IR221_T3_the_made_column_rocket_is_visible_in_every_frame_is_not_lifted_and_shows_no_hop() -> void:
	var r: Dictionary = R3.check_events(self, func() -> BoardModel: return MS.firecracker_rocket(true), R3.swap_move(Vector2i(3, 5), Vector2i(3, 4)), "made Rocket beside a Firecracker")
	if not SF.need_plan(self, "all_pictures_at"):
		return
	var list: Array[Dictionary] = _assert_always_visible(r, "rocket_col", "made Rocket")
	var cells: Dictionary = {}
	for p in list:
		cells[Vector2i(roundi((p.cell as Vector2).x), roundi((p.cell as Vector2).y))] = true
		assert_ne(String(p.get("layer", "")), "waiting", "the made Rocket is not lifted")
		assert_ne(String(p.get("state", "")), "hop", "the made Rocket shows no hop (IR-142 is for specials that fire)")
	# P at (2,6) is also a column Rocket but it fires; the made one is the picture seen at (3,4)
	for c in [Vector2i(3, 4), Vector2i(3, 5), Vector2i(3, 6)]:
		assert_true(cells.has(c), "a column Rocket picture is seen at %s on the made Rocket's way down" % str(c))


# ---------------------------------------------------------------- 4
func _random_move(board: BoardModel, rng: RandomNumberGenerator) -> Dictionary:
	var options: Array[Dictionary] = []
	for y in range(board.height):
		for x in range(board.width):
			var a: Vector2i = Vector2i(x, y)
			if board.is_special(x, y) and not board.is_locked(x, y):
				options.append({"tap": a})
			for b in [a + Vector2i.RIGHT, a + Vector2i.DOWN]:
				if b.x < board.width and b.y < board.height and board.is_playable(b.x, b.y) and MatchResolver.can_swap(board, a, b):
					options.append({"from": a, "to": b})
	if options.is_empty():
		return {}
	return options[rng.randi_range(0, options.size() - 1)]


func _check_causes(label: String, before: Dictionary, events: Array[BoardEvent], board: BoardModel) -> int:
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var uncaused: int = 0
	for rem in NA_removals(steps, before):
		if String(rem.get("cause", "")) == "":
			uncaused += 1
			if uncaused <= 2:
				fail_test("%s: t=%.3f a %s picture on %s disappears with no cause step within %.2f s" % [label, float(rem.t), String(rem.kind), str(rem.cell), CAUSE_WINDOW])
	return uncaused


func NA_removals(steps: Array, before: Dictionary) -> Array:
	return SF.NA.script(SF.PATH).call("removals", steps, before)


func test_IR221_T4_fuzz_200_seeded_moves_every_removal_has_a_visible_cause_within_0_05_s() -> void:
	if not SF.need_plan(self, "removals"):
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 221
	var plans: int = 0
	var bad: int = 0
	# boards with a Crane swap and an Orb on purpose
	var boards: Array = [
		[MS.crane_orb(), R3.swap_move(Vector2i(2, 6), Vector2i(2, 7))],
		[MS.rocket_orb(), R3.swap_move(Vector2i(2, 6), Vector2i(2, 7))],
		[MS.firecracker_rocket(true), R3.swap_move(Vector2i(3, 5), Vector2i(3, 4))],
		[R3.board({"GC": [[2, 6]]}), R3.swap_move(Vector2i(2, 6), Vector2i(2, 7))],
		[R3.board({"O": [[4, 4]], "R": [[5, 4], [1, 4], [2, 7], [7, 7], [8, 1]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4))],
	]
	for pair in boards:
		var b: BoardModel = pair[0]
		var before: Dictionary = BoardSnapshot.piece_grid(b)
		var events: Array[BoardEvent] = (pair[1] as Callable).call(b)
		bad += _check_causes("fixed board %d" % plans, before, events, b)
		plans += 1
	for level in range(1, 11):
		var attempt: LevelAttempt = LevelLoader.load_file("res://levels/level_%03d.json" % level, {"seed": level})
		var board: BoardModel = attempt.board
		for n in range(19):
			board.moves = 30
			var m: Dictionary = _random_move(board, rng)
			if m.is_empty():
				break
			var before: Dictionary = BoardSnapshot.piece_grid(board)
			var events: Array[BoardEvent] = MatchResolver.tap(board, m.tap) if m.has("tap") else MatchResolver.swap(board, m.from, m.to)
			bad += _check_causes("level %d move %d" % [level, n], before, events, board)
			plans += 1
			if bad > 0:
				break
		if bad > 0:
			break
	assert_eq(bad, 0, "zero uncaused removals")
	assert_gte(plans, 150, "about 200 plans were checked (levels with no legal move are skipped)")


# ---------------------------------------------------------------- 5
func test_IR221_T5_next_move_the_orb_at_2_8_is_tapped_and_takes_the_armed_glow_now() -> void:
	var board: BoardModel = MS.rocket_orb()
	MatchResolver.swap(board, Vector2i(2, 6), Vector2i(2, 7))
	var orbs: Array[Vector2i] = BoardBuilder_find_orb(board)
	assert_eq(orbs, [Vector2i(2, 8)] as Array[Vector2i], "after move 1 the Orb stands at (2,8)")
	if orbs.is_empty() or not SF.need_plan(self, "all_pictures_at"):
		return
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.tap(board, orbs[0])
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var frames: Array[Dictionary] = SF.plan_frames(steps, before)
	var balls: Array[Dictionary] = R3.projectiles(steps)
	var first: float = INF
	for b in balls:
		first = minf(first, float(b.at))
	if first == INF:
		first = SF.step_start(steps, "fire", "orb_fire") + 0.15
	var problem: String = SF.glow_problem(frames, "orb", 0.0, first)
	assert_eq(problem, "", "the tapped Orb takes the armed glow from its first frame: " + problem)


func BoardBuilder_find_orb(board: BoardModel) -> Array[Vector2i]:
	return (load("res://tests/helpers/board_builder.gd") as GDScript).call("find_kind", board, "orb")


# ---------------------------------------------------------------- 6
func test_IR221_T6_events_and_board_equal_the_logic_only_result() -> void:
	var r: Dictionary = R3.check_events(self, func() -> BoardModel: return MS.crane_orb(), R3.swap_move(Vector2i(2, 6), Vector2i(2, 7)), "crane makes an orb")
	assert_lte(JM.total(r.steps), 3.0 + SF.EPS, "the move ends by 3.0 s")
