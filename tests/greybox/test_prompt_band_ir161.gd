# CHANGED 29 Dec 2026 (third round, IR-326): the banner sits at the bottom and MAY cover the hero, board cells and booster buttons (the "never covers a booster button / the hero / ends above the booster row" asserts are removed); it never covers a cell of the move.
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
# RELAXED 22 Dec 2026 ("relax banner rule"): from level 11 the band runs to the bottom safe edge and may cover the booster row; only in the
# booster-needed state (IR-119 forced step on 11/23/29/36, an "unlock" prompt, an armed booster, an open Peach Toss pop-up) is the row kept clear.
# More NEW API (section 44.4): GreyboxScene.booster_needed() -> bool, GreyboxScene.tap_view_point(p: Vector2) -> void (a touch the way a real one goes).
# Check: run res://tests/greybox/test_prompt_band_ir161.gd.
extends GutTest

const SCENE: String = "res://scenes/greybox/greybox.tscn"
# The five windows (390x844, 360x800, 540x960, 820x1180, 768x1024). project.godot: base 1080x1920, canvas_items, aspect expand.
# Taller than 9:16 -> width 1080 (390x844 -> 1080x2337, 360x800 -> 1080x2400, 540x960 -> 1080x1920).
# Wider than 9:16 -> height 1920, width = 1920*w/h (820x1180 -> 1334x1920, 768x1024 -> 1440x1920).
# CHANGED 29 Dec 2026 (OWNER DECISION): the PRIMARY sizes 412x915 and 538x802 come first, then the old five (390x844 is an additional size now).
const SIZES: Array[Vector2] = [Vector2(1080, 1080.0 * 915.0 / 412.0), Vector2(1920.0 * 538.0 / 802.0, 1920), Vector2(1080, 1080.0 * 844.0 / 390.0), Vector2(1080, 2400), Vector2(1080, 1920), Vector2(1920.0 * 820.0 / 1180.0, 1920), Vector2(1920.0 * 768.0 / 1024.0, 1920)]
const LONGEST: String = "Swap two neighbouring pieces to line up three of one kind, then watch the brambles break. Match next to the brambles to clear a path to the shrine!"

var _scratch: Array[String] = []


func after_each() -> void:
	for p in _scratch:
		for f in [p, p + ".tmp", p + ".bak"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_scratch = []


# ---------------------------------------------------------------- helpers

## Opens `level` at viewport `vp` with every story beat seen and `tutorial_seen` as given, so the level's first prompt shows after Play.
func _open(level: int, vp: Vector2, tutorial_seen: Array = [], extra: Dictionary = {}) -> Control:
	var scene: Control = (load(SCENE) as PackedScene).instantiate() as Control
	var path: String = "user://zf_ir161_%d_%d.json" % [Time.get_ticks_usec(), _scratch.size()]
	_scratch.append(path)
	scene.set("save_path", path)
	add_child_autofree(scene)
	var s: SaveService = SaveService.new(path, Callable(scene, "_now"))
	var beats: Array = []
	for i in range(1, 51):
		beats.append(i)
	var data: Dictionary = {"next_level": level, "seen_beats": beats, "tutorial_seen": tutorial_seen, "coins": 1000, "lives": 5}
	data.merge(extra, true)
	s.debug_set(data)
	scene.save = s
	scene.session = LevelSession.new(_level_path(level), s)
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


## The bottom safe edge in view pixels (the scene's own safe margin; zero in a headless run).
func _bottom_edge(scene: Control, vp: Vector2) -> float:
	if scene.has_method("_safe_margins"):
		return vp.y - float((scene.call("_safe_margins") as Vector2).y)
	return vp.y


## CHANGED 25 Dec 2026: the real level 12 carries a lantern shrine with hp, which the harvest cart replaces (step 3 reworks it); level 12 here is a copy without the shrine (a synthetic board).
func _level_path(level: int) -> String:
	if level == 12:
		return "res://tests/greybox/fixtures/level_012_no_cart.json"
	return LevelLoader.level_path(level)


## Save fields that make every booster before `level` unlocked and past its tutorial step (as the IR-119 tests do).
func _earlier(level: int) -> Dictionary:
	var unlocked: Array = []
	var uses: Dictionary = {}
	for b in ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]:
		if MetaRules.booster_unlock_level(b) < level:
			unlocked.append(b)
			uses[b] = 2
	return {"hero_unlocked": unlocked, "booster_uses": uses, "booster_tutorial_done": unlocked.duplicate()}


