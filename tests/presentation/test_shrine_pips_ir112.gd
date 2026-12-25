# GUT tests for IR-112 (lantern shrine needs row), REWRITTEN 21 Dec 2026 (second owner decision): the 13 px dots are gone; each
# needed colour shows its real piece picture plus the count still needed, at least 24 px, a fed need dims or ticks.
# New API (tests/API_CONTRACT.md, section 39.4): class ShrinePips, src/presentation/shrine_pips.gd, static
#   entries(content: BoardContent) -> Array[Dictionary]  {"color", "count", "total", "done", "look": {"kind": "plain", "color": ..}}
#   layout_entries(entry_count: int, shrine: Rect2, cell: float) -> Dictionary  {"strip": bool, "area": Rect2, "entries": [{"picture": Rect2, "count": Rect2}]}
# BoardContent.needs_total (copy of the needs at the start) is kept from the earlier contract.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const PATH: String = "res://src/presentation/shrine_pips.gd"
const NEEDS: Dictionary = {"R": 2, "B": 2}
const CELL: float = 40.0   # a 9x9 board on a 360-pixel-wide phone screen


func _board(x: int = 3, y: int = 3, w: int = 2, h: int = 2, hp: int = 4) -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.add_shrine(board, x, y, NEEDS, w, h, hp)
	return board


func _entries(content: BoardContent) -> Array:
	var r: Variant = NA.call_static(self, PATH, "entries", [content])
	return r if r is Array else []


func _entry(entries: Array, color: String) -> Dictionary:
	for e in entries:
		if String(e.color) == color:
			return e
	return {}


func test_IR112_nothing_fed_one_entry_per_colour_with_a_piece_picture_and_a_count() -> void:
	var board: BoardModel = _board()
	var entries: Array = _entries(board.get_content(3, 3))
	assert_eq(entries.size(), 2, "one entry per needed colour, not one per piece")
	if entries.size() != 2:
		return
	assert_eq([entries[0].color, entries[1].color], ["R", "B"], "the level's order")
	for e in entries:
		assert_eq(int(e.count), 2, "needs 2")
		assert_false(bool(e.done))
		var look: Dictionary = e.look
		assert_eq(String(look.get("kind", "")), "plain", "the real piece picture, not a dot")
		assert_eq(String(look.get("color", "")), String(e.color))


func test_IR112_a_match_next_to_it_lowers_the_count_at_once_and_changes_nothing_else() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	BB.add_shrine(board, 4, 4, {"R": 3, "B": 2}, 1, 1, 4)
	BB.put(board, "R", [[3, 5], [3, 6], [2, 4]])
	var hp_before: int = board.content_hp(4, 4)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 4), Vector2i(3, 4))
	assert_eq(events.size() > 0 and events[0].type != "invalid_swap", true, "the swap was accepted")
	var entries: Array = _entries(board.get_content(4, 4))
	assert_eq(entries.size(), 2)
	assert_eq(int(_entry(entries, "R").get("count", -1)), 0, "red 3 -> 0")
	assert_true(bool(_entry(entries, "R").get("done", false)), "a fed need dims or ticks")
	assert_eq(int(_entry(entries, "B").get("count", -1)), 2, "blue unchanged")
	assert_false(bool(_entry(entries, "B").get("done", true)))
	assert_eq(board.content_hp(4, 4), hp_before, "a match never lowers the shrine's hp (IR-55)")
	assert_eq(BB.shrine_need(board, 4, 4, "R"), 0)


func test_IR112_a_special_hit_lowers_exactly_one_count_by_one() -> void:
	var board: BoardModel = _board()
	BB.put(board, "Y-", [[0, 3]])
	MatchResolver.tap(board, Vector2i(0, 3))
	var content: BoardContent = board.get_content(3, 3)
	assert_not_null(content, "not lit: hp 4 minus 1 and one colour filled")
	if content == null:
		return
	var entries: Array = _entries(content)
	var total: int = 0
	for e in entries:
		total += int(e.count)
	assert_eq(total, 3, "4 needed in all, 1 fed")
	var fed: String = "R" if BB.shrine_need(board, 3, 3, "R") == 1 else "B"
	assert_eq(int(_entry(entries, fed).get("count", -1)), 1)


func test_IR112_a_lit_shrine_shows_every_entry_done() -> void:
	var board: BoardModel = _board(3, 3, 2, 2, 1)
	var content: BoardContent = board.get_content(3, 3)
	BB.put(board, "Y-", [[0, 3]])
	var events: Array[BoardEvent] = MatchResolver.tap(board, Vector2i(0, 3))
	var lit: int = 0
	for e in events:
		if e.type == "shrine_lit":
			lit += 1
	assert_eq(lit, 1, "lit by hp")
	var entries: Array = _entries(content)
	assert_eq(entries.size(), 2)
	for e in entries:
		assert_true(bool(e.done), "dimmed or ticked when lit")


func _layout(n: int, shrine: Rect2) -> Dictionary:
	var r: Variant = NA.call_static(self, PATH, "layout_entries", [n, shrine, CELL])
	return r if r is Dictionary else {}


func _check_entries(d: Dictionary, n: int) -> void:
	var list: Array = d.get("entries", [])
	assert_eq(list.size(), n)
	var boxes: Array[Rect2] = []
	for i in range(list.size()):
		var pic: Rect2 = list[i].picture
		var cnt: Rect2 = list[i].count
		assert_gte(pic.size.x, 24.0, "entry %d picture is at least 24 px wide" % i)
		assert_gte(pic.size.y, 24.0, "entry %d picture is at least 24 px high" % i)
		assert_gte(cnt.position.x, pic.end.x - 0.01, "the count sits beside the picture (to its right), not under it")
		assert_gt(minf(cnt.end.y, pic.end.y) - maxf(cnt.position.y, pic.position.y), 0.0, "and on the same height")
		boxes.append(pic.merge(cnt))
	for i in range(boxes.size()):
		for j in range(i + 1, boxes.size()):
			assert_false(boxes[i].intersects(boxes[j]), "entries %d and %d overlap" % [i, j])


func test_IR112_layout_2x2_shrine_entries_fit_inside_its_cells() -> void:
	var shrine: Rect2 = Rect2(3.0 * CELL, 3.0 * CELL, 2.0 * CELL, 2.0 * CELL)
	var d: Dictionary = _layout(2, shrine)
	if d.is_empty():
		return
	_check_entries(d, 2)
	assert_false(bool(d.strip), "a 2x2 shrine has room inside")
	for e in d.entries:
		assert_true(shrine.encloses(e.picture) and shrine.encloses(e.count), "inside the shrine's cells")


func test_IR112_layout_1_cell_shrine_uses_a_strip_directly_under_it() -> void:
	var shrine: Rect2 = Rect2(4.0 * CELL, 3.0 * CELL, CELL, CELL)
	for n in [1, 2, 3]:
		var d: Dictionary = _layout(n, shrine)
		if d.is_empty():
			return
		_check_entries(d, n)
		assert_true(bool(d.strip), "a 1-cell shrine has no room inside")
		var area: Rect2 = d.area
		assert_almost_eq(area.position.y, shrine.end.y, 0.5, "the strip starts right under the shrine")
		assert_gte(area.position.x, 0.0)
		assert_lte(area.end.x, 9.0 * CELL, "the strip stays on the board")
		for e in d.entries:
			assert_true(area.encloses(e.picture) and area.encloses(e.count), "every entry is inside the strip")


func test_IR112_the_old_12_px_pip_api_is_gone() -> void:
	assert_false(NA.has_fn(PATH, "pips"), "ShrinePips.pips (the dots) is replaced by entries()")
