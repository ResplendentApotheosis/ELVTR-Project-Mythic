# GUT tests for IR-119 (the mandatory booster tutorial use) and the IR-116 / IR-117 / IR-118 session side, through LevelSession.
# Written BEFORE the code (21 Dec 2026). Provisional parts (OQ-219 Hoof Tap level, OQ-220 no give-back, OQ-221 refusals) are named in the tests.
# API: tests/API_CONTRACT.md section 38 (LevelSession.booster_tutorial_pending() -> String; "paid_with" in the use result).
# Check: run the GUT suite.
extends GutTest

const FIXTURE: String = "res://tests/level_loader/fixtures/level_fixture_012.json"
const BB = preload("res://tests/helpers/board_builder.gd")
const BA = preload("res://tests/helpers/booster_api.gd")
const CELL: Vector2i = Vector2i(3, 3)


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
	_file = "user://zf_tut_save_%d.json" % Time.get_ticks_usec()
	_scratch = []
	_save = SaveService.new(_file, Callable(_clock, "read"))


func after_each() -> void:
	BA.reset_levels()
	var files: Array[String] = [_file, _file + ".tmp", _file + ".bak"]
	files.append_array(_scratch)
	for f in files:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


# ---------------------------------------------------------------- helpers

func _level_file(id: int) -> String:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	d["id"] = id
	d["moves"] = 26
	var path: String = "user://zf_tut_level_%d_%d.json" % [id, Time.get_ticks_usec()]
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	_scratch.append(path)
	return path


func _freeze(s: LevelSession) -> void:
	var b: BoardModel = s.board()
	for y in range(b.height):
		for x in range(b.width):
			if b.is_playable(x, y) and b.get_content(x, y) == null:
				b.set_piece(x, y, "plain", BB.filler_color(x, y))
	b.auto_shuffle = false
	# one possible match: swapping (7,7) and (7,8) makes three Rs in row 7... (as test_level_session_hoof_tap_ir90 _spend_last_move)
	b.set_piece(5, 7, "plain", "R")
	b.set_piece(6, 7, "plain", "R")
	b.set_piece(7, 8, "plain", "R")


func _snap(s: LevelSession) -> String:
	return str(BoardSnapshot.piece_grid(s.board())) + str(BoardSnapshot.obstacle_grid(s.board()))


## A session on `id`'s unlock level, first attempt, with every earlier booster set up as past its tutorial (stored 2).
func _session_at(id: String, coins: int = 500, frozen: bool = true) -> Variant:
	var level: int = BA.lv(self, id)
	var earlier: Array = []
	var uses: Dictionary = {}
	for other in ["hoof_tap", "tail_slam", "peach_toss", "feather_fan"]:
		if BA.lv(self, other) < level:
			earlier.append(other)
			uses[other] = 2
	_save.debug_set({"next_level": level, "coins": coins, "lives": 5, "hero_unlocked": earlier,
		"booster_uses": uses, "booster_tutorial_done": earlier})
	return _start(level, frozen)


func _start(level: int, frozen: bool = true, seed_value: int = 7) -> Variant:
	var s: Variant = LevelSession.new(_level_file(level), _save)
	assert_true(s.start({"seed": seed_value}), "start works: " + s.last_error)
	if frozen:
		_freeze(s)
	return s


## A swap that makes a match: accepted = events returned and one move spent.
func _swap_accepted(s: Variant) -> bool:
	var moves: int = s.moves_left()
	var ev: Array = s.swap(Vector2i(7, 7), Vector2i(7, 8))
	return ev.size() > 0 and s.moves_left() == moves - 1


## A swap or a tap that the pending step must refuse: nothing changes.
func _assert_ignored(s: Variant, what: String) -> void:
	var before: String = _snap(s)
	var moves: int = s.moves_left()
	var coins: int = s.coins()
	assert_eq((s.swap(Vector2i(7, 7), Vector2i(7, 8)) as Array).size(), 0, "%s: a swap is ignored" % what)
	assert_eq((s.tap(Vector2i(4, 4)) as Array).size(), 0, "%s: a tap on a piece is ignored" % what)
	assert_eq(_snap(s), before, "%s: board unchanged" % what)
	assert_eq(s.moves_left(), moves, "%s: moves unchanged" % what)
	assert_eq(s.coins(), coins, "%s: coins unchanged" % what)


