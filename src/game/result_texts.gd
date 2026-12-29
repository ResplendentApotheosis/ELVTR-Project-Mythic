# The words and numbers of the three result pop-ups (IR-314 Level won, IR-315 Out of moves, IR-316 Level failed), as pure functions.
# Every price and count is read from the rules constants (GoalTracker, MetaRules); the quips come from data/ui/result_quips.json. No price is typed in a script.
# Check: run tests/screens/test_result_popups_ir314_316.gd with -gselect=test_result_popups_ir314_316.
class_name ResultTexts
extends RefCounted

const QUIPS_FILE: String = "res://data/ui/result_quips.json"


## The Level won pop-up. `streak_before` = the win streak before this win.
static func win(finale_rockets: int, streak_before: int) -> Dictionary:
	var base: int = GoalTracker.win_coins(0)
	var each: int = GoalTracker.win_coins(1) - base
	var pool: Array = quip_pool("win")
	var filled: int = streak_before + 1
	return {
		"level_line": "Level won +%d" % base,
		"bonus_line": "%d bonus rockets +%d each" % [finale_rockets, each] if finale_rockets > 0 else "",
		"rockets": finale_rockets,
		"coins_earned": GoalTracker.win_coins(finale_rockets),
		"streak_filled": filled,
		"streak_total": MetaRules.STREAK_FOR_CHEST,
		"chest": filled >= MetaRules.STREAK_FOR_CHEST,
		"button": "Next level",
		"hero_key": _hero("win"),
		"quip": String(pool[streak_before % pool.size()]) if not pool.is_empty() else "",
	}


## The Out of moves pop-up for offer number `index` (1 to 5) when the player holds `coins`; {} after the last offer.
static func offer(index: int, coins: int) -> Dictionary:
	if index < 1 or index > GoalTracker.MAX_OFFERS:
		return {}
	var price: int = GoalTracker.FIRST_OFFER_PRICE if index == 1 else GoalTracker.LATER_OFFER_PRICE
	var can_pay: bool = coins >= price
	return {
		"buy_text": "+%d moves for %d coins" % [GoalTracker.OFFER_MOVES, price],
		"count_line": "Offer %d of %d" % [index, GoalTracker.MAX_OFFERS],
		"decline_text": "No thanks",
		"buy_enabled": can_pay,
		"short_line": "" if can_pay else "You have less than %d coins" % price,
		"price": price,
	}


## The fixed words of the Level failed pop-up (the buttons), which do not depend on the save.
static func fail_labels() -> Dictionary:
	return {
		"try_again_text": "Try again",
		"home_text": "Back to home",
		"refill_price": MetaRules.BUY_LIVES_PRICE,
		"refill_text": "Buy all %d lives for %d coins" % [MetaRules.MAX_LIVES, MetaRules.BUY_LIVES_PRICE],
	}


## The Level failed / No lives left pop-up, read from the save after the attempt ended.
static func fail(save: SaveService) -> Dictionary:
	var lives: int = save.lives()
	var none: bool = lives <= 0 and not save.unlimited_lives_active()
	var left: int = save.seconds_to_next_life()
	var pool: Array = quip_pool("fail")
	var out: Dictionary = fail_labels()
	out.merge({
		"lives_line": "%d / %d" % [lives, MetaRules.MAX_LIVES],
		"no_lives": none,
		"title_line": "No lives left" if none else "Level failed",
		"countdown_text": "%02d:%02d" % [left / 60, left % 60],
		"hero_key": _hero("fail"),
		"quip": String(pool[lives % pool.size()]) if not pool.is_empty() else "",
	})
	return out


## All the quips of a kind ("win" or "fail").
static func quip_pool(kind: String) -> Array:
	var section: Dictionary = _section(kind)
	return section.get("lines", []) if section.get("lines") is Array else []


static func _hero(kind: String) -> String:
	return String(_section(kind).get("hero", "HERO_kancil_idle"))


static func _section(kind: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(QUIPS_FILE))
	if data is Dictionary and (data as Dictionary).get(kind) is Dictionary:
		return (data as Dictionary).get(kind)
	return {}
