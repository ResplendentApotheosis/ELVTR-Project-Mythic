# GUT tests for IR-299 (28 Dec 2026): the tutorials of levels 4, 10, 17, 26 and 34 point at a legal swap that HELPS the level's goal (the swap
# HintFinder picks), never at the new item itself (moss, lantern, pangolin/mummy, fragment cocoon, lost hatchling). Test default OQ-369 (a)/(b) A:
# the owner's cells are examples; the test asserts a legal helping swap that touches no item cell, equal to HintFinder.find on the real board.
# NEW API (tests/API_CONTRACT_b.md A2): LevelSession.tutorial_prompt_due().target for `<n>.start` of those levels is {"kind": "swap", "cells": [a, b]}
# (the HintFinder swap); HintFinder.find also scores a fragment-cocoon hit and a hatchling coming down (level 34), see the contract.
# Check: run this file with -gselect=test_new_item_pointer_ir299.
extends "res://tests/helpers/tutorial_view_base.gd"

const LEVELS: Array[int] = [4, 10, 17, 26, 34]
const STEP: float = 0.05


class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _clock: FakeClock = FakeClock.new()
var _file: String = ""


func _session(level: int) -> LevelSession:
	_file = "user://zf_ir299_%d.json" % Time.get_ticks_usec()
	_scratch.append(_file)
	var save: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	var uses: Dictionary = boosters_for(level, true)
	var data: Dictionary = {"next_level": level, "coins": 500, "lives": 5, "seen_beats": range(1, 51), "tutorial_seen": []}
	data.merge(uses, true)
	save.debug_set(data)
	var s: LevelSession = LevelSession.new(LevelLoader.level_path(level), save)
	assert_true(s.start({"seed": 7}), s.last_error)
	return s


## The events of the swap on a COPY up to the first fall (the swap's first resolve); [] when the swap is illegal.
func _first_resolve(board: BoardModel, a: Vector2i, b: Vector2i) -> Array[BoardEvent]:
	var out: Array[BoardEvent] = []
	if absi(a.x - b.x) + absi(a.y - b.y) != 1:
		return out
	var events: Array[BoardEvent] = MatchResolver.swap(board.copy(), a, b)
	if events.is_empty() or events[0].type == "invalid_swap":
		return out
	for e in events:
		if e.type == "fall":
			break
		out.append(e)
	return out


func _goal_ids(s: LevelSession) -> Array[String]:
	var ids: Array[String] = []
	for row in s.goal_rows():
		ids.append(String((row as Dictionary).get("id", "")))
	return ids


func _item_cells(s: LevelSession, level: int) -> Dictionary:
	var out: Dictionary = {}
	var board: BoardModel = s.board()
	for y in range(board.height):
		for x in range(board.width):
			var is_item: bool = false
			match level:
				4: is_item = board.overlay_id(x, y) == "OB03"
				10: is_item = board.content_id(x, y) == "OB08"
				17, 26: is_item = board.content_id(x, y) == "OB07"
				34: is_item = board.get_drop_item(x, y) != ""
			if is_item:
				out[Vector2i(x, y)] = true
	return out


## True when the swap helps the goal the way IR-258 / IR-299 define it (written here on purpose, not read from the finder).
func _helps(s: LevelSession, level: int, a: Vector2i, b: Vector2i) -> bool:
	var board: BoardModel = s.board()
	if level == 34:   # a hatchling comes down at least one row (or is collected) after the whole swap resolves
		var before: Array = _drop_rows(board)
		var copy: BoardModel = board.copy()
		MatchResolver.swap(copy, a, b)
		var after: Array = _drop_rows(copy)
		if after.size() < before.size():
			return true
		for i in range(mini(before.size(), after.size())):
			if after[i] > before[i]:
				return true
		return false
	var ids: Array[String] = _goal_ids(s)
	for e in _first_resolve(board, a, b):
		if (e.type == "hit" or e.type == "obstacle_cleared") and ids.has(String(e.data.get("id", ""))):
			return true
	return false


func _drop_rows(board: BoardModel) -> Array:
	var rows: Array = []
	for y in range(board.height):
		for x in range(board.width):
			if board.get_drop_item(x, y) != "":
				rows.append(y)
	rows.sort()
	return rows


func _same_pair(got: Array, want: Array) -> bool:
	return got.size() == 2 and want.size() == 2 and ((got[0] == want[0] and got[1] == want[1]) or (got[0] == want[1] and got[1] == want[0]))


