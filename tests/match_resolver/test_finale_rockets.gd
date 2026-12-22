# GUT tests for the win-finale Rockets of IR-16 / IR-05 (leftover moves become Rockets with random direction, OQ-40).
# API: MatchResolver.fire_finale(board, directions) from tests/API_CONTRACT.md section 7. The call goes
# through load() so a missing function fails these tests instead of breaking the script.
# Odds (OQ-53 A), placement (OQ-58 A) and one-at-a-time settling (OQ-60 A) are tested.
# CHANGED 22 Dec 2026 (IR-16, owner playtest, OQ-249 A): a finale Rocket NEVER lands on a special, fragment, drop item, hatchling,
# obstacle or covered piece. With no uncovered plain piece it launches from the board edge instead of the old random fallback cell.
# NEW API: 4th argument `lines` of fire_finale (test stub for the line draw); the rocket_fire event's data.launch ("cell" | "edge")
# and data.line (int; -1 for a cell launch); an edge launch's event.cell is Vector2i(-1, -1) and no special_created event is made.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const EV := preload("res://tests/helpers/event_utils.gd")


func _finale(board: BoardModel, directions: Array = [], cells: Array = [], lines: Array = []) -> Array[BoardEvent]:
	var out: Array[BoardEvent] = []
	var script: GDScript = load("res://src/match/match_resolver.gd")
	if not script.has_method("fire_finale"):
		return out
	var result: Array
	if not lines.is_empty():
		for m in script.get_script_method_list():
			if String(m.name) == "fire_finale" and (m.args as Array).size() < 4:
				fail_test("missing API: MatchResolver.fire_finale needs a 4th argument `lines` (tests/API_CONTRACT.md section 46)")
				return out
		result = script.call("fire_finale", board, directions, cells, lines)   # NEW 4th argument: the line draw stub (IR-16)
	elif not cells.is_empty():
		result = script.call("fire_finale", board, directions, cells)
	else:
		result = script.call("fire_finale", board, directions)
	for e in result:
		out.append(e)
	return out


func _kinds(events: Array[BoardEvent]) -> Array:
	var out: Array = []
	for e in EV.of_type(events, "rocket_fire"):
		out.append(e.kind)
	return out


func _board(seed_value: int, moves: int) -> BoardModel:
	var board: BoardModel = BB.blank(9, 9, seed_value)
	board.moves = moves
	return board


func test_ir16_finale_fires_one_rocket_per_leftover_move_each_row_or_column() -> void:
	var board: BoardModel = _board(5, 4)
	var events: Array[BoardEvent] = _finale(board)
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 4, "4 moves left, 4 finale Rocket fire events")
	for f in fires:
		assert_true(f.kind == "rocket_row" or f.kind == "rocket_col", "direction is row or column, got %s" % f.kind)
		if f.kind == "rocket_row":
			assert_eq(f.cells.size(), 9, "a row Rocket covers its whole row")
			for c in f.cells:
				assert_eq(c.y, f.cell.y)
		else:
			assert_eq(f.cells.size(), 9, "a column Rocket covers its whole column")
			for c in f.cells:
				assert_eq(c.x, f.cell.x)
	assert_eq(board.moves, 0, "the leftover moves are used up")


func test_ir16_finale_with_no_leftover_moves_fires_nothing() -> void:
	var script: GDScript = load("res://src/match/match_resolver.gd")
	assert_true(script.has_method("fire_finale"), "MatchResolver.fire_finale exists")
	var board: BoardModel = _board(5, 0)
	var events: Array[BoardEvent] = _finale(board)
	assert_eq(EV.count(events, "rocket_fire"), 0)


func test_ir16_finale_directions_are_repeatable_for_the_same_seed() -> void:
	var first: Array = _kinds(_finale(_board(77, 4)))
	var second: Array = _kinds(_finale(_board(77, 4)))
	assert_eq(first.size(), 4, "4 directions")
	assert_eq(first, second, "same seed, same 4 directions in the same order")


func test_ir16_finale_directions_come_from_the_seeded_rng() -> void:
	# If the direction were fixed (or not seeded), every seed would give the same list.
	var seen: Dictionary = {}
	for s in range(1, 9):
		seen[str(_kinds(_finale(_board(s, 4))))] = true
	assert_true(seen.size() >= 2, "different seeds give different direction lists")


