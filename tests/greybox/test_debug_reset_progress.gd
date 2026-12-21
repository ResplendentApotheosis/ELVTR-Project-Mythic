# GUT tests for the DEBUG-ONLY "Reset progress" tool (owner request, 20 Dec 2026). No IR is touched: it is a testing tool.
# Written BEFORE the code. API expected:
#   SaveService.debug_reset() -> void     every saved value back to a brand-new save, written to disk
#   greybox.gd: Button "DebugPanel/Box/ResetProgressButton" (text contains "Reset progress"); its handler resets
#   the scene's save, opens level_001.json and restarts the game (level 1 comic first). No-op when
#   session.debug_enabled is false.
# The scene's SAVE_PATH is a constant (user://greybox_save.json), so the scene tests back that file up in
# before_all and put it back in after_all, and swap scene.save for a throwaway save before pressing the button.
extends GutTest

const BA = preload("res://tests/helpers/booster_api.gd")
const SCENE: String = "res://scenes/greybox/greybox.tscn"
const REAL_SAVE: String = "user://greybox_save.json"
const NOW: int = 1700000000

var _scratch: Array[String] = []
var _backup: Dictionary = {}


func _now() -> int:
	return NOW


func _path() -> String:
	var p: String = "user://zf_reset_%d_%d.json" % [Time.get_ticks_usec(), _scratch.size()]
	_scratch.append(p)
	return p


func _new_save(path: String) -> SaveService:
	return SaveService.new(path, Callable(self, "_now"))


func before_all() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var f: String = REAL_SAVE + suffix
		if FileAccess.file_exists(f):
			_backup[f] = FileAccess.get_file_as_bytes(f)


