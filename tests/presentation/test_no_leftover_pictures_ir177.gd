# GUT tests for IR-177 (owner round 9 item 2, 23 Dec 2026: "from Level 17 and 19 a column of overlapping pieces stays drawn right of centre"): after a move ends, and after a level ends
# or restarts, the piece pictures in the view equal the occupied cells, with no extra or overlapping picture. PRESENTATION ONLY.
# NEW API (tests/API_CONTRACT.md section 48.2):
#   every piece picture node joins group "piece_pictures" (GreyboxBoardView._add_tile, waiting specials, edge Rockets); the audit counts that group, not the view's dictionary
#   GreyboxBoardView.view_piece_picture_count() -> int      group scan under the view, not counting nodes queued for deletion
#   GreyboxBoardView.audit_pictures() -> Dictionary         runs ViewAudit.run(self, level_id); the queue calls it after `finished` and after a watchdog fire (stage method, optional)
#   ViewAudit (src/presentation/view_audit.gd, RefCounted): static run(view, level_id := 0) -> {"extra": int, "missing": int}; frees extras, rebuilds missing ones, logs
#       "PICTURES repaired: level=<id> extra=<k> missing=<m>" and adds 1 to static repair_count only when it repaired something; static reset_counters()
#   GreyboxBoardView.clear() and setup() free EVERY child of the piece layer (also orphans the dictionary lost)
# Check: run res://tests/presentation/test_no_leftover_pictures_ir177.gd.
extends GutTest

const R9 := preload("res://tests/helpers/round9.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const VA: String = "res://src/presentation/view_audit.gd"


func _check_view(view: GreyboxBoardView, label: String) -> void:
	var pics: Array[Node2D] = R9.pictures(view)
	assert_eq(pics.size(), R9.occupied(view.board), "%s: %d piece pictures for %d occupied cells" % [label, pics.size(), R9.occupied(view.board)])
	if view.has_method("view_piece_picture_count"):
		assert_eq(view.call("view_piece_picture_count"), pics.size(), "%s: view_piece_picture_count agrees with the group scan" % label)
	else:
		fail_test("missing API: GreyboxBoardView.view_piece_picture_count (tests/API_CONTRACT.md section 48.2)")
	for i in range(pics.size()):
		for j in range(i + 1, pics.size()):
			if pics[i].position.distance_to(pics[j].position) <= 1.0:
				fail_test("%s: two pictures within 1 px at %s" % [label, pics[i].position])
				return
	var rect: Rect2 = Rect2(Vector2.ZERO, Vector2(view.board.width, view.board.height) * view.cell_size)
	for p in pics:
		assert_true(rect.has_point(p.position), "%s: a picture at %s lies outside the board" % [label, p.position])
		var cell: Vector2i = BoardInput.pixel_to_cell(p.position, view.cell_size, view.board.width, view.board.height)
		assert_true(view.board.is_playable(cell.x, cell.y) if cell != BoardInput.NO_CELL else false, "%s: a picture at %s is not on a playable cell" % [label, p.position])


func _new_view(level: int, seed_value: int = 3) -> Dictionary:
	var att: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(level), {"seed": seed_value})
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	view.setup(att.board)
	return {"att": att, "view": view}


func test_IR177_T5_level_18_has_one_picture_per_occupied_cell_and_none_in_the_notch() -> void:
	var s: Dictionary = _new_view(18)
	var view: GreyboxBoardView = s.view
	await get_tree().process_frame
	_check_view(view, "level 18")
	for y in range(0, 4):
		for x in range(5, 9):
			assert_false(BoardSnapshot.piece_grid(view.board).has(Vector2i(x, y)), "(%d,%d) is void and holds no piece" % [x, y])
	assert_eq(R9.pictures(view).size(), R9.occupied(view.board), "count equals the occupied cells")


func test_IR177_T3_leaving_a_level_empties_the_piece_layer_before_the_next_board() -> void:
	var s: Dictionary = _new_view(5)
	var view: GreyboxBoardView = s.view
	view.clear()
	await get_tree().process_frame
	assert_eq(view._pieces_layer.get_child_count(), 0, "the piece layer has 0 children between the screens")
	assert_eq(R9.pictures(view).size(), 0, "and no picture anywhere in the view")
	var next: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(6), {"seed": 3})
	view.setup(next.board)
	await get_tree().process_frame
	_check_view(view, "level 6 first still frame")
	assert_eq(view._pieces_layer.get_child_count(), R9.occupied(next.board), "the layer holds exactly level 6's board")


func test_IR177_clear_frees_an_orphan_the_dictionary_lost() -> void:
	var s: Dictionary = _new_view(5)
	var view: GreyboxBoardView = s.view
	var orphan: GreyboxPieceTile = GreyboxPieceTile.new()
	orphan.add_to_group("piece_pictures")
	orphan.position = Vector2(view.cell_size * 6.0, view.cell_size * 2.0)
	view._pieces_layer.add_child(orphan)
	view.clear()
	await get_tree().process_frame
	assert_eq(view._pieces_layer.get_child_count(), 0, "clear() frees every child of the piece layer, orphans too")
	view.setup((LevelLoader.load_file(LevelLoader.level_path(5), {"seed": 3}) as LevelAttempt).board)
	var orphan2: GreyboxPieceTile = GreyboxPieceTile.new()
	orphan2.add_to_group("piece_pictures")
	view._pieces_layer.add_child(orphan2)
	view.setup((LevelLoader.load_file(LevelLoader.level_path(5), {"seed": 3}) as LevelAttempt).board)
	await get_tree().process_frame
	_check_view(view, "setup() after an orphan")


