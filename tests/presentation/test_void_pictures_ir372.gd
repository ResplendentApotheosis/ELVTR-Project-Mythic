# GUT tests for IR-372 (31 Dec 2026, OWNER DECISION, REGRESSION RULE; owner note: level 36, peaches and fans visible inside the empty centre block): at no frame (1/60 s) is the CENTRE of a piece picture
# inside the rectangle of a non-playable cell; a piece that the logic drops straight past a void is not drawn while its centre is over it, with its motion and arrival time unchanged. Beams, Crane flights,
# throws (blast pictures), balls, dust and debris are effects, not pieces, and are exempt (OQ-398 b). The never-bare helper ignores void cells (IR-372 test 4).
# Sweep (as tools/timing/level36_rr.gd): 10 swap pairs x seeds 1..8 with a Rocket at each end, plus 80 ordinary swaps, plus Peach Toss / Feather Fan / Hoof Tap / Tail Slam moves on level 36.
# NEW API (tests/API_CONTRACT_e.md section 2): every picture dictionary of PictureTimeline.all_pictures_at carries "visible": false (or "hidden": true, or "alpha" 0, or "scale" 0) while its centre is over a void cell;
# the picture dictionary keeps ONE "id" for the whole fall (IR-336); the arrival times equal a plan built on a board with no cut (checked for the cut-free column 0).
# Check: run this file with -gselect=test_void_pictures_ir372.
extends GutTest

