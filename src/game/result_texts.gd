# The words and numbers of the four result pop-ups (IR-314 Level won, IR-315 Out of moves, IR-316 Level failed / No lives left), as pure functions.
# Kancil speaks on all of them. Prices and counts are read from the rules constants (GoalTracker, MetaRules); his lines come from data/ui/result_quips.json.
# Check: run tests/screens/test_result_popups_ir314_316.gd with -gselect=test_result_popups_ir314_316.
class_name ResultTexts
extends RefCounted

const QUIPS_FILE: String = "res://data/ui/result_quips.json"


## The Level won pop-up. `streak_before` = the win streak before this win.
static func win(finale_rockets: int, streak_before: int) -> Dictionary:
	var base: int = GoalTracker.win_coins(0)
	var each: int = GoalTracker.win_coins(1) - base
	var earned: int = GoalTracker.win_coins(finale_rockets)
	var filled: int = streak_before + 1
	return {
		"title": "Level won!",
		"quip": _line("win"),
		"hero": hero_name(),
		"coins_line": "+%d coins" % earned,
		"breakdown_line": _breakdown(finale_rockets, base, each),
		"rockets": finale_rockets,
		"coins_earned": earned,
		"streak_filled": filled,
		"streak_total": MetaRules.STREAK_FOR_CHEST,
		"chest": filled >= MetaRules.STREAK_FOR_CHEST,
		"button": "Next level",
		"hero_key": _hero("win"),
	}


## The Out of moves pop-up for offer number `index` (1 to 5) when the player holds `coins`; {} after the last offer.
static func offer(index: int, coins: int) -> Dictionary:
	if index < 1 or index > GoalTracker.MAX_OFFERS:
		return {}
	var price: int = GoalTracker.FIRST_OFFER_PRICE if index == 1 else GoalTracker.LATER_OFFER_PRICE
	var can_pay: bool = coins >= price
	return {
		"title": "Out of moves",
		"quip": _line("offer"),
		"hero": hero_name(),
		"hero_key": _hero("offer"),
		"buy_text": "+%d moves" % GoalTracker.OFFER_MOVES,
		"price_text": "%d coins" % price,
		"count_line": "Continue %d of %d" % [index, GoalTracker.MAX_OFFERS],
		"decline_text": "Give up",
		"buy_enabled": can_pay,
		"short_line": "" if can_pay else "You have less than %d coins" % price,
		"price": price,
	}


## The fixed words of the Level failed pop-up (the buttons), which do not depend on the save.
static func fail_labels() -> Dictionary:
	return {
		"try_again_text": "Try again",
		"home_text": "Home",
		"refill_price": MetaRules.BUY_LIVES_PRICE,
		"refill_text": "Refill all lives, %d coins" % MetaRules.BUY_LIVES_PRICE,
	}


## The Level failed / No lives left pop-up, read from the save after the attempt ended.
static func fail(save: SaveService) -> Dictionary:
	var lives: int = save.lives()
	var none: bool = lives <= 0 and not save.unlimited_lives_active()
	var left: int = save.seconds_to_next_life()
	var kind: String = "no_lives" if none else "fail"
	var out: Dictionary = fail_labels()
	out.merge({
		"lives_line": "%d / %d" % [lives, MetaRules.MAX_LIVES],
		"no_lives": none,
		"title": "No lives left" if none else "Level failed",
		"quip": _line(kind),
		"hero": hero_name(),
		"countdown_text": "%02d:%02d" % [left / 60, left % 60],
		"hero_key": _hero(kind),
	})
	return out


## All the quips of a kind ("win", "offer", "fail" or "no_lives").
static func quip_pool(kind: String) -> Array:
	var section: Dictionary = _section(kind)
	return section.get("lines", []) if section.get("lines") is Array else []


## The hero who speaks on every result pop-up.
static func hero_name() -> String:
	return String(_data().get("hero_name", ""))


static func _line(kind: String) -> String:
	var pool: Array = quip_pool(kind)
	return String(pool[0]) if not pool.is_empty() else ""


static func _hero(kind: String) -> String:
	return String(_section(kind).get("hero", "HERO_kancil_idle"))


static func _data() -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(QUIPS_FILE))
	return data if data is Dictionary else {}


static func _section(kind: String) -> Dictionary:
	var section: Variant = _data().get(kind)
	return section if section is Dictionary else {}


## "20 for the win, 15 for 3 finale rockets"; just "20 for the win" with no rockets.
static func _breakdown(rockets: int, base: int, each: int) -> String:
	var line: String = "%d for the win" % base
	if rockets > 0:
		line += ", %d for %d finale rocket%s" % [each * rockets, rockets, "" if rockets == 1 else "s"]
	return line