func test_ir16_finale_with_stubbed_directions_fires_them_in_order() -> void:
	var board: BoardModel = _board(5, 3)
	var events: Array[BoardEvent] = _finale(board, ["rocket_row", "rocket_col", "rocket_col"])
	assert_eq(_kinds(events), ["rocket_row", "rocket_col", "rocket_col"])
	assert_eq(board.moves, 0)


func test_ir16_finale_with_all_row_directions_stays_all_row() -> void:
	var board: BoardModel = _board(5, 3)
	var events: Array[BoardEvent] = _finale(board, ["rocket_row", "rocket_row", "rocket_row"])
	assert_eq(_kinds(events), ["rocket_row", "rocket_row", "rocket_row"], "3 row Rockets; none is flipped to column")
	assert_eq(board.moves, 0)


func test_ir16_finale_with_all_column_directions_stays_all_column() -> void:
	var board: BoardModel = _board(5, 3)
	var events: Array[BoardEvent] = _finale(board, ["rocket_col", "rocket_col", "rocket_col"])
	assert_eq(_kinds(events), ["rocket_col", "rocket_col", "rocket_col"], "all-column finales happen too")


func _row_share(first_seed: int, last_seed: int, moves: int) -> float:
	# Counts every finale Rocket fire event. Uses a 3x3 board and a 12-colour palette: the direction draw does
	# not depend on the board size, and a 9x9 board took about 35 s and 3x3 about 5 s (still over the 2 s target; the 10,000-Rocket sample is what makes the 48-52% band safe).
	var rows: int = 0
	var total: int = 0
	for s in range(first_seed, last_seed + 1):
		var board: BoardModel = BB.blank(3, 3, s)
		board.moves = moves
		board.palette = BB.spread_palette()
		for e in EV.of_type(_finale(board), "rocket_fire"):
			total += 1
			if e.kind == "rocket_row":
				rows += 1
	return float(rows) / float(maxi(total, 1))


func test_ir16_finale_direction_is_fifty_fifty_over_ten_thousand_rockets() -> void:
	# OQ-53 A: seeds 1-1000, 10 leftover moves each = 10,000 finale Rockets; 48% to 52% are row Rockets.
	var share: float = _row_share(1, 1000, 10)
	assert_true(share >= 0.48 and share <= 0.52, "row share %.4f should be within 0.48-0.52" % share)


# A board whose only uncovered plain piece is the Y at (6,2): every other playable cell holds a special
# (Jade Orb), a covered piece (moss hp 2), a lost hatchling or an obstacle (bramble).
func _only_one_plain_board(seed_value: int, moves: int) -> BoardModel:
	var board: BoardModel = _board(seed_value, moves)
	board.palette = BB.spread_palette()
	for y in range(9):
		for x in range(9):
			match (x + y) % 4:
				0:
					BB.put(board, "O", [[x, y]])
				1:
					board.set_overlay(x, y, "OB03", 2)
				2:
					if y < 8:
						BB.put(board, "H", [[x, y]])
					else:
						BB.put(board, "O", [[x, y]])
				3:
					board.add_content("OB02", x, y, 2)
	BB.put(board, "Y", [[6, 2]])
	return board


func test_ir16_finale_rocket_replaces_the_only_uncovered_plain_piece() -> void:
	var board: BoardModel = _only_one_plain_board(5, 1)
	assert_eq(board.overlay_hp(6, 2), 0, "precondition: (6,2) is uncovered")
	assert_eq(board.get_kind(6, 2), "plain", "precondition: (6,2) holds the Y")
	var events: Array[BoardEvent] = _finale(board, ["rocket_col"])
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_true(fires.size() >= 1, "the finale Rocket fires")
	if fires.size() >= 1:
		assert_eq(fires[0].cell, Vector2i(6, 2), "the Rocket appears at (6,2)")
		assert_eq(fires[0].kind, "rocket_col")
		assert_true(EV.same_set(EV.to_set(fires[0].cells), EV.to_set(EV.col_cells(6))), "it clears column 6")


