# GUT tests for IR-87 (CHANGED 5 Dec 2026, OQ-145 B, OQ-148 A, OQ-150 A) at the LevelSession level: which step says
# "play beat N now". Written BEFORE the code (API: tests/API_CONTRACT.md section 21):
#   LevelSession.story_beat_due(moment) -> int      LevelSession.play_story_beat(moment) -> int
#   MetaRules.story_moment(level) -> String         moments: "before_board", "after_play", "after_win"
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


func _moments() -> Array[String]:
	return ["before_board", "after_play", "after_win"]


## Plays the scene to its end the way the player does: tap past the last page (IR-237: a key beat is marked then).
func _finish_scene(level: int) -> void:
	var p: StoryPlayer = StoryPlayer.new(level, _save)
	var n: int = 0
	while p.is_open() and n < 60:
		p.tap()
		n += 1


# ---------------------------------------------------------------- the placement table

func test_IR87_story_moment_table() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	for lv in range(1, 51):
		var want: String = ""
		if lv == 1:
			want = "launch"   # CHANGED 21 Dec 2026 (IR-127): the level 1 comic plays at launch, before the home page
		elif lv == 15:
			want = "before_board"
		elif [7, 17, 20, 30, 35, 40, 45].has(lv):
			want = "after_play"
		elif lv == 16 or lv == 25 or lv == 50:
			want = "after_win"
		var mr: Variant = MetaRules
		assert_eq(mr.call("story_moment", lv), want, "level %d" % lv)


# ---------------------------------------------------------------- levels 1 and 15: before the board (OQ-145 B, OQ-150 A)

func test_IR127_level_1_has_no_story_between_play_and_the_board() -> void:
	var s: LevelSession = _session(1)
	for m in _moments():
		assert_eq(s.story_beat_due(m), 0, "level 1: the comic belongs to the launch, not to Play (moment %s)" % m)
	assert_true(s.start({"seed": 7}), s.last_error)
	for m in _moments():
		assert_eq(s.story_beat_due(m), 0, "level 1 on the board (moment %s)" % m)


func test_IR87_level_15_first_attempt_plays_before_the_board_and_not_after_play() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	for lv in [15]:
		var s: LevelSession = _session(lv)
		assert_eq(s.story_beat_due("before_board"), lv, "level %d: the card is the pop-up before the board" % lv)
		assert_eq(s.story_beat_due("after_play"), 0)
		assert_eq(s.story_beat_due("after_win"), 0)
		assert_eq(s.play_story_beat("before_board"), lv)
		assert_true(_save.seen_story_beats().has(lv), "marked seen when it starts")
		assert_true(s.start({"seed": 7}), s.last_error)
		assert_eq(s.story_beat_due("after_play"), 0, "no second card on the board")
		assert_eq(s.story_beat_due("before_board"), 0)
		_save.end_attempt("fail")   # setup only: close the attempt before the next loop pass


func test_IR87_level_15_fails_then_retry_has_no_card() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	var s: LevelSession = _session(15)
	assert_eq(s.play_story_beat("before_board"), 15)
	assert_true(s.start({"seed": 7}), s.last_error)
	_fail_attempt(s)
	assert_eq(s.story_beat_due("before_board"), 0)
	assert_true(s.retry({"seed": 8}), s.last_error)
	assert_eq(s.story_beat_due("after_play"), 0)


func test_IR87_seen_beat_after_close_and_reopen_has_no_card() -> void:
	var s: LevelSession = _session(15, false, [15])
	assert_eq(s.story_beat_due("before_board"), 0)
	var reopened: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	var s2: LevelSession = LevelSession.new(_level(15), reopened)
	assert_eq(s2.story_beat_due("before_board"), 0)


func test_IR87_due_does_not_mark_only_playing_does() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	var s: LevelSession = _session(15)
	assert_eq(s.story_beat_due("before_board"), 15)
	assert_eq(s.story_beat_due("before_board"), 15, "asking twice changes nothing")
	assert_eq(_save.seen_story_beats(), [])
	assert_eq(s.play_story_beat("after_play"), 0, "wrong moment: nothing plays")
	assert_eq(_save.seen_story_beats(), [])


# ---------------------------------------------------------------- level 16: no beat

func test_IR87_level_16_no_beat_at_any_moment_and_seen_list_unchanged() -> void:
	var s: LevelSession = _started(16, false, [1])
	for m in _moments():
		assert_eq(s.story_beat_due(m), 0)
		assert_eq(s.play_story_beat(m), 0)
	assert_eq(_save.seen_story_beats(), [1])


# ---------------------------------------------------------------- levels 17 and 20 and the other mid beats: after Play, on the board

func test_IR87_level_20_after_play_not_before_moves_unchanged_retry_none() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	var s: LevelSession = _session(20)
	assert_eq(s.story_beat_due("before_board"), 0, "never between the home screen and Play")
	assert_true(s.start({"seed": 7}), s.last_error)
	var moves: int = s.moves_left()
	assert_eq(s.story_beat_due("after_play"), 20)
	assert_eq(s.story_beat_due("after_win"), 0)
	assert_eq(s.play_story_beat("after_play"), 20)
	assert_true(_save.seen_story_beats().has(20))
	assert_eq(s.moves_left(), moves, "the card changes no move")
	assert_eq(s.state, LevelSession.PLAYING)
	_fail_attempt(s)
	assert_true(s.retry({"seed": 8}), s.last_error)
	assert_eq(s.story_beat_due("after_play"), 0, "the retry shows no card")


