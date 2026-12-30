# GUT tests for IR-349 (30 Dec 2026, OWNER DECISION, owner playtest item 5: "the whirl is liked, keep it"): Orb + Orb keeps the 1.35 s whirl (IR-332); after it both Orbs fly outward and are gone, and every
# other piece of the board is thrown OUTWARD from the board centre in a radial wave (pieces nearer the centre start first, the last starts within about 0.4 s of the first); no old piece is left in its
# cell, no second Orb stays, fragments and drop items are collected (never thrown off as deleted). Logic, events and the board result are unchanged. This replaces the IR-139 balls for Orb + Orb ONLY.
# NEW plan step (tests/API_CONTRACT_b.md section V): {"type": "orb_blast", "centre": Vector2 (cell units, the board centre), "duration": float, "stagger": float (at most 0.4), "orbs": [Vector2i, Vector2i]},
# placed after the orb_whirl step (start >= whirl end). It is NOT a hold. The thrown pictures are read from PictureTimeline.all_pictures_at: `cell` (cell units, may leave the board) moves outward only.
# Centre = the centre of the board rectangle ((w-1)/2, (h-1)/2 in cell units; OQ-386 (f) option A default). Check: run this file with -gselect=test_orb_blast_ir349 (about 20 s).
extends GutTest