func test_ir16_finale_rocket_cell_does_not_depend_on_the_direction() -> void:
	for s in range(1, 21):
		var events: Array[BoardEvent] = _finale(_only_one_plain_board(s, 1))
		var fires: Array = EV.of_type(events, "rocket_fire")
		assert_true(fires.size() >= 1, "seed %d: the finale Rocket fires" % s)
		if fires.size() >= 1:
			assert_eq(fires[0].cell, Vector2i(6, 2), "seed %d: only (6,2) is a legal cell" % s)


func test_ir16_finale_rocket_never_lands_on_a_special_hatchling_or_covered_piece() -> void:
	var avoid: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 3)]
	var seen: Dictionary = {}
	for s in range(1, 101):
		var board: BoardModel = _board(s, 1)
		board.palette = BB.spread_palette()
		BB.put(board, "RF", [[1, 1]])
		BB.put(board, "H", [[2, 2]])
		board.set_overlay(3, 3, "OB03", 1)
		var events: Array[BoardEvent] = _finale(board)
		var fires: Array = EV.of_type(events, "rocket_fire")
		assert_true(fires.size() >= 1, "seed %d: the finale Rocket fires" % s)
		if fires.size() >= 1:
			var c: Vector2i = fires[0].cell
			seen[c] = true
			assert_false(avoid.has(c), "seed %d: finale Rocket placed on %s" % [s, c])
	assert_true(seen.size() > 10, "the cell is random across seeds (%d distinct cells)" % seen.size())


func test_ir16_finale_direction_is_drawn_before_the_cell() -> void:
	# For each seed the direction must be the FIRST draw of the level's seeded RNG. We don't know which
	# RNG call the code makes, so accept any of the usual ones (randi_range(0,1) or randf(), either
	# mapping to row) and require the same one to explain all 40 seeds. A cell drawn first would use up the
	# first draw and no pattern would fit.
	var actual: Array[bool] = []
	var candidates: Array = [[], [], [], []]
	for s in range(1, 41):
		var board: BoardModel = _board(s, 1)
		board.palette = BB.spread_palette()
		var kinds: Array = _kinds(_finale(board))
		assert_true(kinds.size() >= 1, "seed %d fired" % s)
		actual.append(kinds.size() >= 1 and kinds[0] == "rocket_row")
		var a: RandomNumberGenerator = RandomNumberGenerator.new()
		a.seed = s
		var by_range: bool = a.randi_range(0, 1) == 0
		var b: RandomNumberGenerator = RandomNumberGenerator.new()
		b.seed = s
		var by_float: bool = b.randf() < 0.5
		candidates[0].append(by_range)
		candidates[1].append(not by_range)
		candidates[2].append(by_float)
		candidates[3].append(not by_float)
	var fits: bool = false
	for c in candidates:
		if c == actual:
			fits = true
	assert_true(fits, "the direction is the first draw from board.rng (got %s)" % [actual])


func test_ir16_finale_with_no_uncovered_plain_piece_still_fires_every_rocket() -> void:
	# Win coins = 20 + 5 x finale Rockets (30 here) are counted outside MatchResolver; this checks the 2 fires.
	var board: BoardModel = _board(5, 2)
	board.palette = BB.spread_palette()
	for y in range(9):
		for x in range(9):
			BB.put(board, "O", [[x, y]])
	var events: Array[BoardEvent] = _finale(board)
	assert_eq(EV.count(events, "rocket_fire"), 2, "2 finale Rocket fire events")
	assert_eq(board.moves, 0)


# ---------------------------------------------------------------- IR-16 (CHANGED 22 Dec 2026): edge launch when no uncovered plain piece is left

# Every cell holds a Jade Orb (a special, so no uncovered plain piece), except what the test then puts in (1,1).
func _no_plain_board(moves: int) -> BoardModel:
	var board: BoardModel = _board(5, moves)
	board.palette = BB.spread_palette()
	for y in range(9):
		for x in range(9):
			BB.put(board, "O", [[x, y]])
	return board


func _board_has_rocket(board: BoardModel) -> bool:
	for y in range(board.height):
		for x in range(board.width):
			if String(board.get_kind(x, y)).begins_with("rocket"):
				return true
	return false