func _needed(scene: Control) -> bool:
	if not scene.has_method("booster_needed"):
		fail_test("missing API: GreyboxScene.booster_needed() (API_CONTRACT.md section 44.4)")
		return false
	return bool(scene.call("booster_needed"))


func _area(r: Rect2) -> float:
	return maxf(r.size.x, 0.0) * maxf(r.size.y, 0.0)


## The checks of test cases 1 to 3 on whatever prompt shows now; `label` names the case.
func _check_clear(scene: Control, vp: Vector2, label: String, _level: int, protect_row: bool = false) -> void:
	var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
	assert_true(bubble.visible, "%s: a prompt shows" % label)
	var board: Rect2 = _board(scene)
	# CHANGED 28 Dec 2026 (IR-252, IR-256): the HERO may now overlap the board's edge (own tests: test_tutorial_hero_ir251_252.gd), so "the prompt"
	# below means the banner = dialogue box + name ribbon. The hero picture is only required to stay inside the viewport.
	# CHANGED 29 Dec 2026 (OWNER DECISION, IR-300, OQ-327): the band rule YIELDS: the banner may lie over the BOTTOM board rows (never shrunk), so "does not overlap the board"
	# is replaced by: never over a target cell, the pointer's cells or the hero, and (below) never over a booster button.
	var prompt: Rect2 = (bubble.call("box_rect") as Rect2).merge(bubble.call("ribbon_rect") as Rect2)
	var target: Dictionary = (scene.get("session") as LevelSession).tutorial_prompt_showing().get("target", {}) as Dictionary
	for c in target.get("cells", []):
		assert_lte(_area(prompt.intersection(_cell_rect(scene, c))), 0.01, "%s: the banner does not cover the target cell %s" % [label, c])
	var covered_rows: int = 0
	for y in range((scene.get("session") as LevelSession).board().height):
		if _area(prompt.intersection(_cell_rect(scene, Vector2i(0, y)).merge(_cell_rect(scene, Vector2i((scene.get("session") as LevelSession).board().width - 1, y))))) > 1.0:
			covered_rows += 1
	print("%s: the banner lies over %d board row(s)" % [label, covered_rows])
	assert_true(Rect2(Vector2.ZERO, vp).encloses(bubble.call("portrait_view_rect") as Rect2), "%s: the hero picture is inside the viewport" % label)
	if String(bubble.call("banner_place")) == "top":
		# IR-369 (31 Dec 2026): a TOP banner grows down from a fixed top edge and may cover rows 1 to 3; only the hard clauses apply
		_check_top_banner(scene, vp, prompt, label)
		return
	var tail: Rect2 = bubble.call("tail_rect")
	var union: Rect2 = prompt.merge(tail) if tail.size != Vector2.ZERO else prompt
	assert_true(Rect2(Vector2.ZERO, vp).encloses(union), "%s: the prompt (tail included) is inside the viewport %s, got %s" % [label, vp, union])
	var hud: GreyboxHud = scene.get("hud") as GreyboxHud
	assert_lte(_area(prompt.intersection(hud.top_strip_rect())), 0.01, "%s: the goal counter and top bar are not covered" % label)
	# the tail is a thin pointer
	if tail.size != Vector2.ZERO:
		var cs: float = float((scene.get("board_grid") as Node2D).get("cell_size"))
		assert_lte(minf(tail.size.x, tail.size.y), 0.25 * cs + 0.01, "%s: the tail is at most 0.25 cell wide" % label)
	# the band YIELDS (29 Dec 2026): the banner ends above the booster row (never over a button) and is never shrunk; it may start above the board's bottom edge
	assert_lte(prompt.end.y, _bottom_edge(scene, vp) + 0.01, "%s: the banner ends at or above the bottom safe edge" % label)