func _fail_offer(s: LevelSession) -> void:
	s.attempt.board.moves = 0
	s.attempt.tracker.moves_ran_out(s.attempt.board)
	s.state = LevelSession.OFFER
	s.decline_offer()


# ---------------------------------------------------------------- IR-119 Hoof Tap (the first booster)

func test_IR119_unlock_level_pending_step_swap_refused_then_the_use_completes_it() -> void:
	var s: Variant = _session_at("hoof_tap")
	assert_eq(BA.pending(self, s), "hoof_tap")
	assert_eq(BA.btn_stored(self, s, "hoof_tap"), 3)
	_assert_ignored(s, "pending")
	assert_true(s.arm_hero_booster("hoof_tap"), "the booster button is allowed")
	var r: Dictionary = s.use_hero_booster(CELL)
	assert_true(bool(r.get("ok", false)), str(r))
	assert_eq(String(r.get("paid_with", "")), "stored")
	assert_eq(BA.btn_stored(self, s, "hoof_tap"), 2)
	assert_eq(s.coins(), 500, "the tutorial use never takes coins")
	assert_eq(BA.pending(self, s), "", "the step is cleared")
	assert_eq(s.moves_left(), 26, "the use costs no move (IR-62)")
	assert_true(_swap_accepted(s), "back to normal: the next swap works")


func test_IR119_the_tutorial_use_works_with_0_coins_and_marks_it_done_in_the_save() -> void:
	var s: Variant = _session_at("hoof_tap", 0)
	assert_true(s.arm_hero_booster("hoof_tap"))
	assert_true(bool(s.use_hero_booster(CELL).get("ok", false)))
	assert_eq(s.coins(), 0)
	assert_true(BA.done(self, _save, "hoof_tap"), "marked done")
	var again: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	assert_true(BA.done(self, again, "hoof_tap"), "and written to the file")
	assert_eq(BA.stored(self, again, "hoof_tap"), 2)


func test_IR119_cancelling_the_armed_button_is_not_a_way_out() -> void:
	var s: Variant = _session_at("hoof_tap")
	assert_true(s.arm_hero_booster("hoof_tap"))
	s.cancel_hero_booster()
	assert_eq(BA.pending(self, s), "hoof_tap", "still pending after a cancel")
	assert_eq(BA.btn_stored(self, s, "hoof_tap"), 3)
	_assert_ignored(s, "after cancel")
	assert_true(s.arm_hero_booster("hoof_tap"), "can be armed again")
	s.cancel_hero_booster()
	assert_eq(BA.pending(self, s), "hoof_tap")


func test_IR119_a_tap_on_a_hole_or_a_busy_board_is_refused_and_the_step_stays() -> void:
	var s: Variant = _session_at("hoof_tap")
	assert_true(s.arm_hero_booster("hoof_tap"))
	s.set_busy(true)
	var rb: Dictionary = s.use_hero_booster(CELL)
	assert_false(bool(rb.get("ok", true)))
	s.set_busy(false)
	assert_eq(BA.pending(self, s), "hoof_tap")
	assert_eq(BA.btn_stored(self, s, "hoof_tap"), 3)
	var r: Dictionary = s.use_hero_booster(Vector2i(-1, -1))
	assert_false(bool(r.get("ok", true)))
	assert_eq(BA.pending(self, s), "hoof_tap")
	assert_eq(BA.btn_stored(self, s, "hoof_tap"), 3)


func test_IR119_quit_before_the_use_and_restart_is_pending_again_with_3() -> void:
	var s: Variant = _session_at("hoof_tap")
	_save.end_attempt("quit")
	var s2: Variant = _start(BA.lv(self, "hoof_tap"))
	assert_eq(BA.pending(self, s2), "hoof_tap")
	assert_eq(BA.btn_stored(self, s2, "hoof_tap"), 3, "stored stays 3")
	assert_false(BA.done(self, _save, "hoof_tap"))


