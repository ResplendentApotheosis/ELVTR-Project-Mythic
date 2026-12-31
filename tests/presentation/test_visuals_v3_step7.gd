# GUT tests for the step-7 behaviours on final/visuals-v3 (IR-360): one position writer (a stale write is dropped), the shiver log writes only to user://shiver_log.txt (never the save file),
# and the resting centre snaps to whole pixels at 412 and 538 wide screens. Presentation only; no scene is played.
# Check: run this file with -gselect=test_visuals_v3_step7.
extends GutTest

const LOG_PATH: String = "user://shiver_log.txt"


func after_each() -> void:
	DebugSwitches.PIECE_PIXEL_SNAP = true
	DebugSwitches.LANDING_SETTLE_GUARD = true
	DebugSwitches.LOG_SHIVERS = false
	ShiverLog.silent = false
	ShiverLog.reset()


func _view() -> GreyboxBoardView:
	var v: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(v)
	return v


func test_IR360_6_a_stale_write_is_dropped_and_the_newest_claim_writes() -> void:
	var v: GreyboxBoardView = _view()
	var tile: Node2D = Node2D.new()
	add_child_autofree(tile)
	tile.position = Vector2(10, 10)
	tile.set_meta(&"move_gen", 5)
	v._write(tile, Vector2(99, 99), "_settle", 4)   # an older claim
	assert_eq(tile.position, Vector2(10, 10), "guard on: a write from an older claim writes nothing")
	v._write(tile, Vector2(20, 30), "_fall", 5)      # the newest claim
	assert_eq(tile.position, Vector2(20, 30), "the newest claim writes")
	v._write(tile, Vector2(1, 2), "_anon")           # gen 0 = no claim to check
	assert_eq(tile.position, Vector2(1, 2), "a write with no claim number always writes")
	DebugSwitches.LANDING_SETTLE_GUARD = false
	v._write(tile, Vector2(7, 7), "_settle", 4)
	assert_eq(tile.position, Vector2(7, 7), "guard off: the stale write goes through")


func test_IR360_7_claiming_a_position_numbers_the_claim_up_each_time() -> void:
	var v: GreyboxBoardView = _view()
	var tile: Node2D = Node2D.new()
	add_child_autofree(tile)
	var a: Tween = tile.create_tween()
	v._claim_position(tile, a)
	var first: int = int(tile.get_meta(&"move_gen", 0))
	var b: Tween = tile.create_tween()
	v._claim_position(tile, b)
	assert_eq(int(tile.get_meta(&"move_gen", 0)), first + 1, "each claim is one number newer")


func test_IR360_8_shiver_log_writes_only_to_its_own_file_never_the_save() -> void:
	assert_eq(ShiverLog.PATH, LOG_PATH, "the log path")
	assert_false(ShiverLog.PATH.begins_with("user://zf_"), "not a save-file name")
	if FileAccess.file_exists(LOG_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG_PATH))
	var saves_before: int = SaveFile.writes_done()
	DebugSwitches.LOG_SHIVERS = true
	ShiverLog.reset()
	var tile: Node2D = Node2D.new()
	add_child_autofree(tile)
	# 10 px down for a few frames, then 3 px back up for one frame, then down again: one shiver
	var ys: Array = [0.0, 10.0, 20.0, 30.0, 27.0, 37.0, 47.0]
	for i in range(ys.size()):
		tile.position = Vector2(0, float(ys[i]))
		ShiverLog.note_write(tile, "_test_writer")
		ShiverLog.sample([tile], 64.0, i)
	ShiverLog.close()
	assert_true(FileAccess.file_exists(LOG_PATH), "a shiver is written to user://shiver_log.txt")
	if FileAccess.file_exists(LOG_PATH):
		assert_true(FileAccess.get_file_as_string(LOG_PATH).contains("_test_writer"), "the line names the writer")
	assert_eq(SaveFile.writes_done(), saves_before, "the save file was not written")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG_PATH))


func test_IR360_9_shiver_log_writes_nothing_while_the_switch_is_off() -> void:
	if FileAccess.file_exists(LOG_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG_PATH))
	DebugSwitches.LOG_SHIVERS = false
	ShiverLog.reset()
	var tile: Node2D = Node2D.new()
	add_child_autofree(tile)
	for i in range(7):
		tile.position = Vector2(0, [0.0, 10.0, 20.0, 30.0, 27.0, 37.0, 47.0][i])
		ShiverLog.sample([tile], 64.0, i)
	assert_false(FileAccess.file_exists(LOG_PATH), "no log file while LOG_SHIVERS is off")


func test_IR360_10_center_is_rounded_to_whole_pixels_at_412_and_538() -> void:
	var v: GreyboxBoardView = _view()
	for width in [412, 538]:
		v.cell_size = float(width) / 8.0   # 51.5 and 67.25: neither is a whole number
		for cell in [Vector2i(0, 0), Vector2i(3, 5), Vector2i(7, 7)]:
			var raw: Vector2 = BoardInput.cell_center(cell, v.cell_size)
			DebugSwitches.PIECE_PIXEL_SNAP = true
			var c: Vector2 = v._center(cell)
			assert_eq(c, raw.round(), "%d wide, %s: snapped to the nearest whole pixel" % [width, cell])
			assert_eq(c.x, roundf(c.x), "%d wide, %s: x is whole" % [width, cell])
			assert_eq(c.y, roundf(c.y), "%d wide, %s: y is whole" % [width, cell])
			assert_lte(absf(c.x - raw.x), 0.5, "moved by at most half a pixel")
			DebugSwitches.PIECE_PIXEL_SNAP = false
			assert_eq(v._center(cell), raw, "%d wide, %s: switch off keeps the exact centre" % [width, cell])


func test_IR360_11_snapped_position_rounds_only_when_the_switch_is_on() -> void:
	DebugSwitches.PIECE_PIXEL_SNAP = true
	assert_eq(DebugSwitches.snapped_position(Vector2(25.75, 33.625)), Vector2(26, 34))
	DebugSwitches.PIECE_PIXEL_SNAP = false
	assert_eq(DebugSwitches.snapped_position(Vector2(25.75, 33.625)), Vector2(25.75, 33.625))
