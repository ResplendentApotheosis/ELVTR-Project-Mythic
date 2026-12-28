# GUT tests for IR-201 (25 Dec 2026, art wiring step 1; times are the engineer's, OQ-283): every pillar hit that leaves it standing changes the
# crack picture and bursts fx_break_rock (ONE burst per hit, however many cells a special covers); the last hit collapses the column top
# down into rubble; no stale picture; the collapse never delays the falls. PRESENTATION ONLY: events, hp and goals are those of IR-10 / IR-14.
# NEW API (tests/API_CONTRACT.md section 51):
#   hit events of a content obstacle carry data.hp_start (int) and data.rect (Rect2i); BoardSnapshot content entries carry hp_start and keep it through apply_hit.
#   AnimationSteps.build: the "hit" step of an OB06 that stays standing carries "stage" ("cracked" | "crumbling", the stage AFTER the hit) and
#     "burst": {"art": "fx_break_rock", "cell": top-left cell, "cells": every cell of the footprint}; exactly one burst per hit step.
#   the "obstacle_cleared" step of an OB06 carries "collapse": Array of >= 2 pieces {"index": 0.., "start": float, "end": float}, index 0 = the top block (left block of a
#     sideways pillar); start and end never decrease with the index, start of the last > start of the first; all inside 1.5 s of the step's start; the step does not block.
# CHANGED 26 Dec 2026 (IR-225): "no frame after that step starts shows the previous stage" is now read at the END of the 0.12 s cross-fade (plus the block stagger). The snapshot checks below (T3, T4b) walk the
# logical stage and are unchanged; the drawn fade is tested in tests/presentation/test_obstacle_fade_ir225.gd. The collapse of the last hit is not cross-faded.
# Check: run res://tests/presentation/test_pillar_hits_ir201.gd.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const OT: String = "res://src/theme/obstacle_theme.gd"
const COL: Rect2 = Rect2(0, 0, 64, 256)


func _hit(cell: Vector2i, hp: int, hp_start: int, rect: Rect2i, id: String = "OB06") -> BoardEvent:
	var e: BoardEvent = BoardEvent.new("hit")
	e.cell = cell
	e.data = {"layer": "content", "id": id, "hp": hp, "hp_start": hp_start, "rect": rect}
	return e


func _gone(cell: Vector2i, id: String = "OB06") -> BoardEvent:
	var e: BoardEvent = BoardEvent.new("obstacle_cleared")
	e.cell = cell
	e.data = {"id": id}
	return e


func _plan(events: Array[BoardEvent]) -> Array[Dictionary]:
	var b: BoardModel = BB.blank(4, 4)
	return AnimationSteps.build(events, BoardSnapshot.piece_grid(b), b)


func _of(steps: Array[Dictionary], type: String, id: String = "") -> Array:
	var out: Array = []
	for s in steps:
		if s.type == type and (id == "" or String(s.get("id", "")) == id):
			out.append(s)
	return out


func _real_move(board: BoardModel, tap: Vector2i) -> Dictionary:
	var before_obstacles: Dictionary = BoardSnapshot.obstacle_grid(board)
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.tap(board, tap)
	return {"events": events, "obstacles": before_obstacles, "steps": AnimationSteps.build(events, before, board)}


func test_IR201_T0_a_real_pillar_hit_event_carries_hp_start_and_the_footprint() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R|", [[4, 8]])
	board.add_content("OB06", 4, 0, 3, 1, 4)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 8))
	var n: int = 0
	for e in events:
		if e.type == "hit" and String(e.data.get("id", "")) == "OB06":
			n += 1
			assert_eq(e.data.get("hp_start"), 3, "data.hp_start")
			assert_eq(e.data.get("rect"), Rect2i(4, 0, 1, 4), "data.rect")
			assert_eq(e.data.get("hp"), 2, "hp after the hit is unchanged (IR-10)")
	assert_eq(n, 1, "one hit event")


