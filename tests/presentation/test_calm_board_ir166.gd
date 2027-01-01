# NOTE 24 Dec 2026 (IR-187 (5), round 10): the idle pulse of (5) does not start until 0.5 s after a special appears; the quiet window and the growth are tested in test_special_grow_ir187.gd (the still-board checks below are unchanged).
# GUT tests for IR-166 (owner round 5b, 22 Dec 2026, "the board feels nervous and shaky"): bounce only when a piece comes to rest at its final cell, one 4%
# overshoot, no shake except the finale and Jade Orb + Jade Orb (one at a time), and nothing moves on a still board. Presentation only (IR-148).
# NEW API (tests/API_CONTRACT.md section 46):
#   AnimationSteps.has_landing(plan: Array, step_index: int, cell: Vector2i) -> bool   true only when the piece that the "fall" or "spawn" step at `step_index` puts on `cell`
#       comes to rest there (no later step of the plan clears, sets off or moves it, OQ-252 (b) A); a pass-through piece has "land" none (no squash, no overshoot)
#   plan: "shake" steps {"type": "shake", "source": "finale" | "orb_orb", "duration", "px"}; no step of any other source; the "crane_thud" step has no shake_* fields
#   ShakeGate (src/presentation/shake_gate.gd, class_name ShakeGate extends RefCounted): request(source: String, now: float, duration: float) -> bool  (true and starts it only for
#       "finale" or "orb_orb" and only when no shake is running at `now`), is_running(now: float) -> bool; the board view starts every shake through one ShakeGate
#   GreyboxBoardView.still_sample() -> Array[Dictionary]   one entry per board picture: {"cell", "kind", "offset": Vector2 (from its cell centre), "scale": Vector2, "rotation": float,
#       "color": Color (its modulate)}; the view's idle motion advances in _process(delta) so a test can step it with view._process(1.0 / 60.0)
#   plan: a converted special's fire step (from_slot) holds "idle_pulse": {"max_scale": 1.03, "period": >= 1.2} and no "wobble" field; "lifted" clear steps and "crane_react" steps have none
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const PA := preload("res://tests/helpers/picture_api.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const GATE: String = "res://src/presentation/shake_gate.gd"
const VIEW: String = "res://scenes/greybox/greybox_board_view.gd"
const EPS: float = 0.0005
const FRAME: float = 1.0 / 60.0
const SPECIAL_KINDS: Array[String] = ["rocket_row", "rocket_col", "firecracker", "crane", "orb"]


# ---------------------------------------------------------------- (1) bounce only on rest

## True when a later step of the plan clears `cell` or moves a piece off it.
func _touched_later(steps: Array, after: int, cell: Vector2i) -> bool:
	for j in range(after + 1, steps.size()):
		var s: Dictionary = steps[j]
		match String(s.type):
			"clear":
				if (s.cells as Array).has(cell) and not (s.get("lifted", []) as Array).has(cell):
					return true
				if (s.get("lifted", []) as Array).has(cell):
					return true
			"fall":
				for m in s.moves:
					if m["from"] == cell:
						return true
	return false



func test_IR166_in_a_cascade_only_pieces_at_rest_get_a_landing() -> void:
	var api: bool = R3.need(self, "has_landing")   # the squash check below does not need it, so it fails for its own reason now
	var r: Dictionary = JM.run("cascade")
	var has_true: bool = false
	var has_false: bool = false
	var landing_cells: Dictionary = {}
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		var cells: Array = []
		if s.type == "fall":
			for m in s.moves:
				cells.append(m["to"])
		elif s.type == "spawn":
			cells = (s.get("cell_delays", {}) as Dictionary).keys()
		for c in cells:
			var want: bool = not _touched_later(r.steps, i, c)
			var got: bool = want
			if api:
				got = bool(NA.script(R3.AS_PATH).call("has_landing", r.steps, i, c))
			assert_eq(got, want, "step %d (%s), cell %s: a piece that is cleared or moves again has no landing, a resting piece has one" % [i, s.type, c])
			has_true = has_true or got
			has_false = has_false or not got
			if got:
				landing_cells[c] = true
	assert_true(has_true, "some pieces of the cascade come to rest and land (the oracle found none: the cascade board changed?)")
	assert_true(has_false, "and some pass through (the ones the cascade clears)")
	for k in range(r.steps.size()):
		if r.steps[k].type != "squash":
			continue
		for c in r.steps[k].cells:
			var source: int = -1
			for i in range(k - 1, -1, -1):   # the latest fall or spawn step that put a piece on this cell
				var s2: Dictionary = r.steps[i]
				if s2.type == "fall" and (s2.moves as Array).any(func(m: Dictionary) -> bool: return m["to"] == c):
					source = i
					break
				if s2.type == "spawn" and (s2.get("cell_delays", {}) as Dictionary).has(c):
					source = i
					break
			assert_gte(source, 0, "squash cell %s has a fall behind it" % c)
			if source >= 0:
				assert_false(_touched_later(r.steps, source, c), "step %d: a squash starts only on a piece that is landing; the piece on %s is cleared or moves again (it passes through)" % [k, c])
	for f in JM.of_type(r.steps, "fall") + JM.of_type(r.steps, "spawn"):
		var land: Dictionary = f.get("land", {})
		assert_almost_eq(float(land.get("overshoot", 0.0)), float(AnimationSteps.land_dict().overshoot), EPS, "one overshoot")
		assert_eq(land.get("squash", []), AnimationSteps.land_dict().squash)


func test_IR166_a_still_piece_gets_no_squash_in_a_fall_with_three_columns() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"RF": [[4, 6]]}), R3.tap_move(Vector2i(4, 6)), "blast over three columns")
	var moved: Dictionary = {}
	for s in r.steps:
		if s.type == "fall":
			for m in s.moves:
				moved[m["to"]] = true
		elif s.type == "spawn":
			for c in (s.get("cell_delays", {}) as Dictionary):
				moved[c] = true
	for s in JM.of_type(r.steps, "squash"):
		for c in s.cells:
			assert_true(moved.has(c), "cell %s did not move in any fall, so it has no squash (scale stays exactly (1, 1))" % c)
	var falls: Array = JM.of_type(r.steps, "fall")
	if not falls.is_empty():
		var d: Array = (falls[0].column_delays as Dictionary).values()
		d.sort()
		assert_eq(d.size(), 3)
		for k in range(mini(d.size(), 3)):
			# CHANGED 30 Dec 2026 (IR-337 (4)): the 0.02 s per-column spread is removed; columns start together (offset 0).
			assert_almost_eq(float(d[k]), 0.0, 0.002, "no stagger: column place %d starts at offset 0" % k)


