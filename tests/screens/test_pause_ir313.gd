# GUT tests for IR-313 (28 Dec 2026): the pause menu has Resume, Restart level and Quit level, the line "Quitting or restarting uses up a life." (hidden on the
# chapter finales 25 and 50 and while unlimited lives run, OQ-371 (b) default A) and NO sound, music or vibration switch. Restart is a quit followed by a new attempt
# with a new seed (OQ-371 (a) default A). CHANGED 29 Dec 2026 (OQ-371 (a2)): from level 16 on Restart opens the booster choice (all off) before the new attempt; those
# cases (IR-313 tests 5 to 8) are in test_restart_choice_ir313.gd. The session-level restart() cases below use level 12 (below 16), where Restart still starts at once. Replaces the pause cases of IR-283 (its audio-switch tests are pending).
# NEW API (tests/API_CONTRACT_b.md C6): LevelSession.restart(options := {}) -> bool; GreyboxScene._on_restart(); nodes ResumeButton, RestartButton, QuitButton, LifeLine
# in the pause page of GreyboxPopups. Check: run this file with -gselect=test_pause_ir313.
extends "res://tests/helpers/screen_base.gd"

const R9 := preload("res://tests/helpers/round9.gd")
const LIFE_LINE: String = "Quitting or restarting uses up a life."


func _pause_page(scene: Control) -> Node:
	var popups: GreyboxPopups = scene.get("popups") as GreyboxPopups
	return (popups.get("_pages") as Dictionary).get("pause", null)


func _open_pause(level: int, extra: Dictionary = {}) -> Dictionary:
	var o: Dictionary = await R9.open_scene(self, level, Vector2(1080, 1920), extra)
	var scene: Control = o.scene
	scene.call("_on_pause")
	await get_tree().process_frame
	assert_eq(String(scene.call("_current_page")), "pause", "level %d: the pause page is up" % level)
	return o


func test_IR313_1_level_12_has_three_buttons_the_line_and_no_switches() -> void:
	var o: Dictionary = await _open_pause(12)
	var scene: Control = o.scene
	var page: Node = _pause_page(scene)
	assert_not_null(page)
	if page != null:
		assert_eq(text_of(find(page, "ResumeButton")), "Resume")
		assert_eq(text_of(find(page, "RestartButton")), "Restart level")
		assert_eq(text_of(find(page, "QuitButton")), "Quit level")
		var line: Node = find(page, "LifeLine")
		if line != null:
			assert_eq((line as Label).text, LIFE_LINE)
			assert_true((line as Control).is_visible_in_tree())
		var buttons: int = 0
		for n in page.find_children("*", "BaseButton", true, false):
			if (n as Control).is_visible_in_tree():
				buttons += 1
		assert_eq(buttons, 3, "exactly three visible buttons")
		for t in all_texts(page):
			assert_false(t.to_lower().contains("sound") or t.to_lower().contains("music") or t.to_lower().contains("vibration"), "no switch text in the pause menu ('%s')" % t)
		for n in page.find_children("*", "", true, false):
			assert_false(n is CheckButton or n is CheckBox, "no toggle in the pause menu (%s)" % n.name)
	R9.cleanup(o.path)


func test_IR313_1b_resume_returns_to_the_board_unchanged() -> void:
	var o: Dictionary = await R9.open_scene(self, 12)
	var scene: Control = o.scene
	var session: LevelSession = scene.get("session") as LevelSession
	var grid: Dictionary = BoardSnapshot.piece_grid(session.board())
	var moves: int = session.moves_left()
	scene.call("_on_pause")
	await get_tree().process_frame
	scene.call("_on_resume")
	await get_tree().process_frame
	assert_ne(String(scene.call("_current_page")), "pause", "the pause menu closed")
	assert_eq(BoardSnapshot.piece_grid(session.board()), grid, "the board is unchanged")
	assert_eq(session.moves_left(), moves, "the moves are unchanged")
	R9.cleanup(o.path)


