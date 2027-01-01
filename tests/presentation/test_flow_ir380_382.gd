# GUT tests for IR-380, IR-381, IR-382 (owner chat 1 Jan 2027, "row 189 Option A"): a cell keeps its REAL picture at alpha 1.0 until its own clear effect, no HELD_DIM / ghost copies, a cleared picture
# is gone within 2 frames of its own clear effect, and a cell a RULE keeps empty shows the plain floor tile (no tint) and is REPORTED as a rule wait (hang log, class, cell, seconds, holding step).
# NEW API (tests/API_CONTRACT_h.md H1 to H3): RuleWaits.list(steps, before), _rw("report_lines", [rows]), PictureTimeline.floor_cells_at(steps, t, before); the held-picture layer (HeldPictures, GreyboxBoardView "Held") is removed or holds only alpha-1 floor entries.
# Check: run this file with -gselect=test_flow_ir380_382.
extends GutTest

const PB := preload("res://tests/helpers/picture_bare.gd")
const FH := preload("res://tests/helpers/flow_h.gd")
const L := preload("res://tests/helpers/lantern_v2.gd")
const R10 := preload("res://tests/helpers/round10.gd")
const FG := preload("res://tests/helpers/frame_gate.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0006
const LEVELS: Array[int] = [2, 3, 6, 10, 15, 18, 20, 21, 25]
const SEEDS: Array[int] = [1, 2]
const MAX_MOVES: int = 14
const CLASSES: Array[String] = ["lantern", "crane_clears_first", "slide_only", "setoff_step", "crane_flight", "special_fire", "other_visible", "floor"]


func _rw(fn: String, args: Array) -> Variant:
	return (load("res://src/presentation/rule_waits.gd") as GDScript).callv(fn, args)


func _floors(steps: Array, t: float, before: Dictionary) -> Array:
	return (load("res://src/presentation/picture_timeline.gd") as GDScript).call("floor_cells_at", steps, t, before)


func _api(path: String, fn: String) -> bool:
	var s: GDScript = load(path)
	if s == null:
		fail_test("missing file %s (tests/API_CONTRACT_h.md)" % path)
		return false
	for m in s.get_script_method_list():
		if String(m.name) == fn:
			return true
	fail_test("missing API: %s.%s (tests/API_CONTRACT_h.md)" % [path.get_file(), fn])
	return false


# ---------------------------------------------------------------- IR-380

func test_IR380_4_no_HELD_DIM_no_ghost_alpha_and_no_held_copy_layer_in_the_source() -> void:
	var hits: Array[Dictionary] = FH.grep(["res://src", "res://scenes"], "\\b(HELD_DIM|GHOST_ALPHA|LANTERN_ALPHA_FLOOR|LANTERN_ALPHA_FROM|_held_layer|_held_dead|_held_tiles)\\b")
	assert_eq(hits.size(), 0, "IR-380 (1), (2): no HELD_DIM, no held ghost alpha, no 'held' copy layer in the view: " + str(hits.slice(0, 6)))
	var dead: Array[Dictionary] = FH.grep(["res://src", "res://scenes"], "\\bHELD_DIM\\b")
	assert_eq(dead.size(), 0, "IR-380 test 4: a search of src for HELD_DIM finds nothing")


func test_IR380_1_seeded_bot_moves_draw_every_board_picture_at_alpha_1_and_hold_nothing_but_plain_floor() -> void:
	var bad: Array[String] = []
	var frames: int = 0
	for level in LEVELS:
		for sd in SEEDS:
			for m in PB.replay(level, sd, MAX_MOVES):
				var steps: Array = m.steps
				var total: float = AnimationSteps.total_duration(m.steps)
				var t: float = 0.0
				while t <= total:
					frames += 1
					for pic in PictureTimeline.all_pictures_at(steps, t, m.before):
						if bool(pic.get("on_fade_layer", false)) or bool(pic.get("hidden", false)) or String(pic.layer) == "flying" or String(pic.layer) == "fading":
							continue
						if float(pic.alpha) < 1.0 - 0.0001:
							bad.append("%s t=%.2f: a %s picture at %s has alpha %.2f" % [PB.tag(m), t, pic.kind, str(pic.cell), float(pic.alpha)])
					for h in PB.held_at(steps, t, m.before):
						if String(h.kind) != "floor" or float(h.get("alpha", 1.0)) < 1.0 - 0.0001:
							bad.append("%s t=%.2f: a held %s picture at %s alpha %.2f (IR-380: no held copies, only the plain floor)" % [PB.tag(m), t, h.kind, str(h.cell), float(h.get("alpha", 1.0))])
					t += FRAME * 3.0
	print("IR-380 T1: %d frames sampled, %d problems" % [frames, bad.size()])
	assert_eq(bad.size(), 0, "no dimmed or held picture: " + str(bad.slice(0, 8)))


func test_IR380_1_on_the_built_scene_the_held_layer_is_empty_and_no_live_picture_is_dimmed() -> void:
	var session: LevelSession = FG.new_session(2, 1)
	if session == null:
		fail_test("level 2 does not start")
		return
	var s: Dictionary = R10.scene_on(self, session.board())
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2001
	var held_seen: int = 0
	var dim_seen: int = 0
	for n in range(6):
		var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
		if move.is_empty():
			break
		var rec: Dictionary = await FH.record(self, s, func(b: BoardModel) -> Array[BoardEvent]:
			return session.tap(move.cell) if move.action == "tap" else session.swap(move.from, move.to))
		for f in rec.frames:
			for h in f.held:
				held_seen += 1
				assert_almost_eq(float(h.alpha), 1.0, 0.0001, "IR-380: a held tile has alpha 1.0")
				assert_eq(h.modulate, Color(1, 1, 1, 1), "IR-382 (1): no tint on a held tile")
				assert_eq(String(h.kind), "", "IR-380 (2): no held copy of a piece picture")
			for id in f.pics:
				var p: Dictionary = f.pics[id]
				if bool(p.visible) and float(p.alpha) < 1.0 - 0.001 and float(p.scale) > 0.5:
					dim_seen += 1
		if session.state != LevelSession.PLAYING:
			break
	assert_eq(held_seen, 0, "the scene draws no held piece copy (IR-380 (2))")
	assert_eq(dim_seen, 0, "no live piece picture at alpha below 1.0 (IR-380 (1)); frames with one: %d" % dim_seen)


func test_IR380_2_a_piece_that_waits_for_its_pop_stands_at_alpha_1_until_its_own_pop_start() -> void:
	var bad: Array[String] = []
	var checked: int = 0
	for level in [2, 3, 6, 10]:
		for m in PB.replay(level, 1, MAX_MOVES):
			var steps: Array[Dictionary] = m.steps
			var st: Array[float] = AnimationSteps.start_times(steps)
			for i in range(steps.size()):
				var s: Dictionary = steps[i]
				if String(s.type) != "clear" or s.has("glide_to") or bool(s.get("skip_pop", false)):
					continue
				var delays: Array = s.get("delays", [])
				for k in range(s.cells.size()):
					var wait: float = float(delays[k]) if k < delays.size() else 0.0
					if wait <= FRAME * 2.0 or (s.get("fired", []) as Array).has(s.cells[k]) or (s.get("lifted", []) as Array).has(s.cells[k]):
						continue
					var c: Vector2i = s.cells[k]
					var t_pop: float = st[i] + wait
					var before_pop: Array[Dictionary] = PictureTimeline.pictures_at(steps, c, t_pop - FRAME, m.before)
					checked += 1
					if before_pop.is_empty():
						bad.append("%s cell %s: no picture one frame before its pop start (t=%.3f)" % [PB.tag(m), str(c), t_pop])
					elif float(before_pop[0].get("alpha", 1.0)) < 1.0 - 0.0001:
						bad.append("%s cell %s: alpha %.2f before its pop" % [PB.tag(m), str(c), float(before_pop[0].get("alpha", 1.0))])
	print("IR-380 T2: %d waiting cells checked" % checked)
	assert_eq(bad.size(), 0, str(bad.slice(0, 8)))


# ---------------------------------------------------------------- IR-381

func test_IR381_1_a_cleared_pieces_picture_is_gone_within_2_frames_of_its_own_pop_start() -> void:
	var bad: Array[String] = []
	var checked: int = 0
	for level in LEVELS:
		for sd in SEEDS:
			for m in PB.replay(level, sd, MAX_MOVES):
				var steps: Array[Dictionary] = m.steps
				var st: Array[float] = AnimationSteps.start_times(steps)
				for i in range(steps.size()):
					var s: Dictionary = steps[i]
					if String(s.type) != "clear" or s.has("glide_to") or bool(s.get("skip_pop", false)):
						continue
					var delays: Array = s.get("delays", [])
					for k in range(s.cells.size()):
						var c: Vector2i = s.cells[k]
						if (s.get("fired", []) as Array).has(c) or (s.get("lifted", []) as Array).has(c):
							continue
						var wait: float = float(delays[k]) if k < delays.size() else 0.0
						var t_pop: float = st[i] + wait
						var old: Array[Dictionary] = PictureTimeline.pictures_at(steps, c, maxf(t_pop - FRAME, 0.0), m.before)
						if old.is_empty():
							continue
						checked += 1
						var later: Array[Dictionary] = PictureTimeline.pictures_at(steps, c, t_pop + 2.0 * FRAME + 0.001, m.before)
						for p in later:
							if not bool(p.get("hidden", false)) and String(p.kind) == String(old[0].kind) and String(p.color) == String(old[0].color):
								bad.append("%s col %d row %d picture still drawn 3 frames after its clear (pop start %.3f)" % [PB.tag(m), c.x, c.y, t_pop])
	print("IR-381 T1: %d cleared cells checked" % checked)
	assert_gt(checked, 20, "the sweep clears cells")
	assert_eq(bad.size(), 0, str(bad.slice(0, 8)))


func test_IR381_4_a_picture_left_in_place_for_3_frames_after_the_clear_is_a_failure_of_the_checker() -> void:
	# the check above must fail on a synthetic plan where the old picture stays: a clear whose cell keeps its standing picture (test seam: a plan with a clear step removed)
	var b: BoardModel = BB.blank(9, 9, 3)
	b.palette = BB.spread_palette()
	BB.put(b, "R", [[3, 5], [3, 6], [2, 4]])
	b.set_piece(3, 4, "plain", "P1")
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var events: Array[BoardEvent] = MatchResolver.swap(b, Vector2i(2, 4), Vector2i(3, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, b)
	var clean: Array[Dictionary] = []
	for s in steps:
		if String(s.type) != "clear":
			clean.append(s)
	var st: Array[float] = AnimationSteps.start_times(steps)
	var ci: int = -1
	for i in range(steps.size()):
		if String(steps[i].type) == "clear":
			ci = i
			break
	assert_gt(ci, -1, "the swap clears a match")
	if ci < 0:
		return
	var c: Vector2i = steps[ci].cells[0]
	var t_pop: float = st[ci]
	var real_later: Array[Dictionary] = PictureTimeline.pictures_at(steps, c, t_pop + 2.0 * FRAME + 0.001, before)
	for p in real_later:
		assert_true(bool(p.get("hidden", false)) or String(p.color) != "R", "in the real plan the old R picture is gone 2 frames after its pop start")
	var seam_later: Array[Dictionary] = PictureTimeline.pictures_at(clean, c, t_pop + 3.0 * FRAME, before)
	var still_there: bool = false
	for p in seam_later:
		if String(p.color) == "R":
			still_there = true
	assert_true(still_there, "the seam plan (clear removed) keeps the old picture drawn: this is what the IR-381 check flags")


# ---------------------------------------------------------------- IR-382

func test_IR382_API_rule_waits_list_rows_have_class_group_cell_from_bare_step_rule() -> void:
	if not _api("res://src/presentation/rule_waits.gd", "list"):
		return
	var rows_seen: int = 0
	var classes: Dictionary = {}
	var bad: Array[String] = []
	for level in [6, 10, 15, 18, 20, 21, 25]:
		for m in PB.replay(level, 1, 20):
			for r in _rw("list", [m.steps, m.before]):
				rows_seen += 1
				classes[String(r.get("class", "?"))] = true
				for key in ["class", "group", "cell", "from", "bare", "step", "rule"]:
					if not r.has(key):
						bad.append("%s row without '%s': %s" % [PB.tag(m), key, str(r)])
				if not CLASSES.has(String(r.get("class", ""))):
					bad.append("%s: unknown class %s" % [PB.tag(m), r.get("class", "")])
				if String(r.get("step", "")) == "":
					bad.append("%s: a row without the holding step fails the format check (IR-382 test 5)" % PB.tag(m))
				if String(r.get("group", "")) != "a":
					bad.append("%s: a rule wait is group a, got %s" % [PB.tag(m), r.get("group", "")])
	print("IR-382 API: %d rule-wait rows, classes %s" % [rows_seen, str(classes.keys())])
	assert_gt(rows_seen, 0, "the sweep has at least one rule wait (crane, slide, set-off, lantern) to report")
	assert_eq(bad.size(), 0, str(bad.slice(0, 8)))


func test_IR382_1_a_rule_wait_cell_shows_the_plain_floor_tile_not_a_picture_and_no_tint() -> void:
	if not _api("res://src/presentation/rule_waits.gd", "list") or not _api("res://src/presentation/picture_timeline.gd", "floor_cells_at"):
		return
	var checked: int = 0
	var bad: Array[String] = []
	for level in [6, 10, 15, 18, 20, 21, 25]:
		for m in PB.replay(level, 1, 20):
			for r in _rw("list", [m.steps, m.before]):
				var c: Vector2i = r.cell
				var mid: float = float(r.from) + float(r.bare) * 0.5
				var floors: Array = _floors(m.steps, mid, m.before)
				checked += 1
				if not floors.has(c):
					bad.append("%s %s at %s t=%.2f: the cell does not show the plain floor tile" % [PB.tag(m), r["class"], str(c), mid])
				var d: Dictionary = PB.drawn_at(m.steps, mid, m.before)
				if (d.live as Dictionary).has(c) and String(r["class"]) != "other_visible":
					bad.append("%s %s at %s t=%.2f: a picture is drawn on a rule-wait cell (ghost)" % [PB.tag(m), r["class"], str(c), mid])
	assert_gt(checked, 0, "rule waits found to check")
	assert_eq(bad.size(), 0, str(bad.slice(0, 8)))


func test_IR382_2_a_lit_lantern_floats_at_alpha_1_is_gone_within_2_frames_then_the_floor_and_is_reported() -> void:
	var r: Dictionary = L.play(L.board_with([[4, 4, 0, "R"]]), "R")
	var s: float = L.light_up_start(r.steps)
	assert_gt(s, -1.0, "a lantern lights up")
	var last_seen: float = -1.0
	var t: float = s
	while t < s + 1.0:
		for p in PictureTimeline.lantern_floats_at(r.steps, t):
			assert_almost_eq(float(p.alpha), 1.0, 0.0001, "IR-382 (5a): the floating lantern keeps alpha 1.0 (t=%.3f)" % t)
			last_seen = t
		t += FRAME
	assert_gt(last_seen, 0.0, "the lantern floats")
	assert_eq(PictureTimeline.lantern_floats_at(r.steps, last_seen + 2.0 * FRAME + 0.001).size(), 0, "gone within 2 frames of the float's end (IR-381)")
	if _api("res://src/presentation/rule_waits.gd", "list"):
		var found: bool = false
		for row in _rw("list", [r.steps, r.before]):
			if String(row["class"]) == "lantern" and row.cell == Vector2i(4, 4):
				found = true
				assert_eq(String(row.group), "a")
		assert_true(found, "the lantern wait is listed as class lantern, cell (4,4)")
	if _api("res://src/presentation/picture_timeline.gd", "floor_cells_at"):
		# IR-382 (5b): floor until the entering piece is drawn (IR-380: once it overlaps the cell by 25 percent, about 1 frame after the float here): floor at the float's last frame, floor-or-covered 1 frame after, not 3.
		assert_true(_floors(r.steps, last_seen + 0.001, r.before).has(Vector2i(4, 4)), "right after the float the cell shows the plain floor tile")
		var covered: bool = false
		for p in PictureTimeline.all_pictures_at(r.steps, last_seen + FRAME + 0.001, r.before):
			if absf(p.cell.x - 4.0) < 0.1 and absf(p.cell.y - 4.0) <= 0.75:
				covered = true
		assert_true(covered or _floors(r.steps, last_seen + FRAME + 0.001, r.before).has(Vector2i(4, 4)), "1 frame after the float the cell is the floor or already covered by the entering piece (IR-382 (5b))")


func test_IR382_5_report_lines_carry_class_cell_seconds_step_group_and_the_three_end_counts() -> void:
	if not _api("res://src/presentation/rule_waits.gd", "report_lines"):
		return
	var rows: Array[Dictionary] = [{"class": "crane_clears_first", "group": "a", "cell": Vector2i(3, 4), "from": 0.4, "bare": 0.35, "step": "crane_flight#3", "rule": "IR-353"}]
	var lines: PackedStringArray = _rw("report_lines", [rows])
	var text: String = "\n".join(lines)
	for word in ["rule wait", "crane_clears_first", "(3,4)", "0.35", "crane_flight#3", "group a"]:
		assert_true(text.contains(word), "a rule-wait row names '%s': %s" % [word, text])
	for word in ["rule waits (information)", "group b hangs (failures)", "non-rule bare cells (failures)"]:
		assert_true(text.contains(word), "the report ends with the count '%s'" % word)


func test_IR382_hang_log_tool_lists_rule_waits() -> void:
	var src: String = FileAccess.get_file_as_string("res://tools/timing/hang_log.gd")
	assert_true(src.contains("rule wait") and src.contains("RuleWaits"), "tools/timing/hang_log.gd prints 'rule wait' rows through RuleWaits (IR-382 (2))")
	assert_true(src.contains("rule waits (information)"), "and the end count 'rule waits (information)'")