func test_IR299_1_the_start_prompt_points_at_a_legal_helping_swap_that_touches_no_item_cell() -> void:
	for level in LEVELS:
		var s: LevelSession = _session(level)
		var due: Dictionary = s.tutorial_prompt_due()
		assert_eq(String(due.get("id", "")), "%d.start" % level, "level %d: its start prompt is due" % level)
		var target: Dictionary = due.get("target", {})
		assert_eq(String(target.get("kind", "")), "swap", "level %d: the pointer shows a swap (not a cell on the item)" % level)
		var cells: Array = target.get("cells", [])
		assert_eq(cells.size(), 2, "level %d: two cells" % level)
		if cells.size() != 2:
			continue
		assert_gt(_first_resolve(s.board(), cells[0], cells[1]).size(), 0, "level %d: the swap %s is legal" % [level, cells])
		assert_true(_helps(s, level, cells[0], cells[1]), "level %d: the swap %s helps the goal" % [level, cells])
		var items: Dictionary = _item_cells(s, level)
		assert_gt(items.size(), 0, "level %d: the new item exists on the board (sanity)" % level)
		for c in cells:
			assert_false(items.has(c), "level %d: the pointer's cell %s is not an item cell" % [level, c])
		var found: Dictionary = HintFinder.find(s.board(), s.attempt.level)
		assert_true(_same_pair(cells, found.get("cells", [])), "level %d: the pointer equals HintFinder.find (%s vs %s)" % [level, cells, found.get("cells")])


func test_IR299_2_level_4_the_swap_hits_a_moss_tile_and_level_10_hits_a_lantern_and_level_17_a_mummy() -> void:
	for pair in [[4, "OB03"], [10, "OB08"], [17, "OB07"], [26, "OB07"]]:
		var s: LevelSession = _session(int(pair[0]))
		var cells: Array = (s.tutorial_prompt_due().get("target", {}) as Dictionary).get("cells", [])
		if cells.size() != 2:
			fail_test("level %d: no swap pointer (see IR-299 test 1)" % pair[0])
			continue
		var hit: bool = false
		for e in _first_resolve(s.board(), cells[0], cells[1]):
			if (e.type == "hit" or e.type == "obstacle_cleared") and String(e.data.get("id", "")) == String(pair[1]):
				hit = true
		assert_true(hit, "level %d: the first resolve hits %s" % [pair[0], pair[1]])


func test_IR299_3_level_34_the_swap_brings_the_hatchling_down_or_makes_a_match_under_it() -> void:
	var s: LevelSession = _session(34)
	var cells: Array = (s.tutorial_prompt_due().get("target", {}) as Dictionary).get("cells", [])
	assert_eq(cells.size(), 2)
	if cells.size() == 2:
		assert_true(_helps(s, 34, cells[0], cells[1]), "the hatchling comes down at least one row")


func test_IR299_4_the_scene_pointer_is_the_same_swap_and_the_hand_is_not_on_the_item() -> void:
	for level in LEVELS:
		var scene: Control = await open_live(level, SIZES[0])
		await frames(scene, 20)
		var s: LevelSession = scene.get("session") as LevelSession
		var found: Dictionary = HintFinder.find(s.board(), s.attempt.level)
		var p: Dictionary = pointer(scene)
		assert_true(bool(p.get("visible", false)), "level %d: the pointer shows" % level)
		var got: Array = []
		for c in p.get("cells", []):
			got.append(Vector2i(c))
		assert_true(_same_pair(got, found.get("cells", [])), "level %d: the pointer's cells %s are the finder's %s" % [level, got, found.get("cells")])


func test_IR299_5_idle_5_s_wiggles_the_same_swap() -> void:
	for level in LEVELS:
		var scene: Control = await open_quiet(level, SIZES[0])
		var grid: Node = scene.get("board_grid")
		if not grid.has_method("wiggle_tick") or not grid.has_method("wiggle_cells"):
			fail_test("missing API: GreyboxBoardView.wiggle_tick / wiggle_cells (IR-257, API_CONTRACT.md section 54.4)")
			return
		scene.call("_process", 0.0)
		await get_tree().process_frame
		(scene.get("idle") as IdleHint).touch()
		(scene.get("idle") as IdleHint).tick(4.9)
		scene.call("_process", 0.0)
		var t: float = 0.0
		while t < 1.0:
			scene.call("_process", STEP)
			grid.call("wiggle_tick", STEP)
			t += STEP
		var s: LevelSession = scene.get("session") as LevelSession
		var found: Dictionary = HintFinder.find(s.board(), s.attempt.level)
		var got: Array = []
		for c in grid.call("wiggle_cells"):
			got.append(Vector2i(c))
		assert_true(_same_pair(got, found.get("cells", [])), "level %d: the wiggle %s is the finder's swap %s" % [level, got, found.get("cells")])
