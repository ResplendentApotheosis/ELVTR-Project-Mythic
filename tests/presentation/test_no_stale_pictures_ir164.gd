# GUT tests for IR-164 (owner playtest 22 Dec 2026, 0:54: the Crane flew but the Firecracker's picture was still on its cell): a picture is gone from
# its cell in the SAME frame its piece leaves, and in every frame the view shows exactly the board's contents. Presentation only.
# NEW API (tests/API_CONTRACT.md section 46): PictureTimeline.pictures_at / board_at / moving_at / expected_board_at / board_after_skip, see
# tests/helpers/picture_api.gd. The comparison is frame by frame (1/60 s) on the PLAN, not only at its end.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const PA := preload("res://tests/helpers/picture_api.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const R8 := preload("res://tests/helpers/round8.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005


func _need() -> bool:
	return PA.need(self, "pictures_at") and PA.need(self, "board_at") and PA.need(self, "moving_at")


## The cleared cells of every "clear" step show nothing standing from the end of their pop until the next fall's pieces have been moving for a moment.
func _assert_no_ghosts_after_clears(r: Dictionary, label: String) -> void:
	# CHANGED 23 Dec 2026 (IR-180): cells are removed one by one as a beam passes (the clear step's `delays`, parallel to
	# `cells`), and a refill may begin 0.02 s later. So each cell is checked from ITS OWN removal time, in the short
	# window before any piece can fall into it: the cleared piece's picture must be gone (no ghost).
	var steps: Array = r.steps
	var st: Array[float] = R3.starts(steps)
	for i in range(steps.size()):
		if steps[i].type != "clear":
			continue
		var lifted: Array = steps[i].get("lifted", [])
		var delays: Array = steps[i].get("delays", [])
		if delays.is_empty():
			# no per-cell timing (not a beam): the original check, to the moment the next fall's pieces have moved a little
			var clear_end: float = st[i] + float(steps[i].duration)
			var stop: float = PA.plan_end(steps)
			for j in range(i + 1, steps.size()):
				if (steps[j].type == "fall" or steps[j].type == "spawn") and st[j] >= clear_end - EPS:
					stop = minf(stop, st[j] + 0.05)
					break
			var t: float = clear_end + 0.001
			while t <= stop:
				var b2: Dictionary = PA.board_at(steps, t, r.before)
				for c in steps[i].cells:
					if not lifted.has(c):
						assert_true(b2.get(c, []).is_empty(), "%s: t=%.3f: a ghost picture on cleared cell %s (%s)" % [label, t, c, PA.keys(b2.get(c, []))])
				if get_fail_count() > 5:
					return
				t += FRAME
			continue
		for k in range(steps[i].cells.size()):
			var c: Vector2i = steps[i].cells[k]
			if lifted.has(c):
				continue
			var removed: float = st[i] + (float(delays[k]) if k < delays.size() else 0.0) + float(steps[i].duration)
			for dt in [0.001, 0.01, 0.019]:
				var board: Dictionary = PA.board_at(steps, removed + float(dt), r.before)
				assert_true(board.get(c, []).is_empty(), "%s: t=%.3f: a ghost picture on cleared cell %s (%s)" % [label, removed + float(dt), c, PA.keys(board.get(c, []))])
			if get_fail_count() > 5:
				return


func test_IR164_the_owners_case_the_firecracker_is_not_on_its_cell_from_the_take_off_frame() -> void:
	var p: Dictionary = PA.crane_firecracker()
	var take: int = PA.step_index(p.steps, "fire", "crane_takeoff")
	if take < 0 or not _need():
		assert_gte(take, 0)
		return
	var t0: float = R3.starts(p.steps)[take]
	var cell: Vector2i = Vector2i(2, 6)
	assert_true(PA.keys(PA.pictures_at(p.steps, cell, t0 - 0.0001, p.before)).has("firecracker:"), "just before take-off it is on its cell")
	for k in range(0, 40):
		var t: float = t0 + float(k) * FRAME
		for key in PA.keys(PA.pictures_at(p.steps, cell, t, p.before)):
			assert_false(String(key).begins_with("firecracker"), "t=%.3f: the Firecracker's picture is gone from its cell (take-off frame and after)" % t)
	var carried: Array = []
	for pic in PA.moving_at(p.steps, t0 + 0.2, p.before):
		if String(pic.kind) == "firecracker":
			carried.append(pic)
	assert_eq(carried.size(), 1, "while the Crane flies the Firecracker is its one moving picture")


