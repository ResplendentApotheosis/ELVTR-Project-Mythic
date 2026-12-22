# GUT tests for IR-161 (owner playtest round 6, 22 Dec 2026): a tutorial prompt never covers the board. Bubble, ribbon and portrait sit in a
# fixed band OUTSIDE the board (default OQ-248 A: between the board's bottom edge and the booster row; on levels 1 to 10 the booster row is empty,
# so the band runs to the bottom safe edge); the tail may poke into the board as a thin pointer (at most 0.25 cell, OQ-248 c A).
# Also covers IR-123 (140-character line fits), IR-124 (a prompt never blocks play; a touch on the bubble still dismisses it) and IR-150 (gap 4% to 5%).
# Real greybox scene (throwaway save), run at 390x844, 360x800, 540x960, 820x1180 and 768x1024.
# NEW API (tests/API_CONTRACT.md section 44), all rects in VIEW pixels (what the player sees, bubble scale included):
#   GreyboxScene.set_view_size(vp: Vector2) -> void      sizes the scene to the viewport, runs the layout and re-places a showing prompt
#   GreyboxScene.board_scale() -> float                  board cell size / UiLayout.CELL_SIZE (at most 1.0)
#   PromptBubble.box_rect() / ribbon_rect() / portrait_view_rect() / tail_rect() -> Rect2   (tail_rect size is zero when there is no tail)
#   PromptBubble.prompt_rect() -> Rect2                  union of box, ribbon and portrait picture rect (the tail is NOT in it)
#   PromptBubble.static band_rect(viewport: Vector2, board_rect: Rect2, booster_top: float) -> Rect2
#   PromptBubble.text_size() -> int, text_fits() -> bool
# Existing API read as it is: GreyboxScene.board_frame, board_grid, hud (top_strip_rect, bottom_strip_rect, booster_bar_top), prompt_bubble, prompt_hand,
# LevelSession.tutorial_prompt_showing / dismiss_tutorial_prompt / swap.
# Check: run res://tests/greybox/test_prompt_band_ir161.gd.
extends GutTest

const SCENE: String = "res://scenes/greybox/greybox.tscn"
# The five phone windows (390x844, 360x800, 540x960, 820x1180, 768x1024). The game scales the scene to a width of 1080
# (540x960 -> 1080x1920, 360x800 -> 1080x2400), so the tests use those scene sizes.
const SIZES: Array[Vector2] = [Vector2(1080, 1080.0 * 844.0 / 390.0), Vector2(1080, 2400), Vector2(1080, 1920), Vector2(1080, 1080.0 * 1180.0 / 820.0), Vector2(1080, 1440)]
const LONGEST: String = "Swap two neighbouring pieces to line up three of one kind, then watch the brambles break. Match next to the brambles to clear a path to the shrine!"

var _scratch: Array[String] = []
var _backup: Dictionary = {}


func before_all() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var f: String = "user://greybox_save.json" + suffix
		if FileAccess.file_exists(f):
			_backup[f] = FileAccess.get_file_as_bytes(f)


func after_all() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var f: String = "user://greybox_save.json" + suffix
		if _backup.has(f):
			var h: FileAccess = FileAccess.open(f, FileAccess.WRITE)
			h.store_buffer(_backup[f])
			h.close()


