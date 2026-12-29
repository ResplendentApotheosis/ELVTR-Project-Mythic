# GUT tests for IR-87 / IR-98 (21 Dec 2026): level 16's scene (the sleeping pangolin) plays after the win finale, before the
# result screen; a failed attempt neither plays nor marks it. Same fixtures as test_level_session_story_level4_ir87.gd.
# Check: run the GUT suite; this file is tests/greybox/test_level_session_story_level16_ir87.gd.
extends GutTest

const FIXTURE: String = "res://tests/level_loader/fixtures/level_fixture_012.json"
const BB = preload("res://tests/helpers/board_builder.gd")

class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _clock: FakeClock
var _file: String = ""
var _scratch: Array[String] = []
var _save: SaveService


func before_each() -> void:
	_clock = FakeClock.new()
	_file = "user://zf_beat16_save_%d.json" % Time.get_ticks_usec()
	_scratch = []
	_save = SaveService.new(_file, Callable(_clock, "read"))


func after_each() -> void:
	var files: Array[String] = [_file, _file + ".tmp", _file + ".bak"]
	files.append_array(_scratch)
	for f in files:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


## A level 16 file where one creature at (4,4) freed by a Hoof Tap is the win.
func _level() -> String:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	d["id"] = 16
	d["moves"] = 10
	d["objects"] = [{"type": "OB07", "x": 4, "y": 4, "hp": 1}]
	d["goals"] = [{"obstacle": "OB07", "count": 1}]
	var path: String = "user://zf_beat16_level_%d.json" % Time.get_ticks_usec()
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	_scratch.append(path)
	return path


func _started() -> LevelSession:
	_save.debug_set({"next_level": 16, "coins": 500, "lives": 5, "hero_unlocked": ["hoof_tap"], "seen_beats": [1, 7, 15]})
	var s: LevelSession = LevelSession.new(_level(), _save)
	assert_true(s.start({"seed": 7}), s.last_error)
	_freeze(s)
	return s


func _freeze(s: LevelSession) -> void:
	var b: BoardModel = s.board()
	for y in range(b.height):
		for x in range(b.width):
			if b.is_playable(x, y) and b.get_content(x, y) == null:
				b.set_piece(x, y, "plain", BB.filler_color(x, y))
	b.auto_shuffle = false


func _win(s: LevelSession) -> void:
	assert_true(s.arm_hero_booster("hoof_tap"))
	assert_true(bool(s.use_hero_booster(Vector2i(4, 4)).get("ok", false)))
	assert_eq(s.state, LevelSession.WON)


func _fail_attempt(s: LevelSession) -> void:
	s.attempt.board.moves = 0
	s.attempt.tracker.moves_ran_out(s.attempt.board)
	s.state = LevelSession.OFFER
	s.decline_offer()
	assert_eq(s.state, LevelSession.RETRY)


func test_IR87_level_16_scene_plays_after_the_win_finale_once() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	var s: LevelSession = _started()
	assert_eq(s.story_beat_due("before_board"), 0)
	assert_eq(s.story_beat_due("after_play"), 0, "nothing at the start")
	assert_eq(s.story_beat_due("after_win"), 0, "not won yet")
	_win(s)
	var coins: int = s.coins()
	assert_eq(s.story_beat_due("after_win"), 16)
	assert_eq(_save.seen_story_beats().has(16), false, "asking marks nothing")
	assert_eq(s.play_story_beat("after_win"), 16)
	assert_true(_save.seen_story_beats().has(16), "marked seen when it starts")
	assert_eq(s.coins(), coins, "the scene adds no coins")
	assert_eq(s.story_beat_due("after_win"), 0, "once only")
	assert_eq(s.state, LevelSession.WON)


func test_IR87_level_16_failed_attempt_never_plays_or_marks_it() -> void:
	var s: LevelSession = _started()
	_fail_attempt(s)
	assert_eq(s.story_beat_due("after_win"), 0)
	assert_eq(s.play_story_beat("after_win"), 0)
	assert_false(_save.seen_story_beats().has(16))
	assert_true(s.retry({"seed": 8}), s.last_error)
	assert_eq(s.story_beat_due("after_play"), 0, "no scene at the start of the retry")
	assert_eq(s.story_beat_due("before_board"), 0)
	assert_false(_save.seen_story_beats().has(16))