func test_IR119_fail_before_the_use_retry_is_pending_again() -> void:
	var s: Variant = _session_at("hoof_tap")
	_fail_offer(s)
	assert_eq(s.state, LevelSession.RETRY)
	assert_true(s.retry({"seed": 8}), s.last_error)
	_freeze(s)
	assert_eq(BA.pending(self, s), "hoof_tap", "OQ-221 provisional: pending until the use is taken")
	assert_eq(BA.btn_stored(self, s, "hoof_tap"), 3)


func test_IR119_use_taken_then_fail_and_retry_is_not_pending_and_a_swap_works_at_once() -> void:
	var s: Variant = _session_at("hoof_tap")
	assert_true(s.arm_hero_booster("hoof_tap"))
	assert_true(bool(s.use_hero_booster(CELL).get("ok", false)))
	_fail_offer(s)
	assert_true(s.retry({"seed": 8}), s.last_error)
	_freeze(s)
	assert_eq(BA.pending(self, s), "", "once done it is never pending again")
	assert_eq(BA.btn_stored(self, s, "hoof_tap"), 2, "no give-back, no second grant (OQ-220 provisional)")
	assert_true(_swap_accepted(s))


func test_IR119_not_pending_before_a_start_after_the_unlock_level_or_when_done() -> void:
	var level: int = BA.lv(self, "hoof_tap")
	_save.debug_set({"next_level": level, "coins": 500, "lives": 5})
	var idle: Variant = LevelSession.new(_level_file(level), _save)
	assert_eq(BA.pending(self, idle), "", "no attempt in progress")
	_save.debug_set({"next_level": level + 1, "coins": 500, "lives": 5, "hero_unlocked": ["hoof_tap"],
		"booster_uses": {"hoof_tap": 2}, "booster_tutorial_done": ["hoof_tap"]})
	var s: Variant = _start(level + 1)
	assert_eq(BA.pending(self, s), "", "the level after, tutorial done")
	assert_true(_swap_accepted(s))


func test_IR119_a_booster_unlocked_without_its_mark_is_not_pending_on_a_later_level() -> void:
	# pending only in an attempt in progress on the booster's own unlock level
	var level: int = BA.lv(self, "hoof_tap")
	_save.debug_set({"next_level": level + 3, "coins": 500, "lives": 5, "hero_unlocked": ["hoof_tap"], "booster_uses": {"hoof_tap": 3}})
	var s: Variant = _start(level + 3)
	assert_eq(BA.pending(self, s), "")


# ---------------------------------------------------------------- IR-119 the other three boosters

func test_IR119_tail_slam_level_only_tail_slam_is_pending_and_hoof_tap_is_locked_out() -> void:
	var s: Variant = _session_at("tail_slam")
	assert_eq(BA.pending(self, s), "tail_slam", "only Tail Slam; Hoof Tap (stored 2, done) is not")
	assert_eq(BA.btn_stored(self, s, "hoof_tap"), 2)
	assert_eq(BA.btn_stored(self, s, "tail_slam"), 3)
	assert_false(s.arm_hero_booster("hoof_tap"), "every other button is ignored while the step is pending")
	assert_eq(s.armed_hero_booster(), "")
	_assert_ignored(s, "tail slam level")
	assert_true(s.arm_hero_booster("tail_slam"))
	var r: Dictionary = s.use_hero_booster(CELL)
	assert_true(bool(r.get("ok", false)), str(r))
	assert_eq(BA.btn_stored(self, s, "tail_slam"), 2)
	assert_eq(BA.btn_stored(self, s, "hoof_tap"), 2, "Hoof Tap keeps its own count")
	assert_eq(BA.pending(self, s), "")
	assert_eq(s.coins(), 500)
	assert_true(s.arm_hero_booster("hoof_tap"), "the other buttons work again")


func test_IR119_peach_toss_the_cell_tap_is_not_the_use_the_pick_is() -> void:
	var s: Variant = _session_at("peach_toss")
	assert_eq(BA.pending(self, s), "peach_toss")
	assert_true(s.arm_hero_booster("peach_toss"))
	var open: Dictionary = s.use_hero_booster(CELL)
	assert_eq(String(open.get("reason", "")), "line_choice", "the pop-up opens")
	assert_eq(BA.pending(self, s), "peach_toss", "a cell tap does not complete the step")
	assert_eq(BA.btn_stored(self, s, "peach_toss"), 3)
	var r: Dictionary = s.pick_line("row")
	assert_true(bool(r.get("ok", false)), str(r))
	assert_eq(String(r.get("paid_with", "")), "stored")
	assert_eq(BA.pending(self, s), "")
	assert_eq(BA.btn_stored(self, s, "peach_toss"), 2)
	assert_eq(s.coins(), 500)


