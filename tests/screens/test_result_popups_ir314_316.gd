# GUT tests for IR-314 (Level won), IR-315 (Out of moves) and IR-316 (Level failed), 28 Dec 2026. Logic level: ResultTexts (src/game/result_texts.gd), pure functions
# that give the texts and numbers of each popup from the one rules constants (GoalTracker win and offer prices, MetaRules lives and price). The popups' pixel look is PENDING
# (see the report). Texts pinned word for word from handoffs/screen-texts-2026-12-29.md section 2 (29 Dec 2026; Kancil speaks on all four). Throwaway saves and a fake clock only. API: tests/API_CONTRACT_b.md C7. Check: run this file with -gselect=test_result_popups_ir314_316.
extends "res://tests/helpers/screen_base.gd"

const RT: String = "res://src/game/result_texts.gd"
const T0: int = 1700000000

class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _clock: FakeClock = FakeClock.new()


func _save(values: Dictionary) -> SaveService:
	var s: SaveService = SaveService.new(scratch_path("res"), Callable(_clock, "read"))
	s.debug_set(values)
	return s


func _win(rockets: int, streak_before: int) -> Dictionary:
	var v: Variant = static_call(RT, "win", [rockets, streak_before])
	return v if v is Dictionary else {}


# ---------------------------------------------------------------- IR-314

func test_IR314_1_a_win_with_three_leftover_moves() -> void:
	var w: Dictionary = _win(3, 0)
	_assert_won_texts(w, "+35 coins")
	assert_eq(String(w.get("breakdown_line", "")), "20 for the win, 15 for 3 finale rockets", "the small line below the button (IR-314 test 1, 29 Dec 2026): 5 x K coins for K rockets")
	assert_eq(int(w.get("rockets", -1)), 3)
	assert_eq(int(w.get("coins_earned", -1)), 35, "20 + 3 x 5")
	assert_eq(int(w.get("coins_earned", -1)), GoalTracker.win_coins(3), "read from the one rules constant")
	assert_eq(String(w.get("button", "")), "Next level")
	assert_eq(String(w.get("coins_line", "")), "+35 coins", "the line shows the coins earned: 20 + 3 x 5")
	# the save rises by the same number
	var s: SaveService = _save({"next_level": 12, "coins": 500, "lives": 5, "seen_beats": ALL_BEATS.duplicate()})
	assert_true(bool(s.start_attempt(12).get("ok", false)))
	s.end_attempt("win", 3)
	assert_eq(s.coins(), 535, "coins in the save rise by 35")


func test_IR314_2_a_win_on_the_last_move_shows_plus_20_and_only_the_win_line() -> void:
	var w: Dictionary = _win(0, 0)
	assert_eq(String(w.get("breakdown_line", "x")), "20 for the win", "0 rockets: the small line is just '20 for the win' (CHANGED 29 Dec 2026, OQ-379 (c))")
	assert_eq(int(w.get("coins_earned", -1)), 20)
	_assert_won_texts(w, "+20 coins")


func test_IR314_2a_a_win_with_one_leftover_move_uses_the_singular_rocket() -> void:
	var w: Dictionary = _win(1, 0)
	assert_eq(String(w.get("breakdown_line", "")), "20 for the win, 5 for 1 finale rocket", "singular 'rocket' for 1 (OQ-380 (h), the engineer's reading)")
	assert_eq(int(w.get("coins_earned", -1)), 25)
	_assert_won_texts(w, "+25 coins")
	# the number on the button equals the coins added, and the line's numbers add up to it
	var line: String = String(w.get("breakdown_line", ""))
	var rx: RegEx = RegEx.new()
	rx.compile("(\\d+) for")
	var sum: int = 0
	for m in rx.search_all(line):
		sum += int(m.get_string(1))
	assert_eq(sum, int(w.get("coins_earned", -1)), "20 + 5 adds up to the amount on the button")
	for r in [0, 2, 3, 4, 5]:
		var wr: Dictionary = _win(r, 0)
		var total: int = 0
		for m in rx.search_all(String(wr.get("breakdown_line", ""))):
			total += int(m.get_string(1))
		assert_eq(total, GoalTracker.win_coins(r), "%d rockets: the line's numbers add up to %d" % [r, GoalTracker.win_coins(r)])
		assert_eq(String(wr.get("coins_line", "")), "+%d coins" % GoalTracker.win_coins(r))