func test_IR201_T1_a_pillar_hit_once_has_one_burst_at_the_footprint_and_the_cracked_picture() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R|", [[4, 8]])
	board.add_content("OB06", 4, 0, 3, 1, 4)
	var r: Dictionary = _real_move(board, Vector2i(4, 8))
	var hits: Array = _of(r.steps, "hit", "OB06")
	assert_eq(hits.size(), 1)
	if hits.size() != 1:
		return
	var h: Dictionary = hits[0]
	assert_eq(h.get("stage"), "cracked", "hp 3 -> 2 of 3: cracked from this step on")
	var burst: Dictionary = h.get("burst", {})
	assert_false(burst.is_empty(), "the hit step carries a burst")
	assert_eq(burst.get("art"), "fx_break_rock")
	assert_eq(burst.get("cell"), Vector2i(4, 0))
	var cells: Array = burst.get("cells", [])
	cells.sort()
	assert_eq(cells, [Vector2i(4, 0), Vector2i(4, 1), Vector2i(4, 2), Vector2i(4, 3)], "over the whole footprint")
	assert_eq(FxArt.break_name("OB06"), "fx_break_rock")


func test_IR201_T2_a_2x2_pillar_covered_in_two_cells_by_one_row_rocket_is_one_hit_one_burst() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R-", [[0, 3]])
	board.add_content("OB06", 3, 3, 3, 2, 2)
	var r: Dictionary = _real_move(board, Vector2i(0, 3))
	var hits: Array = _of(r.steps, "hit", "OB06")
	assert_eq(hits.size(), 1, "one hit step (IR-10)")
	var bursts: int = 0
	for s in r.steps:
		if (s as Dictionary).has("burst") and String((s as Dictionary).get("id", "")) == "OB06":
			bursts += 1
	assert_eq(bursts, 1, "one burst, not one per cell")
	assert_eq(board.content_hp(3, 3), 2)


func test_IR201_T3_the_last_hit_collapses_top_block_first_and_leaves_no_column() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R|", [[4, 8]])
	board.add_content("OB06", 4, 0, 3, 1, 4)
	board.get_content(4, 0).hp = 1   # hp_start stays 3: one hit from the end, crumbling
	var r: Dictionary = _real_move(board, Vector2i(4, 8))
	var gone: Array = _of(r.steps, "obstacle_cleared", "OB06")
	assert_eq(gone.size(), 1)
	if gone.size() != 1:
		return
	var pieces: Array = gone[0].get("collapse", [])
	assert_gte(pieces.size(), 2, "the column breaks in several blocks")
	if pieces.size() < 2:
		return
	for i in range(pieces.size()):
		assert_eq(int((pieces[i] as Dictionary).get("index", -1)), i, "pieces listed top block first")
		if i > 0:
			assert_gte(float(pieces[i].end), float(pieces[i - 1].end), "block %d does not end before block %d" % [i, i - 1])
			assert_gte(float(pieces[i].start), float(pieces[i - 1].start))
		assert_gt(float(pieces[i].end), float(pieces[i].start))
		assert_lte(float(pieces[i].end), 1.5, "the collapse is quick")
	assert_gt(float(pieces[-1].start), float(pieces[0].start), "one after another, not all at once")
	assert_false(bool(gone[0].get("blocks", false)), "never blocks")
	# the picture on screen: crumbling until the collapse, nothing after it
	var obstacles: Dictionary = r.obstacles
	var before_collapse: Array = []
	for s in r.steps:
		if s.type == "obstacle_cleared":
			var keys: Array = NA.script(OT).call("content_keys", obstacles.content[Vector2i(4, 0)], COL) if NA.has_fn(OT, "content_keys") else []
			before_collapse = keys
			BoardSnapshot.apply_step(obstacles, s)
		else:
			BoardSnapshot.apply_step(obstacles, s)
	assert_eq(before_collapse, ["OB06_cap_crumbling"], "the snapshot before the collapse shows crumbling, never the fresh picture (IR-225: read at the end of the fade)")
	assert_false((obstacles.content as Dictionary).has(Vector2i(4, 0)), "after the collapse the snapshot has no OB06")
	assert_eq(obstacles.content.size(), 0)


func test_IR201_T3b_a_sideways_pillar_collapses_from_its_first_block_the_same_way() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R-", [[0, 4]])
	board.add_content("OB06", 3, 4, 1, 4, 1)
	var r: Dictionary = _real_move(board, Vector2i(0, 4))
	var gone: Array = _of(r.steps, "obstacle_cleared", "OB06")
	assert_eq(gone.size(), 1)
	if gone.size() == 1:
		var pieces: Array = gone[0].get("collapse", [])
		assert_gte(pieces.size(), 2)
		if pieces.size() >= 2:
			assert_gte(float(pieces[1].end), float(pieces[0].end), "first (left) block goes first")


