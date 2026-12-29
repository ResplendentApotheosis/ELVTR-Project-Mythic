# GUT tests for IR-313 tests 3, 5 to 12 and the Restart line of IR-95 (owner decisions OQ-371 (a2) and OQ-378, 29 Dec 2026). Restart below level 16 starts the new attempt at once;
# from level 16 on it opens the booster choice with Rocket, Crane and Firecracker all OFF, ALWAYS WITH A BACK BUTTON. No move made before the Restart: no life is used, Back goes
# home with the save exactly as before the attempt (GDD row 97). One or more moves made: the life is spent AT the Restart, Back goes home with no second life. Start begins the new
# attempt (new seed) and charges no further life for the Restart; coins for the items on are paid at Start only. Finales (25, 50) lose no life either way. At 0 lives after the
# loss the player goes home and no choice opens.
# API (tests/API_CONTRACT_b.md C6b and section H): GreyboxScene._on_restart() opens the choice (_choosing true, _current_page() == "pre", _choosing_retry true) and starts NO attempt
# (state stays RETRY or the cancelled state); the choice page holds a Button named PreBackButton (pressed -> GreyboxScene._on_pre_back(): home screen, _choosing false, no attempt);
# _on_pre_toggle(name) and _on_pre_start() start the attempt through session.retry({"pre_boosters": picks}) WITHOUT a second life charge.
# "A move was made" = LevelSession.moves_left() below the starting value; the tests make it with session.swap on a legal swap. Throwaway saves only.
# Check: run with -gselect=test_restart_choice_ir313.
extends "res://tests/helpers/screen_base.gd"

