# The player's save: progress, coins, lives, boosters, streak chest, fragments, story beats, logs (IR-78 to IR-87).
# Every change is written at once; an attempt left open (app killed) ends as a quit on the next open (IR-38).
# Time comes from the clock Callable. A refused start or purchase returns {"ok": false, "reason": ...}, no change.
# Check: run the GUT suite; tests/save_service/ must pass.
class_name SaveService
extends RefCounted

var _path: String
var _clock: Callable
var _data: Dictionary
var _tracker: GoalTracker = null   # the open attempt's tracker; its coins are the live balance
var _before_start: Dictionary = {}   # the save just before start_attempt changed it (cancel_attempt puts it back)


func _init(save_path: String, clock: Callable) -> void:
	_path = save_path
	_clock = clock
	_data = SaveFile.read(_path)
	if SaveFile.last_read_migrated:
		_save()   # an older file is migrated once and written back (IR-120)
	var open: Dictionary = _data.open_attempt
	if not open.is_empty():
		_finish_attempt(int(open.get("level", 0)), bool(open.get("first_try", false)), "quit", 0)


# ---------------------------------------------------------------- progress and attempts (IR-79, IR-38, IR-86)

func next_level() -> int:
	return int(_data.level)


func can_start(level: int) -> bool:
	if level < 1 or level > MetaRules.LAST_LEVEL or level != next_level():
		return false
	return lives() > 0 or unlimited_lives_active() or GoalTracker.FINALE_LEVELS.has(level)


func retry_choices(level: int) -> Array:
	return ["retry"] if can_start(level) else ["wait", "buy_lives"]


## Opens an attempt. Refused ({"ok": false, "reason": ...}) changes nothing. Accepted returns
## {"ok": true, "first_try": bool, "pre_specials": Array} for LevelLoader (IR-77).
## `tracker` may be null: the board is built after the save says yes, then bind_tracker(tracker) is called.
func start_attempt(level: int, tracker: GoalTracker = null, pre_boosters: Array = []) -> Dictionary:
	var reason: String = _start_refusal(level, pre_boosters)
	if reason != "":
		return {"ok": false, "reason": reason}
	_before_start = _data.duplicate(true)   # kept in memory only, for cancel_attempt (IR-88)
	_unlock_boosters(level)
	var pre_specials: Array = []
	for item in MetaRules.PRE_ITEMS:   # fixed order, whatever order the caller listed them (owner decision, 5 Dec 2026, OQ-136)
		if pre_boosters.has(item):
			if pre_owned(item) > 0:
				_data.pre_owned[item] = pre_owned(item) - 1
			else:
				_data.coins = coins() - MetaRules.PRE_BOOSTER_PRICE
			pre_specials.append(item)
	if bool(_data.chest_waiting):
		_data.chest_waiting = false
		pre_specials.append_array(MetaRules.CHEST_SPECIALS)
	var first_try: bool = not (_data.tried_levels as Array).has(level)
	if first_try:
		(_data.tried_levels as Array).append(level)
	_data.open_attempt = {"level": level, "first_try": first_try}
	_tracker = null
	_save()
	if tracker != null:
		bind_tracker(tracker)
	return {"ok": true, "first_try": first_try, "pre_specials": pre_specials}


## Links the open attempt's tracker to the save: from now on its coins are the live balance (a continue
## spends them there). Gives the tracker the save's lives and coins at once.
func bind_tracker(tracker: GoalTracker) -> void:
	_tracker = tracker
	if tracker == null:
		return
	tracker.lives = lives()
	tracker.coins = coins()


## Writes the open attempt's coins (the tracker's, after a continue) into the save.
func sync_attempt() -> void:
	if _data.open_attempt.is_empty():
		return
	_take_tracker_coins()
	_save()


## Ends the open attempt: "win", "fail" or "quit". Does nothing if no attempt is open.
func end_attempt(outcome: String, finale_rockets: int = 0) -> void:
	var open: Dictionary = _data.open_attempt
	if open.is_empty():
		return
	_take_tracker_coins()
	var tracker: GoalTracker = _tracker
	_finish_attempt(int(open.level), bool(open.first_try), outcome, finale_rockets)
	if tracker != null:
		tracker.lives = lives()
		tracker.coins = coins()