## The one finale fire event, with the shared edge-launch checks. Returns null when there is not exactly one.
func _edge_fire(events: Array[BoardEvent], kind: String, line: int) -> BoardEvent:
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 1, "one finale Rocket")
	if fires.size() != 1:
		return null
	var f: BoardEvent = fires[0]
	assert_eq(f.kind, kind)
	assert_eq(f.data.get("launch", ""), "edge", "launch is \"edge\"")
	assert_eq(int(f.data.get("line", -99)), line, "the line is %d" % line)
	assert_eq(f.cell, Vector2i(-1, -1), "an edge launch has no cell")
	for e in EV.of_type(events, "special_created"):
		assert_false(e.data.get("finale", false), "an edge launch replaces nothing: no placement event")
	return f


func test_ir16_edge_launch_row_sets_off_a_firecracker_instead_of_replacing_it() -> void:
	var board: BoardModel = _no_plain_board(1)
	BB.put(board, "RF", [[1, 1]])
	var events: Array[BoardEvent] = _finale(board, ["rocket_row"], [], [1])
	var f: BoardEvent = _edge_fire(events, "rocket_row", 1)
	if f != null:
		assert_true(EV.same_set(EV.to_set(f.cells), EV.to_set(EV.row_cells(1))), "along row 1, every cell hit")
	assert_false(_board_has_rocket(board), "no cell of the board holds a finale Rocket after it")
	assert_eq(EV.blast_centres(events, 1), [Vector2i(1, 1)], "the Firecracker was set off, not replaced: one blast at (1,1)")
	assert_eq(EV.count(events, "blast"), 1, "and no second blast (IR-17)")
	assert_eq(GoalTracker.win_coins(1), 25, "an edge-launch Rocket still counts for coins: 20 + 5")


func test_ir16_edge_launch_row_leaves_a_fragment_drop_item_on_the_board() -> void:
	var board: BoardModel = _no_plain_board(1)
	BB.put(board, "Q", [[1, 1]])
	var events: Array[BoardEvent] = _finale(board, ["rocket_row"], [], [1])
	_edge_fire(events, "rocket_row", 1)
	assert_eq(board.get_kind(1, 1), "drop", "the fragment is still on the board")
	assert_eq(board.get_drop_item(1, 1), "fragment", "still the fragment (IR-28)")
	assert_eq(board.collected_count("fragment"), 0, "the Rocket does not collect it")



func test_ir16_edge_launch_row_hits_the_moss_over_its_cell_once() -> void:
	var board: BoardModel = _no_plain_board(1)
	BB.put(board, "Y", [[1, 1], [1, 0]])
	board.set_overlay(1, 0, "OB03", 2)   # (1,0) is covered too, so no uncovered plain piece is left
	board.set_overlay(1, 1, "OB03", 2)
	var events: Array[BoardEvent] = _finale(board, ["rocket_row"], [], [1])
	_edge_fire(events, "rocket_row", 1)
	assert_eq(board.overlay_hp(1, 1), 1, "moss hp 2 -> 1 (one hit)")
	assert_eq(board.get_kind(1, 1), "plain", "the piece that fell in is there, still covered")
	assert_eq(board.overlay_id(1, 1), "OB03", "still covered")


func test_ir16_edge_launch_row_hits_a_bramble_layer() -> void:
	var board: BoardModel = _no_plain_board(1)
	board.add_content("OB02", 1, 1, 2)
	var events: Array[BoardEvent] = _finale(board, ["rocket_row"], [], [1])
	_edge_fire(events, "rocket_row", 1)
	assert_eq(board.content_hp(1, 1), 1, "bramble 2 layers -> 1")
	var cleared: Dictionary = EV.cleared(events)
	assert_true(cleared.has(Vector2i(0, 1)) and cleared.has(Vector2i(8, 1)), "the rest of row 1 is cleared as usual")


func test_ir16_edge_launch_column_variant_hits_all_nine_cells_of_column_4() -> void:
	var board: BoardModel = _no_plain_board(1)
	BB.put(board, "RF", [[4, 6]])
	var events: Array[BoardEvent] = _finale(board, ["rocket_col"], [], [4])
	var f: BoardEvent = _edge_fire(events, "rocket_col", 4)
	if f != null:
		assert_true(EV.same_set(EV.to_set(f.cells), EV.to_set(EV.col_cells(4))), "all 9 cells of column 4")
	assert_eq(EV.blast_centres(events, 1), [Vector2i(4, 6)], "the Firecracker on the line is set off, never replaced")
	assert_false(_board_has_rocket(board), "no cell ever holds the Rocket")