func test_IR177_T4_three_retries_of_level_19_each_start_with_exactly_their_own_board() -> void:
	var s: Dictionary = _new_view(19)
	var view: GreyboxBoardView = s.view
	var counts: Array = []
	for i in range(3):
		var att: LevelAttempt = LevelLoader.load_file(LevelLoader.level_path(19), {"seed": 3})
		view.clear()
		view.setup(att.board)
		await get_tree().process_frame
		_check_view(view, "retry %d" % i)
		counts.append(R9.pictures(view).size())
	assert_eq(counts[0], counts[1], "the same count each time")
	assert_eq(counts[1], counts[2], "the same count each time")


func test_IR177_T2_an_extra_picture_is_found_logged_and_freed_when_the_move_ends() -> void:
	if not NA.has_fn(VA, "run"):
		fail_test("missing API: ViewAudit.run (tests/API_CONTRACT.md section 48.2)")
		return
	NA.script(VA).call("reset_counters")
	var s: Dictionary = R9.bot_scene(self, 19, 5, 8.0)
	var view: GreyboxBoardView = s.view
	var extra: GreyboxPieceTile = GreyboxPieceTile.new()
	extra.add_to_group("piece_pictures")
	extra.position = view._tiles[R9.tile_cells(view)[20]].position + Vector2(3, 0)   # right of centre, near another picture
	view._pieces_layer.add_child(extra)
	var log: R9.LineLog = R9.LineLog.new()
	OS.add_logger(log)
	var ok: bool = await R9.bot_move(self, s)
	await get_tree().process_frame
	OS.remove_logger(log)
	Engine.time_scale = 1.0
	assert_true(ok, "a move was played")
	var lines: Array[String] = log.with_prefix("PICTURES repaired")
	assert_eq(lines.size(), 1, "one repair line: %s" % [log.lines])
	if lines.size() == 1:
		assert_true(lines[0].contains("extra=1"), "extra=1: %s" % lines[0])
	assert_eq(int(NA.script(VA).get("repair_count")), 1, "repair_count 1")
	assert_false(is_instance_valid(extra) and not extra.is_queued_for_deletion(), "the extra picture is freed")
	_check_view(view, "after the audit")


func test_IR177_T1_long_bot_play_on_levels_15_to_20_keeps_one_picture_per_occupied_cell_and_never_repairs() -> void:
	if not NA.has_fn(VA, "run"):
		fail_test("missing API: ViewAudit.run (tests/API_CONTRACT.md section 48.2)")
		return
	NA.script(VA).call("reset_counters")
	var log: R9.LineLog = R9.LineLog.new()
	OS.add_logger(log)
	var total: int = 0
	for level in range(15, 21):
		for sd in [1, 2]:
			var s: Dictionary = R9.bot_scene(self, level, sd, 10.0)
			for i in range(12):
				if not await R9.bot_move(self, s):
					break
				total += 1
				await get_tree().process_frame
				_check_view(s.view, "level %d seed %d move %d" % [level, sd, i])
				if get_fail_count() > 3:
					break
			Engine.time_scale = 1.0
			(s.view as Node).queue_free()
			(s.q as Node).queue_free()
			await get_tree().process_frame
			if get_fail_count() > 3:
				break
	Engine.time_scale = 1.0
	OS.remove_logger(log)
	assert_gt(total, 40, "the run played enough moves (%d)" % total)
	assert_eq(int(NA.script(VA).get("repair_count")), 0, "a normal move never needs the audit")
	assert_eq(log.with_prefix("PICTURES").size(), 0, "no repair line")


func test_IR177_the_audit_function_counts_by_group_and_repairs_missing_pictures() -> void:
	if not NA.has_fn(VA, "run"):
		fail_test("missing API: ViewAudit.run (tests/API_CONTRACT.md section 48.2)")
		return
	NA.script(VA).call("reset_counters")
	var s: Dictionary = _new_view(5)
	var view: GreyboxBoardView = s.view
	var cell: Vector2i = Vector2i(2, 2)
	view._pieces_layer.remove_child(view._tiles[cell])   # a picture lost without the dictionary knowing (test seam)
	(view._tiles[cell] as Node).queue_free()
	await get_tree().process_frame
	var r: Dictionary = NA.script(VA).call("run", view, 5)
	assert_eq(int(r.get("missing", -1)), 1, "one missing picture found")
	assert_eq(int(r.get("extra", -1)), 0)
	await get_tree().process_frame
	_check_view(view, "after rebuilding the missing picture")
	var again: Dictionary = NA.script(VA).call("run", view, 5)
	assert_eq(int(again.get("extra", 9)) + int(again.get("missing", 9)), 0, "a clean view needs no repair")
	assert_eq(int(NA.script(VA).get("repair_count")), 1, "counted once")
