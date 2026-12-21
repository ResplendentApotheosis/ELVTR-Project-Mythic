# GUT tests for IR-112 (lantern shrine pips): one coloured pip per needed piece, grouped by colour, filled when fed, phone-size layout.
# New API (tests/API_CONTRACT.md, section "IR-108 to IR-115"): class ShrinePips, src/presentation/shrine_pips.gd, static
# pips(content: BoardContent) -> Array[Dictionary] ({"color": String, "filled": bool}, colour groups in the order the level lists
# them, unfed rings after filled pips inside a group), layout(pip_count: int, area: Rect2) -> Array[Rect2];
# BoardContent.needs_total: Dictionary (what the shrine needed at the start; set by BoardModel.set_shrine_needs).
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const PATH: String = "res://src/presentation/shrine_pips.gd"
const NEEDS: Dictionary = {"R": 2, "B": 2}


func _board(x: int = 3, y: int = 3, w: int = 2, h: int = 2, hp: int = 4) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.add_shrine(board, x, y, NEEDS, w, h, hp)
	return board


func _pips(content: BoardContent) -> Array:
	var r: Variant = NA.call_static(self, PATH, "pips", [content])
	return r if r is Array else []


func _count(pips: Array, color: String, filled: bool) -> int:
	var n: int = 0
	for p in pips:
		if String(p.color) == color and bool(p.filled) == filled:
			n += 1
	return n


func _filled(pips: Array) -> int:
	var n: int = 0
	for p in pips:
		if bool(p.filled):
			n += 1
	return n


func test_IR112_nothing_fed_two_red_rings_then_two_blue_rings() -> void:
	var board: BoardModel = _board()
	var pips: Array = _pips(board.get_content(3, 3))
	assert_eq(pips.size(), 4, "4 pips")
	if pips.size() != 4:
		return
	assert_eq(_filled(pips), 0, "all rings")
	assert_eq(_count(pips, "R", false), 2)
	assert_eq(_count(pips, "B", false), 2)
	assert_eq([pips[0].color, pips[1].color, pips[2].color, pips[3].color], ["R", "R", "B", "B"], "grouped by colour, in the level's order")


func test_IR112_a_match_next_to_it_fills_one_red_pip_per_piece_and_changes_nothing_else() -> void:
	# IR-55: every plain piece of a touching match of a needed colour fills one need. Shrine needs 3 R + 2 B,
	# a 3-piece red match (one piece touches it) fills 3 red pips; blue is untouched.
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.add_shrine(board, 4, 4, {"R": 3, "B": 2}, 1, 1, 4)
	BB.put(board, "R", [[3, 5], [3, 6], [2, 4]])
	var hp_before: int = board.content_hp(4, 4)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 4), Vector2i(3, 4))
	assert_eq(events.size() > 0 and events[0].type != "invalid_swap", true, "the swap was accepted")
	var pips: Array = _pips(board.get_content(4, 4))
	assert_eq(pips.size(), 5, "still 5 pips")
	assert_eq(_count(pips, "R", true), 3, "3 red pips filled")
	assert_eq(_count(pips, "R", false), 0, "no red rings left")
	assert_eq(_count(pips, "B", false), 2, "2 blue rings")
	assert_eq(board.content_hp(4, 4), hp_before, "a match never lowers the shrine's hp (IR-55)")
	assert_eq(BB.shrine_need(board, 4, 4, "R"), 0, "red need is now 0")
	assert_eq(BB.shrine_need(board, 4, 4, "B"), 2, "blue need unchanged")


func test_IR112_a_special_hit_fills_exactly_one_more_pip_in_the_colour_fed() -> void:
	var board: BoardModel = _board()
	BB.put(board, "Y-", [[0, 3]])
	MatchResolver.tap(board, Vector2i(0, 3))
	var content: BoardContent = board.get_content(3, 3)
	assert_not_null(content, "not lit: hp 4 minus 1 and one colour filled")
	if content == null:
		return
	var pips: Array = _pips(content)
	assert_eq(_filled(pips), 1, "exactly one pip")
	var fed: String = "R" if BB.shrine_need(board, 3, 3, "R") == 1 else "B"
	assert_eq(BB.shrine_need(board, 3, 3, fed), 1, "one colour went 2 -> 1")
	assert_eq(_count(pips, fed, true), 1, "the filled pip has the colour the rule fed")


func test_IR112_a_lit_shrine_shows_every_pip_filled() -> void:
	var board: BoardModel = _board(3, 3, 2, 2, 1)
	var content: BoardContent = board.get_content(3, 3)
	BB.put(board, "Y-", [[0, 3]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 3))
	var lit: int = 0
	for e in events:
		if e.type == "shrine_lit":
			lit += 1
	assert_eq(lit, 1, "lit by hp")
	var pips: Array = _pips(content)
	assert_eq(pips.size(), 4)
	assert_eq(_filled(pips), 4, "all 4 filled")


func test_IR112_layout_on_a_360_wide_screen_pips_are_big_enough_and_do_not_overlap() -> void:
	var cell: float = 360.0 / 9.0
	var area: Rect2 = Rect2(3.0 * cell, 3.0 * cell, 2.0 * cell, 2.0 * cell)
	var r: Variant = NA.call_static(self, PATH, "layout", [4, area])
	if not r is Array:
		return
	var rects: Array = r
	assert_eq(rects.size(), 4)
	for i in range(rects.size()):
		var a: Rect2 = rects[i]
		assert_gte(a.size.x, 12.0, "pip %d is at least 12 px wide" % i)
		assert_true(area.encloses(a), "pip %d is inside the shrine's cells" % i)
		for j in range(i + 1, rects.size()):
			assert_false(a.intersects(rects[j]), "pips %d and %d overlap" % [i, j])