const JM := preload("res://tests/helpers/juice_moves.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const PA := preload("res://tests/helpers/picture_api.gd")
const FRAME: float = 1.0 / 60.0
const CENTRE: Vector2 = Vector2(4.0, 4.0)   # a 9 x 9 board

var _r: Dictionary = {}
var _log: Array[Dictionary] = []   # [{"t": float, "pics": {id: {cell, kind, hidden, alpha, layer, home, item}}}] from the whirl's end to the plan's end
var _ref: Dictionary = {}          # the old pieces just before the blast: id -> picture
var _whirl_end: float = 0.0
var _total: float = 0.0


func before_all() -> void:
	var board: BoardModel = JM.board_for("orb_orb", 1)
	board.set_piece(4, 4, "plain", "R")
	board.set_piece(5, 4, "plain", "R")
	board.set_piece(4, 4, "orb", "")
	board.set_piece(5, 4, "orb", "")
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	_r = {"events": events, "steps": steps, "before": before, "board": board}
	var w: Array[int] = R3.idx(steps, "orb_whirl")
	if w.is_empty():
		return
	var st: Array[float] = R3.starts(steps)
	_whirl_end = st[w[0]] + float(steps[w[0]].duration)
	_total = AnimationSteps.total_duration(steps)
	for p in PictureTimeline.all_pictures_at(steps, _whirl_end - 2.0 * FRAME, before):
		if not bool(p.hidden) and String(p.layer) != "fading":
			_ref[p.id] = p
	var t: float = _whirl_end
	while t <= _total + 0.6:
		var pics: Dictionary = {}
		for p in PictureTimeline.all_pictures_at(steps, t, before):
			pics[p.id] = p
		_log.append({"t": t, "pics": pics})
		t += FRAME


func _blast_step() -> Dictionary:
	var i: Array[int] = R3.idx(_r.steps, "orb_blast")
	return _r.steps[i[0]] if not i.is_empty() else {}


func _need_blast() -> bool:
	if _blast_step().is_empty():
		fail_test("missing plan step orb_blast after the orb_whirl in Orb + Orb (API_CONTRACT_b.md section V)")
		return false
	return true


func _visible(p: Dictionary) -> bool:
	return not bool(p.get("hidden", false)) and float(p.get("alpha", 1.0)) > 0.01


func _orb_ids() -> Array:
	var out: Array = []
	for id in _ref:
		if String((_ref[id] as Dictionary).kind) == "orb":
			out.append(id)
	return out


func test_IR349_0_the_whirl_is_kept_at_1_35_s_and_the_blast_step_follows_it_and_is_not_a_hold() -> void:
	assert_almost_eq(float(AnimationSteps.ORB_WHIRL_TIME), 1.35, 0.0001, "the whirl is kept at 1.35 s")
	assert_eq(R3.idx(_r.steps, "orb_whirl").size(), 1, "one whirl")
	if not _need_blast():
		return
	var s: Dictionary = _blast_step()
	var i: int = R3.idx(_r.steps, "orb_blast")[0]
	assert_gte(R3.starts(_r.steps)[i], _whirl_end - 0.0005, "the blast starts when the whirl ends")
	assert_lte(float(s.get("stagger", 99.0)), 0.4 + 0.0005, "the staggering is at most 0.4 s")
	assert_false(bool(s.get("hold", false)), "the blast is not an exempt hold (OQ-386 f option A)")
	assert_eq(Vector2(s.get("centre", Vector2(-1, -1))), CENTRE, "the centre is the board centre")
	assert_eq(R3.projectiles(_r.steps).size(), 0, "no IR-139 balls in Orb + Orb")


func test_IR349_1_both_orbs_fly_outward_in_opposite_directions_and_none_is_left_at_the_end() -> void:
	if not _need_blast():
		return
	var orbs: Array = _orb_ids()
	assert_eq(orbs.size(), 2, "two Orb pictures before the blast")
	var disp: Array[Vector2] = []
	var at: Array[Vector2] = []
	for id in orbs:
		var first: Dictionary = {}
		var last_seen: Dictionary = {}
		for k in range(1, 13):   # the first 12 frames of the blast
			var e: Dictionary = (_log[k].pics as Dictionary).get(id, {})
			if e.is_empty():
				continue
			if first.is_empty():
				first = e
			last_seen = e
		assert_false(first.is_empty(), "the Orb picture exists in the first blast frames")
		if first.is_empty():
			continue
		var d: Vector2 = Vector2(last_seen.cell) - Vector2(first.cell)
		disp.append(d)
		at.append(Vector2(last_seen.cell))
		assert_gt(d.length(), 0.02, "each Orb moves in the first frames of the blast (not still)")
		assert_gte(d.dot(Vector2(last_seen.cell) - CENTRE), -0.0001, "each Orb moves away from the board centre")
	if disp.size() == 2:
		assert_lte(disp[0].dot(disp[1]), 0.0001, "the two Orbs fly in opposite directions")
	for entry in [_log[_log.size() - 1], _log[_log.size() - 30]]:
		var count: int = 0
		for id in (entry.pics as Dictionary):
			var p: Dictionary = entry.pics[id]
			if String(p.kind) == "orb" and _visible(p):
				count += 1
		assert_eq(count, 0, "no Orb picture at t=%.2f (count of Orb pictures = 0)" % float(entry.t))


func test_IR349_2_every_frame_every_old_piece_moves_away_from_the_centre_never_toward_it() -> void:
	if not _need_blast():
		return
	var worst: float = 0.0
	var worst_tag: String = ""
	var bad: int = 0
	var tracked: int = 0
	for k in range(_log.size() - 1):
		var a: Dictionary = _log[k].pics
		var b: Dictionary = _log[k + 1].pics
		for id in _ref:
			if not a.has(id) or not b.has(id):
				continue
			var pa: Dictionary = a[id]
			var pb: Dictionary = b[id]
			if not _visible(pa) or not _visible(pb):
				continue
			tracked += 1
			var v: Vector2 = Vector2(pb.cell) - Vector2(pa.cell)
			var dot: float = v.dot(Vector2(pa.cell) - CENTRE)
			if dot < -0.0001:
				bad += 1
				if dot < worst:
					worst = dot
					worst_tag = "%s %s at t=%.3f from %s" % [pa.kind, id, float(_log[k].t), pa.cell]
	assert_gt(tracked, 300, "many (piece, frame) samples were checked")
	assert_eq(bad, 0, "%d samples move toward the centre (worst dot %.4f: %s)" % [bad, worst, worst_tag])


func test_IR349_3_pieces_nearer_the_centre_start_first_and_the_last_starts_within_0_4_s_of_the_first() -> void:
	if not _need_blast():
		return
	var starts: Dictionary = {}   # id -> [distance of home from the centre, start time]
	var never: Array[String] = []
	for id in _ref:
		var home: Vector2 = Vector2((_ref[id] as Dictionary).cell)
		var begun: float = INF
		for k in range(1, _log.size()):
			var e: Dictionary = (_log[k].pics as Dictionary).get(id, {})
			if e.is_empty() or not _visible(e) or (Vector2(e.cell) - home).length() > 0.02:
				begun = float(_log[k].t)
				break
		if begun == INF:
			never.append("%s at %s" % [(_ref[id] as Dictionary).kind, home])
		else:
			starts[id] = [(home - CENTRE).length(), begun]
	assert_eq(never.size(), 0, "no old piece stays: %s" % [never.slice(0, 6)])
	var ids: Array = starts.keys()
	var violations: int = 0
	for i in ids:
		for j in ids:
			if float(starts[i][0]) < float(starts[j][0]) - 0.01 and float(starts[i][1]) > float(starts[j][1]) + FRAME + 0.0005:
				violations += 1
	assert_eq(violations, 0, "%d pairs where a nearer piece starts after a farther one" % violations)
	var lo: float = INF
	var hi: float = -INF
	for id in ids:
		lo = minf(lo, float(starts[id][1]))
		hi = maxf(hi, float(starts[id][1]))
	assert_lte(hi - lo, 0.4 + 2.0 * FRAME, "the last piece starts %.3f s after the first (at most about 0.4 s)" % (hi - lo))


func test_IR349_4_at_the_end_no_old_piece_is_in_its_cell_no_orb_is_left_and_the_board_equals_the_logic_board() -> void:
	if not _need_blast():
		return
	var end: Dictionary = _log[_log.size() - 1].pics
	var left: Array[String] = []
	for id in _ref:
		if end.has(id):
			var p: Dictionary = end[id]
			if _visible(p) and (Vector2(p.cell) - Vector2((_ref[id] as Dictionary).cell)).length() < 0.05 and String(p.layer) != "fading":
				left.append("%s %s at %s" % [p.kind, id, p.cell])
	assert_eq(left, [] as Array[String], "no node of the old board is left at its original cell")
	var board_now: Dictionary = PA.board_after_skip(_r.steps, _r.before)   # the picture board at the plan end (Skip lands on the logic board at once, IR-332)
	assert_eq(String(PA.first_diff(PA.flatten(board_now), PA.logic_flat(_r.board))), "", "every cell shows its logic result at the end")
	for cell in board_now:
		for p in board_now[cell]:
			assert_ne(String(p.kind), "orb", "no Orb on the board at %s at the end" % cell)


func test_IR349_5_a_fragment_and_a_drop_item_are_collected_and_not_thrown_away() -> void:
	var tokens: Dictionary = {"O": [[4, 4], [4, 5]], "Q": [[7, 7]], "H": [[2, 6]]}
	var r: Dictionary = R3.check_events(self, R3.builder(tokens), R3.swap_move(Vector2i(4, 4), Vector2i(4, 5)), "orb + orb + fragment + drop item")
	var collected: Array = R3.cells_of(r.events, "collected")
	assert_true(collected.has(Vector2i(7, 7)) and collected.has(Vector2i(2, 6)), "both the fragment and the drop item are collected by the events (unchanged logic): %s" % [collected])
	var collect_steps: Array = []
	for s in r.steps:
		if String(s.type) == "collect":
			collect_steps.append(s.cell)
	assert_true(collect_steps.has(Vector2i(7, 7)) and collect_steps.has(Vector2i(2, 6)), "the plan has a collect step for each, they are not shown destroyed")
	var w: Array[int] = R3.idx(r.steps, "orb_whirl")
	if w.is_empty():
		fail_test("no orb_whirl step")
		return
	var st: Array[float] = R3.starts(r.steps)
	var t0: float = st[w[0]] + float(r.steps[w[0]].duration)
	var first_collect: float = INF
	for i in range(r.steps.size()):
		if String(r.steps[i].type) == "collect":
			first_collect = minf(first_collect, st[i])
	var t: float = t0
	var thrown: Array[String] = []
	while t < minf(first_collect, t0 + 1.0):
		for p in PictureTimeline.all_pictures_at(r.steps, t, r.before):
			if String(p.get("item", "")) != "" and Vector2(p.cell) != Vector2(p.home) and not bool(p.hidden):
				thrown.append("%s at t=%.2f %s" % [p.item, t, p.cell])
		t += FRAME * 3.0
	assert_eq(thrown.slice(0, 4), [] as Array[String], "a collected item is not moved by the blast (it goes to its goal with a collect step)")


func test_IR349_6_orb_plus_rocket_has_no_blast_and_keeps_the_old_balls() -> void:
	var r: Dictionary = R3.check_events(self, R3.builder({"O": [[4, 4]], "R|": [[5, 4]]}), R3.swap_move(Vector2i(4, 4), Vector2i(5, 4)), "orb + rocket")
	assert_true(R3.idx(r.steps, "orb_blast").is_empty(), "Orb + Rocket has no orb_blast")
	assert_gt(R3.projectiles(r.steps).size(), 0, "Orb + Rocket still sends its IR-139 balls")
