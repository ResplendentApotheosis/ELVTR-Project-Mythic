# Test helper for the UI fixes of the 27 Dec playtest (IR-280 to IR-284; API_CONTRACT.md section 54): opens the real greybox screen on a
# throwaway level file (one creature goal, a primed 3-match) and plays moves through the scene's own intent entry `_do`.
# Throwaway saves and level files only (user://zf_uifix_*), never user://greybox_save.json. Check: used by tests/greybox/test_ui_fixes_ir280_to_284*.gd.
extends RefCounted

const R9 := preload("res://tests/helpers/round9.gd")
const FIXTURE: String = "res://tests/level_loader/fixtures/level_fixture_012.json"
const SCENE: String = "res://scenes/greybox/greybox.tscn"
const FAR: Vector2i = Vector2i(7, 7)   # a creature the primed match never touches (the move does not win)
const NEAR: Vector2i = Vector2i(2, 3)  # a creature the primed match touches (the move wins)
const SWAP_FROM: Vector2i = Vector2i(3, 5)
const SWAP_TO: Vector2i = Vector2i(3, 4)


## Writes a level file with this id: one creature goal (OB07 at `creature`), `moves` moves. Returns the user:// path.
static func level_file(id: int, moves: int, creature: Vector2i) -> String:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	d["id"] = id
	d["moves"] = moves
	d["objects"] = [{"type": "OB07", "x": creature.x, "y": creature.y, "hp": 1}]
	d["goals"] = [{"obstacle": "OB07", "count": 1}]
	var path: String = "user://zf_uifix_level_%d_%d.json" % [id, Time.get_ticks_usec()]
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	return path


## Opens the greybox screen on a throwaway level `id` and starts it (every booster unlocked and past its tutorial, every story beat seen by default (StoryFlow.catch_up_beat would otherwise open the lowest unseen earlier beat at Play) (so play_next does not replay a won level's scene) unless
## `seen_beats` says so). Returns {"scene", "paths": Array[String] to delete with cleanup()}.
static func open(test: GutTest, id: int, moves: int, creature: Vector2i, extra: Dictionary = {}, seen_beats: Array = [1, 7, 15, 16, 17, 20, 25, 30, 35, 40, 45, 50]) -> Dictionary:
	var level_path: String = level_file(id, moves, creature)
	var scene: Control = (load(SCENE) as PackedScene).instantiate() as Control
	var save_path: String = "user://zf_uifix_%d.json" % Time.get_ticks_usec()
	scene.set("save_path", save_path)
	test.add_child_autofree(scene)
	var s: SaveService = SaveService.new(save_path, Callable(scene, "_now"))
	var all: Array = ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]
	var uses: Dictionary = {}
	for b in all:
		uses[b] = 2
	var data: Dictionary = {"next_level": id, "seen_beats": seen_beats, "tutorial_seen": [], "coins": 1000, "lives": 5,
		"hero_unlocked": all.duplicate(), "booster_uses": uses, "booster_tutorial_done": all.duplicate()}
	data.merge(extra, true)
	s.debug_set(data)
	scene.set("save", s)
	if scene.has_method("set_view_size"):
		scene.call("set_view_size", Vector2(1080, 1920))
	scene.call("show_home")
	scene.call("play_next", level_path)   # the scene's own seam: "a path = that file is used for the level"
	await test.get_tree().process_frame
	await test.get_tree().process_frame
	if bool(scene.get("_choosing")):
		scene.call("_on_pre_start")
		await test.get_tree().process_frame
	await test.get_tree().process_frame
	await test.get_tree().process_frame
	prime(scene)
	return {"scene": scene, "paths": [save_path, level_path]}


## Freezes the board (unique fillers, no auto shuffle) and primes the 3-match swap SWAP_FROM <-> SWAP_TO (R R R in row 4; touches NEAR, not FAR).
static func prime(scene: Control) -> void:
	var b: BoardModel = (scene.get("session") as LevelSession).board() if scene.get("session") != null else null
	if b == null:   # a replayed key scene is still open: the board is built after it closes
		return
	for y in range(b.height):
		for x in range(b.width):
			if b.is_playable(x, y) and b.get_content(x, y) == null:
				b.set_piece(x, y, "plain", "z%d_%d" % [x, y])
	b.auto_shuffle = false
	b.set_piece(2, 4, "plain", "R")
	b.set_piece(4, 4, "plain", "R")
	b.set_piece(3, 4, "plain", "Y")
	b.set_piece(3, 5, "plain", "R")


## Plays the primed swap through the scene's own intent entry.
static func swap(scene: Control) -> void:
	scene.call("_do", {"action": "swap", "from": SWAP_FROM, "to": SWAP_TO})


## Waits frames until the scene's queue is idle (or `max_seconds` pass). True when it settled.
static func settle(test: GutTest, scene: Control, max_seconds: float = 8.0) -> bool:
	var until: int = Time.get_ticks_msec() + int(max_seconds * 1000.0)
	var queue: AnimationQueue = scene.get("queue")
	while queue.is_playing() and Time.get_ticks_msec() < until:
		await test.get_tree().process_frame
	await test.get_tree().process_frame
	return not queue.is_playing()


static func skip_button(scene: Control) -> Button:
	return scene.get("skip_button") as Button


static func cleanup(paths: Array) -> void:
	for p in paths:
		R9.cleanup(String(p))


static func script_has_const(script_path: String, const_name: String) -> bool:
	var s: GDScript = load(script_path)
	return s != null and s.get_script_constant_map().has(const_name)