func test_IR164_a_firecracker_tap_swells_then_nothing_and_the_nine_cleared_cells_show_no_ghost() -> void:
	var r: Dictionary = JM.run("firecracker")
	if not _need():
		return
	var blast: int = PA.step_index(r.steps, "fire", "blast")
	assert_gte(blast, 0)
	if blast < 0:
		return
	var t0: float = R3.starts(r.steps)[blast]
	assert_true(PA.keys(PA.pictures_at(r.steps, Vector2i(4, 4), maxf(t0 - 0.0001, 0.0), r.before)).any(func(k: String) -> bool: return k.begins_with("firecracker")), "before the blast it is on its cell")
	var t: float = t0 + 0.10 + 0.001
	var end: float = PA.plan_end(r.steps)
	while t <= end:
		for key in PA.keys(PA.pictures_at(r.steps, Vector2i(4, 4), t, r.before)):
			assert_false(String(key).begins_with("firecracker"), "t=%.3f: after its swell nothing of the Firecracker stays on its cell" % t)
		t += FRAME
	_assert_no_ghosts_after_clears(r, "Firecracker tap")


func test_IR164_orb_plus_rocket_each_converted_piece_is_replaced_by_its_rocket_and_the_slot_picture_ends_with_its_fire() -> void:
	var r: Dictionary = JM.run("orb_rocket")
	if not _need():
		return
	var st: Array[float] = R3.starts(r.steps)
	var slots: int = 0
	for i in range(r.steps.size()):
		var s: Dictionary = r.steps[i]
		if s.type != "fire" or not bool(s.get("from_slot", false)) or s.name != "rocket_fire":
			continue
		slots += 1
		var cell: Vector2i = s.cell
		var from_t: float = float(s.get("visible_from", 0.0))
		var before_pics: Array = PA.keys(PA.pictures_at(r.steps, cell, maxf(from_t - 0.0001, 0.0), r.before))
		if from_t > 0.001:
			assert_eq(before_pics.size(), 1, "slot %s: one picture before its ball lands (the old piece)" % cell)
			assert_true(String(before_pics[0]).begins_with("plain"), "slot %s: the old piece" % cell)
		var t: float = from_t
		while t < st[i] - 0.0001:
			var keys: Array = PA.keys(PA.pictures_at(r.steps, cell, t, r.before))
			assert_eq(keys.size(), 1, "slot %s t=%.3f: exactly one picture (the Rocket replaced the old piece)" % [cell, t])
			assert_true(keys.size() == 1 and String(keys[0]).begins_with("rocket"), "slot %s t=%.3f: it is the Rocket" % [cell, t])
			t += FRAME
		for key in PA.keys(PA.pictures_at(r.steps, cell, st[i] + 0.0001, r.before)):
			assert_false(String(key).begins_with("rocket"), "slot %s: its slot picture is removed in the frame its own fire step starts" % cell)
		if get_fail_count() > 6:
			return
	assert_gt(slots, 2, "the plan has several converted Rockets")


func test_IR164_a_rocket_tap_the_standing_picture_becomes_the_travelling_mark_in_the_first_fire_frame() -> void:
	var r: Dictionary = JM.run("rocket")
	if not _need():
		return
	var fire: int = PA.step_index(r.steps, "fire", "rocket_fire")
	assert_gte(fire, 0)
	if fire < 0:
		return
	var t0: float = R3.starts(r.steps)[fire]
	if t0 > 0.001:
		assert_true(PA.keys(PA.pictures_at(r.steps, Vector2i(4, 4), t0 - 0.0001, r.before)).any(func(k: String) -> bool: return k.begins_with("rocket")), "before the fire it stands on its cell")
	for k in range(0, 12):
		var t: float = t0 + 0.0001 + float(k) * FRAME
		for key in PA.keys(PA.pictures_at(r.steps, Vector2i(4, 4), t, r.before)):
			assert_false(String(key).begins_with("rocket"), "t=%.3f: no standing Rocket picture after the fire starts" % t)
	var marks: int = 0
	for pic in PA.moving_at(r.steps, t0 + 0.03, r.before):
		if String(pic.kind).begins_with("rocket"):
			marks += 1
	assert_between(marks, 1, 2, "the Rocket's picture is now its travelling mark (one picture, or its two halves)")
	_assert_no_ghosts_after_clears(r, "Rocket tap")


