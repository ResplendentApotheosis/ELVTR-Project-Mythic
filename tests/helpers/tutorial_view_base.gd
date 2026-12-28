# Base class for the tutorial-presentation tests (IR-250 to IR-263, Section M): opens the real greybox scene at a viewport size with a
# throwaway save, measures the board rectangle, and walks a tutorial step frame by frame. Placeholder APIs are listed in tests/API_CONTRACT.md section 54.
# Check: run tests/greybox/test_tutorial_*.gd (they fail until godot-engineer builds section 54).
extends GutTest

const SCENE: String = "res://scenes/greybox/greybox.tscn"
# The five windows 540x960, 390x844, 360x800, 820x1180, 768x1024 as viewport sizes (base 1080x1920, canvas_items, aspect expand).
const SIZES: Array[Vector2] = [Vector2(1080, 1920), Vector2(1080, 1080.0 * 844.0 / 390.0), Vector2(1080, 2400), Vector2(1920.0 * 820.0 / 1180.0, 1920), Vector2(1920.0 * 768.0 / 1024.0, 1920)]
const SIZE_NAMES: Array[String] = ["540x960", "390x844", "360x800", "820x1180", "768x1024"]
const TUTORIAL_LEVELS: Array[int] = [1, 11, 23, 29, 36]
const BOOSTER_OF: Dictionary = {11: "hoof_tap", 23: "tail_slam", 29: "peach_toss", 36: "feather_fan"}
const ALL_BOOSTERS: Array[String] = ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]
const RECT_TOLERANCE: float = 0.01

var _scratch: Array[String] = []