# ---------------------------------------------------------------- (2) and (3) Crane thud has no shake; shake only finale and Orb + Orb

func _shakes(steps: Array) -> Array:
	return JM.of_type(steps, "shake")


func test_IR166_a_crane_landing_plan_has_no_shake_step_even_with_four_flights() -> void:
	var plans: Array = [
		JM.run("crane").steps,
		PA.crane_firecracker().steps,
		R3.play(R3.builder({"O": [[4, 4]], "RC": [[5, 4]], "R": [[0, 0], [2, 1], [6, 1], [8, 2]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4))).steps,
	]
	for steps in plans:
		assert_eq(_shakes(steps).size(), 0, "no shake in a plan whose only effect is Crane landings")
		for i in R3.idx(steps, "crane_thud"):
			for key in steps[i]:
				assert_false(String(key).begins_with("shake"), "the thud step has no shake_* field (got %s)" % key)


func _overlaps(steps: Array) -> int:
	var st: Array[float] = AnimationSteps.start_times(JM._typed(steps))
	var worst: int = 0
	for i in range(steps.size()):
		if steps[i].type != "shake":
			continue
		var running: int = 0
		for j in range(steps.size()):
			if steps[j].type == "shake" and st[j] <= st[i] + 0.00001 and st[i] < st[j] + float(steps[j].get("duration", 0.0)) - 0.00001:
				running += 1
		worst = maxi(worst, running)
	return worst


func test_IR166_shake_steps_exist_only_with_source_finale_or_orb_orb_and_never_overlap() -> void:
	var finale: Array = PA.finale_plan(func() -> BoardModel:
		var b: BoardModel = R3.board()
		b.moves = 10
		return b).steps
	var plans: Dictionary = {
		"finale": finale, "orb_orb": JM.run("orb_orb").steps,
		"rocket tap": JM.run("rocket").steps, "firecracker tap": JM.run("firecracker").steps,
		"crane + firecracker": PA.crane_firecracker().steps, "orb + rocket": JM.run("orb_rocket").steps, "plain cascade": JM.run("cascade").steps,
		"rocket + firecracker": R3.play(R3.builder({"R-": [[4, 4]], "YF": [[5, 4]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4))).steps,
		"firecracker + firecracker": R3.play(R3.builder({"RF": [[4, 4]], "YF": [[5, 4]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4))).steps,
	}
	for name in plans:
		var shakes: Array = _shakes(plans[name])
		for s in shakes:
			assert_true(["finale", "orb_orb"].has(String(s.get("source", ""))), "%s: a shake with source %s" % [name, s.get("source", "none")])
			if name != "finale" and name != "orb_orb":
				fail_test("%s: this plan must hold no shake step" % name)
		assert_lte(_overlaps(plans[name]), 1, "%s: at most one shake at any moment" % name)


func test_IR166_a_second_shake_request_while_one_runs_is_not_started() -> void:
	for fn in ["request", "is_running"]:
		if not NA.has_fn(GATE, fn):
			fail_test("missing API: ShakeGate.%s (tests/API_CONTRACT.md section 46)" % fn)
			return
	var gate: Object = NA.script(GATE).new()
	assert_true(bool(gate.call("request", "finale", 0.0, 0.5)), "the first shake starts")
	assert_true(bool(gate.call("is_running", 0.2)))
	assert_false(bool(gate.call("request", "orb_orb", 0.2, 0.5)), "a second request while one runs does not start (never stacked)")
	assert_false(bool(gate.call("request", "orb_orb", 0.4999, 0.5)), "still running just before its end")
	assert_false(bool(gate.call("is_running", 0.6)), "the first one has ended")
	assert_true(bool(gate.call("request", "orb_orb", 0.6, 0.5)), "after it ends, Orb + Orb may shake")
	for source in ["firecracker", "crane_thud", "blast", ""]:
		var other: Object = NA.script(GATE).new()
		assert_false(bool(other.call("request", source, 0.0, 0.1)), "source '%s' may never shake the screen" % source)


func test_IR166_the_board_view_starts_a_shake_only_from_a_shake_step() -> void:
	var file: FileAccess = FileAccess.open(VIEW, FileAccess.READ)
	assert_not_null(file)
	if file == null:
		return
	var current: String = ""
	var bad: Array[String] = []
	var n: int = 0
	for line in file.get_as_text().split("\n"):
		n += 1
		var code: String = line.split("#")[0]
		if code.begins_with("func "):
			current = code.substr(5).split("(")[0]
		if code.contains("_shake(") and not code.begins_with("func "):
			if current != "play_step" and current != "_play_shake":
				bad.append("line %d in %s" % [n, current])
	assert_eq(bad, [], "the Firecracker blast and the Crane thud must not shake the screen (IR-166 (3), OQ-252 (a) A); only a 'shake' step may")


# ---------------------------------------------------------------- (5) a still board

func _view(board: BoardModel) -> GreyboxBoardView:
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	view.setup(board)
	return view


func _still_board() -> BoardModel:
	var b: BoardModel = BB.blank(9, 9, 3)
	b.palette = BB.spread_palette()
	BB.put(b, "R-", [[1, 1]])
	BB.put(b, "Y|", [[3, 1]])
	BB.put(b, "BF", [[5, 1]])
	BB.put(b, "GC", [[7, 1]])
	BB.put(b, "O", [[1, 3]])
	BB.put(b, "Q", [[3, 3]])
	BB.put(b, "H", [[5, 3]])
	b.set_overlay(7, 3, "OB03", 1)
	b.add_content("OB02", 1, 5, 2)
	return b


func _check_still(view: GreyboxBoardView, label: String) -> void:
	if not view.has_method("still_sample"):
		fail_test("missing API: GreyboxBoardView.still_sample (tests/API_CONTRACT.md section 46)")
		return
	var first: Dictionary = {}
	var previous: Dictionary = {}
	var specials_seen: int = 0
	for frame in range(180):   # 3 s at 60 fps, no input
		view._process(FRAME)
		var now: Dictionary = {}
		for e in view.still_sample():
			now[e.cell] = e
		if frame == 0:
			first = now
		for c in now:
			var e: Dictionary = now[c]
			assert_lt((e.offset as Vector2).length(), 0.0001, "%s frame %d cell %s: offset is zero" % [label, frame, c])
			assert_almost_eq(float(e.rotation), 0.0, 0.0001, "%s frame %d cell %s: rotation 0" % [label, frame, c])
			assert_eq(e.color, first[c].color, "%s frame %d cell %s: constant colour" % [label, frame, c])
			var sc: Vector2 = e.scale
			if SPECIAL_KINDS.has(String(e.kind)):
				specials_seen += 1
				assert_between(sc.x, 1.0 - 0.0001, 1.03 + 0.0001, "%s frame %d: a special pulses between 1.00 and 1.03" % [label, frame])
				assert_almost_eq(sc.x, sc.y, 0.0001, "%s: its scale stays square" % label)
				if previous.has(c):
					assert_lte(absf(sc.x - (previous[c].scale as Vector2).x), 0.01, "%s frame %d: its scale changes smoothly (no jump above 0.01)" % [label, frame])
			else:
				assert_eq(sc, Vector2.ONE, "%s frame %d cell %s (%s): completely static, scale exactly 1.0" % [label, frame, c, e.kind])
		previous = now
		if get_fail_count() > 8:
			return
	assert_eq(first.size() > 0, true, "%s: the view listed its pictures" % label)
	return


func test_IR166_a_still_board_with_every_kind_of_picture_does_not_move() -> void:
	_check_still(_view(_still_board()), "all kinds")


func test_IR166_a_cart_level_after_it_settles_does_not_move() -> void:
	var attempt: LevelAttempt = LevelLoader.load_file("res://tests/level_loader/fixtures/cart_shape_level.json", {"seed": 20})   # CHANGED 25 Dec 2026: level 20 carries an hp cart that step 3 reworks; the fixture is a synthetic level with a harvest cart
	_check_still(_view(attempt.board), "cart level fixture")


# ---------------------------------------------------------------- (4)/(6) waiting specials

func test_IR166_a_converted_special_only_pulses_and_a_lifted_special_and_a_waiting_crane_hold_still() -> void:
	var r: Dictionary = JM.run("orb_rocket")
	var slots: int = 0
	for s in JM.of_type(r.steps, "fire"):
		if not bool(s.get("from_slot", false)):
			continue
		slots += 1
		var pulse: Dictionary = s.get("idle_pulse", {})
		assert_lte(float(pulse.get("max_scale", 9.0)), 1.03 + EPS, "it pulses by at most 3%")
		assert_gte(float(pulse.get("period", 0.0)), 1.2 - EPS, "slowly: a period of 1.2 s or more")
		assert_false(s.has("wobble"), "the old 0.03-cell wobble is gone")
		assert_false(s.has("wobble_cells"))
	assert_gt(slots, 0)
	for id in ["firecracker", "rocket"]:
		for s in JM.of_type(JM.run(id).steps, "clear"):
			assert_false(s.has("idle_pulse"), "a lifted special holds still")
	var hit_crane: Dictionary = R3.play(R3.builder({"RF": [[4, 4]], "RC": [[4, 5]]}), R3.tap_move(Vector2i(4, 4)))
	for s in JM.of_type(hit_crane.steps, "crane_react"):
		assert_false(s.has("idle_pulse"), "a Crane waiting after its reaction holds still")


func test_IR166_events_board_coins_and_plan_length_equal_the_logic_only_result() -> void:
	for id in ["cascade", "firecracker", "orb_orb", "crane_crane"]:
		JM.assert_events_unchanged(self, id)
	var stripped: Variant = NA.call_static(self, R3.AS_PATH, "without_bounce", [JM.run("cascade").steps])
	if stripped != null:
		assert_almost_eq(JM.total(JM.run("cascade").steps), JM.total(stripped), EPS, "the calmer bounce adds no time")