## IR-88: the open attempt's board failed to build, so the attempt is cancelled with no penalty: no life
## lost, the level not marked as tried, streak kept, nothing logged, the open-attempt mark cleared.
## Does nothing if no attempt is open.
## PROVISIONAL (waits on OQ-97): it puts back the WHOLE save as it was just before start_attempt, so a
## pre-level booster use (or its 150 coins), a waiting streak chest and a hero booster unlocked by this
## start come back too (OQ-97 Option A). If the owner picks Option B, restore only lives, the tried mark,
## streak, logs and the open-attempt mark here.
func cancel_attempt() -> void:
	if _data.open_attempt.is_empty():
		return
	if _before_start.is_empty():
		# no snapshot (should not happen): at least undo the "tried" mark and close the attempt
		var open: Dictionary = _data.open_attempt
		if bool(open.get("first_try", false)):
			(_data.tried_levels as Array).erase(int(open.get("level", 0)))
		_data.open_attempt = {}
	else:
		_data = _before_start
	_before_start = {}
	_tracker = null
	_save()


# ---------------------------------------------------------------- coins and lives (IR-80, IR-81)

func coins() -> int:
	return int(_data.coins)


## Buys all 5 lives for 150 coins. Returns {"ok": true}, or {"ok": false, "reason": String, "message": String}
## with nothing changed: "already_full" at 5 lives (IR-81), "not_enough_coins" below 150 coins (IR-80).
func buy_all_lives() -> Dictionary:
	if lives() >= MetaRules.MAX_LIVES:
		return {"ok": false, "reason": "already_full", "message": "You already have 5 lives"}
	if coins() < MetaRules.BUY_LIVES_PRICE:
		return {"ok": false, "reason": "not_enough_coins", "message": "Not enough coins"}
	_data.coins = coins() - MetaRules.BUY_LIVES_PRICE
	LivesClock.fill(_data)
	(_data.life_log as Array).append("lives_bought")
	_save()
	return {"ok": true}


func lives() -> int:
	if LivesClock.refresh(_data, _now()):
		_save()
	return int(_data.lives)


func unlimited_lives_active() -> bool:
	return _now() < int(_data.unlimited_until)


## Seconds until the next life comes back (1 to 1200); 0 at 5 lives or while unlimited lives run.
## Read only (the home screen shows it, IR-107).
func seconds_to_next_life() -> int:
	if lives() >= MetaRules.MAX_LIVES or unlimited_lives_active():
		return 0
	var started: int = int(_data.refill_started_at)
	if started <= 0:
		return 0
	return clampi(MetaRules.REFILL_SECONDS - (_now() - started), 0, MetaRules.REFILL_SECONDS)


# ---------------------------------------------------------------- hero and pre-level boosters (IR-82, IR-83)

func hero_unlocked(booster: String) -> bool:
	return (_data.boosters_unlocked as Array).has(booster)


## IR-118: stored uses left (0 to 3). 0 for a locked booster or one never granted.
func booster_uses(id: String) -> int:
	return clampi(int(_data.booster_uses.get(id, 0)), 0, MetaRules.STORED_USES_ON_UNLOCK)


## IR-117: sets the count to 3 if the booster has no entry yet. A second call changes nothing.
func grant_booster(id: String) -> void:
	if not MetaRules.HERO_BOOSTERS.has(id) or (_data.booster_uses as Dictionary).has(id):
		return
	_data.booster_uses[id] = MetaRules.STORED_USES_ON_UNLOCK
	_save()


## IR-118: takes one stored use. False (nothing changes) at 0, for a locked booster (it has no count) or an unknown one. Never touches coins.
func spend_booster_use(id: String) -> bool:
	if booster_uses(id) <= 0:
		return false
	_data.booster_uses[id] = booster_uses(id) - 1
	_save()
	return true


func is_booster_tutorial_done(id: String) -> bool:
	return (_data.booster_tutorial_done as Array).has(id)


func mark_booster_tutorial_done(id: String) -> void:
	if not is_booster_tutorial_done(id):
		(_data.booster_tutorial_done as Array).append(id)
		_save()


## IR-118: a stored use first (no coins, even at 0 coins), else the price in coins.
## False (nothing changes) when locked or short of coins.
func use_hero_booster(booster: String) -> bool:
	if not _data.open_attempt.is_empty():
		_take_tracker_coins()
	var ok: bool = false
	if not hero_unlocked(booster) or not MetaRules.HERO_BOOSTERS.has(booster):
		ok = false
	elif spend_booster_use(booster):
		ok = true
	else:
		var price: int = int(MetaRules.HERO_BOOSTERS[booster].price)
		if coins() >= price:
			_data.coins = coins() - price
			ok = true
	_save()
	if _tracker != null and not _data.open_attempt.is_empty():
		_tracker.coins = coins()
	return ok


func pre_boosters_unlocked() -> bool:
	return bool(_data.pre_boosters_unlocked)