func after_each() -> void:
	for p in _scratch:
		for f in [p, p + ".tmp", p + ".bak"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_scratch = []


## Opens `level` at viewport `vp`; `seen` = tutorial moments already seen ("1.start" ...); `extra` merges into the save.
func open_level(level: int, vp: Vector2, seen: Array = [], extra: Dictionary = {}) -> Control:
	var scene: Control = (load(SCENE) as PackedScene).instantiate() as Control
	var path: String = "user://zf_tut_%d_%d.json" % [Time.get_ticks_usec(), _scratch.size()]
	_scratch.append(path)
	scene.set("save_path", path)
	add_child_autofree(scene)
	var s: SaveService = SaveService.new(path, Callable(scene, "_now"))
	var beats: Array = []
	for i in range(1, 51):
		beats.append(i)
	var data: Dictionary = {"next_level": level, "seen_beats": beats, "tutorial_seen": seen, "coins": 1000, "lives": 5}
	data.merge(extra, true)
	s.debug_set(data)
	scene.save = s
	scene.session = LevelSession.new(LevelLoader.level_path(level), s)
	scene.call("set_view_size", vp)
	scene.call("show_home")
	((scene.get("home_view") as Node).find_child("PlayButton", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	if bool(scene.get("_choosing")):
		scene.call("_on_pre_start")
		await get_tree().process_frame
	scene.call("set_view_size", vp)
	await get_tree().process_frame
	await get_tree().process_frame
	return scene


## Every moment id of the file for `level` ("11.unlock", ...), so a "quiet" scene shows nothing.
func all_ids(level: int) -> Array:
	var out: Array = []
	for id in TutorialPrompts.valid_ids():
		if id.begins_with("%d." % level):
			out.append(id)
	return out


## Save fields: every booster before `level` is unlocked and past its tutorial; the level's own booster is unlocked, and done only if `own_done`.
func boosters_for(level: int, own_done: bool = false) -> Dictionary:
	var unlocked: Array = []
	var uses: Dictionary = {}
	var done: Array = []
	for b in ALL_BOOSTERS:
		var u: int = MetaRules.booster_unlock_level(b)
		if u <= level:
			unlocked.append(b)
			uses[b] = 2
			if u < level or own_done:
				done.append(b)
	return {"hero_unlocked": unlocked, "booster_uses": uses, "booster_tutorial_done": done}


## A scene with nothing to show (every prompt seen, booster tutorials done): the "normal frame" of IR-256.
func open_quiet(level: int, vp: Vector2) -> Control:
	return await open_level(level, vp, all_ids(level), boosters_for(level, true))


## A scene whose first prompt is due (nothing seen; earlier boosters done).
func open_live(level: int, vp: Vector2) -> Control:
	return await open_level(level, vp, [], boosters_for(level, false))


# ---------------------------------------------------------------- measuring

## The board's rectangle in view pixels: board_grid's global origin, size = grid dims * cell size (as drawn).
func board_rect(scene: Control) -> Rect2:
	var grid: Node2D = scene.get("board_grid") as Node2D
	var board: BoardModel = (scene.get("session") as LevelSession).board()
	var k: float = grid.get_global_transform().get_scale().x
	var cs: float = float(grid.get("cell_size")) * k
	return Rect2(grid.to_global(Vector2.ZERO), Vector2(float(board.width), float(board.height)) * cs)


func cell_px(scene: Control) -> float:
	var grid: Node2D = scene.get("board_grid") as Node2D
	return float(grid.get("cell_size")) * grid.get_global_transform().get_scale().x


func cell_rect(scene: Control, cell: Vector2i) -> Rect2:
	var cs: float = cell_px(scene)
	return Rect2(board_rect(scene).position + Vector2(cell) * cs, Vector2(cs, cs))


func cell_centre(scene: Control, cell: Vector2i) -> Vector2:
	return cell_rect(scene, cell).get_center()


func area(r: Rect2) -> float:
	return maxf(r.size.x, 0.0) * maxf(r.size.y, 0.0)


func same_rect(a: Rect2, b: Rect2) -> bool:
	return a.position.distance_to(b.position) <= RECT_TOLERANCE and a.size.distance_to(b.size) <= RECT_TOLERANCE


func showing_id(scene: Control) -> String:
	return String((scene.get("session") as LevelSession).tutorial_prompt_showing().get("id", ""))


func prompt_target(scene: Control) -> Dictionary:
	return (scene.get("session") as LevelSession).tutorial_prompt_showing().get("target", {}) as Dictionary


## The target's x in view pixels (IR-252: the mean x of the target cells; a booster button counts at its own x). NAN when the target has no place.
func target_x(scene: Control) -> float:
	var t: Dictionary = prompt_target(scene)
	var cells: Array = t.get("cells", [])
	if String(t.get("kind", "none")) == "button" or (String(t.get("kind", "")) == "button+cell" and cells.is_empty()):
		var r: Rect2 = (scene.get("hud") as GreyboxHud).booster_rect(String(t.get("button", "")))
		return r.get_center().x if r.size.x > 0.0 else NAN
	if cells.is_empty():
		return NAN
	var sum: float = 0.0
	for c in cells:
		sum += cell_centre(scene, c).x
	return sum / float(cells.size())


# ---------------------------------------------------------------- driving

## `n` frames; each also calls the scene's _process with a fixed step, so animation time moves even when headless frames are fast.
func frames(scene: Control, n: int, step: float = 1.0 / 60.0) -> void:
	for i in range(n):
		scene.call("_process", step)
		await get_tree().process_frame


## Runs frames until `cond` is true (max `limit` frames); returns whether it became true.
func until(scene: Control, cond: Callable, limit: int = 120) -> bool:
	for i in range(limit):
		if cond.call():
			return true
		scene.call("_process", 0.05)
		await get_tree().process_frame
	return cond.call()


## A real left click at a view point (press and release), through the scene's own input path.
func click(scene: Control, p: Vector2) -> void:
	for pressed in [true, false]:
		var e: InputEventMouseButton = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = p
		e.global_position = p
		scene.call("_unhandled_input", e)
	await get_tree().process_frame


func tap_cell(scene: Control, cell: Vector2i) -> void:
	await click(scene, cell_centre(scene, cell))


## Dismisses whatever banner shows (a touch on the banner) and runs a few frames.
func dismiss(scene: Control) -> void:
	(scene.get("session") as LevelSession).dismiss_tutorial_prompt()
	await frames(scene, 3)


## The visible PromptBubble nodes under `root` (any depth).
func visible_banners(root: Node) -> Array:
	var out: Array = []
	for n in root.find_children("*", "PromptBubble", true, false):
		if (n as CanvasItem).is_visible_in_tree():
			out.append(n)
	return out


func all_banner_nodes(root: Node) -> Array:
	return root.find_children("*", "PromptBubble", true, false)


func stage(scene: Control) -> int:
	if not scene.has_method("tutorial_stage"):
		fail_test("missing API: GreyboxScene.tutorial_stage() (API_CONTRACT.md section 54.1)")
		return -1
	return int(scene.call("tutorial_stage"))


func pointer(scene: Control) -> Dictionary:
	if not scene.has_method("pointer_info"):
		fail_test("missing API: GreyboxScene.pointer_info() (API_CONTRACT.md section 54.1)")
		return {"visible": false, "arrow_key": "", "arrow_rect": Rect2(), "hand_rect": Rect2(), "hand_key": "", "instance_id": 0, "loop_time": 0.0}
	return scene.call("pointer_info") as Dictionary