func test_IR314_3_the_win_streak_bar() -> void:
	var full: Dictionary = _win(0, 5)
	assert_eq(int(full.get("streak_filled", -1)), 6, "the bar is full after the 6th win")
	assert_eq(int(full.get("streak_total", -1)), MetaRules.STREAK_FOR_CHEST, "6 wins in a row give a chest (read from MetaRules)")
	assert_true(bool(full.get("chest", false)), "the chest is announced for the next board")
	var first: Dictionary = _win(0, 0)
	assert_eq(int(first.get("streak_filled", -1)), 1)
	assert_false(bool(first.get("chest", true)))
	var s: SaveService = _save({"next_level": 21, "streak": 5, "coins": 500, "lives": 5})
	assert_true(bool(s.start_attempt(21).get("ok", false)))
	s.end_attempt("win", 0)
	assert_true(s.chest_waiting(), "the save agrees: the chest waits")
	assert_eq(s.streak(), 0, "streak 0 after the chest drops")


func _assert_won_texts(w: Dictionary, coins_line: String) -> void:
	assert_eq(String(w.get("title", "")), "Level won!")
	assert_eq(String(w.get("quip", "")), "Told you there was a way.")
	assert_eq(String(w.get("hero", "")), "Kancil", "Kancil speaks on every result pop-up")
	assert_eq(String(w.get("coins_line", "")), coins_line)


func _assert_offer_texts(o: Dictionary) -> void:
	assert_eq(String(o.get("title", "")), "Out of moves")
	assert_eq(String(o.get("quip", "")), "So close. Want a few more moves?")
	assert_eq(String(o.get("hero", "")), "Kancil")


func test_IR314_4_the_popup_holds_a_hero_picture_and_one_of_the_heros_quips() -> void:
	var w: Dictionary = _win(2, 1)
	_assert_won_texts(w, "+30 coins")
	var key: String = String(w.get("hero_key", ""))
	assert_true(key.begins_with("HERO_kancil"), "a Kancil picture key (got '%s')" % key)
	assert_true(CharacterArt.has_art(key), "the picture loads")
	assert_ne(String(w.get("quip", "")), "", "a quip")
	var pool: Variant = static_call(RT, "quip_pool", ["win"])
	if pool is Array:
		assert_true((pool as Array).has(w.get("quip")), "the quip is one of the hero lines (not typed in the popup)")


# ---------------------------------------------------------------- IR-315

func _offer(index: int, coins: int) -> Dictionary:
	var v: Variant = static_call(RT, "offer", [index, coins])
	return v if v is Dictionary else {}


func test_IR315_1_first_offer_costs_300() -> void:
	var o: Dictionary = _offer(1, 500)
	assert_eq(String(o.get("buy_text", "")), "+5 moves")
	assert_eq(String(o.get("price_text", "")), "300 coins")
	_assert_offer_texts(o)
	assert_eq(String(o.get("count_line", "")), "Continue 1 of 5")
	assert_eq(String(o.get("decline_text", "")), "Give up")
	assert_true(bool(o.get("buy_enabled", false)))
	assert_eq(int(o.get("price", 0)), GoalTracker.FIRST_OFFER_PRICE, "from the tracker's constant")


func test_IR315_1b_buying_leaves_200_coins_and_five_more_moves() -> void:
	var s: SaveService = _save({"next_level": 12, "coins": 500, "lives": 5, "seen_beats": ALL_BEATS.duplicate()})
	var sess: LevelSession = LevelSession.new(LevelLoader.level_path(12), s)
	assert_true(sess.start({"seed": 7}), sess.last_error)
	sess.attempt.board.moves = 0
	sess.attempt.tracker.moves_ran_out(sess.attempt.board)
	sess.state = LevelSession.OFFER
	assert_eq(sess.offer_price(), 300)
	assert_true(sess.accept_offer())
	assert_eq(sess.coins(), 200)
	assert_eq(sess.moves_left(), 5)


func test_IR315_2_later_offers_cost_500_up_to_the_fifth() -> void:
	for k in [2, 3, 4, 5]:
		var o: Dictionary = _offer(k, 900)
		assert_eq(String(o.get("buy_text", "")), "+5 moves", "offer %d" % k)
		assert_eq(String(o.get("price_text", "")), "500 coins", "offer %d" % k)
		assert_eq(String(o.get("count_line", "")), "Continue %d of 5" % k)
	assert_eq(_offer(6, 900), {}, "there is no sixth offer (IR-37)")


func test_IR315_3_with_too_few_coins_the_buy_button_is_greyed_with_a_line() -> void:
	var o: Dictionary = _offer(1, 299)
	assert_false(bool(o.get("buy_enabled", true)), "greyed")
	assert_eq(String(o.get("short_line", "")), "You have less than 300 coins")
	assert_eq(String(o.get("decline_text", "")), "Give up", "the player can only give up")
	var rich: Dictionary = _offer(1, 300)
	assert_true(bool(rich.get("buy_enabled", false)), "exactly 300 coins can pay")
	assert_eq(String(rich.get("short_line", "x")), "")
	var later: Dictionary = _offer(2, 499)
	assert_eq(String(later.get("short_line", "")), "You have less than 500 coins")