## How many of this item the player owns (0 in the MVP). Spent before coins at attempt start.
func pre_owned(item: String) -> int:
	return int(_data.pre_owned.get(item, 0))


# ---------------------------------------------------------------- streak, fragments, logs, story (IR-84 to IR-87)

func streak() -> int:
	return int(_data.streak)


func chest_waiting() -> bool:
	return bool(_data.chest_waiting)


func fragments(guardian: String) -> int:
	return int(_data.fragments.get(guardian, 0))


func restored() -> Array:
	return (_data.restored as Array).duplicate()


func attempt_log() -> Array:
	return (_data.attempt_log as Array).duplicate(true)


func life_log() -> Array:
	return (_data.life_log as Array).duplicate()


func should_play_story_beat(level: int) -> bool:
	return MetaRules.STORY_BEAT_LEVELS.has(level) and not (_data.seen_beats as Array).has(level)


func mark_story_beat_seen(level: int) -> void:
	var seen: Array = _data.seen_beats
	if not seen.has(level):
		seen.append(level)
		seen.sort()
		_save()


func seen_story_beats() -> Array:
	return (_data.seen_beats as Array).duplicate()


# ---------------------------------------------------------------- tutorial prompts already shown (IR-125)

func is_tutorial_seen(id: String) -> bool:
	return (_data.tutorial_seen as Array).has(id)


## Written at once; a second call for the same id changes nothing.
func mark_tutorial_seen(id: String) -> void:
	if is_tutorial_seen(id):
		return
	(_data.tutorial_seen as Array).append(id)
	_save()


func tutorial_seen_ids() -> Array:
	return (_data.tutorial_seen as Array).duplicate()


# ---------------------------------------------------------------- player settings (IR-174)

## A player setting, e.g. "pangolin_bubble". A missing key reads as its default (true).
func setting(key: String) -> Variant:
	var map: Dictionary = _data.settings
	if map.has(key):
		return map[key]
	return SaveFile.DEFAULT_SETTINGS.get(key, true)


## Written at once.
func set_setting(key: String, value: Variant) -> void:
	(_data.settings as Dictionary)[key] = value
	_save()


# ---------------------------------------------------------------- test seam (not for game code)

## Sets the listed fields and writes the save. Keys: tests/API_CONTRACT.md section 12.9.
func debug_set(values: Dictionary) -> void:
	for key in values:
		var v: Variant = values[key]
		match key:
			"next_level":
				_data.level = int(v)
				_data.open_attempt = {}   # jumping to a level drops any attempt left open on another one
				_tracker = null
			"coins": _data.coins = int(v)
			"lives":
				_data.lives = int(v)
				_data.refill_started_at = _now() if int(v) < MetaRules.MAX_LIVES else 0
			"refill_started_at": pass   # applied after "lives", below
			"unlimited_until": _data.unlimited_until = int(v)
			"streak": _data.streak = int(v)
			"chest_waiting": _data.chest_waiting = bool(v)
			"fragments_rat": _data.fragments.rat = int(v)
			"restored": _data.restored = (v as Array).duplicate()
			"hero_unlocked":
				# a debug-unlocked booster: 0 stored uses, tutorial done (unless the same call says otherwise, below)
				_data.boosters_unlocked = (v as Array).duplicate()
				var kept: Dictionary = {}
				for b in _data.boosters_unlocked:
					kept[b] = 0
				_data.booster_uses = kept
				_data.booster_tutorial_done = (v as Array).duplicate()
			"booster_uses", "booster_tutorial_done": pass   # applied after "hero_unlocked", below
			"pre_unlocked": _data.pre_boosters_unlocked = bool(v)
			"pre_owned":
				for b in v:
					_data.pre_owned[b] = int(v[b])
			"tutorial_seen": _data.tutorial_seen = (v as Array).duplicate()
			"seen_beats":
				_data.seen_beats = (v as Array).duplicate()
				(_data.seen_beats as Array).sort()
			_: push_error("SaveService.debug_set: unknown key '%s'" % key)
	if values.has("booster_uses"):
		var uses: Dictionary = values.booster_uses
		if values.has("hero_unlocked"):
			for b in (_data.booster_uses as Dictionary).keys():
				_data.booster_uses[b] = 0
		for b in uses:
			_data.booster_uses[b] = clampi(int(uses[b]), 0, MetaRules.STORED_USES_ON_UNLOCK)
	if values.has("booster_tutorial_done"):
		_data.booster_tutorial_done = (values.booster_tutorial_done as Array).duplicate()
	if values.has("refill_started_at"):
		_data.refill_started_at = int(values.refill_started_at)
	_save()