func test_ir16_a_cell_launch_event_says_cell_and_carries_its_cell() -> void:
	var events: Array[BoardEvent] = _finale(_board(5, 1), ["rocket_row"], [Vector2i(4, 4)])
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 1)
	if fires.size() == 1:
		assert_eq(fires[0].data.get("launch", ""), "cell", "launch is \"cell\" when a plain piece was replaced")
		assert_eq(fires[0].cell, Vector2i(4, 4))


# NEW 22 Dec 2026: seeds 1-500, exactly one uncovered plain piece (Y at (1,1)) among an Orb, a Rocket, a Firecracker, a Crane, a fragment,
# a drop item (the lost hatchling) and two more Orbs on a 3x3 board, 1 move left: the Rocket replaces the plain piece, every time.
func _one_plain_among_specials(seed_value: int) -> BoardModel:
	var board: BoardModel = BB.blank(3, 3, seed_value)
	board.palette = BB.spread_palette()
	board.moves = 1
	BB.put(board, "O", [[0, 0], [1, 2], [2, 2]])
	BB.put(board, "R-", [[1, 0]])
	BB.put(board, "RF", [[2, 0]])
	BB.put(board, "RC", [[0, 1]])
	BB.put(board, "Y", [[1, 1]])
	BB.put(board, "Q", [[2, 1]])
	BB.put(board, "H", [[0, 2]])
	return board


func test_ir16_seed_sweep_a_finale_rocket_never_lands_on_a_special_seeds_1_to_500() -> void:
	for s in range(1, 501):
		var events: Array[BoardEvent] = _finale(_one_plain_among_specials(s))
		var made: Array = EV.of_type(events, "special_created")
		assert_true(made.size() >= 1, "seed %d: a Rocket was placed" % s)
		if made.is_empty():
			return
		assert_eq(made[0].cell, Vector2i(1, 1), "seed %d: the Rocket replaced the only plain piece, not a special" % s)
		var fires: Array = EV.of_type(events, "rocket_fire")
		assert_true(fires.size() >= 1 and fires[0].cell == Vector2i(1, 1) and fires[0].data.get("launch", "") == "cell", "seed %d: a cell launch from (1,1)" % s)
		if get_fail_count() > 0:
			return


func test_ir16_ten_leftover_moves_make_ten_rockets_and_no_other_special() -> void:
	var board: BoardModel = _board(5, 10)
	board.palette = BB.spread_palette()
	var events: Array[BoardEvent] = _finale(board)
	var finale_made: int = 0
	for e in EV.of_type(events, "special_created"):
		if e.data.get("finale", false):
			finale_made += 1
			assert_true(e.kind == "rocket_row" or e.kind == "rocket_col", "every finale special is a Bamboo Rocket, got %s" % e.kind)
	assert_eq(finale_made, 10, "exactly 10 finale specials")
	assert_eq(EV.count(events, "rocket_fire"), 10, "10 Rocket fires")
	assert_eq(EV.count(events, "blast"), 0, "no Firecracker")
	assert_eq(EV.count(events, "crane_takeoff"), 0, "no Crane")
	assert_eq(EV.count(events, "orb_fire"), 0, "no Jade Orb")


func test_ir16_draw_order_with_a_plain_piece_is_direction_then_cell() -> void:
	for s in range(1, 31):
		var board: BoardModel = _board(s, 1)
		board.palette = BB.spread_palette()
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = s
		var want_kind: String = "rocket_row" if rng.randi_range(0, 1) == 0 else "rocket_col"
		var index: int = rng.randi_range(0, 80)   # 81 uncovered plain pieces, reading order (row 0 first, left to right)
		var want_cell: Vector2i = Vector2i(index % 9, index / 9)
		var fires: Array = EV.of_type(_finale(board), "rocket_fire")
		assert_eq(fires.size(), 1, "seed %d" % s)
		if fires.size() == 1:
			assert_eq(fires[0].kind, want_kind, "seed %d: direction is the first draw" % s)
			assert_eq(fires[0].cell, want_cell, "seed %d: the cell is the second draw, and no line draw comes in between" % s)
			assert_eq(fires[0].data.get("launch", ""), "cell")