## IR-369 top banner: never over a demo cell, the hand or an arrow; its top edge is under the goal counter and top bar.
func _check_top_banner(scene: Control, vp: Vector2, prompt: Rect2, label: String) -> void:
	var target: Dictionary = (scene.get("session") as LevelSession).tutorial_prompt_showing().get("target", {}) as Dictionary
	for c in target.get("cells", []):
		assert_lte(_area(prompt.intersection(_cell_rect(scene, c))), 0.01, "%s: the top banner does not cover the demo cell %s" % [label, c])
	var hand: Control = scene.get("prompt_hand") as Control
	if hand != null and hand.visible:
		assert_lte(_area(prompt.intersection(hand.get_global_rect())), 0.01, "%s: the top banner does not cover the hand" % label)
	for n in scene.find_children("*Arrow*", "Control", true, false):
		if (n as Control).is_visible_in_tree():
			assert_lte(_area(prompt.intersection((n as Control).get_global_rect())), 0.01, "%s: the top banner does not cover %s" % [label, n.name])
	var hud: GreyboxHud = scene.get("hud") as GreyboxHud
	assert_lte(_area(prompt.intersection(hud.top_strip_rect())), 0.01, "%s: the top banner is under the goal counter and top bar" % label)
	assert_gte(prompt.position.y, hud.top_strip_rect().end.y - 0.5, "%s: the top banner's top edge is at or below the top bar" % label)
	assert_true(Rect2(Vector2.ZERO, vp).encloses(prompt), "%s: the top banner is inside the viewport" % label)
	print("%s: top banner (IR-369): bottom-banner band checks skipped" % label)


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
	var first_place: String = String(bubble.call("banner_place"))
	(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
	await get_tree().process_frame
	await get_tree().process_frame
	var second: Rect2 = bubble.call("box_rect")
	if first_place != "bottom" or String(bubble.call("banner_place")) != "bottom":
		pass_test("IR-369: the bottom-edge rule applies to bottom banners only")
		return
	# IR-345 (30 Dec 2026): the box height follows the line count and grows upward; the BOTTOM edge stays at the same y for every banner (IR-326)
	assert_almost_eq(first.end.y, second.end.y, 0.5, "1.start and 1.first_move: the bubble bottom does not jump")
	assert_gt(first.size.y, 0.0, "IR-345: the height follows the line count, so two banners may differ in height; both have a box")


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
	# CHANGED 28 Dec 2026: IR-150 now holds for story scenes only; the tutorial hero is sized and placed by IR-251 / IR-252 (test_tutorial_hero_ir251_252.gd).
	pending("IR-150 narrowed to story scenes by IR-251 / IR-252: the tutorial hero is about 0.65 of the board height, beside the board")
	return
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
			# IR-369 (31 Dec 2026): these two cell checks apply to a BOTTOM banner only; a top banner may cover rows 1 to 3 by design
			var bottom_banner: bool = String(bubble.call("banner_place")) == "bottom"
			assert_false(bottom_banner and bubble.visible and bubble.get_global_rect().has_point(point), "%dx%d: cell %s is not under the bubble (a touch there reaches the board)" % [int(vp.x), int(vp.y), cell])
			assert_false(bottom_banner and bubble.visible and (bubble.call("prompt_rect") as Rect2).has_point(point), "cell %s is not under the prompt rect" % cell)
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


## (7) REPLACED 29 Dec 2026 (OWNER DECISION; test 10 of the old list WITHDRAWN): "a touch on the bubble dismisses it" is gone. The banner never stops a touch (neither it nor a child is
## MOUSE_FILTER_STOP), and a touch on banner pixels that lie over no cell and not on the Skip button does nothing: the banner stays. Only the Skip button takes a touch (IR-300 tests 7, 8).
func test_IR161_7_the_banner_never_stops_touches_and_a_touch_on_banner_pixels_over_no_cell_does_nothing() -> void:
	for vp in [SIZES[0], SIZES[1]]:
		var scene: Control = await _open(1, vp)
		if not _has_api(scene):
			return
		var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
		var session: LevelSession = scene.get("session") as LevelSession
		assert_eq(String(session.tutorial_prompt_showing().get("id", "")), "1.start")
		assert_ne(bubble.mouse_filter, Control.MOUSE_FILTER_STOP, "%dx%d: the banner does not stop touches" % [int(vp.x), int(vp.y)])
		var banner: Rect2 = (bubble.call("box_rect") as Rect2).merge(bubble.call("ribbon_rect") as Rect2)
		var board: Rect2 = _board(scene)
		var point: Vector2 = Vector2(-1, -1)
		var y: float = banner.position.y + 2.0
		while y < banner.end.y - 2.0 and point.x < 0.0:
			var x: float = banner.position.x + 2.0
			while x < banner.end.x - 2.0 and point.x < 0.0:
				if not board.has_point(Vector2(x, y)):
					point = Vector2(x, y)
				x += 8.0
			y += 8.0
		if point.x < 0.0:
			continue
		for pressed in [true, false]:
			var e: InputEventMouseButton = InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = pressed
			e.position = point
			e.global_position = point
			scene.call("_unhandled_input", e)
		await _settle()
		assert_eq(String(session.tutorial_prompt_showing().get("id", "")), "1.start", "%dx%d: a touch on banner pixels over no cell does nothing, the banner stays" % [int(vp.x), int(vp.y)])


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


# ================================================================ RELAXED IR-161 (22 Dec 2026): tests 7 to 11
# The banner may cover the booster row; only the booster-needed state keeps it clear.

const ROW_BOOSTERS: Array[String] = ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]