func after_each() -> void:
	for p in _scratch:
		for f in [p, p + ".tmp", p + ".bak"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_scratch = []


# ---------------------------------------------------------------- helpers

## Opens `level` at viewport `vp` with every story beat seen and `tutorial_seen` as given, so the level's first prompt shows after Play.
func _open(level: int, vp: Vector2, tutorial_seen: Array = []) -> Control:
	var scene: Control = (load(SCENE) as PackedScene).instantiate() as Control
	var path: String = "user://zf_ir161_%d_%d.json" % [Time.get_ticks_usec(), _scratch.size()]
	_scratch.append(path)
	scene.set("save_path", path)
	add_child_autofree(scene)
	var s: SaveService = SaveService.new(path, Callable(scene, "_now"))
	var beats: Array = []
	for i in range(1, 51):
		beats.append(i)
	s.debug_set({"next_level": level, "seen_beats": beats, "tutorial_seen": tutorial_seen, "coins": 1000, "lives": 5})
	scene.save = s
	scene.session = LevelSession.new(LevelLoader.level_path(level), s)
	if scene.has_method("set_view_size"):
		scene.call("set_view_size", vp)
	scene.call("show_home")
	((scene.get("home_view") as Node).find_child("PlayButton", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	if bool(scene.get("_choosing")):   # level 16 and later: the pre-level booster pop-up (IR-95) waits for Start
		scene.call("_on_pre_start")
		await get_tree().process_frame
	if scene.has_method("set_view_size"):
		scene.call("set_view_size", vp)
	await get_tree().process_frame
	await get_tree().process_frame
	return scene


func _has_api(scene: Control) -> bool:
	if not scene.has_method("set_view_size") or not scene.has_method("board_scale"):
		fail_test("missing API: GreyboxScene.set_view_size / board_scale (API_CONTRACT.md section 44)")
		return false
	var b: Object = scene.get("prompt_bubble")
	for fn in ["box_rect", "ribbon_rect", "portrait_view_rect", "tail_rect", "prompt_rect", "text_size", "text_fits"]:
		if b == null or not b.has_method(fn):
			fail_test("missing API: PromptBubble.%s (API_CONTRACT.md section 44)" % fn)
			return false
	return true


func _board(scene: Control) -> Rect2:
	return (scene.get("board_frame") as Control).get_global_rect()


func _cell_rect(scene: Control, cell: Vector2i) -> Rect2:
	var grid: Node2D = scene.get("board_grid") as Node2D
	var cs: float = float(grid.get("cell_size"))
	return Rect2(grid.to_global(Vector2(cell) * cs), Vector2(cs, cs))


func _area(r: Rect2) -> float:
	return maxf(r.size.x, 0.0) * maxf(r.size.y, 0.0)


## The checks of test cases 1 to 3 on whatever prompt shows now; `label` names the case.
func _check_clear(scene: Control, vp: Vector2, label: String, level: int) -> void:
	var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
	assert_true(bubble.visible, "%s: a prompt shows" % label)
	var board: Rect2 = _board(scene)
	for part in ["box_rect", "ribbon_rect", "portrait_view_rect"]:
		var r: Rect2 = bubble.call(part)
		assert_lte(_area(r.intersection(board)), 0.01, "%s: %s does not overlap the board %s (rect %s)" % [label, part, board, r])
	var prompt: Rect2 = bubble.call("prompt_rect")
	assert_lte(_area(prompt.intersection(board)), 0.01, "%s: the prompt rect does not overlap the board" % label)
	var tail: Rect2 = bubble.call("tail_rect")
	var union: Rect2 = prompt.merge(tail) if tail.size != Vector2.ZERO else prompt
	assert_true(Rect2(Vector2.ZERO, vp).encloses(union), "%s: the prompt (tail included) is inside the viewport %s, got %s" % [label, vp, union])
	var hud: GreyboxHud = scene.get("hud") as GreyboxHud
	assert_lte(_area(prompt.intersection(hud.top_strip_rect())), 0.01, "%s: the goal counter and top bar are not covered" % label)
	if level >= 11:
		assert_lte(_area(prompt.intersection(hud.bottom_strip_rect())), 0.01, "%s: the booster row is not covered" % label)
	# the tail is a thin pointer
	if tail.size != Vector2.ZERO:
		var cs: float = float((scene.get("board_grid") as Node2D).get("cell_size"))
		assert_lte(minf(tail.size.x, tail.size.y), 0.25 * cs + 0.01, "%s: the tail is at most 0.25 cell wide" % label)
	# the fixed band
	var booster_top: float = hud.booster_bar_top() if level >= 11 else vp.y
	var band: Rect2 = _band(vp, board, booster_top)
	assert_gte(band.position.y, board.end.y - 0.01, "%s: the band starts at or under the board's bottom edge" % label)
	assert_lte(band.end.y, booster_top + 0.01, "%s: the band ends at the booster row (or the bottom edge)" % label)
	assert_true(band.encloses(prompt), "%s: the prompt rect %s lies in the band %s" % [label, prompt, band])


# ---------------------------------------------------------------- test cases 1 to 3 (every prompt, all five sizes)

func test_IR161_level_1_start_prompt_is_outside_the_board_inside_the_viewport_at_all_five_sizes() -> void:
	for vp in SIZES:
		var scene: Control = await _open(1, vp)
		if not _has_api(scene):
			return
		assert_eq(String((scene.get("session") as LevelSession).tutorial_prompt_showing().get("id", "")), "1.start", "1.start shows")
		_check_clear(scene, vp, "1.start at %dx%d" % [int(vp.x), int(vp.y)], 1)


func test_IR161_level_1_first_move_prompt_is_outside_the_board_at_all_five_sizes() -> void:
	for vp in SIZES:
		var scene: Control = await _open(1, vp)
		if not _has_api(scene):
			return
		(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
		await get_tree().process_frame
		await get_tree().process_frame
		var id: String = String((scene.get("session") as LevelSession).tutorial_prompt_showing().get("id", ""))
		assert_eq(id, "1.first_move", "1.first_move shows after 1.start is dismissed")
		_check_clear(scene, vp, "1.first_move at %dx%d" % [int(vp.x), int(vp.y)], 1)


func test_IR161_level_3_level_12_and_level_26_prompts_are_outside_the_board_at_all_five_sizes() -> void:
	for level in [3, 12, 26]:
		for vp in SIZES:
			var scene: Control = await _open(level, vp)
			if not _has_api(scene):
				return
			assert_eq(String((scene.get("session") as LevelSession).tutorial_prompt_showing().get("id", "")), "%d.start" % level, "%d.start shows" % level)
			_check_clear(scene, vp, "%d.start at %dx%d" % [level, int(vp.x), int(vp.y)], level)


func test_IR161_the_band_is_the_same_for_every_prompt_of_a_size() -> void:
	var vp: Vector2 = Vector2(1080, 1920)   # window 540x960
	var scene: Control = await _open(1, vp)
	if not _has_api(scene):
		return
	var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
	var first: Rect2 = bubble.call("box_rect")
	(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
	await get_tree().process_frame
	await get_tree().process_frame
	var second: Rect2 = bubble.call("box_rect")
	assert_almost_eq(first.position.y, second.position.y, 0.5, "1.start and 1.first_move: the bubble does not jump")
	assert_almost_eq(first.size.y, second.size.y, 0.5)


# ---------------------------------------------------------------- hint hand and drag path (test case 3)

func test_IR161_the_hint_hand_and_its_drag_path_are_not_covered_on_level_1() -> void:
	for vp in SIZES:
		var scene: Control = await _open(1, vp)
		if not _has_api(scene):
			return
		var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
		var a: Rect2 = _cell_rect(scene, Vector2i(2, 5))
		var b: Rect2 = _cell_rect(scene, Vector2i(3, 5))
		var path: Rect2 = a.merge(b).grow(60.0)   # the hand is 120 px: the path of its centre, grown by half the hand
		var prompt: Rect2 = bubble.call("prompt_rect")
		var box: Rect2 = bubble.call("box_rect")
		assert_lte(_area(box.intersection(path)), 0.01, "%dx%d: the hand's drag path (the peach swap) is clear of the bubble" % [int(vp.x), int(vp.y)])
		assert_lte(_area(prompt.intersection(path)), 0.01, "%dx%d: ... and of the whole prompt rect" % [int(vp.x), int(vp.y)])
		var hand: Control = scene.get("prompt_hand") as Control
		if hand != null and hand.visible:
			assert_lte(_area(box.intersection(hand.get_global_rect())), 0.01, "the hand's own rect is clear of the bubble")


# ---------------------------------------------------------------- test case 4: short phone, the longest line

func test_IR161_the_longest_140_character_line_fits_at_360x800_with_the_board_or_text_reduced() -> void:
	var line: String = LONGEST.substr(0, 140)
	assert_eq(line.length(), 140, "the test line is 140 characters")
	var vp: Vector2 = Vector2(1080, 2400)   # window 360x800
	var scene: Control = await _open(1, vp)
	if not _has_api(scene):
		return
	var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
	bubble.show_line("Red Panda", line)
	scene.call("set_view_size", vp)
	await get_tree().process_frame
	await get_tree().process_frame
	_check_clear(scene, vp, "longest line at 360x800", 1)
	assert_true(bool(bubble.call("text_fits")), "all 140 characters fit inside the box")
	assert_lte(int(bubble.call("text_size")), PromptBubble.TEXT_SIZE, "the text size is at most the normal one")
	assert_lte(float(scene.call("board_scale")), 1.0, "the board is never larger than normal")
	var frame: Rect2 = _board(scene)
	assert_true(Rect2(Vector2.ZERO, vp).encloses(frame), "the whole board stays on screen")
	var grid: Node2D = scene.get("board_grid") as Node2D
	var cs: float = float(grid.get("cell_size"))
	var session: LevelSession = scene.get("session") as LevelSession
	for y in range(session.board().height):
		for x in range(session.board().width):
			var local: Vector2 = BoardInput.cell_center(Vector2i(x, y), cs)
			assert_eq(BoardInput.pixel_to_cell(local, cs, session.board().width, session.board().height), Vector2i(x, y), "cell (%d,%d) is tappable" % [x, y])
			assert_true(Rect2(Vector2.ZERO, vp).has_point(grid.to_global(local)), "cell (%d,%d) is on screen" % [x, y])


# ---------------------------------------------------------------- test case 5: gap and first-move touch

func test_IR161_the_portrait_feet_are_4_to_5_percent_of_viewport_height_above_the_bubble_in_the_scene() -> void:
	for vp in SIZES:
		var scene: Control = await _open(1, vp)
		if not _has_api(scene):
			return
		var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
		var tex: Texture2D = CharacterArt.texture(PromptBubble.portrait_key(bubble.speaker()))
		var img: Image = tex.get_image()
		var row: int = 0
		for y in range(img.get_height() - 1, -1, -1):
			var hit: bool = false
			for x in range(img.get_width()):
				if img.get_pixel(x, y).a > 0.1:
					hit = true
					break
			if hit:
				row = y
				break
		var pr: Rect2 = bubble.call("portrait_view_rect")
		var k: float = minf(pr.size.x / float(img.get_width()), pr.size.y / float(img.get_height()))
		var feet: float = pr.position.y + (pr.size.y - float(img.get_height()) * k) / 2.0 + float(row + 1) * k
		var gap: float = (bubble.call("box_rect") as Rect2).position.y - feet
		assert_gte(gap, 0.04 * vp.y - 0.05, "%dx%d: the gap %.1f is at least 4%% of %d" % [int(vp.x), int(vp.y), gap, int(vp.y)])
		assert_lte(gap, 0.05 * vp.y + 0.05, "%dx%d: the gap %.1f is at most 5%% of %d" % [int(vp.x), int(vp.y), gap, int(vp.y)])


func test_IR161_a_first_move_touch_on_a_cell_that_used_to_be_under_the_banner_starts_a_swap() -> void:
	for vp in SIZES:
		var scene: Control = await _open(1, vp)
		if not _has_api(scene):
			return
		var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
		for cell in [Vector2i(4, 0), Vector2i(4, 1), Vector2i(1, 0), Vector2i(7, 1)]:
			var point: Vector2 = _cell_rect(scene, cell).get_center()
			assert_false(bubble.visible and bubble.get_global_rect().has_point(point), "%dx%d: cell %s is not under the bubble (a touch there reaches the board)" % [int(vp.x), int(vp.y), cell])
			assert_false(bubble.visible and (bubble.call("prompt_rect") as Rect2).has_point(point), "cell %s is not under the prompt rect" % cell)
			var session: LevelSession = scene.get("session") as LevelSession
			var down: InputEventMouseButton = InputEventMouseButton.new()
			down.button_index = MOUSE_BUTTON_LEFT
			down.pressed = true
			down.position = point
			down.global_position = point
			scene.call("_unhandled_input", down)
			var up: InputEventMouseButton = InputEventMouseButton.new()
			up.button_index = MOUSE_BUTTON_LEFT
			up.pressed = false
			up.position = point
			up.global_position = point
			scene.call("_unhandled_input", up)
			var inp: BoardInput = scene.get("input") as BoardInput
			assert_eq(inp.selected, cell, "%dx%d: the touch on %s was accepted as a swap start" % [int(vp.x), int(vp.y), cell])
			inp.cancel()
			assert_eq(session.moves_left(), 30, "a single touch costs no move")


func test_IR161_a_touch_on_the_bubble_still_dismisses_it() -> void:
	var vp: Vector2 = Vector2(1080, 1920)   # window 540x960
	var scene: Control = await _open(1, vp)
	if not _has_api(scene):
		return
	var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
	var session: LevelSession = scene.get("session") as LevelSession
	assert_eq(String(session.tutorial_prompt_showing().get("id", "")), "1.start")
	bubble.touched.emit()
	await get_tree().process_frame
	assert_ne(String(session.tutorial_prompt_showing().get("id", "")), "1.start", "the bubble's own touch dismisses 1.start")


# ---------------------------------------------------------------- test case 6: presentation only

func _signature(events: Array) -> String:
	var out: String = ""
	for e in events:
		out += "%s|%s|%s|%s|%s|%s;" % [e.type, e.cell, e.cells, e.color, e.kind, e.data]
	return out


## The same seeded level 1 session, with the 1.start prompt showing or already seen; then the real peach swap.
func _run_swap(prompt_shown: bool) -> Dictionary:
	var path: String = "user://zf_ir161_ev_%d_%d.json" % [Time.get_ticks_usec(), _scratch.size()]
	_scratch.append(path)
	var s: SaveService = SaveService.new(path, Callable(self, "_clock"))
	var seen: Array = [] if prompt_shown else ["1.start", "1.first_move", "1.after_first_match"]
	s.debug_set({"next_level": 1, "seen_beats": [1], "tutorial_seen": seen, "coins": 1000, "lives": 5})
	var session: LevelSession = LevelSession.new(LevelLoader.level_path(1), s)
	session.start({"seed": 1234})
	var showing: bool = not session.show_tutorial_prompt().is_empty()
	var events: Array[BoardEvent] = session.swap(Vector2i(3, 5), Vector2i(2, 5))
	var board: BoardModel = session.board()
	var cells: String = ""
	for y in range(board.height):
		for x in range(board.width):
			cells += "%s/%s," % [board.content_id(x, y), board.overlay_id(x, y)]
	return {"events": _signature(events), "cells": cells, "moves": session.moves_left(), "showing": showing}


func _clock() -> int:
	return 1000000


func test_IR161_events_and_board_are_identical_with_and_without_the_prompt() -> void:
	var with_prompt: Dictionary = _run_swap(true)
	var without: Dictionary = _run_swap(false)
	assert_true(with_prompt.showing, "the first run shows the prompt")
	assert_false(without.showing, "the second run has no prompt")
	assert_ne(with_prompt.events, "", "the swap made events")
	assert_eq(with_prompt.events, without.events, "the same events")
	assert_eq(with_prompt.cells, without.cells, "the same board")
	assert_eq(with_prompt.moves, without.moves, "the same moves left")

# ---------------------------------------------------------------- the band itself (pure)

func test_IR161_band_rect_sits_under_the_board_and_above_the_booster_row() -> void:
	if not _static_has("band_rect"):
		fail_test("missing API: static PromptBubble.band_rect(viewport, board_rect, booster_top)")
		return
	for vp in SIZES:
		var board: Rect2 = Rect2(Vector2(vp.x * 0.05, vp.y * 0.2), Vector2(vp.x * 0.9, vp.x * 0.9))
		var booster_top: float = vp.y * 0.88
		var band: Rect2 = _band(vp, board, booster_top)
		assert_almost_eq(band.position.y, board.end.y, 0.5, "the band starts at the board's bottom edge")
		assert_almost_eq(band.end.y, booster_top, 0.5, "the band ends at the booster row")
		assert_true(Rect2(Vector2.ZERO, vp).encloses(band), "the band is inside the viewport")
		var empty_row: Rect2 = _band(vp, board, vp.y)
		assert_almost_eq(empty_row.end.y, vp.y, 0.5, "with an empty booster row the band runs to the bottom edge")


func _static_has(fn: String) -> bool:
	for m in (PromptBubble as Script).get_script_method_list():
		if String(m.name) == fn:
			return true
	return false


## PromptBubble.band_rect called by name, so a missing function fails the test instead of the whole script.
func _band(vp: Vector2, board: Rect2, booster_top: float) -> Rect2:
	if not _static_has("band_rect"):
		return Rect2()
	return (PromptBubble as Script).call("band_rect", vp, board, booster_top) as Rect2
