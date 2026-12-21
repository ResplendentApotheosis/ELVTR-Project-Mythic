# GUT tests for the SaveService side of the debug-only reset (owner request 20 Dec 2026; IR-107 (a), CHANGED 21 Dec 2026: the visible
# "New game (reset)" button, its confirm tap and the first-launch sequence after it are IR-138, tested in test_new_game_reset_scene_ir138.gd
# and tests/game/test_new_game_reset_ir138.gd). The old F2-panel "Reset progress" button tests were removed: that button no longer has to exist.
#   SaveService.debug_reset() -> void     every saved value back to a brand-new save, written to disk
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


func test_IR138_debug_reset_empties_tutorial_seen_and_the_beats() -> void:
	var path: String = _path()
	var s: SaveService = _new_save(path)
	s.debug_set({"next_level": 20, "seen_beats": [1, 4, 15], "tutorial_seen": ["1.start", "2.start", "home.first_visit"]})
	assert_eq(s.tutorial_seen_ids().size(), 3)
	s.debug_reset()
	assert_eq(s.tutorial_seen_ids(), [], "IR-125: Reset -> tutorial_seen = []")
	assert_eq(s.seen_story_beats(), [], "IR-87: beats seen = []")
	assert_false(s.is_tutorial_seen("home.first_visit"))