func test_IR87_levels_17_30_35_40_45_play_after_play_never_before() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	for lv in [17, 30, 35, 40, 45]:
		var s: LevelSession = _session(lv)
		assert_eq(s.story_beat_due("before_board"), 0, "level %d" % lv)
		assert_true(s.start({"seed": 7}), s.last_error)
		assert_eq(s.story_beat_due("after_play"), lv)
		assert_eq(s.play_story_beat("after_play"), lv)
		if [17, 30].has(lv):   # key beats (IR-235): still due until the scene ends (IR-237)
			assert_eq(s.story_beat_due("after_play"), lv, "key beat %d is not marked at its start" % lv)
			_finish_scene(lv)
		assert_eq(s.story_beat_due("after_play"), 0)
		_save.end_attempt("fail")   # setup only: close the attempt before the next loop pass


func test_IR87_after_play_beat_is_not_due_before_the_board_exists() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	var s: LevelSession = _session(17)
	assert_eq(s.story_beat_due("after_play"), 0, "no board yet: nothing plays on it")


# ---------------------------------------------------------------- finales 25 and 50: after the win finale, before the result screen

func test_IR87_level_25_no_poster_at_start_plays_after_win_before_result_coins_unchanged() -> void:
	var s: LevelSession = _started(25, true)
	assert_eq(s.story_beat_due("before_board"), 0)
	assert_eq(s.story_beat_due("after_play"), 0, "no poster at the start")
	assert_eq(s.story_beat_due("after_win"), 0, "not yet won")
	_win(s)
	var coins: int = s.coins()
	assert_eq(s.story_beat_due("after_win"), 25, "the win finale is done (state WON): the poster is due before the result screen")
	assert_false(_save.seen_story_beats().has(25))
	assert_eq(s.play_story_beat("after_win"), 25)
	assert_false(_save.seen_story_beats().has(25), "IR-237: a key beat is marked only when it ends, not when it starts")
	assert_eq(s.coins(), coins, "the poster adds no coins")
	_finish_scene(25)
	assert_true(_save.seen_story_beats().has(25), "marked when the scene ends")
	assert_eq(s.story_beat_due("after_win"), 0, "plays once")
	assert_eq(s.state, LevelSession.WON)


func test_IR87_level_25_failed_attempt_plays_nothing_second_attempt_won_plays_poster() -> void:
	var s: LevelSession = _started(25, true)
	_fail_attempt(s)
	for m in _moments():
		assert_eq(s.story_beat_due(m), 0, "failed attempt: nothing due at " + m)
	assert_false(_save.seen_story_beats().has(25))
	assert_true(s.retry({"seed": 8}), s.last_error)
	_freeze(s)
	assert_eq(s.story_beat_due("after_play"), 0, "attempt 2: no poster at the start")
	_win(s)
	assert_eq(s.story_beat_due("after_win"), 25)


func test_IR87_level_25_quit_and_killed_attempts_play_no_poster_then_a_win_does() -> void:
	var s: LevelSession = _started(25, true)
	assert_eq(s.story_beat_due("after_win"), 0)
	assert_false(_save.seen_story_beats().has(25))
	# the app is killed with the attempt open: a new SaveService and session on the same file
	var reopened: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	assert_false(reopened.seen_story_beats().has(25))
	var s2: LevelSession = LevelSession.new(_level(25, true), reopened)
	assert_true(s2.start({"seed": 9}), s2.last_error)
	assert_eq(s2.story_beat_due("after_play"), 0)
	assert_eq(s2.story_beat_due("after_win"), 0)
	assert_false(reopened.seen_story_beats().has(25))
	_freeze(s2)
	assert_true(s2.arm_hero_booster("hoof_tap"))
	assert_true(bool(s2.use_hero_booster(Vector2i(4, 4)).get("ok", false)))
	assert_eq(s2.story_beat_due("after_win"), 25)


func test_IR87_level_25_board_fails_to_build_no_poster_nothing_seen() -> void:
	_save.debug_set({"next_level": 25, "coins": 500, "lives": 5})
	var text: String = FileAccess.get_file_as_string(BAD).replace("\"id\": 12,", "\"id\": 25,")
	var bad: String = "user://zf_beat_bad_25_%d.json" % Time.get_ticks_usec()
	var f: FileAccess = FileAccess.open(bad, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	_scratch.append(bad)
	var s: LevelSession = LevelSession.new(bad, _save)
	assert_false(s.start({"seed": 7}))
	for m in ["after_play", "after_win"]:
		assert_eq(s.story_beat_due(m), 0)
	assert_eq(_save.seen_story_beats(), [])


func test_IR87_level_25_poster_skipped_marks_seen_and_the_result_screen_is_next() -> void:
	var s: LevelSession = _started(25, true)
	_win(s)
	assert_eq(s.play_story_beat("after_win"), 25)
	_finish_scene(25)   # IR-236: an unseen key scene has no Skip, so the player taps through
	assert_true(_save.seen_story_beats().has(25))
	assert_eq(s.story_beat_due("after_win"), 0, "the next screen is the result screen: nothing more is due")
	assert_eq(s.state, LevelSession.WON)


func test_IR87_level_50_same_rule_as_25() -> void:
	var s: LevelSession = _started(50, true)
	assert_eq(s.story_beat_due("after_play"), 0, "no poster at the start")
	assert_eq(s.story_beat_due("before_board"), 0)
	_win(s)
	assert_eq(s.story_beat_due("after_win"), 50)
	assert_eq(s.play_story_beat("after_win"), 50)
	assert_true(_save.seen_story_beats().has(50))
	var f: LevelSession = _started(50, true)
	_fail_attempt(f)
	assert_eq(f.story_beat_due("after_win"), 0)


func test_IR87_seen_poster_is_not_due_again_after_a_win() -> void:
	var s: LevelSession = _started(25, true, [25])
	_win(s)
	assert_eq(s.story_beat_due("after_win"), 0)