## DEBUG BUILDS ONLY (IR-113): lives back to 5 and the refill countdown cleared. Free, not logged as a purchase;
## coins, streak, next level and unlimited lives stay as they are. LevelSession checks the debug gate before calling.
func debug_refill_lives() -> void:
	_data.lives = MetaRules.MAX_LIVES
	_data.refill_started_at = 0
	_save()


## IR-341: Start over. Makes this save a brand-new player's, keeping the whole old settings dictionary. An open attempt is dropped
## (not logged as a quit). ONE write. Its only caller is HomeScreen.start_over.
func reset_progress() -> void:
	var kept: Dictionary = (_data.get("settings", {}) as Dictionary).duplicate(true)
	_data = SaveFile.new_save()
	_data.settings = kept
	_tracker = null
	_before_start = {}
	_save()


# ---------------------------------------------------------------- helpers

func _now() -> int:
	return int(_clock.call())


func _save() -> void:
	SaveFile.write(_path, _data)


func _take_tracker_coins() -> void:
	if _tracker != null:
		_data.coins = _tracker.coins


## Why a start is refused, or "" when it can go ahead.
func _start_refusal(level: int, pre_boosters: Array) -> String:
	if not _data.open_attempt.is_empty():
		return "attempt_open"
	if not can_start(level):
		return "cannot_start"
	if pre_boosters.is_empty():
		return ""
	var cost: int = 0
	for i in pre_boosters.size():
		var item: String = String(pre_boosters[i])
		if not MetaRules.PRE_ITEMS.has(item):
			return "unknown_pre_booster"
		if pre_boosters.find(item) != i:
			return "duplicate_pre_booster"   # owner decision, 5 Dec 2026, OQ-136 b
		if pre_owned(item) <= 0:
			cost += MetaRules.PRE_BOOSTER_PRICE
	if level < MetaRules.PRE_BOOSTER_LEVEL and not pre_boosters_unlocked():
		return "pre_boosters_locked"
	if cost > coins():
		return "not_enough_coins"   # owner decision, 5 Dec 2026, OQ-136 a: the whole request is refused
	return ""


## IR-116, IR-117: the booster whose unlock level this is unlocks and gets 3 stored uses in the same step.
func _unlock_boosters(level: int) -> void:
	for b in MetaRules.HERO_BOOSTERS:
		if MetaRules.booster_unlock_level(b) == level and not hero_unlocked(b):
			(_data.boosters_unlocked as Array).append(b)
			_data.booster_uses[b] = MetaRules.STORED_USES_ON_UNLOCK
	if level >= MetaRules.PRE_BOOSTER_LEVEL and not pre_boosters_unlocked():
		_data.pre_boosters_unlocked = true


## Logs and closes the attempt, then applies the win or fail rules (IR-38, IR-58, IR-60, IR-81, IR-84, IR-85).
func _finish_attempt(level: int, first_try: bool, outcome: String, finale_rockets: int) -> void:
	var won: bool = outcome == "win"
	(_data.attempt_log as Array).append({"level": level, "won": won, "quit": outcome == "quit", "first_try": first_try})
	_data.open_attempt = {}
	_tracker = null
	_before_start = {}
	if won:
		_apply_win(level, finale_rockets)
	else:
		_data.streak = 0
		var finale: bool = GoalTracker.FINALE_LEVELS.has(level)
		if not finale and not unlimited_lives_active():
			if LivesClock.lose_one(_data, _now()):
				(_data.life_log as Array).append("lives_ran_out")
	_save()


func _apply_win(level: int, finale_rockets: int) -> void:
	_data.coins = coins() + GoalTracker.win_coins(finale_rockets)
	_data.level = level + 1
	_data.streak = streak() + 1
	if streak() >= MetaRules.STREAK_FOR_CHEST:
		_data.streak = 0
		if level < MetaRules.LAST_LEVEL:
			_data.chest_waiting = true
	if GoalTracker.FRAGMENT_LEVELS.has(level):
		_data.fragments.rat = fragments("rat") + 1
		if fragments("rat") >= MetaRules.RAT_FRAGMENTS_NEEDED and not (_data.restored as Array).has("rat"):
			(_data.restored as Array).append("rat")
	if GoalTracker.FINALE_LEVELS.has(level) and level < MetaRules.LAST_LEVEL:
		# drops a running refill countdown; a fresh one starts when unlimited lives end (IR-81)
		LivesClock.start_unlimited(_data, _now(), _now() + MetaRules.UNLIMITED_SECONDS)
