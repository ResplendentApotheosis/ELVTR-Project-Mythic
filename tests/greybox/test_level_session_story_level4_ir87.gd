# GUT tests for IR-87 (CHANGED 20 Dec 2026): level 7 (was 4: the goo scene, owner 26 Dec 2026) gets a story beat that plays right after Play; level 4 has none, on the board;
# level 50 behaves like level 25 (after the win finale, before the result screen). Same fixtures as
# test_level_session_story_beats_ir87.gd. Check: run the GUT suite; this file is
# tests/greybox/test_level_session_story_level4_ir87.gd.
extends GutTest

const FIXTURE: String = "res://tests/level_loader/fixtures/level_fixture_012.json"
const BAD: String = "res://tests/greybox/fixtures/level_fixture_bad_012.json"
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
	_file = "user://zf_beat_save_%d.json" % Time.get_ticks_usec()
	_scratch = []
	_save = SaveService.new(_file, Callable(_clock, "read"))


func after_each() -> void:
	var files: Array[String] = [_file, _file + ".tmp", _file + ".bak"]
	files.append_array(_scratch)
	for f in files:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


## A level file with this id. `winnable`: one creature at (4,4) that a Hoof Tap frees = the win.
func _level(id: int, winnable: bool = false) -> String:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	d["id"] = id
	d["moves"] = 10
	if winnable:
		d["objects"] = [{"type": "OB07", "x": 4, "y": 4, "hp": 1}]
		d["goals"] = [{"obstacle": "OB07", "count": 1}]
	var path: String = "user://zf_beat_level_%d_%d.json" % [id, Time.get_ticks_usec()]
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	_scratch.append(path)
	return path


func _session(id: int, winnable: bool = false, seen: Array = []) -> LevelSession:
	_save.debug_set({"next_level": id, "coins": 500, "lives": 5, "hero_unlocked": ["hoof_tap"], "seen_beats": seen})
	return LevelSession.new(_level(id, winnable), _save)


func _started(id: int, winnable: bool = false, seen: Array = []) -> LevelSession:
	var s: LevelSession = _session(id, winnable, seen)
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


# ---------------------------------------------------------------- level 7 (the goo scene moved here from level 4, owner 26 Dec 2026)

func test_IR87_level_7_nothing_before_the_board_scene_due_right_after_play() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	var s: LevelSession = _session(7)
	assert_eq(s.story_beat_due("before_board"), 0, "no screen between the home screen and the board")
	assert_eq(s.story_beat_due("after_win"), 0)
	assert_eq(s.story_beat_due("after_play"), 0, "no board yet")
	assert_true(s.start({"seed": 7}), s.last_error)
	var moves: int = s.moves_left()
	assert_eq(s.story_beat_due("after_play"), 7, "due right after Play")
	assert_eq(s.story_beat_due("after_play"), 7, "asking twice changes nothing")
	assert_eq(_save.seen_story_beats(), [], "asking does not mark it")
	assert_eq(s.play_story_beat("before_board"), 0, "wrong moment: nothing plays")
	assert_eq(s.play_story_beat("after_play"), 7)
	assert_false(_save.seen_story_beats().has(7), "IR-237: key beat 7 is marked only when it ends")
	assert_eq(s.moves_left(), moves, "the scene changes no move")
	assert_eq(s.state, LevelSession.PLAYING)
	_finish_scene(7)
	assert_true(_save.seen_story_beats().has(7), "marked when the scene ends")
	assert_eq(s.story_beat_due("after_play"), 0, "once only")


func test_IR87_level_7_retry_shows_nothing() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	var s: LevelSession = _session(7)
	assert_true(s.start({"seed": 7}), s.last_error)
	assert_eq(s.play_story_beat("after_play"), 7)
	_finish_scene(7)   # watched to the end (a scene quit midway plays again, IR-238)
	_fail_attempt(s)
	assert_true(s.retry({"seed": 8}), s.last_error)
	assert_eq(s.story_beat_due("after_play"), 0, "the retry shows no scene")
	assert_true(_save.seen_story_beats().has(7))


func test_IR87_level_7_skipped_counts_as_seen_and_survives_a_save_reload() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	var s: LevelSession = _session(7)
	assert_true(s.start({"seed": 7}), s.last_error)
	assert_eq(s.play_story_beat("after_play"), 7)
	_finish_scene(7)   # IR-236: no Skip on an unseen key scene; the player taps through
	assert_true(_save.seen_story_beats().has(7))
	var reopened: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	assert_true(reopened.seen_story_beats().has(7), "survives a reload")
	var s2: LevelSession = LevelSession.new(_level(7), reopened)
	assert_true(s2.start({"seed": 9}), s2.last_error)
	assert_eq(s2.story_beat_due("after_play"), 0)


func test_IR87_level_7_seen_in_the_save_has_no_scene() -> void:
	var s: LevelSession = _started(7, false, [7])
	assert_eq(s.story_beat_due("after_play"), 0)


## Plays the scene to its end the way the player does (IR-237: a key beat is marked when it ends).
func _finish_scene(level: int) -> void:
	var p: StoryPlayer = StoryPlayer.new(level, _save)
	var n: int = 0
	while p.is_open() and n < 60:
		p.tap()
		n += 1


func test_IR87_levels_3_4_and_5_play_no_beat() -> void:
	for lv in [3, 4, 5]:
		var s: LevelSession = _started(lv, false, [1])
		for m in _moments():
			assert_eq(s.story_beat_due(m), 0, "level %d %s" % [lv, m])
			assert_eq(s.play_story_beat(m), 0)
		assert_eq(_save.seen_story_beats(), [1])
		_save.end_attempt("fail")


# ---------------------------------------------------------------- level 50 behaves as level 25

func test_IR87_level_50_failed_attempt_never_plays_or_marks_then_win_plays_after_the_finale() -> void:
	var f: LevelSession = _started(50, true)
	_fail_attempt(f)
	assert_eq(f.story_beat_due("after_win"), 0)
	assert_eq(f.play_story_beat("after_win"), 0)
	assert_false(_save.seen_story_beats().has(50))
	assert_true(f.retry({"seed": 8}), f.last_error)
	assert_eq(f.story_beat_due("after_play"), 0, "no scene at the start of any attempt")
	assert_eq(f.story_beat_due("before_board"), 0)
	_freeze(f)
	_win(f)
	var coins: int = f.coins()
	assert_eq(f.story_beat_due("after_win"), 50, "after the win finale, before the result screen")
	assert_eq(f.play_story_beat("after_win"), 50)
	assert_true(_save.seen_story_beats().has(50))
	assert_eq(f.coins(), coins, "the scene adds no coins")
	assert_eq(f.story_beat_due("after_win"), 0, "once only")
	assert_eq(f.state, LevelSession.WON)


func test_IR87_level_50_seen_survives_a_reload() -> void:
	var s: LevelSession = _started(50, true)
	_win(s)
	assert_eq(s.play_story_beat("after_win"), 50)
	var reopened: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	assert_true(reopened.seen_story_beats().has(50))


func _moments() -> Array[String]:
	return ["before_board", "after_play", "after_win"]