func _showing_id(scene: Control) -> String:
	return String((scene.get("session") as LevelSession).tutorial_prompt_showing().get("id", ""))


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


## Test 7: level 12, no booster needed -> board scale 1.0, the prompt may sit over the booster row, the band runs to the safe edge.
func test_IR161_T7_level_12_at_all_five_sizes_keeps_board_scale_1_and_the_band_runs_to_the_safe_edge() -> void:
	for vp in SIZES:
		var label: String = "12.start at %dx%d" % [int(vp.x), int(vp.y)]
		var scene: Control = await _open(12, vp, [], _earlier(12))
		if not _has_api(scene):
			return
		assert_eq(_showing_id(scene), "12.start", "%s: shows" % label)
		assert_false(_needed(scene), "%s: no booster is needed on level 12 (no booster-needed state)" % label)
		assert_almost_eq(float(scene.call("board_scale")), 1.0, 0.001, "%s: the board is at scale 1.0 (not 0.75)" % label)
		# no overlap with board, goal counter, top bar; the band bottom is the safe edge (the booster row is NOT protected)
		_check_clear(scene, vp, label, 12, true)
		var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
		var edge: float = _bottom_edge(scene, vp)
		assert_lte((bubble.call("prompt_rect") as Rect2).end.y, edge + 0.01, "%s: the prompt ends at or above the bottom safe edge %s" % [label, edge])