func test_IR313_4_level_25_has_the_three_buttons_and_no_life_line() -> void:
	var o: Dictionary = await _open_pause(25)
	var page: Node = _pause_page(o.scene)
	if page != null:
		assert_not_null(page.find_child("RestartButton", true, false), "the three buttons stay")
		assert_not_null(page.find_child("QuitButton", true, false))
		var line: Node = page.find_child("LifeLine", true, false)
		assert_true(line == null or not (line as Control).is_visible_in_tree(), "the life line is hidden on a finale (a fail costs no life)")
	R9.cleanup(o.path)


func test_IR313_4b_the_line_is_hidden_while_unlimited_lives_run() -> void:
	var o: Dictionary = await _open_pause(30, {"unlimited_until": 4102444800})
	var page: Node = _pause_page(o.scene)
	if page != null:
		var line: Node = page.find_child("LifeLine", true, false)
		assert_true(line == null or not (line as Control).is_visible_in_tree(), "no life line during unlimited lives")
	R9.cleanup(o.path)


func _session(level: int, lives: int = 5) -> LevelSession:
	var s: SaveService = make_save({"next_level": level, "lives": lives, "coins": 500, "seen_beats": ALL_BEATS.duplicate()})
	var sess: LevelSession = LevelSession.new(LevelLoader.level_path(level), s)
	assert_true(sess.start({"seed": 7}), sess.last_error)
	return sess


func test_IR313_2_quit_level_costs_a_life_on_12_and_none_on_25() -> void:
	var s12: LevelSession = _session(12)
	assert_true(s12.quit())
	assert_eq(s12.lives(), 4, "level 12: a life is lost")
	var s25: LevelSession = _session(25)
	assert_true(s25.quit())
	assert_eq(s25.lives(), 5, "level 25 (a finale): no life lost")


func test_IR313_3_restart_is_a_quit_followed_by_a_new_attempt_with_a_new_seed() -> void:
	var sess: LevelSession = _session(12)
	var seed_before: int = sess.attempt.seed_value
	var log_before: int = (sess._save.attempt_log() as Array).size()
	_move(sess)   # CHANGED 29 Dec 2026 (IR-313 test 3): "after at least one move"
	if not sess.has_method("restart"):
		fail_test("missing API: LevelSession.restart(options) (API_CONTRACT_b.md C6)")
		return
	assert_true(bool(sess.call("restart")), sess.last_error)
	assert_eq(sess.lives(), 4, "the attempt ended as a quit: one life lost")
	var log: Array = sess._save.attempt_log()
	assert_eq(log.size(), log_before + 1, "one logged attempt")
	assert_true(bool((log.back() as Dictionary).get("quit", false)), "logged as a quit")
	assert_eq(sess.state, LevelSession.PLAYING, "a new attempt is running")
	assert_ne(sess.attempt.seed_value, seed_before, "with a new seed")
	assert_eq(sess.level_id(), 12)


func test_IR313_3b_restart_at_zero_lives_after_the_loss_does_not_start_a_new_attempt() -> void:
	var sess: LevelSession = _session(12, 1)
	_move(sess)
	if not sess.has_method("restart"):
		fail_test("missing API: LevelSession.restart(options) (API_CONTRACT_b.md C6)")
		return
	assert_false(bool(sess.call("restart")), "OQ-371 (a): refused at 0 lives after the loss; the player goes home")
	assert_eq(sess.lives(), 0)
	assert_ne(sess.state, LevelSession.PLAYING)


## One accepted move (a swap spends a move): the first legal swap on the board. IR-313 (29 Dec 2026): a Restart uses a life only after at least one move.
func _move(sess: LevelSession) -> void:
	var board: BoardModel = sess.board()
	var before: int = sess.moves_left()
	for y in range(board.height):
		for x in range(board.width):
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var n: Vector2i = Vector2i(x, y) + d
				if sess.moves_left() == before and board.in_bounds(n.x, n.y) and MatchResolver.can_swap(board, Vector2i(x, y), n):
					sess.swap(Vector2i(x, y), n)
	assert_lt(sess.moves_left(), before, "a move was made")