func after_all() -> void:
	for suffix in ["", ".tmp", ".bak"]:
		var f: String = REAL_SAVE + suffix
		if _backup.has(f):
			var h: FileAccess = FileAccess.open(f, FileAccess.WRITE)
			h.store_buffer(_backup[f])
			h.close()
		elif FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func after_each() -> void:
	for p in _scratch:
		for f in [p, p + ".tmp", p + ".bak"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_scratch = []


## A save with progress in every field the reset must clear, and an attempt left open.
func _progressed(path: String) -> SaveService:
	var s: SaveService = _new_save(path)
	s.debug_set({"coins": 1234, "lives": 5, "hero_unlocked": ["hoof_tap"]})
	assert_true(bool(s.start_attempt(1).ok))
	s.end_attempt("win")
	assert_true(bool(s.start_attempt(2).ok))
	s.end_attempt("fail")
	s.debug_set({"next_level": 30, "coins": 1234, "lives": 2, "unlimited_until": NOW + 5000, "streak": 2, "chest_waiting": true,
		"fragments_rat": 3, "restored": ["rat"], "hero_unlocked": ["hoof_tap", "tail_slam"], "pre_unlocked": true,
		"pre_owned": {"rocket": 2, "crane": 1, "firecracker": 4}, "seen_beats": [1, 4, 15]})
	assert_true(bool(s.start_attempt(30).ok), "an attempt is left open")
	return s


# ---------------------------------------------------------------- SaveService.debug_reset

func test_debug_reset_makes_every_value_a_new_players() -> void:
	var path: String = _path()
	var s: SaveService = _progressed(path)
	s.debug_reset()
	var fresh_path: String = _path()
	var fresh: SaveService = _new_save(fresh_path)
	assert_eq(SaveFile.read(path), SaveFile.read(fresh_path), "saved data equals a brand-new save")
	assert_eq(s.next_level(), 1)
	assert_eq(s.coins(), MetaRules.START_COINS)
	assert_eq(s.lives(), MetaRules.MAX_LIVES)
	assert_false(s.unlimited_lives_active())
	assert_false(s.hero_unlocked("hoof_tap"))
	assert_false(s.pre_boosters_unlocked())
	for item in MetaRules.PRE_ITEMS:
		assert_eq(s.pre_owned(item), 0, item)
	assert_eq(s.streak(), 0)
	assert_false(s.chest_waiting())
	assert_eq(s.fragments("rat"), 0)
	assert_eq(s.restored(), [])
	assert_eq(s.seen_story_beats(), [])
	assert_eq(s.attempt_log(), fresh.attempt_log())
	assert_eq(s.attempt_log(), [])
	assert_eq(s.life_log(), [])


func test_debug_reset_is_written_to_disk() -> void:
	var path: String = _path()
	var s: SaveService = _progressed(path)
	s.debug_reset()
	var again: SaveService = _new_save(path)
	assert_eq(again.next_level(), 1)
	assert_eq(again.coins(), MetaRules.START_COINS)
	assert_eq(again.lives(), MetaRules.MAX_LIVES)
	assert_eq(again.seen_story_beats(), [])
	assert_eq(again.attempt_log(), [], "the open attempt was dropped, not logged as a quit")
	assert_eq(SaveFile.read(path), SaveFile.new_save())


func test_debug_reset_drops_the_open_attempt_and_the_start_works_again() -> void:
	var path: String = _path()
	var s: SaveService = _progressed(path)
	s.debug_reset()
	assert_true(s.can_start(1))
	var r: Dictionary = s.start_attempt(1)
	assert_true(bool(r.ok), "level 1 starts after the reset")
	assert_true(bool(r.first_try), "level 1 counts as a first try again")
	assert_eq(s.start_attempt(1).get("reason", ""), "attempt_open")
	s.cancel_attempt()
	assert_eq(s.next_level(), 1)


func test_debug_reset_on_a_fresh_save_changes_nothing() -> void:
	var path: String = _path()
	var s: SaveService = _new_save(path)
	s.debug_reset()
	assert_eq(SaveFile.read(path), SaveFile.new_save())


func test_debug_reset_only_writes_its_own_path() -> void:
	var other: String = _path()
	var o: SaveService = _new_save(other)
	o.debug_set({"coins": 999, "next_level": 7})
	var before: PackedByteArray = FileAccess.get_file_as_bytes(other)
	var mine: SaveService = _progressed(_path())
	mine.debug_reset()
	assert_eq(FileAccess.get_file_as_bytes(other), before, "another save file is untouched")


func test_debug_reset_makes_level_1_story_beat_due_and_level_1_the_highest_unlocked() -> void:
	var path: String = _path()
	var s: SaveService = _progressed(path)
	assert_false(s.should_play_story_beat(1), "seen before the reset")
	s.debug_reset()
	assert_true(s.should_play_story_beat(1))
	assert_eq(s.next_level(), 1)
	var session: LevelSession = LevelSession.new("res://levels/level_001.json", s)
	assert_eq(session.story_beat_due("before_board"), 0, "IR-127: the comic is not a Play pop-up any more")
	var home: Script = load("res://src/game/home_screen.gd")
	var plan: Dictionary = home.call("launch_plan", s) if home.has_method("launch_plan") else {}   # IR-127: the comic plays at launch
	assert_true(bool(plan.get("comic", false)), "the level 1 comic is due again at the next launch")
	assert_false(bool((home.call("launch_plan", s) as Dictionary).get("comic", true)) if home.has_method("launch_plan") else true, "and plays only once")


func test_debug_reset_clears_the_stored_uses_and_tutorial_marks_too() -> void:
	var path: String = _path()
	var s: SaveService = _new_save(path)
	var l: int = BA.lv(self, "hoof_tap")
	s.debug_set({"next_level": l, "coins": 500, "lives": 5})
	assert_true(bool(s.start_attempt(l).ok))
	assert_eq(BA.stored(self, s, "hoof_tap"), 3, "granted on unlock")
	assert_true(s.use_hero_booster("hoof_tap"))
	BA.mark_done(self, s, "hoof_tap")
	s.end_attempt("fail")
	s.debug_reset()
	assert_eq(BA.stored(self, s, "hoof_tap"), 0, "a new player has none")
	assert_false(BA.done(self, s, "hoof_tap"), "and no tutorial mark")
	assert_false(s.hero_unlocked("hoof_tap"))
	s.debug_set({"next_level": l})
	assert_true(bool(s.start_attempt(l).ok))
	assert_eq(BA.stored(self, s, "hoof_tap"), 3, "granted again like a new player")


# ---------------------------------------------------------------- the grey-box button

func _scene() -> Control:
	var packed: PackedScene = load(SCENE) as PackedScene
	var scene: Control = packed.instantiate() as Control
	add_child_autofree(scene)
	return scene


## Swaps the scene's save for a throwaway one holding progress, so the player's file is never written by a press.
func _with_throwaway_save(scene: Control) -> SaveService:
	var s: SaveService = _progressed(_path())
	s.cancel_attempt()
	scene.save = s
	scene.session = LevelSession.new("res://levels/level_030.json", s)
	return s


func test_button_exists_in_the_debug_panel_next_to_forget_story() -> void:
	var scene: Control = _scene()
	var btn: Node = scene.get_node_or_null("DebugPanel/Box/ResetProgressButton")
	assert_not_null(btn, "ResetProgressButton under DebugPanel/Box")
	if btn == null:
		return
	assert_true(btn is Button)
	assert_true((btn as Button).text.contains("Reset progress"), (btn as Button).text)
	var forget: Node = scene.get_node("DebugPanel/Box/ForgetStoryButton")
	assert_eq(btn.get_parent(), forget.get_parent(), "a sibling of ForgetStoryButton")
	assert_true(scene.get_node("DebugPanel").is_ancestor_of(btn), "inside the debug panel")


func test_button_is_hidden_with_the_panel_by_default_and_gated_by_debug() -> void:
	var scene: Control = _scene()
	var panel: Control = scene.get_node("DebugPanel")
	assert_false(panel.visible, "the panel starts hidden; F2 shows it only when session.debug_enabled")
	var btn: Node = scene.get_node_or_null("DebugPanel/Box/ResetProgressButton")
	assert_not_null(btn)
	if btn == null:
		return
	assert_false((btn as Button).is_visible_in_tree(), "not visible to a normal player")
	var keep: Array = scene.get_children().filter(func(n: Node) -> bool: return n.get_node_or_null("Box/ResetProgressButton") != null)
	assert_eq(keep, [panel], "the only home of the button is the debug panel")


func test_button_press_resets_the_save_and_restarts_at_level_1_with_the_comic() -> void:
	var scene: Control = _scene()
	var btn: Button = scene.get_node_or_null("DebugPanel/Box/ResetProgressButton") as Button
	assert_not_null(btn)
	if btn == null:
		return
	var s: SaveService = _with_throwaway_save(scene)
	assert_eq(s.next_level(), 30)
	btn.pressed.emit()
	assert_eq(s.next_level(), 1, "the save is a new player's")
	assert_eq(s.coins(), MetaRules.START_COINS)
	assert_eq(s.attempt_log(), [])
	assert_eq(scene.call("_level_number"), 1, "the game is on level 1")
	assert_true(String(scene.get("_level_path")).ends_with("level_001.json"), String(scene.get("_level_path")))
	assert_not_null(scene.get("_story"), "the level 1 comic is on screen")
	assert_true((scene.get("story_view") as Control).visible, "the story view shows it")
	assert_true(s.seen_story_beats().has(1), "the comic was just played, so level 1 is marked seen again")
	scene.call("_on_story_skip")
	assert_eq((scene.get("session") as LevelSession).level_id(), 1, "after the comic the level 1 attempt runs")
	assert_eq((scene.get("session") as LevelSession).state, LevelSession.PLAYING)


func test_button_press_leaves_other_files_alone() -> void:
	var scene: Control = _scene()
	var btn: Button = scene.get_node_or_null("DebugPanel/Box/ResetProgressButton") as Button
	assert_not_null(btn)
	if btn == null:
		return
	_with_throwaway_save(scene)
	var decoy: String = _path()
	var d: SaveService = _new_save(decoy)
	d.debug_set({"coins": 4242})
	var decoy_before: PackedByteArray = FileAccess.get_file_as_bytes(decoy)
	var real_before: PackedByteArray = FileAccess.get_file_as_bytes(REAL_SAVE)
	btn.pressed.emit()
	assert_eq(FileAccess.get_file_as_bytes(decoy), decoy_before, "another save is untouched")
	assert_eq(FileAccess.get_file_as_bytes(REAL_SAVE), real_before, "the reset wrote only to the scene's own save object")


func test_button_press_does_nothing_when_debug_is_off() -> void:
	var scene: Control = _scene()
	var btn: Button = scene.get_node_or_null("DebugPanel/Box/ResetProgressButton") as Button
	assert_not_null(btn)
	if btn == null:
		return
	var s: SaveService = _with_throwaway_save(scene)
	(scene.get("session") as LevelSession).debug_enabled = false
	btn.pressed.emit()
	assert_eq(s.next_level(), 30, "release build: the save is not reset")
	assert_eq(s.coins(), 1234)