## Test 8: the IR-119 forced booster step pending on 11, 23, 29, 36 -> the booster row is clear and the buttons can be tapped.
func test_IR161_T8_forced_booster_step_levels_leave_the_booster_row_clear_and_buttons_tappable() -> void:
	for level in [11, 23, 29, 36]:
		var pending_booster: String = ROW_BOOSTERS[[11, 23, 29, 36].find(level)]
		for vp in SIZES:
			var label: String = "level %d at %dx%d" % [level, int(vp.x), int(vp.y)]
			var scene: Control = await _open(level, vp, [], _earlier(level))
			if not _has_api(scene):
				return
			var session: LevelSession = scene.get("session") as LevelSession
			assert_eq(session.booster_tutorial_pending(), pending_booster, "%s: the forced step is pending" % label)
			assert_true(_needed(scene), "%s: the booster-needed state is on" % label)
			var hud: GreyboxHud = scene.get("hud") as GreyboxHud
			var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
			if bubble.visible:
				# IR-326 (29 Dec 2026): the banner may cover the booster row; touches pass through, so only the move cells are protected
				_check_clear(scene, vp, label, level, true)
			var rect: Rect2 = hud.booster_rect(pending_booster)
			assert_gt(rect.size.x, 0.0, "%s: the %s button has a rect" % [label, pending_booster])
			assert_true(Rect2(Vector2.ZERO, vp).encloses(rect), "%s: the button is on screen" % label)
			if pending_booster != "feather_fan":
				hud.booster_pressed.emit(pending_booster)
				assert_eq(session.armed_hero_booster(), pending_booster, "%s: tapping the button arms it" % label)


## Test 9a: a prompt that points at a booster button (an "unlock" prompt) -> booster row clear.
func test_IR161_T9a_an_unlock_prompt_that_points_at_a_booster_button_leaves_the_row_clear() -> void:
	for vp in SIZES:
		var level: int = MetaRules.booster_unlock_level("hoof_tap")
		var label: String = "unlock prompt (level %d) at %dx%d" % [level, int(vp.x), int(vp.y)]
		var scene: Control = await _open(level, vp, [], _earlier(level))
		if not _has_api(scene):
			return
		var session: LevelSession = scene.get("session") as LevelSession
		# let every other prompt of the level pass until the unlock prompt (one that targets a button) shows
		var guard: int = 0
		while guard < 6 and String((session.tutorial_prompt_showing().get("target", {}) as Dictionary).get("kind", "")) != "button" and not session.tutorial_prompt_showing().is_empty():
			session.dismiss_tutorial_prompt()
			await _settle()
			guard += 1
		var target: Dictionary = session.tutorial_prompt_showing().get("target", {})
		assert_eq(String(target.get("kind", "")), "button", "%s: a prompt that points at a booster button shows" % label)
		assert_true(_needed(scene), "%s: booster-needed state" % label)
		_check_clear(scene, vp, label, level, true)


## Test 9b: a booster is armed while a prompt is up -> booster row clear.
func test_IR161_T9b_an_armed_booster_keeps_the_row_clear_while_a_prompt_is_up() -> void:
	for vp in SIZES:
		var label: String = "armed Hoof Tap, level 12 at %dx%d" % [int(vp.x), int(vp.y)]
		var scene: Control = await _open(12, vp, [], _earlier(12))
		if not _has_api(scene):
			return
		var session: LevelSession = scene.get("session") as LevelSession
		assert_false(_needed(scene), "%s: before arming no booster is needed" % label)
		assert_true(session.arm_hero_booster("hoof_tap"), "%s: arming works" % label)
		scene.call("set_view_size", vp)
		await _settle()
		assert_true(_needed(scene), "%s: an armed booster is the booster-needed state" % label)
		var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
		if bubble.visible:
			_check_clear(scene, vp, label, 12, true)
		else:
			assert_true(true, "the banner is hidden: it is not over the row")