# ---------------------------------------------------------------- IR-316

func _fail_info(s: SaveService) -> Dictionary:
	var v: Variant = static_call(RT, "fail", [s])
	return v if v is Dictionary else {}


func test_IR316_1_a_fail_with_lives_left() -> void:
	var s: SaveService = _save({"next_level": 12, "lives": 5, "coins": 500, "seen_beats": ALL_BEATS.duplicate()})
	assert_true(bool(s.start_attempt(12).get("ok", false)))
	s.end_attempt("fail")
	var f: Dictionary = _fail_info(s)
	assert_eq(String(f.get("lives_line", "")), "4 / 5")
	assert_eq(String(f.get("try_again_text", "")), "Try again")
	assert_eq(String(f.get("home_text", "")), "Home")
	assert_eq(String(f.get("title", "")), "Level failed")
	assert_eq(String(f.get("quip", "")), "Every good trick needs a second try.")
	assert_eq(String(f.get("hero", "")), "Kancil")
	assert_false(bool(f.get("no_lives", true)))
	assert_true(String(f.get("hero_key", "")).begins_with("HERO_kancil"), "the hero in the try-again pose")
	assert_ne(String(f.get("quip", "")), "")


func test_IR316_2_a_fail_that_takes_lives_to_zero() -> void:
	var s: SaveService = _save({"next_level": 12, "lives": 1, "coins": 500, "seen_beats": ALL_BEATS.duplicate()})
	assert_true(bool(s.start_attempt(12).get("ok", false)))
	s.end_attempt("fail")
	var f: Dictionary = _fail_info(s)
	assert_true(bool(f.get("no_lives", false)))
	assert_eq(String(f.get("title", "")), "No lives left")
	assert_eq(String(f.get("quip", "")), "Rest a little. A life comes back every 20 minutes.")
	assert_eq(String(f.get("home_text", "")), "Home")
	assert_eq(String(f.get("hero", "")), "Kancil")
	assert_eq(String(f.get("refill_text", "")), "Refill all lives, %d coins" % MetaRules.BUY_LIVES_PRICE, "built from the one constant")
	assert_eq(String(f.get("lives_line", "")), "0 / 5")
	assert_eq(String(f.get("countdown_text", "")), "20:00", "20 minutes from the loss")
	assert_eq(int(f.get("refill_price", 0)), MetaRules.BUY_LIVES_PRICE, "the GDD price from the one constant")
	assert_true(String(f.get("refill_text", "")).contains("150"), "the refill button is labelled with 150 coins (got '%s')" % f.get("refill_text"))
	_clock.now = T0 + 90
	assert_eq(String(_fail_info(s).get("countdown_text", "")), "18:30", "the countdown runs")


func test_IR316_3_refill_with_150_coins_works_with_149_it_is_refused() -> void:
	var rich: SaveService = _save({"next_level": 12, "lives": 0, "coins": 150})
	var r: Dictionary = rich.buy_all_lives()
	assert_true(bool(r.get("ok", false)))
	assert_eq(rich.lives(), 5)
	assert_eq(rich.coins(), 0)
	var poor: SaveService = _save({"next_level": 12, "lives": 0, "coins": 149})
	var p: Dictionary = poor.buy_all_lives()
	assert_false(bool(p.get("ok", true)), "refused")
	assert_eq(poor.coins(), 149, "charges nothing")
	assert_eq(poor.lives(), 0)


func test_IR316_4_the_popup_scene_holds_no_price_literal() -> void:
	var src: String = FileAccess.get_file_as_string("res://scenes/greybox/greybox_popups.gd")
	var rx: RegEx = RegEx.new()
	rx.compile("\"[^\"\\n]*\\b(150|300|500)\\b[^\"\\n]*\"")
	var hits: Array[String] = []
	for m in rx.search_all(src):
		hits.append(m.get_string())
	assert_eq(hits, [] as Array[String], "no price typed in the popups script: they come from the one rules constants")


func test_IR315_4_the_offer_popup_texts_hold_for_every_offer() -> void:
	for k in [1, 2, 3, 4, 5]:
		_assert_offer_texts(_offer(k, 900))
	assert_eq(int(_offer(1, 900).get("price", 0)), 300)
	assert_eq(int(_offer(2, 900).get("price", 0)), 500, "500 from the 2nd offer")