func test_IR201_T4_two_hits_in_one_move_never_skip_crumbling() -> void:
	var rect: Rect2i = Rect2i(4, 0, 1, 4)
	var steps: Array[Dictionary] = _plan([_hit(Vector2i(4, 0), 1, 2, rect), _hit(Vector2i(4, 0), 0, 2, rect), _gone(Vector2i(4, 0))] as Array[BoardEvent])
	var hit_i: int = -1
	var gone_i: int = -1
	for i in range(steps.size()):
		if steps[i].type == "hit" and hit_i < 0:
			hit_i = i
		if steps[i].type == "obstacle_cleared":
			gone_i = i
	assert_gte(hit_i, 0)
	assert_gt(gone_i, hit_i, "hit first, then the collapse")
	if hit_i >= 0:
		assert_eq(steps[hit_i].get("stage"), "crumbling", "hp 2 of 2 -> 1: crumbling is shown")
	if gone_i >= 0:
		assert_true((steps[gone_i] as Dictionary).has("collapse"))


func test_IR201_T4b_two_hits_walk_the_snapshot_cracked_then_crumbling_no_stale_picture_at_the_end_of_each_fade() -> void:
	if not NA.has_fn(OT, "content_keys"):
		fail_test("missing API: ObstacleTheme.content_keys (tests/API_CONTRACT.md section 51)")
		return
	var board: BoardModel = BB.blank()
	board.add_content("OB06", 4, 0, 3, 1, 4)
	var obstacles: Dictionary = BoardSnapshot.obstacle_grid(board)
	var rect: Rect2i = Rect2i(4, 0, 1, 4)
	var steps: Array[Dictionary] = _plan([_hit(Vector2i(4, 0), 2, 3, rect), _hit(Vector2i(4, 0), 1, 3, rect)] as Array[BoardEvent])
	var seen: Array = []
	for s in steps:
		BoardSnapshot.apply_step(obstacles, s)
		if s.type == "hit":
			seen.append(NA.script(OT).call("content_keys", obstacles.content[Vector2i(4, 0)], COL))
	assert_eq(seen, [["OB06_cap_cracked", "OB06_base_cracked"], ["OB06_cap_crumbling"]], "cracked after the first, crumbling after the second")


func test_IR201_T5_the_fall_after_the_last_hit_starts_at_the_same_time_as_without_the_collapse() -> void:
	var rect: Rect2i = Rect2i(1, 0, 1, 2)
	var fall: BoardEvent = BoardEvent.new("fall")
	var with_collapse: Array[Dictionary] = _plan([_hit(Vector2i(1, 0), 0, 2, rect), _gone(Vector2i(1, 0)), fall] as Array[BoardEvent])
	var plain_ev: Array[BoardEvent] = [_hit(Vector2i(1, 0), 0, 2, rect, "OB02"), _gone(Vector2i(1, 0), "OB02"), BoardEvent.new("fall")]
	var plain: Array[Dictionary] = _plan(plain_ev)
	var a: Array[float] = AnimationSteps.start_times(with_collapse)
	var b: Array[float] = AnimationSteps.start_times(plain)
	var ia: int = -1
	var ib: int = -1
	for i in range(with_collapse.size()):
		if with_collapse[i].type == "fall":
			ia = i
	for i in range(plain.size()):
		if plain[i].type == "fall":
			ib = i
	assert_gte(ia, 0)
	assert_gte(ib, 0)
	if ia >= 0 and ib >= 0:
		assert_almost_eq(a[ia], b[ib], 0.0001, "the collapse does not delay the fall")


func test_IR201_T6_goal_count_and_events_are_unchanged() -> void:
	var board: BoardModel = BB.blank()
	BB.put(board, "R|", [[4, 8]])
	board.add_content("OB06", 4, 0, 3, 1, 4)
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(4, 8))
	var sig_a: String = ""
	for e in events:
		sig_a += "%s|%s|%s\n" % [e.type, e.cell, var_to_str(e.data.get("hp", 0))]
	var b: BoardModel = BB.blank()
	AnimationSteps.build(events, BoardSnapshot.piece_grid(b), b)
	var sig_b: String = ""
	for e in events:
		sig_b += "%s|%s|%s\n" % [e.type, e.cell, var_to_str(e.data.get("hp", 0))]
	assert_eq(sig_a, sig_b, "building the plan does not touch the events")
	assert_eq(board.content_hp(4, 0), 2)