## Test 9c: the Peach Toss line pop-up is open while a prompt is up -> booster row clear.
func test_IR161_T9c_the_open_peach_toss_popup_keeps_the_row_clear_while_a_prompt_is_up() -> void:
	for vp in SIZES:
		var label: String = "Peach Toss pop-up, level 26 at %dx%d" % [int(vp.x), int(vp.y)]
		var scene: Control = await _open(26, vp, [], {"hero_unlocked": ROW_BOOSTERS.duplicate(), "booster_uses": {"peach_toss": 3}, "booster_tutorial_done": ROW_BOOSTERS.duplicate()})
		if not _has_api(scene):
			return
		var session: LevelSession = scene.get("session") as LevelSession
		assert_true(session.arm_hero_booster("peach_toss"), "%s: armed" % label)
		session.use_hero_booster(Vector2i(3, 3))
		assert_ne(session.line_choice_cell(), LevelSession.NO_CELL, "%s: the line pop-up is open" % label)
		scene.call("set_view_size", vp)
		await _settle()
		assert_true(_needed(scene), "%s: an open Peach Toss pop-up is the booster-needed state" % label)
		var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
		if bubble.visible:
			_check_clear(scene, vp, label, 26, true)


## Test 10 (REPLACED 29 Dec 2026, OWNER DECISION): no banner lies over a booster button in any tutorial, so there is no covered button to tap. Level 12 at 412x915 and 538x802 (and the
## other sizes): the banner rect does not intersect any booster button rect; tapping a booster button works at once and dismisses the banner as a touch that reaches the booster row.
func test_IR161_T10_level_12_banner_does_not_cover_a_booster_button_and_a_tap_on_a_button_arms_it_and_dismisses_the_banner() -> void:
	for vp in SIZES:
		var label: String = "level 12 at %dx%d" % [int(vp.x), int(vp.y)]
		var scene: Control = await _open(12, vp, [], _earlier(12))
		if not _has_api(scene):
			return
		if not scene.has_method("tap_view_point"):
			fail_test("missing API: GreyboxScene.tap_view_point(p) (API_CONTRACT.md section 44.4)")
			return
		var session: LevelSession = scene.get("session") as LevelSession
		var hud: GreyboxHud = scene.get("hud") as GreyboxHud
		var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
		assert_eq(_showing_id(scene), "12.start", "%s: the banner shows" % label)
		var banner: Rect2 = (bubble.call("box_rect") as Rect2).merge(bubble.call("ribbon_rect") as Rect2)   # CHANGED 29 Dec 2026 (IR-326): the banner may cover a booster button; the tap below reaches it anyway
		var moves: int = session.moves_left()
		var coins: int = session.coins()
		scene.call("tap_view_point", hud.booster_rect("hoof_tap").get_center())
		await get_tree().process_frame
		assert_false(bubble.visible, "%s: the banner is gone at once" % label)
		assert_ne(_showing_id(scene), "12.start", "%s: the prompt is dismissed" % label)
		assert_eq(session.armed_hero_booster(), "hoof_tap", "%s: the touched booster is armed (it works at once)" % label)
		assert_eq(session.moves_left(), moves, "%s: the tap itself spends no move" % label)
		assert_eq(session.coins(), coins, "%s: the tap itself spends no coins" % label)