const R9 := preload("res://tests/helpers/round9.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const ITEMS: Array[String] = ["rocket", "crane", "firecracker"]


## Everything the player can see of the save that the rule says must not change (GDD row 97): lives, coins, streak, owned items, seen marks, the attempt log's length.
func _snapshot(s: SaveService) -> Dictionary:
	return {
		"lives": s.lives(), "coins": s.coins(), "streak": s.streak(), "chest": s.chest_waiting(),
		"pre": [s.pre_owned("rocket"), s.pre_owned("crane"), s.pre_owned("firecracker")],
		"uses": [s.booster_uses("hoof_tap"), s.booster_uses("tail_slam"), s.booster_uses("peach_toss"), s.booster_uses("feather_fan")],
		"beats": s.seen_story_beats(), "tutorial": s.tutorial_seen_ids(), "log": s.attempt_log().size(),
	}


## Opens the scene on `level`, presses Play, picks `first_picks` in the choice (if one shows) and starts. Returns {"scene", "path", "before"} (before = the save snapshot before Play).
func _open(level: int, extra: Dictionary = {}, first_picks: Array = []) -> Dictionary:
	var scene: Control = (load(R9.SCENE) as PackedScene).instantiate() as Control
	var path: String = "user://zf_restart_%d.json" % Time.get_ticks_usec()
	scene.set("save_path", path)
	add_child_autofree(scene)
	var s: SaveService = SaveService.new(path, Callable(scene, "_now"))
	var beats: Array = []
	for i in range(1, 51):
		beats.append(i)
	var data: Dictionary = {"next_level": level, "seen_beats": beats, "coins": 500, "lives": 5}
	data.merge(R9.earlier_boosters(level), true)
	data.merge(extra, true)
	s.debug_set(data)
	scene.set("save", s)
	scene.set("session", LevelSession.new(LevelLoader.level_path(level), s))
	scene.call("set_view_size", Vector2(1080, 1920))
	scene.call("show_home")
	var before: Dictionary = _snapshot(s)
	((scene.get("home_view") as Node).find_child("PlayButton", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	if bool(scene.get("_choosing")):
		for item in first_picks:
			scene.call("_on_pre_toggle", item)
		scene.call("_on_pre_start")
		await get_tree().process_frame
	await get_tree().process_frame
	return {"scene": scene, "path": path, "before": before}


func _session(o: Dictionary) -> LevelSession:
	return (o.scene as Control).get("session") as LevelSession


func _save_of(o: Dictionary) -> SaveService:
	return (o.scene as Control).get("save") as SaveService


## One accepted move: the first legal swap of the board (a swap spends a move, GDD row 131).
func _make_move(o: Dictionary) -> void:
	var s: LevelSession = _session(o)
	var board: BoardModel = s.board()
	var before: int = s.moves_left()
	for y in range(board.height):
		for x in range(board.width):
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var n: Vector2i = Vector2i(x, y) + d
				if s.moves_left() == before and board.in_bounds(n.x, n.y) and MatchResolver.can_swap(board, Vector2i(x, y), n):
					s.swap(Vector2i(x, y), n)
	await get_tree().process_frame
	assert_lt(s.moves_left(), before, "a move was made")


func _pause_restart(o: Dictionary) -> void:
	(o.scene as Control).call("_on_pause")
	await get_tree().process_frame
	(o.scene as Control).call("_on_restart")
	await get_tree().process_frame
	await get_tree().process_frame


## A move first, then Restart (the usual case of tests 3, 5, 6, 7, 8, 10).
func _restart(o: Dictionary) -> void:
	await _make_move(o)
	await _pause_restart(o)


func _choice_open(o: Dictionary) -> bool:
	return bool((o.scene as Control).get("_choosing")) and String((o.scene as Control).call("_current_page")) == "pre"


func _back_button(o: Dictionary) -> Button:
	var popups: GreyboxPopups = (o.scene as Control).get("popups") as GreyboxPopups
	return popups.find_child("PreBackButton", true, false) as Button


func _press_back(o: Dictionary) -> void:
	var b: Button = _back_button(o)
	assert_not_null(b, "the restart choice shows a Back button named PreBackButton (OQ-378 decided)")
	if b != null:
		b.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame


func _is_home(o: Dictionary) -> bool:
	return ((o.scene as Control).get("home_view") as Control).visible and not bool((o.scene as Control).get("_choosing")) and _session(o).state != LevelSession.PLAYING


func _count(s: LevelSession, kinds: Array) -> int:
	return BB.find_kinds(s.board(), kinds).size()


func _all_off(o: Dictionary) -> void:
	var sel: Array = (o.scene as Control).get("_pre_selected") as Array
	assert_eq(sel.size(), 0, "Rocket, Crane and Firecracker are all off (nothing carried over)")
	var popups: GreyboxPopups = (o.scene as Control).get("popups") as GreyboxPopups
	for item in ITEMS:
		var tile: Dictionary = popups.pre_tiles[item]
		assert_false((tile.button as Button).button_pressed, "%s is off" % item)

# ---- IR-313 test 5

func test_IR313_5_level_12_restart_starts_the_new_attempt_at_once_with_no_choice() -> void:
	var o: Dictionary = await _open(12)
	var s: LevelSession = _session(o)
	var seed_before: int = s.attempt.seed_value
	var moves_full: int = s.moves_left()
	await _restart(o)
	assert_eq(s.lives(), 4, "one life used up")
	assert_false(bool((o.scene as Control).get("_choosing")), "no booster choice below 16")
	assert_ne(String((o.scene as Control).call("_current_page")), "pre")
	assert_eq(s.state, LevelSession.PLAYING, "the new attempt is running at once")
	assert_ne(s.attempt.seed_value, seed_before, "new seed")
	assert_eq(s.moves_left(), moves_full, "full moves")
	R9.cleanup(o.path)


func test_IR313_8_level_15_restart_shows_no_choice() -> void:
	var o: Dictionary = await _open(15)
	await _restart(o)
	assert_false(bool((o.scene as Control).get("_choosing")), "no choice at 15")
	assert_eq(_session(o).state, LevelSession.PLAYING)
	assert_eq(_session(o).lives(), 4)
	R9.cleanup(o.path)


# ---- IR-313 test 6

func test_IR313_6_level_18_restart_opens_the_choice_all_off_and_pays_nothing() -> void:
	var o: Dictionary = await _open(18, {}, ["rocket"])
	var s: LevelSession = _session(o)
	var save: SaveService = _save_of(o)
	assert_eq(save.coins(), 350, "Rocket paid at the first start")
	assert_eq(_count(s, ["rocket_row", "rocket_col"]), 1)
	await _restart(o)
	assert_eq(s.lives(), 4, "the life is used up as for Quit")
	var log: Array = save.attempt_log()
	assert_true(bool((log.back() as Dictionary).get("quit", false)), "logged as a quit")
	assert_true(_choice_open(o), "the booster choice is open")
	assert_ne(s.state, LevelSession.PLAYING, "no attempt runs while the choice is open")
	assert_false(((o.scene as Control).get("home_view") as Control).visible, "not sent home")
	_all_off(o)
	assert_eq(save.coins(), 350, "nothing is paid while the choice is open")
	await get_tree().process_frame
	assert_true(_choice_open(o), "still open a frame later (nothing starts by itself)")
	assert_eq(save.coins(), 350)
	R9.cleanup(o.path)


# ---- IR-313 test 7

func test_IR313_7_pick_crane_then_start_pays_150_no_refund_for_the_old_rocket() -> void:
	var o: Dictionary = await _open(18, {}, ["rocket"])
	var s: LevelSession = _session(o)
	var save: SaveService = _save_of(o)
	var seed_before: int = s.attempt.seed_value
	var moves_full: int = s.moves_left()
	await _restart(o)
	(o.scene as Control).call("_on_pre_toggle", "crane")
	assert_eq(save.coins(), 350, "turning an item on pays nothing yet")
	(o.scene as Control).call("_on_pre_start")
	await get_tree().process_frame
	assert_eq(s.state, LevelSession.PLAYING, "Start begins the new attempt")
	assert_false(bool((o.scene as Control).get("_choosing")))
	assert_eq(save.coins(), 200, "Crane 150 paid; the Rocket paid before is not refunded")
	assert_eq(_count(s, ["crane"]), 1, "one Crane")
	assert_eq(_count(s, ["rocket_row", "rocket_col"]), 0, "no Rocket")
	assert_eq(_count(s, ["firecracker"]), 0)
	assert_eq(s.moves_left(), moves_full, "full moves")
	assert_ne(s.attempt.seed_value, seed_before, "new seed")
	R9.cleanup(o.path)


func test_IR313_7b_starting_with_nothing_on_is_allowed_and_free() -> void:
	var o: Dictionary = await _open(18, {}, ["rocket"])
	var s: LevelSession = _session(o)
	var save: SaveService = _save_of(o)
	await _restart(o)
	(o.scene as Control).call("_on_pre_start")
	await get_tree().process_frame
	assert_eq(s.state, LevelSession.PLAYING)
	assert_eq(save.coins(), 350, "nothing paid")
	assert_eq(BB.find_kinds(s.board(), ["rocket_row", "rocket_col", "firecracker", "crane"]).size(), 0, "no special placed")
	R9.cleanup(o.path)


func test_IR313_7c_all_three_picks_cost_450_on_the_restart_choice() -> void:
	var o: Dictionary = await _open(18, {"coins": 1000}, [])
	var save: SaveService = _save_of(o)
	await _restart(o)
	for item in ITEMS:
		(o.scene as Control).call("_on_pre_toggle", item)
	(o.scene as Control).call("_on_pre_start")
	await get_tree().process_frame
	assert_eq(save.coins(), 550, "3 x 150 paid once")
	assert_eq(_count(_session(o), ["rocket_row", "rocket_col", "firecracker", "crane"]), 3)
	R9.cleanup(o.path)


# ---- IR-313 test 8

func test_IR313_8_level_16_restart_shows_the_choice() -> void:
	var o: Dictionary = await _open(16)
	await _restart(o)
	assert_true(_choice_open(o), "level 16 is the first level with a choice")
	assert_eq(_session(o).lives(), 4)
	_all_off(o)
	R9.cleanup(o.path)


func test_IR313_8_level_25_finale_restart_loses_no_life_and_the_choice_shows() -> void:
	var o: Dictionary = await _open(25)
	await _restart(o)
	assert_eq(_session(o).lives(), 5, "a finale costs no life")
	assert_true(_choice_open(o), "the choice still shows on a finale")
	_all_off(o)
	R9.cleanup(o.path)


func test_IR313_8_level_50_finale_restart_loses_no_life_and_the_choice_shows() -> void:
	if not FileAccess.file_exists("res://levels/level_050.json"):
		pending("levels/level_050.json does not exist yet (levels 41 to 50 are not written); this test runs once the file exists")
		return
	var o: Dictionary = await _open(50)
	await _restart(o)
	assert_eq(_session(o).lives(), 5)
	assert_true(_choice_open(o))
	_all_off(o)
	R9.cleanup(o.path)


func test_IR313_8_level_18_one_life_restart_goes_home_and_no_choice() -> void:
	var o: Dictionary = await _open(18, {"lives": 1})
	var s: LevelSession = _session(o)
	await _restart(o)
	assert_eq(s.lives(), 0, "the life is lost")
	assert_false(bool((o.scene as Control).get("_choosing")), "the choice does not open")
	assert_ne(s.state, LevelSession.PLAYING, "no new attempt")
	assert_true(((o.scene as Control).get("home_view") as Control).visible, "the player goes home (OQ-371 (a))")
	R9.cleanup(o.path)


# ---- OQ-378 DECIDED 29 Dec 2026: the choice opened by Restart ALWAYS has a Back button (the old "no Back button" test is replaced)

func test_OQ378_the_restart_choice_always_has_a_back_button_on_levels_16_to_50() -> void:
	for level in [16, 18, 25]:
		var o: Dictionary = await _open(level)
		await _restart(o)
		assert_true(_choice_open(o), "level %d: the choice is open" % level)
		var b: Button = _back_button(o)
		assert_not_null(b, "level %d: a Back button named PreBackButton shows next to Start" % level)
		if b != null:
			assert_true(b.is_visible_in_tree(), "level %d: Back is visible" % level)
			assert_ne(b.text.strip_edges(), "", "level %d: Back has a label" % level)
		assert_true(_choice_open(o), "the choice still waits")
		R9.cleanup(o.path)


# ---- IR-313 test 9: NO move made before the Restart

func test_IR313_9_no_move_restart_uses_no_life_and_back_goes_home_with_nothing_lost() -> void:
	var o: Dictionary = await _open(18)
	var save: SaveService = _save_of(o)
	var s: LevelSession = _session(o)
	await _pause_restart(o)   # no move made
	assert_eq(save.lives(), 5, "no life is used by a Restart before any move")
	assert_true(_choice_open(o), "the choice opens")
	_all_off(o)
	assert_not_null(_back_button(o), "with a Back button")
	assert_eq(save.coins(), 500, "nothing paid while the choice is open")
	await _press_back(o)
	assert_true(_is_home(o), "Back goes to the home screen")
	assert_eq(_snapshot(save), o.before, "lives 5, coins 500, owned counts, streak, seen marks and the log are exactly as before the attempt (GDD row 97)")
	R9.cleanup(o.path)


func test_IR313_9_no_move_restart_then_start_with_crane_charges_no_life_and_a_later_quit_uses_one() -> void:
	var o: Dictionary = await _open(18)
	var save: SaveService = _save_of(o)
	var s: LevelSession = _session(o)
	var seed_before: int = s.attempt.seed_value
	var moves_full: int = s.moves_left()
	await _pause_restart(o)
	(o.scene as Control).call("_on_pre_toggle", "crane")
	(o.scene as Control).call("_on_pre_start")
	await get_tree().process_frame
	assert_eq(s.state, LevelSession.PLAYING, "Start begins the new attempt")
	assert_eq(save.lives(), 5, "Start charges no life for the Restart")
	assert_eq(save.coins(), 350, "the Crane 150 coins are paid at Start")
	assert_eq(s.moves_left(), moves_full, "full moves")
	assert_ne(s.attempt.seed_value, seed_before, "a new seed")
	assert_true(s.quit())
	assert_eq(save.lives(), 4, "a Quit from the new attempt uses a life as IR-38 says")
	R9.cleanup(o.path)


# ---- IR-313 test 10: one or more moves made before the Restart

func test_IR313_10_one_move_restart_spends_the_life_and_back_goes_home_without_a_second_life() -> void:
	var o: Dictionary = await _open(18, {}, ["rocket"])
	var save: SaveService = _save_of(o)
	assert_eq(save.coins(), 350, "Rocket paid at the first start")
	await _restart(o)
	assert_eq(save.lives(), 4, "the Restart used the life")
	assert_true(_choice_open(o))
	_all_off(o)
	assert_not_null(_back_button(o), "with a Back button")
	await _press_back(o)
	assert_true(_is_home(o), "Back goes home")
	assert_eq(save.lives(), 4, "lives 4, not 3: Back takes no second life")
	assert_eq(save.coins(), 350, "coins 350")
	R9.cleanup(o.path)


func test_IR313_10_one_move_restart_then_start_with_nothing_on_charges_no_second_life() -> void:
	var o: Dictionary = await _open(18, {}, ["rocket"])
	var save: SaveService = _save_of(o)
	var s: LevelSession = _session(o)
	var seed_before: int = s.attempt.seed_value
	var moves_full: int = s.moves_left()
	await _restart(o)
	(o.scene as Control).call("_on_pre_start")
	await get_tree().process_frame
	assert_eq(s.state, LevelSession.PLAYING)
	assert_eq(save.lives(), 4, "no second life")
	assert_eq(save.coins(), 350, "nothing paid")
	assert_ne(s.attempt.seed_value, seed_before, "new seed")
	assert_eq(s.moves_left(), moves_full, "full moves")
	R9.cleanup(o.path)


# ---- IR-313 test 11: the finale

func test_IR313_11_level_25_restart_with_or_without_a_move_shows_the_choice_with_back_and_loses_no_life() -> void:
	for with_move in [false, true]:
		var o: Dictionary = await _open(25)
		var save: SaveService = _save_of(o)
		if with_move:
			await _restart(o)
		else:
			await _pause_restart(o)
		assert_eq(save.lives(), 5, "level 25 (move=%s): a finale costs no life (GDD row 70)" % with_move)
		assert_true(_choice_open(o), "the choice shows")
		assert_not_null(_back_button(o), "with a Back button")
		await _press_back(o)
		assert_true(_is_home(o), "Back goes home")
		assert_eq(save.lives(), 5, "lives unchanged after Back")
		R9.cleanup(o.path)
	var o2: Dictionary = await _open(25)
	await _pause_restart(o2)
	(o2.scene as Control).call("_on_pre_start")
	await get_tree().process_frame
	assert_eq(_session(o2).state, LevelSession.PLAYING, "Start begins the new attempt")
	assert_eq(_save_of(o2).lives(), 5)
	R9.cleanup(o2.path)


# ---- IR-313 test 12: Back, then Play again

func test_IR313_12_no_move_restart_back_then_play_shows_the_normal_choice_and_one_attempt_costs_one_life() -> void:
	var o: Dictionary = await _open(18)
	var save: SaveService = _save_of(o)
	await _pause_restart(o)
	await _press_back(o)
	assert_true(_is_home(o))
	((o.scene as Control).get("home_view") as Node).find_child("PlayButton", true, false).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(_choice_open(o), "Play shows the booster choice as for any Play (IR-95)")
	assert_eq(save.lives(), 5, "lives still 5")
	(o.scene as Control).call("_on_pre_start")
	await get_tree().process_frame
	assert_eq(_session(o).state, LevelSession.PLAYING)
	assert_eq(save.lives(), 5, "starting charges nothing")
	assert_true(_session(o).quit())
	assert_eq(save.lives(), 4, "one attempt, one life: no double charge")
	R9.cleanup(o.path)


# ---- session level (no scene): the same rule through quit() + retry(), the way the scene drives it

func _logic(level: int, coins: int = 500, lives: int = 5) -> LevelSession:
	var s: SaveService = make_save({"next_level": level, "lives": lives, "coins": coins, "seen_beats": ALL_BEATS.duplicate()})
	return LevelSession.new(LevelLoader.level_path(level), s)


func test_IR313_7_logic_quit_pays_nothing_and_the_retry_charges_only_the_new_picks() -> void:
	var s: LevelSession = _logic(18)
	assert_true(s.start({"seed": 7, "pre_boosters": ["rocket"]}), s.last_error)
	assert_eq(s.coins(), 350)
	assert_true(s.quit())
	assert_eq(s.coins(), 350, "no refund for the quit attempt")
	assert_eq(s.lives(), 4)
	assert_true(s.retry({"pre_boosters": ["crane"]}), s.last_error)
	assert_eq(s.coins(), 200)
	assert_eq(s.lives(), 4, "the retry costs no second life")
	assert_eq(_count(s, ["crane"]), 1)
	assert_eq(_count(s, ["rocket_row", "rocket_col"]), 0)