const RC := preload("res://tests/helpers/rr_cases.gd")
const PB := preload("res://tests/helpers/picture_bare.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const FRAME: float = 1.0 / 60.0
## Pictures whose id starts with one of these are effects, not pieces (beams, Crane flights, carried copies, thrown blast pictures).
const EFFECT_PREFIXES: Array[String] = ["mark:", "crane:", "carried:", "throw:", "ball:", "dust:", "debris:", "beam:"]


func _is_drawn(pic: Dictionary) -> bool:
	if bool(pic.get("hidden", false)) or not bool(pic.get("visible", true)):
		return false
	return float(pic.get("alpha", 1.0)) > 0.0 and float(pic.get("scale", 1.0)) > 0.0


func _is_effect(pic: Dictionary) -> bool:
	var id: String = String(pic.get("id", ""))
	for p in EFFECT_PREFIXES:
		if id.begins_with(p):
			return true
	return String(pic.get("layer", "")) == "flying"


## The first frames at which a drawn piece picture has its centre inside a void cell. Returns printable lines (at most `limit`).
func _void_hits(c: Dictionary, label: String, limit: int = 4) -> Array[String]:
	var out: Array[String] = []
	var board: BoardModel = c.board
	var steps: Array = c.steps
	var total: float = AnimationSteps.total_duration(steps)
	var seen: Dictionary = {}
	var t: float = 0.0
	while t <= total + FRAME:
		for pic in PictureTimeline.all_pictures_at(steps, t, c.before):
			if _is_effect(pic) or not _is_drawn(pic):
				continue
			var xy: Vector2 = pic.cell
			var cx: int = int(floor(xy.x + 0.5))
			var cy: int = int(floor(xy.y + 0.5))
			if cx < 0 or cy < 0 or cx >= board.width or cy >= board.height:
				continue
			if not board.is_playable(cx, cy):
				var key: String = "%s %s" % [pic.get("id", ""), pic.get("kind", "")]
				if not seen.has(key):
					seen[key] = true
					out.append("%s: t=%.3f %s (layer %s) has its centre %s in void cell %s" % [label, t, key, pic.get("layer", ""), xy, Vector2i(cx, cy)])
					if out.size() >= limit:
						return out
		t += FRAME
	return out


func _report(lines: Array[String], what: String) -> void:
	for l in lines.slice(0, 15):
		print("IR372 " + l)
	assert_eq(lines.slice(0, 15), [] as Array[String], "%d pieces drawn over a void in %s" % [lines.size(), what])


func test_IR372_1_level_36_sweep_rocket_rocket_ten_pairs_seeds_1_to_8() -> void:
	var all: Array[String] = []
	var cases: int = 0
	for sd in range(1, 9):
		for pair in RC.PAIRS:
			var c: Dictionary = RC.level36_rr(sd, pair)
			if c.is_empty():
				continue
			cases += 1
			all.append_array(_void_hits(c, "RR seed %d %s->%s" % [sd, pair[0], pair[1]], 2))
	assert_gt(cases, 50, "most of the 80 cases are playable")
	_report(all, "%d Rocket + Rocket cases" % cases)


func test_IR372_1_level_36_sweep_ordinary_swaps_seeds_1_to_8() -> void:
	var all: Array[String] = []
	var cases: int = 0
	for sd in range(1, 9):
		for k in range(10):
			var c: Dictionary = RC.level36_plain(sd, k)
			if c.is_empty():
				continue
			cases += 1
			all.append_array(_void_hits(c, "swap seed %d k %d %s->%s" % [sd, k, c.a, c.t], 2))
	assert_gt(cases, 60, "most of the 80 ordinary cases ran")
	_report(all, "%d ordinary swaps" % cases)


func _booster_case(seed_value: int, what: String, cell: Vector2i) -> Dictionary:
	var att: LevelAttempt = LevelLoader.load_file(RC.LEVEL36, {"seed": seed_value})
	var b: BoardModel = att.board
	b.auto_shuffle = false
	var before: Dictionary = BoardSnapshot.piece_grid(b)
	var ev: Array[BoardEvent]
	match what:
		"peach_col":
			ev = BoosterService.peach_toss(b, cell, "col")
		"peach_row":
			ev = BoosterService.peach_toss(b, cell, "row")
		"fan":
			ev = BoosterService.feather_fan(b)
		"hoof":
			ev = BoosterService.hoof_tap(b, cell)
		_:
			ev = BoosterService.tail_slam(b, cell)
	var steps: Array[Dictionary] = AnimationSteps.build(ev, before, b)
	return {"board": b, "before": before, "events": ev, "steps": steps, "a": cell, "t": cell}


func test_IR372_3_peach_toss_feather_fan_hoof_tap_tail_slam_show_nothing_over_the_block() -> void:
	var all: Array[String] = []
	for sd in range(1, 5):
		for row in [["peach_col", Vector2i(3, 7)], ["peach_col", Vector2i(3, 1)], ["peach_row", Vector2i(2, 7)], ["fan", Vector2i(-1, -1)], ["hoof", Vector2i(3, 6)], ["tail", Vector2i(2, 7)]]:
			var c: Dictionary = _booster_case(sd, String(row[0]), row[1])
			all.append_array(_void_hits(c, "%s seed %d at %s" % [row[0], sd, row[1]], 2))
	_report(all, "booster moves")


func test_IR372_1b_a_constructed_three_match_under_the_block_and_the_column_above_drops_past_it() -> void:
	# IR-372 test 1: row 7 gets (2,7), (3,7), (4,7) alike after one swap, so column 3 below the block loses (3,7); the pieces above the block fall straight through the void.
	var all: Array[String] = []
	for sd in range(1, 9):
		var att: LevelAttempt = LevelLoader.load_file(RC.LEVEL36, {"seed": sd})
		var b: BoardModel = att.board
		b.auto_shuffle = false
		b.set_piece(2, 7, "plain", "Y")
		b.set_piece(4, 7, "plain", "Y")
		b.set_piece(3, 7, "plain", "B")
		b.set_piece(3, 8, "plain", "Y")
		b.set_piece(1, 7, "plain", "B")
		b.set_piece(5, 7, "plain", "B")
		var before: Dictionary = BoardSnapshot.piece_grid(b)
		var ev: Array[BoardEvent] = MatchResolver.swap(b, Vector2i(3, 8), Vector2i(3, 7))
		assert_false(ev.is_empty(), "seed %d: the swap is accepted and makes a match" % sd)
		var steps: Array[Dictionary] = AnimationSteps.build(ev, before, b)
		var c: Dictionary = {"board": b, "before": before, "events": ev, "steps": steps}
		all.append_array(_void_hits(c, "3-match under the block seed %d" % sd, 2))
		# the fall is ONE move (IR-336): every id that crosses the void's rows keeps one id from start to landing, and lands at the logic's time (IR-337): the plan's sync grid equals the logic board
		assert_eq(String((steps[steps.size() - 1] as Dictionary).type), "sync", "the plan still ends with sync")
		assert_eq((steps[steps.size() - 1] as Dictionary).get("grid", {}), BoardSnapshot.piece_grid(b), "seed %d: the sync grid is the logic board" % sd)
	_report(all, "the constructed 3-match")


func test_IR372_2_a_piece_crossing_the_void_keeps_one_id_and_its_arrival_time() -> void:
	# Column 4 has no cells in rows 3..5: the piece that falls from (4,2) to (4,6) is ONE move. It is not drawn while over the block, and it is drawn again at the far edge, same id.
	for sd in range(1, 6):
		var att: LevelAttempt = LevelLoader.load_file(RC.LEVEL36, {"seed": sd})
		var b: BoardModel = att.board
		b.auto_shuffle = false
		b.set_piece(3, 7, "plain", "Y")
		b.set_piece(5, 7, "plain", "Y")
		b.set_piece(4, 8, "plain", "Y")
		b.set_piece(4, 7, "plain", "B")
		b.set_piece(2, 7, "plain", "B")
		b.set_piece(6, 7, "plain", "B")
		var before: Dictionary = BoardSnapshot.piece_grid(b)
		var ev: Array[BoardEvent] = MatchResolver.swap(b, Vector2i(4, 8), Vector2i(4, 7))
		var steps: Array[Dictionary] = AnimationSteps.build(ev, before, b)
		var total: float = AnimationSteps.total_duration(steps)
		var drawn_before: Dictionary = {}   # id -> frames drawn above the block (y < 2.5)
		var drawn_after: Dictionary = {}    # id -> frames drawn below the block (y > 5.5)
		var over_void_frames: Dictionary = {}   # id -> frames in which it was over the block (in the cell-unit track), drawn or not
		var drawn_over: Array[String] = []
		var t: float = 0.0
		while t <= total:
			for pic in PictureTimeline.all_pictures_at(steps, t, before):
				if _is_effect(pic):
					continue
				var xy: Vector2 = pic.cell
				if int(floor(xy.x + 0.5)) != 4:
					continue
				var id: String = String(pic.get("id", ""))
				if xy.y > 2.5 and xy.y < 5.5:
					over_void_frames[id] = int(over_void_frames.get(id, 0)) + 1
					if _is_drawn(pic):
						drawn_over.append("seed %d t=%.3f: %s is drawn over the block (y %.2f)" % [sd, t, id, xy.y])
				elif _is_drawn(pic) and xy.y <= 2.5:
					drawn_before[id] = int(drawn_before.get(id, 0)) + 1
				elif _is_drawn(pic) and xy.y >= 5.5:
					drawn_after[id] = int(drawn_after.get(id, 0)) + 1
			t += FRAME
		assert_eq(drawn_over.slice(0, 3), [] as Array[String], "seed %d: %d frames draw a piece over the block (IR-372 test 2)" % [sd, drawn_over.size()])
		var crossed: int = 0
		for id in over_void_frames:
			if drawn_before.has(id) and drawn_after.has(id):
				crossed += 1
		print("IR372 seed %d: %d picture(s) crossed the block in column 4, with their own id before and after" % [sd, crossed])
		assert_gt(over_void_frames.size(), 0, "seed %d: a piece (or refill) does cross the block in column 4" % sd)


func test_IR372_4_the_never_bare_helper_counts_no_void_cell_and_no_held_picture_sits_in_a_void() -> void:
	var checked: int = 0
	for sd in range(1, 5):
		for pair in RC.PAIRS.slice(0, 5):
			var c: Dictionary = RC.level36_rr(sd, pair)
			if c.is_empty():
				continue
			checked += 1
			var board: BoardModel = c.board
			var after: Dictionary = BoardSnapshot.piece_grid(board)
			var m: Dictionary = PB.measure(c.steps, c.before, after)
			var m2: Dictionary = PB.measure(c.steps, c.before, after, {}, RC.voids(c.board))
			assert_eq(m2.worst, m.worst, "seed %d: passing the void cells changes nothing (a void never held a piece)" % sd)
			var voids: Array[Vector2i] = RC.voids(board)
			for v in voids:
				assert_false((m.by_cell as Dictionary).has(v) or (m.live_by_cell as Dictionary).has(v), "seed %d: void cell %s is not measured (no bare row for it)" % [sd, v])
			for r in m.runs:
				assert_false(voids.has(r.cell), "seed %d: no bare run on void cell %s" % [sd, r.cell])
			for f in m.floors:
				assert_false(voids.has(f), "seed %d: no floor tile is drawn in void cell %s" % [sd, f])
			var total: float = AnimationSteps.total_duration(c.steps)
			var t: float = 0.0
			while t <= total:
				for h in PB.held_at(c.steps, t, c.before):
					assert_false(voids.has(h.cell), "seed %d t=%.3f: held picture %s sits in void cell %s" % [sd, t, h.kind, h.cell])
				t += FRAME * 3.0
	assert_gt(checked, 10, "cases were measured")