func test_IR164_a_swap_draws_each_swapped_piece_once_and_leaves_nothing_on_the_start_cells() -> void:
	var r: Dictionary = JM.run("plain")
	if not _need():
		return
	var swap: int = PA.step_index(r.steps, "swap")
	assert_gte(swap, 0)
	if swap < 0:
		return
	var a: Vector2i = r.steps[swap].from
	var b: Vector2i = r.steps[swap].to
	var total: int = r.before.size()
	var t: float = 0.01
	while t < float(r.steps[swap].duration) - 0.001:   # the swap slides 0.12 s x PACE_FACTOR (IR-285); after it the pieces stand on their new cells
		var board: Dictionary = PA.board_at(r.steps, t, r.before)
		assert_true(board.get(a, []).is_empty(), "t=%.3f: no picture stays on the start cell %s" % [t, a])
		assert_true(board.get(b, []).is_empty(), "t=%.3f: no picture stays on the start cell %s" % [t, b])
		var standing: int = 0
		for c in board:
			standing += (board[c] as Array).size()
		var moving: int = PA.moving_at(r.steps, t, r.before).size()
		assert_eq(moving, 2, "t=%.3f: the two swapped pieces are drawn as moving copies" % t)
		assert_eq(standing + moving, total, "t=%.3f: every piece is drawn exactly once" % t)
		t += FRAME


# Fuzz: 192 seeded random moves on the boards of levels 1 to 10 (20 a level, the board carries on), plus the 8 combo kinds = 200 plans.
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


## IR-180: after a Crane take-off, pieces above the Crane's own cell drop in while the Crane is still in the air (an extra fall and
## spawn, which the event model, written for the logic order, does not know). Returns the cells such an EARLY fall or spawn has
## touched by `t` (its piece has left, or a new piece has landed there). Only falls that start between a Crane take-off and the end of its landing count.
func _departed_early(steps: Array[Dictionary], t: float) -> Dictionary:
	var out: Dictionary = {}
	var st: Array[float] = R3.starts(steps)
	var lo: float = INF
	var hi: float = -INF
	for i in range(steps.size()):
		if steps[i].type == "fire" and String(steps[i].get("name", "")) == "crane_takeoff":
			lo = minf(lo, st[i])
		if steps[i].type == "fire" and String(steps[i].get("name", "")) == "crane_landing":
			hi = maxf(hi, st[i] + float(steps[i].duration))
	for i in range(steps.size()):
		if (steps[i].type != "fall" and steps[i].type != "spawn") or st[i] < lo - 0.0001 or st[i] > hi + 0.0001 or st[i] > t + 0.0001:
			continue
		var delays: Dictionary = steps[i].get("column_delays", {})
		if steps[i].type == "fall":
			for m in steps[i].moves:
				if st[i] + float(delays.get(m["from"].x, 0.0)) <= t + 0.0001:
					out[m["from"]] = true
				out[m["to"]] = true
		else:
			for p in steps[i].pieces:
				out[p.cell] = true
	return out


## First difference between the plan's pictures and the logic model, ignoring only the cells an early Crane-time fall or spawn (IR-180) has touched. A ghost anywhere else is still a failure.
func _plan_diff(steps: Array[Dictionary], got: Dictionary, want: Dictionary, t: float) -> String:
	var touched: Dictionary = _departed_early(steps, t)
	var g: Dictionary = got.duplicate()
	var w: Dictionary = want.duplicate()
	for c in touched:
		g.erase(c)
		w.erase(c)
	return PA.first_diff(g, w)


func _check_plan(label: String, before: Dictionary, events: Array[BoardEvent], board: BoardModel) -> void:
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var end: float = PA.plan_end(steps)
	var t: float = 0.0
	var k: int = 0
	while t <= end + 0.0001:
		var got: Dictionary = PA.flatten(PA.board_at(steps, t, before))
		var want: Dictionary = PA.flatten(PA.expected_board_at(events, t, steps, before))
		var diff: String = _plan_diff(steps, got, want, t)
		assert_eq(diff, "", "%s t=%.3f: the pictures equal what the logic says (ghost or missing picture)" % [label, t])
		if diff != "":
			return
		k += 1
		t = float(k) * FRAME
	var final_diff: String = PA.first_diff(PA.flatten(PA.board_at(steps, end, before)), PA.logic_flat(board))
	assert_eq(final_diff, "", "%s: the plan's last frame equals the logic board" % label)
	var skip_diff: String = PA.first_diff(PA.flatten(PA.board_after_skip(steps, before)), PA.logic_flat(board))
	assert_eq(skip_diff, "", "%s: the plan after Skip equals the logic board" % label)