func test_IR119_feather_fan_one_tap_on_the_button_is_the_use() -> void:
	var s: Variant = _session_at("feather_fan", 500, false)
	assert_eq(BA.pending(self, s), "feather_fan")
	var before: String = _snap(s)
	var moves: int = s.moves_left()
	assert_eq((s.swap(Vector2i(0, 0), Vector2i(1, 0)) as Array).size(), 0, "a swap before it is refused")
	assert_eq(_snap(s), before)
	assert_eq(s.moves_left(), moves)
	var r: Dictionary = s.use_feather_fan()
	assert_true(bool(r.get("ok", false)), str(r))
	assert_eq(String(r.get("paid_with", "")), "stored")
	assert_eq(BA.btn_stored(self, s, "feather_fan"), 2)
	assert_eq(BA.pending(self, s), "")
	assert_eq(s.coins(), 500)
	assert_eq(s.moves_left(), moves, "no move")


# ---------------------------------------------------------------- IR-116 the seam moves the step with the unlock level

func test_IR116_with_hoof_tap_moved_one_level_on_the_step_follows() -> void:
	var old_level: int = BA.lv(self, "hoof_tap")
	BA.set_lv(self, "hoof_tap", old_level + 1)
	_save.debug_set({"next_level": old_level, "coins": 500, "lives": 5})
	var s: Variant = _start(old_level)
	assert_eq(BA.pending(self, s), "", "the old level teaches nothing now")
	assert_false(bool(s.hero_booster_state("hoof_tap").get("unlocked", true)))
	_save.end_attempt("win", 0)
	_save.debug_set({"next_level": old_level + 1})
	var s2: Variant = _start(old_level + 1)
	assert_eq(BA.pending(self, s2), "hoof_tap", "the new level forces the step")
	assert_eq(BA.btn_stored(self, s2, "hoof_tap"), 3)


# ---------------------------------------------------------------- IR-118 the button shows the count, then the price

func test_IR118_button_count_falls_with_each_use_and_shows_the_price_at_zero() -> void:
	var s: Variant = _session_at("hoof_tap")
	var st: Dictionary = s.hero_booster_state("hoof_tap")
	assert_eq(int(st.get("stored", -1)), 3)
	assert_eq(int(st.get("price", -1)), 100)
	assert_false(st.has("free"))
	for i in range(3):
		assert_true(s.arm_hero_booster("hoof_tap"))
		assert_true(bool(s.use_hero_booster(Vector2i(2 + i, 5)).get("ok", false)))
		assert_eq(BA.btn_stored(self, s, "hoof_tap"), 2 - i)
	assert_true(s.arm_hero_booster("hoof_tap"))
	var r: Dictionary = s.use_hero_booster(Vector2i(6, 6))
	assert_true(bool(r.get("ok", false)))
	assert_eq(String(r.get("paid_with", "")), "coins")
	assert_eq(s.coins(), 400)
	assert_eq(BA.btn_stored(self, s, "hoof_tap"), 0)


func test_IR118_win_with_stored_uses_left_keeps_them_for_the_next_level() -> void:
	var s: Variant = _session_at("hoof_tap")
	assert_true(s.arm_hero_booster("hoof_tap"))
	assert_true(bool(s.use_hero_booster(CELL).get("ok", false)))
	_save.end_attempt("win", 0)
	assert_eq(BA.stored(self, _save, "hoof_tap"), 2)
	var next: Variant = _start(BA.lv(self, "hoof_tap") + 1)
	assert_eq(BA.btn_stored(self, next, "hoof_tap"), 2)
	assert_eq(BA.pending(self, next), "")


# ---------------------------------------------------------------- IR-119 Skip (NEW 21 Dec 2026, second owner decision; API: tests/API_CONTRACT.md 39.9)
# LevelSession.booster_tutorial_skippable() -> bool, LevelSession.skip_booster_tutorial() -> bool