func _seeded_no_plain(s: int) -> BoardModel:
	var board: BoardModel = _no_plain_board(1)
	board.rng.seed = s
	return board


func test_ir16_draw_order_with_no_plain_piece_is_direction_then_line() -> void:
	var lines_seen: Dictionary = {}
	for s in range(1, 31):
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = s
		var want_kind: String = "rocket_row" if rng.randi_range(0, 1) == 0 else "rocket_col"
		var want_line: int = rng.randi_range(0, 8)   # uniform over the 9 rows (row Rocket) or the 9 columns (column Rocket)
		var fires: Array = EV.of_type(_finale(_seeded_no_plain(s)), "rocket_fire")
		assert_eq(fires.size(), 1, "seed %d" % s)
		if fires.size() == 1:
			assert_eq(fires[0].kind, want_kind, "seed %d: direction is the first draw" % s)
			assert_eq(fires[0].data.get("launch", ""), "edge", "seed %d" % s)
			assert_eq(int(fires[0].data.get("line", -99)), want_line, "seed %d: the line is the second draw (no cell draw is made)" % s)
			lines_seen[want_line] = true
		var again: Array = EV.of_type(_finale(_seeded_no_plain(s)), "rocket_fire")
		if again.size() == 1 and fires.size() == 1:
			assert_eq(again[0].data.get("line", -1), fires[0].data.get("line", -2), "seed %d: replaying the seed gives the same line" % s)
	assert_gt(lines_seen.size(), 3, "the line is random across seeds")


func test_ir16_finale_rockets_settle_completely_one_at_a_time() -> void:
	var board: BoardModel = _board(5, 2)
	board.palette = BB.spread_palette()
	BB.put(board, "RF", [[7, 4]])
	var events: Array[BoardEvent] = _finale(board, ["rocket_row", "rocket_row"], [Vector2i(4, 4), Vector2i(4, 6)])
	var fires: Array = EV.of_type(events, "rocket_fire")
	assert_eq(fires.size(), 2, "two Rockets")
	if fires.size() != 2:
		return
	assert_eq(fires[0].cell, Vector2i(4, 4))
	assert_eq(fires[1].cell, Vector2i(4, 6))
	var i_f1: int = EV.index_of(events, "rocket_fire", 0)
	var i_f2: int = EV.index_of(events, "rocket_fire", 1)
	var i_b1: int = EV.index_of(events, "blast", 0)
	assert_true(i_f1 < i_b1 and i_b1 < i_f2, "Rocket 1, the blast, then Rocket 2 (got %s)" % [EV.sequence(events, ["rocket_fire", "blast"])])
	var fall_after_f1: int = EV.index_after(events, "fall", i_f1)
	assert_true(fall_after_f1 > i_f1 and fall_after_f1 < i_b1, "fall before the blast")
	var refill_after_b2: int = EV.index_after(events, "refill", i_b1)
	assert_true(refill_after_b2 > i_b1 and refill_after_b2 < i_f2, "the blast's fall and refill come before Rocket 2")


func test_ir16_second_finale_rocket_uses_the_settled_board() -> void:
	# 3x3 of Jade Orbs with one plain Y at (1,1). Rocket 1 (row) replaces the Y and clears row 1; the
	# Orbs above fall and row 0 refills with plain pieces. Only row 0 holds plain pieces when Rocket 2
	# is drawn, so it must appear in row 0 (before settling, no cell could be chosen but (1,1)).
	for s in range(1, 11):
		var board: BoardModel = BB.blank(3, 3, s)
		board.palette = BB.spread_palette()
		board.moves = 2
		for y in range(3):
			for x in range(3):
				BB.put(board, "O", [[x, y]])
		BB.put(board, "Y", [[1, 1]])
		var events: Array[BoardEvent] = _finale(board, ["rocket_row", "rocket_row"])
		var fires: Array = EV.of_type(events, "rocket_fire")
		assert_eq(fires.size(), 2, "seed %d: two Rockets" % s)
		if fires.size() == 2:
			assert_eq(fires[0].cell, Vector2i(1, 1), "seed %d: Rocket 1 replaces the only plain piece" % s)
			assert_eq(fires[1].cell.y, 0, "seed %d: Rocket 2 is on a refilled plain piece in row 0, got %s" % [s, fires[1].cell])