func test_IR164_fuzz_200_plans_pictures_equal_the_logic_in_every_frame() -> void:
	if not (_need() and PA.need(self, "expected_board_at") and PA.need(self, "board_after_skip")):
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 164
	var plans: int = 0
	for level in range(1, 11):
		var attempt: LevelAttempt = LevelLoader.load_file("res://levels/level_%03d.json" % level, {"seed": level})
		var board: BoardModel = attempt.board
		for n in range(19):   # 19 x 10 = 190 random moves + a combo set below
			board.moves = 30
			var m: Dictionary = _random_move(board, rng)
			if m.is_empty():
				break
			var before: Dictionary = BoardSnapshot.piece_grid(board)
			var events: Array[BoardEvent] = MatchResolver.tap(board, m.tap) if m.has("tap") else MatchResolver.swap(board, m.from, m.to)
			_check_plan("level %d move %d" % [level, n], before, events, board)
			plans += 1
			if get_fail_count() > 0:
				return
	# one of each combo kind
	var combos: Array[String] = ["orb_rocket", "orb_firecracker", "orb_crane", "orb_orb", "crane_crane"]
	for id in combos:
		var b: BoardModel = JM.board_for(id, 3)
		var before: Dictionary = BoardSnapshot.piece_grid(b)
		var events: Array[BoardEvent] = MatchResolver.swap(b, Vector2i(4, 4), Vector2i(5, 4))
		_check_plan("combo " + id, before, events, b)
		plans += 1
	var cf: Dictionary = PA.crane_firecracker()
	_check_plan("combo crane+firecracker", cf.before, cf.events, cf.board)
	var cr: Dictionary = PA.crane_rocket()
	_check_plan("combo crane+rocket", cr.before, cr.events, cr.board)
	var rf: Dictionary = R3.play(R3.builder({"R-": [[4, 4]], "YF": [[5, 4]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)))
	_check_plan("combo rocket+firecracker", rf.before, rf.events, rf.board)
	plans += 3
	assert_gte(plans, 190, "about 200 plans were checked (levels with no legal move are skipped)")


# CHANGED 23 Dec 2026 (IR-183 replaces IR-168's landing / 0.1 s vanish): each finale Rocket's plain piece is gone in the SAME frame its Rocket appears (appear_at), no frame in between.
func test_IR164_a_finale_with_6_moves_left_each_replaced_piece_is_gone_in_its_rockets_first_frame() -> void:
	var p: Dictionary = PA.finale_plan(func() -> BoardModel:
		var b: BoardModel = BB.blank(6, 6, 5)
		b.palette = BB.spread_palette()
		b.moves = 6
		BB.put(b, "RF", [[0, 0]])
		BB.put(b, "H", [[2, 2]])
		return b, [], [])
	if not _need():
		return
	var st: Array[float] = R3.starts(p.steps)
	var k: int = 0
	for i in range(p.steps.size()):
		var s: Dictionary = p.steps[i]
		if s.type != "special" or not bool(s.get("finale", false)):
			continue
		var cell: Vector2i = s.cell
		var T: float = float(s.get("appear_at", -1.0))
		assert_almost_eq(T, st[i], EPS, "Rocket %d: appear_at is the step's start" % k)
		var before_keys: Array = PA.keys(PA.pictures_at(p.steps, cell, T - 0.0001, p.before))
		assert_eq(before_keys.size(), 1, "Rocket %d: one picture until the frame it appears" % k)
		assert_true(before_keys.size() == 1 and String(before_keys[0]).begins_with("plain"), "Rocket %d: the plain piece it replaces" % k)
		assert_eq(PA.keys(PA.pictures_at(p.steps, cell, T, p.before)), ["rocket_row:"] if String((s.get("look", {}) as Dictionary).get("kind", "")) == "rocket_row" else ["rocket_col:"], "Rocket %d: in its first frame the Rocket alone, no gap" % k)
		var fire: int = R8.step_at(p.steps, "fire", "rocket_fire", cell)
		assert_gte(fire, 0, "Rocket %d has a fire step" % k)
		if fire >= 0:
			for key in PA.keys(PA.pictures_at(p.steps, cell, st[fire] + 0.0001, p.before)):
				assert_false(String(key).begins_with("rocket"), "Rocket %d: its picture is gone after it fires" % k)
		k += 1
		if get_fail_count() > 6:
			return
	assert_eq(k, 6, "six finale Rockets")