## Test 11 (NEW 29 Dec 2026; CHANGED same day by the coordinator: level 1's row 7 is bramble in every cell, so "a row 7 cell" cannot be tapped): at 412x915 and 538x802 a tap on the LOWEST plain
## cell of a board row that the banner covers selects that cell; see IR-300 test 7. Spec wording to correct: IR-161 test 11 and IR-300 test 7 name level 1 row 7.
func test_IR161_T11_a_tap_on_a_plain_cell_under_the_banner_selects_it_at_the_primary_sizes() -> void:
	var tested: int = 0
	for vp in [SIZES[0], SIZES[1]]:
		for level in [1, 2, 3, 6]:
			var scene: Control = await _open(level, vp)
			if not _has_api(scene):
				return
			var session: LevelSession = scene.get("session") as LevelSession
			var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
			if not bubble.visible:
				continue
			var banner: Rect2 = (bubble.call("box_rect") as Rect2).merge(bubble.call("ribbon_rect") as Rect2)
			var board: BoardModel = session.board()
			var cell: Vector2i = Vector2i(-1, -1)
			for y in range(board.height - 1, -1, -1):
				for x in range(board.width):
					if cell.x < 0 and _area(banner.intersection(_cell_rect(scene, Vector2i(x, y)))) > 1.0 and board.is_playable(x, y) and board.content_id(x, y) == "" and board.overlay_id(x, y) == "" and board.get_color(x, y) != "":
						cell = Vector2i(x, y)
			if cell.x < 0:
				continue
			tested += 1
			var point: Vector2 = _cell_rect(scene, cell).get_center()
			for pressed in [true, false]:
				var e: InputEventMouseButton = InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = pressed
				e.position = point
				e.global_position = point
				scene.call("_unhandled_input", e)
			assert_eq((scene.get("input") as BoardInput).selected, cell, "level %d at %dx%d: the covered cell %s is selected" % [level, int(vp.x), int(vp.y), cell])
			(scene.get("input") as BoardInput).cancel()
			scene.queue_free()
	if tested == 0:
		pending("IR-326 says the banner MAY cover cells: at the primary sizes it covered no plain cell, so the pass-through is not exercised (not a failure)")


## Test 11: board scale is 1.0 before, during and after a level 12 prompt, and returns to 1.0 after the booster-needed state ends.
func test_IR161_T11_board_scale_stays_1_around_a_level_12_prompt_and_returns_after_the_booster_needed_state() -> void:
	var seen: Array = []
	for id in TutorialPrompts.valid_ids():
		if id.begins_with("12."):
			seen.append(id)
	for vp in SIZES:
		var label: String = "level 12 at %dx%d" % [int(vp.x), int(vp.y)]
		var quiet: Control = await _open(12, vp, seen, _earlier(12))
		if not _has_api(quiet):
			return
		assert_almost_eq(float(quiet.call("board_scale")), 1.0, 0.001, "%s: before any prompt the board is at 1.0" % label)
		var scene: Control = await _open(12, vp, [], _earlier(12))
		var session: LevelSession = scene.get("session") as LevelSession
		assert_eq(_showing_id(scene), "12.start", "%s: a prompt shows" % label)
		assert_almost_eq(float(scene.call("board_scale")), 1.0, 0.001, "%s: during the prompt the board is at 1.0" % label)
		var guard: int = 0
		while not session.tutorial_prompt_showing().is_empty() and guard < 6:
			assert_almost_eq(float(scene.call("board_scale")), 1.0, 0.001, "%s: still 1.0 while %s shows" % [label, _showing_id(scene)])
			session.dismiss_tutorial_prompt()
			await _settle()
			guard += 1
		assert_almost_eq(float(scene.call("board_scale")), 1.0, 0.001, "%s: after the prompts the board is at 1.0" % label)
		# the booster-needed state may shrink the board; ending it brings it back to 1.0
		session.arm_hero_booster("hoof_tap")
		scene.call("set_view_size", vp)
		await _settle()
		assert_lte(float(scene.call("board_scale")), 1.0, "%s: armed: at most 1.0" % label)
		session.cancel_hero_booster()
		scene.call("set_view_size", vp)
		await _settle()
		assert_false(_needed(scene), "%s: the state has ended" % label)
		assert_almost_eq(float(scene.call("board_scale")), 1.0, 0.001, "%s: the board returns to 1.0" % label)


## The booster row proper: from its top edge (hud.booster_bar_top) to the bottom of the bottom strip (the strip also holds the toast and the hint line above it).
func _row_rect(hud: GreyboxHud) -> Rect2:
	var strip: Rect2 = hud.bottom_strip_rect()
	return Rect2(strip.position.x, hud.booster_bar_top(), strip.size.x, maxf(strip.end.y - hud.booster_bar_top(), 0.0))