func _need_skip(s: Object) -> bool:
	for fn in ["booster_tutorial_skippable", "skip_booster_tutorial"]:
		if not s.has_method(fn):
			fail_test("missing API: LevelSession.%s() (API_CONTRACT.md section 39.9)" % fn)
			return false
	return true


## The Fan can change nothing: every cell but two is a bramble (as test_level_session_feather_fan_ir101, OQ-171).
func _fan_cannot_change_anything(s: Variant) -> void:
	var b: BoardModel = s.board()
	for y in range(9):
		for x in range(9):
			if (x == 0 and y == 0) or (x == 1 and y == 0):
				b.set_piece(x, y, "plain", "R" if x == 0 else "Y")
			else:
				b.add_content("OB02", x, y, 3)


func test_IR119_skip_when_the_fan_can_change_nothing_clears_the_step_without_spending_a_use() -> void:
	var s: Variant = _session_at("feather_fan", 500, false)
	if not _need_skip(s):
		return
	_fan_cannot_change_anything(s)
	assert_true(bool(s.booster_tutorial_skippable()), "the step 'cannot be done' is known before the button is tapped")
	var r: Dictionary = s.use_feather_fan()
	assert_false(bool(r.get("ok", true)), "the use is refused")
	assert_eq(BA.pending(self, s), "feather_fan", "until Skip is tapped the step stays pending")
	assert_true(bool(s.booster_tutorial_skippable()), "and the Skip link stays visible")
	assert_true(bool(s.skip_booster_tutorial()))
	assert_eq(BA.pending(self, s), "")
	assert_eq(BA.btn_stored(self, s, "feather_fan"), 3, "stored stays 3")
	assert_eq(s.coins(), 500, "coins unchanged")
	assert_true(BA.done(self, _save, "feather_fan"), "marked done in the save")
	assert_false(bool(s.booster_tutorial_skippable()), "nothing left to skip")
	var again: SaveService = SaveService.new(_file, Callable(_clock, "read"))
	assert_true(BA.done(self, again, "feather_fan"), "written to the file")
	assert_eq(BA.stored(self, again, "feather_fan"), 3)


func test_IR119_after_a_skip_a_swap_is_accepted_at_once_and_a_retry_has_no_step() -> void:
	var s: Variant = _session_at("feather_fan", 500, false)
	if not _need_skip(s):
		return
	_fan_cannot_change_anything(s)
	assert_true(bool(s.skip_booster_tutorial()))
	for c in (s.board().all_contents() as Array):
		s.board().remove_content(c)
	_freeze(s)
	assert_true(_swap_accepted(s), "back to normal")
	_fail_offer(s)
	assert_true(s.retry({"seed": 8}), s.last_error)
	assert_eq(BA.pending(self, s), "", "a retry of the level: no step")


func test_IR119_skip_is_not_offered_when_the_step_is_possible_and_nothing_was_refused() -> void:
	var s: Variant = _session_at("hoof_tap")
	if not _need_skip(s):
		return
	assert_false(bool(s.booster_tutorial_skippable()))
	assert_false(bool(s.skip_booster_tutorial()), "refused")
	assert_eq(BA.pending(self, s), "hoof_tap", "the step stays pending")
	assert_eq(BA.btn_stored(self, s, "hoof_tap"), 3)


func test_IR119_cancelling_an_armed_booster_is_not_a_refusal_and_shows_no_skip() -> void:
	var s: Variant = _session_at("hoof_tap")
	if not _need_skip(s):
		return
	assert_true(s.arm_hero_booster("hoof_tap"))
	s.cancel_hero_booster()
	assert_false(bool(s.booster_tutorial_skippable()))
	assert_eq(BA.pending(self, s), "hoof_tap")


func test_IR119_skip_with_no_pending_step_does_nothing() -> void:
	var s: Variant = _session_at("hoof_tap")
	if not _need_skip(s):
		return
	assert_true(s.arm_hero_booster("hoof_tap"))
	assert_true(bool(s.use_hero_booster(CELL).get("ok", false)))
	assert_false(bool(s.skip_booster_tutorial()), "the step is already taken")
	assert_eq(BA.btn_stored(self, s, "hoof_tap"), 2)
