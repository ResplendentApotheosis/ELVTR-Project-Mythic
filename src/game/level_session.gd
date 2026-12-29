# Runs one level from start to win or fail by calling the real modules in the right order: LevelLoader
# (build, retry), SaveService (open, sync, close the attempt), MatchResolver (swap, tap, finale) and
# GoalTracker (continue offers). It never decides a rule itself and never animates: it returns the events.
# The save says yes first, then the board is built once (with any pre-level / chest specials). Debug-only
# shortcuts (jump to level, play again, debug moves) work only when DebugGate is on.
# Check: GUT tests for LevelSession (test-engineer); F5 plays the greybox scene, which drives it.
class_name LevelSession
extends RefCounted

const NOT_STARTED: String = "not_started"   # no attempt yet (or the file did not load)
const PLAYING: String = "playing"           # the player can swap and tap
const OFFER: String = "offer"               # moves ran out: the continue offer is on screen (IR-37)
const WON: String = "won"                   # the level was won and the finale has fired (IR-16, IR-56)
const RETRY: String = "retry"               # the attempt failed, or the save refused to start one (IR-37, IR-81)
## IR-88 / OQ-97 A: the exact words the player sees when a level's board can't be built.
const BUILD_FAILED_NOTICE: String = "This level couldn't be loaded"

var state: String = NOT_STARTED
var attempt: LevelAttempt = null
var last_error: String = ""      # why the last start / retry did not work ("" = it worked); technical text
var notice: String = ""          # the message the player sees ("" normally); set when the board can't build
var win_coins: int = 0           # coins the win paid (20 + 5 per finale Rocket, IR-16)
var finale_rockets: int = 0      # moves left at the win
var debug_enabled: bool = DebugGate.enabled()   # debug shortcuts allowed? (never in a release build)
var debug_moves: int = 0         # debug only: moves for the NEXT start or retry (0 = the file's moves)

## The hero boosters this session can arm and use (IR-90 Hoof Tap, IR-97 Tail Slam, IR-99 Peach Toss).
## Prices: MetaRules.HERO_BOOSTERS.
const HERO_BOOSTERS_IN_LEVEL: Array[String] = ["hoof_tap", "tail_slam", "peach_toss"]
const NO_CELL: Vector2i = Vector2i(-1, -1)
const SWAP_HINT_LEVELS: Array[int] = [2, 3, 6, 8, 12, 31]   # levels whose `start` prompt points at the teaching swap or tap (IR-124)
const NEW_ITEM_LEVELS: Array[int] = [4, 10, 17, 26, 34]   # IR-299: their `start` prompt points at the helping swap, never at the new item

var _armed: String = ""          # the hero booster waiting for a cell tap ("" = none)
var _line_cell: Vector2i = NO_CELL   # Peach Toss: the cell its line pop-up is open over (NO_CELL = closed)
var _busy: bool = false          # true while the scene plays a move's events
var _save: SaveService
var _level_path: String
var _level_id: int = 0           # read from the file, so the retry screen knows the level even with no board

# IR-124 tutorial prompts: what is on screen and what has happened in this attempt (all reset when an attempt starts)
var _prompt: Dictionary = {}              # the prompt bubble now showing ({} = none)
var _story_open: bool = false             # a story scene is on screen
var _popup_open: bool = false             # the continue offer, booster choice or pause is open
var _moves_made: int = 0                  # moves that did something in this attempt
var _matched: bool = false                # a move has cleared a match
var _gourd_opened: bool = false           # a gourd has opened
var _hint_shown: bool = false             # the idle hint hand has shown (level 5)
var _tutorial_just_done: bool = false     # the booster tutorial use was taken in this attempt (IR-124 after_first_tap)
var _tutorial_refused: bool = false       # the pending booster use was refused for a reason other than a cancel (IR-119 Skip)
var allies_freed: int = 0                 # pangolins freed in this attempt (IR-122: which line the next one says)


func _init(level_path: String, save: SaveService) -> void:
	_level_path = level_path
	_save = save


# ---------------------------------------------------------------- starting

## Opens a new attempt in the save, then builds its board once. `options` go to LevelLoader (e.g.
## {"seed": 1234}), except "pre_boosters" (e.g. ["firecracker"]), which goes to the save.
## False if the file did not load or the save refused (then see last_error).
func start(options: Dictionary = {}) -> bool:
	if _attempt_open():
		last_error = "an attempt is already running"
		return false
	return _begin(options, false)


## IR-58 / IR-71: a new attempt built again from the level file with a new seed. Only from the retry
## screen. Takes the same options as start().
func retry(options: Dictionary = {}) -> bool:
	if state != RETRY:
		last_error = "retry is only possible from the retry screen"
		return false
	return _begin(options, true)


## The order (owner, 28 Nov 2026): the save decides the attempt (IR-79, IR-81, IR-83, IR-84); only if it
## says yes is the board built, once, with the specials it handed back (IR-77); then the tracker is bound.
func _begin(options: Dictionary, is_retry: bool) -> bool:
	notice = ""
	_disarm()
	_busy = false
	_prompt = {}
	_moves_made = 0
	_matched = false
	_gourd_opened = false
	_hint_shown = false
	_tutorial_just_done = false
	_tutorial_refused = false
	allies_freed = 0
	_level_id = _read_level_id()
	if _level_id <= 0:
		last_error = "could not load %s" % _level_path
		state = NOT_STARTED
		return false
	var opts: Dictionary = options.duplicate()
	var pre_boosters: Array = LevelLoader.array_of(opts.get("pre_boosters", []))
	opts.erase("pre_boosters")
	var result: Dictionary = _save.start_attempt(_level_id, null, pre_boosters)
	if not bool(result.get("ok", false)):
		last_error = "the save refused to start level %d (%s)" % [_level_id, result.get("reason", "")]
		state = RETRY
		return false
	opts["pre_specials"] = result.get("pre_specials", [])
	var built: LevelAttempt = null
	if is_retry and attempt != null:
		built = LevelLoader.retry(attempt, opts)   # a new seed unless the caller gave one
	else:
		built = LevelLoader.load_file(_level_path, opts)
	if built == null:
		# IR-88: the board did not build (e.g. moves 0, a broken board): cancel the attempt and put the
		# save back as it was. Not a quit: no life lost, no first try used, nothing logged. The player
		# goes back to the screen they started from (a retry keeps the old attempt for its next seed).
		_save.cancel_attempt()
		last_error = "could not build %s %s" % [_level_path, LevelLoader.last_errors]
		notice = BUILD_FAILED_NOTICE
		if is_retry:
			state = RETRY
		else:
			attempt = null
			state = NOT_STARTED
		return false
	if debug_enabled and debug_moves > 0:
		built.board.moves = debug_moves   # debug only: changes the starting moves, nothing else
	_save.bind_tracker(built.tracker)
	attempt = built
	last_error = ""
	win_coins = 0
	finale_rockets = 0
	state = PLAYING
	return true


## The level's id from its file (0 if the file is missing or not a level).
func _read_level_id() -> int:
	var level: Variant = LevelLoader.read_level_file(_level_path)
	if not level is Dictionary:
		return 0
	return LevelLoader.as_int((level as Dictionary).get("id"), 0)


# ---------------------------------------------------------------- debug shortcuts (debug builds only)

## Debug only: makes `level` (1-50) the save's next level. False, and nothing touched, with the gate off.
func debug_jump_to_level(level: int) -> bool:
	if not debug_enabled or level < 1 or level > 50:
		return false
	var values: Dictionary = {"next_level": level}
	_save.debug_set(values)
	return true


## Debug only: moves the save back to this level and starts it again. False with the gate off.
func debug_play_again(options: Dictionary = {}) -> bool:
	if not debug_enabled:
		return false
	var id: int = _read_level_id()
	if not debug_jump_to_level(id):
		return false
	return start(options)


## Debug only (IR-113): lives back to 5, free. False, and nothing touched, with the gate off.
func debug_refill_lives() -> bool:
	if not debug_enabled:
		return false
	_save.debug_refill_lives()
	return true


## Debug only: the moves the next start or retry gets (0 or less = off, the file's moves).
func set_debug_moves(n: int) -> void:
	debug_moves = maxi(n, 0)


# ---------------------------------------------------------------- moves

## The player drags `from` into `to` (`bump` = pulled a full cell or more, IR-155). Returns every event to play (an empty list when not playing).
## A winning move also returns the finale's events (fire_finale), after the `win` event.
func swap(from: Vector2i, to: Vector2i, bump: bool = false) -> Array[BoardEvent]:
	dismiss_tutorial_prompt()   # IR-124: any touch dismisses the bubble, even a refused swap
	if state != PLAYING or _armed != "" or booster_tutorial_pending() != "":
		_note_booster_step_refusal()
		return [] as Array[BoardEvent]
	var events: Array[BoardEvent] = MatchResolver.swap(attempt.board, from, to, bump)
	_after_move(events)
	return events


## The player taps a cell (IR-02). Tapping a non-special returns no events and uses no move.
func tap(cell: Vector2i) -> Array[BoardEvent]:
	dismiss_tutorial_prompt()
	if state != PLAYING or _armed != "" or booster_tutorial_pending() != "":
		_note_booster_step_refusal()
		return [] as Array[BoardEvent]
	var events: Array[BoardEvent] = MatchResolver.tap(attempt.board, cell)
	_after_move(events)
	return events


# ---------------------------------------------------------------- hero boosters (IR-90, IR-97, IR-99)

## Coins for one paid use of `booster`, from MetaRules (Hoof Tap 100, Tail Slam 200, Peach Toss 150). 0 for an unknown name.
static func hero_price(booster: String) -> int:
	if not MetaRules.HERO_BOOSTERS.has(booster):
		return 0
	return int(MetaRules.HERO_BOOSTERS[booster].price)


## IR-119: the booster whose forced tutorial step is pending, or "". Pending only in a running attempt on that
## booster's unlock level (IR-116) while its tutorial use has not been taken. Only that booster's button works then.
func booster_tutorial_pending() -> String:
	if state != PLAYING and state != OFFER:
		return ""
	for b in MetaRules.HERO_BOOSTERS:
		if MetaRules.booster_unlock_level(b) == _level_id and _save.hero_unlocked(b) and not _save.is_booster_tutorial_done(b):
			return b
	return ""


## What the button shows: {"unlocked", "price", "armed", "usable", "stored"} (IR-118: the stored count while above 0, else the price).
## Works with no attempt.
func hero_booster_state(booster: String) -> Dictionary:
	var unlocked: bool = _save.hero_unlocked(booster)
	var pending: String = booster_tutorial_pending()
	return {
		"unlocked": unlocked,
		"price": hero_price(booster),
		"armed": _armed == booster and booster != "",
		"usable": unlocked and state == PLAYING and not _busy and (pending == "" or pending == booster),
		"stored": _save.booster_uses(booster),
	}


## IR-119: marks the tutorial done when the use that went through was the pending booster's.
func _finish_tutorial_if_pending(booster: String) -> void:
	_last_refusal = {}
	if booster_tutorial_pending() == booster:
		_save.mark_booster_tutorial_done(booster)
		_tutorial_just_done = true


## The button tap. Free. True = now armed. False when locked, not playing, or a move is still playing.
## Only one booster is armed at a time: arming one disarms the others and closes an open Peach Toss
## pop-up (IR-97 / IR-99 default (a)).
func arm_hero_booster(booster: String) -> bool:
	if not HERO_BOOSTERS_IN_LEVEL.has(booster) or not bool(hero_booster_state(booster).usable):
		return false
	_disarm()
	_armed = booster
	return true


## A second tap on the button, or a tap away from the cells. Closes the pop-up too. Spends nothing.
func cancel_hero_booster() -> void:
	_disarm()


## "" when nothing is armed, else "hoof_tap", "tail_slam" or "peach_toss".
func armed_hero_booster() -> String:
	return _armed


## The scene sets this while a move's events play. A move starting disarms the button (OQ-105 A).
func set_busy(value: bool) -> void:
	_busy = value
	if value:
		_disarm()


## Nothing armed and no pop-up open.
func _disarm() -> void:
	_armed = ""
	_line_cell = NO_CELL


## The cell tap while armed: pays (free use first, else coins), then runs the armed booster on that cell
## (Hoof Tap: that one cell; Tail Slam: the 3x3 block centred on it, IR-97). Peach Toss instead opens
## the line pop-up over the cell ("line_choice", nothing spent; the use is pick_line, IR-99); any tap while
## that pop-up is open closes it and disarms ("line_choice_cancelled", default (b)).
## Returns {"ok", "reason", "events"}; events is empty whenever ok is false.
func use_hero_booster(cell: Vector2i) -> Dictionary:
	dismiss_tutorial_prompt()
	var none: Array[BoardEvent] = []
	if state != PLAYING:
		_disarm()
		return {"ok": false, "reason": "not_playing", "events": none}
	if _busy:
		_disarm()
		return {"ok": false, "reason": "busy", "events": none}
	if _armed == "":
		return {"ok": false, "reason": "not_armed", "events": none}
	if _line_cell != NO_CELL:
		_disarm()   # IR-99 default (b): the touch only closes the pop-up
		return {"ok": false, "reason": "line_choice_cancelled", "events": none}
	if not attempt.board.is_playable(cell.x, cell.y):
		_note_tutorial_refusal()
		_disarm()   # OQ-104 A: a hole counts as a non-cell area
		return {"ok": false, "reason": "non_playable_cell", "events": none}
	if _armed == "peach_toss":
		_line_cell = cell   # IR-99: a cell tap is not a use; it opens the 4-line pop-up
		return {"ok": false, "reason": "line_choice", "events": none}
	var booster: String = _armed
	var paid_with: String = "stored" if _save.booster_uses(booster) > 0 else "coins"
	if not _save.use_hero_booster(booster):
		return {"ok": false, "reason": "not_enough_coins", "events": none}   # stays armed (OQ-103 A)
	_finish_tutorial_if_pending(booster)
	_armed = ""
	var events: Array[BoardEvent] = []
	if booster == "tail_slam":
		events = BoosterService.tail_slam(attempt.board, cell)
	else:
		events = BoosterService.hoof_tap(attempt.board, cell)
	_after_move(events)
	return {"ok": true, "reason": "", "events": events, "paid_with": paid_with}


## The cell Peach Toss's line pop-up is open over; Vector2i(-1, -1) when it is closed.
func line_choice_cell() -> Vector2i:
	return _line_cell


## The 4 lines the open pop-up offers (row, column, "\" and "/" diagonals), or [] when it is closed.
func line_choices() -> Array:
	if _line_cell == NO_CELL:
		return []
	return BoosterService.PEACH_LINES.duplicate()


## The pop-up pick: this is the Peach Toss use (IR-99). Pays (free use on level 29 first, else 150 coins)
## and fires the line through the pop-up's cell. A pick refused for coins leaves the pop-up open and the
## booster armed (default (c)). Returns {"ok", "reason", "events"} like use_hero_booster.
func pick_line(line: String) -> Dictionary:
	dismiss_tutorial_prompt()
	var none: Array[BoardEvent] = []
	if _line_cell == NO_CELL:
		return {"ok": false, "reason": "no_line_choice", "events": none}
	if state != PLAYING:
		_disarm()
		return {"ok": false, "reason": "not_playing", "events": none}
	if _busy:
		_disarm()
		return {"ok": false, "reason": "busy", "events": none}
	if not BoosterService.PEACH_LINES.has(line):
		return {"ok": false, "reason": "bad_line", "events": none}
	var paid_with: String = "stored" if _save.booster_uses("peach_toss") > 0 else "coins"
	if not _save.use_hero_booster("peach_toss"):
		return {"ok": false, "reason": "not_enough_coins", "events": none}
	_finish_tutorial_if_pending("peach_toss")
	var cell: Vector2i = _line_cell
	_disarm()
	var events: Array[BoardEvent] = BoosterService.peach_toss(attempt.board, cell, line)
	_after_move(events)
	return {"ok": true, "reason": "", "events": events, "paid_with": paid_with}


## The Feather Fan button: ONE tap is the use (IR-101, no arming). Disarms any armed booster and closes the
## Peach Toss pop-up. Refusals (nothing spent, no events): not_playing, busy, locked, not_enough_coins,
## no_arrangement. Pays (free use on level 36 first, else 100 coins), shuffles, uses no move.
func use_feather_fan() -> Dictionary:
	dismiss_tutorial_prompt()
	var none: Array[BoardEvent] = []
	if state != PLAYING:
		return {"ok": false, "reason": "not_playing", "events": none}
	if _busy:
		return {"ok": false, "reason": "busy", "events": none}
	if not _save.hero_unlocked("feather_fan"):
		return {"ok": false, "reason": "locked", "events": none}
	var pending: String = booster_tutorial_pending()
	if pending != "" and pending != "feather_fan":
		return {"ok": false, "reason": "tutorial_pending", "events": none}   # IR-119: only the pending booster works
	var paid_with: String = "stored" if _save.booster_uses("feather_fan") > 0 else "coins"
	if paid_with == "coins" and coins() < hero_price("feather_fan"):
		return {"ok": false, "reason": "not_enough_coins", "events": none}
	_disarm()
	var events: Array[BoardEvent] = BoosterService.feather_fan(attempt.board)
	if events.is_empty():
		_note_tutorial_refusal()
		return {"ok": false, "reason": "no_arrangement", "events": none}
	_save.use_hero_booster("feather_fan")   # affordable: checked above
	_finish_tutorial_if_pending("feather_fan")
	_after_move(events)
	return {"ok": true, "reason": "", "events": events, "paid_with": paid_with}


## Reads the last event: `win` -> finale, coins, save (IR-16, IR-56); `fail` -> offer or retry (IR-37, IR-57).
func _after_move(events: Array[BoardEvent]) -> void:
	if events.is_empty():
		return
	_last_refusal = {}
	_note_events(events)
	if debug_enabled and attempt != null and attempt.board != null:   # IR-192: one log line per special fired (a log only)
		TargetLog.write(attempt.board, events, _level_id, _moves_made)
	var last: BoardEvent = events.back()
	if last.type == "win":
		finale_rockets = int(last.data.get("moves_left", 0))
		events.append_array(MatchResolver.fire_finale(attempt.board))
		win_coins = GoalTracker.win_coins(finale_rockets)
		_save.end_attempt("win", finale_rockets)
		state = WON
	elif last.type == "fail":
		if int(last.data.get("offer_price", 0)) > 0:
			state = OFFER
		else:
			# 6th run-out: the tracker has already ended the attempt as a fail (IR-37, IR-60).
			_save.end_attempt("fail")
			state = RETRY


# ---------------------------------------------------------------- story beats (IR-87)

## The beat to play at `moment`, else 0. Marks nothing. Only "after_win" ever has one (IR-234, IR-302): the lowest unseen beat of this level's win, once the state is WON.
func story_beat_due(moment: String) -> int:
	var level: int = _level_id if _level_id > 0 else _read_level_id()
	if level <= 0 or moment != "after_win" or state != WON:
		return 0
	for beat in MetaRules.story_beats_after_win(level):
		if _save.should_play_story_beat(beat):
			return beat
	return 0


## If a beat is due at `moment`, marks it seen (not a key beat, IR-237) and returns its level (the scene then shows it); else 0.
func play_story_beat(moment: String) -> int:
	var level: int = story_beat_due(moment)
	if level > 0 and not StoryPlayer.new(level, _save).is_key_first_view():   # a key beat is marked when its scene ends (IR-237)
		_save.mark_story_beat_seen(level)
	return level


# ---------------------------------------------------------------- what happened in the attempt (for tutorial prompts)

## Reads a move's events once: whether a match cleared, a gourd opened, and how many pangolins were freed.
func _note_events(events: Array[BoardEvent]) -> void:
	_moves_made += 1
	for e in events:
		match e.type:
			"match":
				_matched = true
			"gourd_opened":
				_gourd_opened = true
			"obstacle_cleared":
				if String(e.data.get("id", "")) == "OB07":
					allies_freed += 1


## A refused use while a tutorial step is pending (a hole, a Fan that can change nothing): Skip is then offered (IR-119).
func _note_tutorial_refusal() -> void:
	if booster_tutorial_pending() != "":
		_tutorial_refused = true


# ---------------------------------------------------------------- Skip for a booster step that cannot be done (IR-119)

## True while a pending tutorial step cannot be done (the Fan could change nothing) or its use was refused for a
## reason other than the player cancelling.
func booster_tutorial_skippable() -> bool:
	var pending: String = booster_tutorial_pending()
	if pending == "":
		return false
	if _tutorial_refused:
		return true
	if pending == "feather_fan" and state == PLAYING and attempt != null:
		var none: Array[BoardEvent] = []
		return not BoardShuffle.shuffle(attempt.board.copy(), none, true)   # a copy: the real board is never touched
	return false


## Marks the pending step done without spending a use. False, nothing changed, when it is not skippable.
func skip_booster_tutorial() -> bool:
	if not booster_tutorial_skippable():
		return false
	_save.mark_booster_tutorial_done(booster_tutorial_pending())
	_tutorial_refused = false
	return true


# ---------------------------------------------------------------- tutorial prompts (IR-124)

## The scene says a story scene is open (a prompt waits for it to close).
func set_story_scene_open(value: bool) -> void:
	_story_open = value


## The scene says a pop-up (continue offer, booster choice, pause) is open.
func set_popup_open(value: bool) -> void:
	_popup_open = value


## The idle hint hand has just shown (level 5's `hint` prompt waits for this).
func notify_hint_shown() -> void:
	_hint_shown = true


## The prompt that would show now, or {}: {"id", "level", "moment", "speaker", "text", "target"}. Nothing while a scene or
## pop-up is open, a move plays, another prompt shows, the id is already seen, or the state is not PLAYING.
func tutorial_prompt_due() -> Dictionary:
	if state != PLAYING or attempt == null or _busy or _story_open or _popup_open or not _prompt.is_empty():
		return {}
	for moment in TutorialPrompts.moments(_level_id):
		var id: String = "%d.%s" % [_level_id, moment]
		if _save.is_tutorial_seen(id) or not _moment_ready(moment, id):
			continue
		var line: Dictionary = TutorialPrompts.prompt(_level_id, moment)
		return {"id": id, "level": _level_id, "moment": moment, "speaker": String(line.get("speaker", "")),
			"text": TutorialPrompts.shown_text(id, line, not DebugGate.enabled()), "target": _prompt_target(moment)}
	return {}


## Like tutorial_prompt_due(), and also marks it seen in the save at once and makes it the showing prompt.
func show_tutorial_prompt() -> Dictionary:
	var due: Dictionary = tutorial_prompt_due()
	if due.is_empty():
		return {}
	_save.mark_tutorial_seen(String(due.id))
	_prompt = due
	return due


func tutorial_prompt_showing() -> Dictionary:
	return _prompt


## Any touch: a swap, a tap, a hero booster use, or the bubble itself.
func dismiss_tutorial_prompt() -> void:
	_prompt = {}


## True when this moment's trigger has happened (IR-124 table).
func _moment_ready(moment: String, id: String) -> bool:
	match moment:
		"start":
			return _moves_made == 0
		"first_move":
			return _moves_made == 0 and _save.is_tutorial_seen("%d.start" % _level_id)
		"after_first_match":
			return _matched
		"after_first_collect":   # IR-301: level 26's second step, once the fragment goal is done
			for row in goal_rows():
				if bool(row.fragment) and int(row.total) > 0 and int(row.done) >= int(row.total):
					return true
			return false
		"after_gourd_open":
			return _gourd_opened
		"hint":
			return _hint_shown
		"unlock":
			return booster_tutorial_pending() != ""
		"tap_piece":   # IR-195 step 2: the Peach Toss button is armed and no cell has been tapped yet
			return _armed == "peach_toss" and _line_cell == NO_CELL
		"pick_line":   # IR-195 step 3: in the frame the line pop-up opens (the one prompt allowed while it is open)
			return _line_cell != NO_CELL
		"after_first_tap", "after_first_use":   # IR-195: Tail Slam, Peach Toss and Feather Fan follow Hoof Tap exactly
			return _tutorial_just_done
	return false


## Where the prompt points: {"kind": "cell"|"swap"|"tap"|"button"|"needs_row"|"none", "cells": Array[Vector2i], "button": String}.
func _prompt_target(moment: String) -> Dictionary:
	var none: Array[Vector2i] = []
	var target: Dictionary = {"kind": "none", "cells": none, "button": ""}
	if moment == "unlock":
		target.kind = "button"
		target.button = booster_tutorial_pending()
		return target
	if moment == "tap_piece":   # a piece high on the board (all four lines pass through it)
		return _cell_target(target, _middle_piece())
	if moment == "pick_line":
		target.kind = "lines"
		return target
	if _level_id == 1 and (moment == "start" or moment == "first_move"):   # owner round 5: level 1 starts with the peach swap hint only
		var hint: Array[Vector2i] = []
		for c in attempt.tutorial.get("hint_cells", []):
			hint.append(Vector2i(int(c[0]), int(c[1])) if not (c is Vector2i) else c)
		if hint.size() == 2:
			return {"kind": "swap", "cells": hint, "button": ""}
	if _level_id == 1 and moment == "after_first_match":   # ... and the bramble pointer comes after the first match
		return _cell_target(target, _first_cell(func(x: int, y: int) -> bool: return attempt.board.content_id(x, y) == "OB02"))
	if moment == "first_move" or moment == "hint" or (moment == "start" and SWAP_HINT_LEVELS.has(_level_id)):
		var found: Dictionary = HintFinder.find(attempt.board, attempt.level)
		if found.kind != "none":
			return {"kind": found.kind, "cells": found.cells, "button": ""}
		return target
	if moment == "start" and NEW_ITEM_LEVELS.has(_level_id):   # IR-299: the swap the hint algorithm picks; the old pointer on the item itself is only the fallback
		var helping: Dictionary = HintFinder.find(attempt.board, attempt.level)
		if helping.kind == "swap":
			return {"kind": "swap", "cells": helping.cells, "button": ""}
	if moment == "start" and _level_id == 26:   # IR-195: the soul fragment's own cocoon
		var cocoon: Vector2i = _first_cell(func(x: int, y: int) -> bool: return attempt.board.get_content(x, y) != null and attempt.board.get_content(x, y).fragment)
		if cocoon != NO_CELL:
			return _cell_target(target, cocoon)
	if moment == "start" and _level_id == 13:   # IR-199: the harvest cart debuts at 13; there is no needs row any more (IR-214), so point at its first cell
		var cart: Vector2i = _first_cell(func(x: int, y: int) -> bool: return attempt.board.content_id(x, y) == "OB05")
		if cart != NO_CELL:
			return _cell_target(target, cart)
	var obstacle: Dictionary = {1: "OB02", 19: "OB06", 17: "OB07", 10: "OB08", 26: "OB07"}
	if moment == "start" and obstacle.has(_level_id):
		return _cell_target(target, _first_cell(func(x: int, y: int) -> bool: return attempt.board.content_id(x, y) == obstacle[_level_id]))
	if moment == "start" and _level_id == 4:   # the moss debuts at 4
		return _cell_target(target, _first_cell(func(x: int, y: int) -> bool: return attempt.board.overlay_id(x, y) == "OB03"))
	if moment == "start" and (_level_id == 34 or _level_id == 38):
		return _cell_target(target, _first_cell(func(x: int, y: int) -> bool: return attempt.board.get_drop_item(x, y) != ""))
	return target



## IR-254: the piece the pointer shows for the booster tutorial step (Hoof Tap, Tail Slam, Peach Toss): the plain piece nearest the board's middle; NO_CELL when there is none.
func tutorial_target_cell() -> Vector2i:
	if attempt == null or attempt.board == null:
		return NO_CELL
	return _middle_piece()


## How many moves in this attempt did something (the tutorial pointer goes when it grows).
func moves_made() -> int:
	return _moves_made


## The plain piece nearest the spot a third of the way in from the top-left corner (then top-most, then left-most); NO_CELL when none. It is high on the board so the
## banner and hero under it stay clear (IR-252); on a 9x9 board it is (3, 3), and the Tail Slam block and all four Peach Toss lines still fit.
func _middle_piece() -> Vector2i:
	var mid: Vector2 = Vector2(attempt.board.width, attempt.board.height) / 3.0
	var best: Vector2i = NO_CELL
	var best_d: float = INF
	for y in range(attempt.board.height):
		for x in range(attempt.board.width):
			var d: float = Vector2(x, y).distance_squared_to(mid)
			if attempt.board.get_kind(x, y) == "plain" and d < best_d:
				best = Vector2i(x, y)
				best_d = d
	return best

func _cell_target(target: Dictionary, cell: Vector2i) -> Dictionary:
	if cell != NO_CELL:
		target.kind = "cell"
		target.cells = [cell] as Array[Vector2i]
	return target


## The first cell, top row first then left, where `test` is true; NO_CELL when none.
func _first_cell(test: Callable) -> Vector2i:
	for y in range(attempt.board.height):
		for x in range(attempt.board.width):
			if test.call(x, y):
				return Vector2i(x, y)
	return NO_CELL


# ---------------------------------------------------------------- continue offer (IR-37)

## Price of the offer on screen (300, then 500); 0 when there is none.
func offer_price() -> int:
	return attempt.tracker.offer_price() if state == OFFER else 0


## Which continue offer is on screen: 1 to 5 (IR-315).
func offer_number() -> int:
	return attempt.tracker.offer_number() if state == OFFER else 0


func can_accept_offer() -> bool:
	return state == OFFER and attempt.tracker.coins >= offer_price()


## IR-37: "you have less than N coins" when the player can't pay; "" otherwise.
func offer_message() -> String:
	if state != OFFER or can_accept_offer():
		return ""
	return "you have less than %d coins" % offer_price()


## Pays for +5 moves (GoalTracker) and writes the coins to the save at once (IR-38). False if refused.
func accept_offer() -> bool:
	if state != OFFER:
		return false
	if not attempt.tracker.accept_offer(attempt.board):
		return false
	_save.sync_attempt()
	state = PLAYING
	return true


## IR-38: the player quits mid-level (the pause pop-up's Quit). A fail with no continue offer: a life lost
## (not on finales or while unlimited lives run, IR-60), streak reset, logged as a quit; then the retry screen.
## Refused (false, nothing changes) unless an attempt is PLAYING and no move is playing.
func quit() -> bool:
	if state != PLAYING or _busy:
		return false
	_disarm()
	attempt.tracker.quit()
	_save.end_attempt("quit")
	state = RETRY
	return true


## IR-313 (OQ-380): a Restart before any move cancels the attempt like IR-88 (GDD row 97): no life used, the save put back as before the attempt.
## The state becomes RETRY so the booster choice can start a new attempt. False when a move was made (use quit() then) or the attempt is busy.
func cancel_unplayed() -> bool:
	if state != PLAYING or _busy or _moves_made > 0:
		return false
	_disarm()
	_save.cancel_attempt()
	state = RETRY
	return true


## IR-313: "Restart level" = quit() (one life lost, logged as a quit) then a new attempt with a new seed. False when the quit is refused,
## or at 0 lives after the loss (the state stays RETRY and the player goes home).
func restart(options: Dictionary = {}) -> bool:
	if not quit():
		return false
	return retry(options)


## Ends the attempt as a fail (a life lost, IR-60) and goes to the retry screen.
func decline_offer() -> void:
	if state != OFFER:
		return
	attempt.tracker.decline_offer()
	_save.end_attempt("fail")
	state = RETRY


# ---------------------------------------------------------------- retry screen (IR-81)

## ["retry"], or ["wait", "buy_lives"] at 0 lives (SaveService.retry_choices).
func retry_choices() -> Array:
	return _save.retry_choices(level_id())


## Buy all 5 lives for 150 coins (SaveService.buy_all_lives): {"ok": true} or {"ok": false, "reason", "message"}.
func buy_lives() -> Dictionary:
	return _save.buy_all_lives()


# ---------------------------------------------------------------- what the HUD shows

func board() -> BoardModel:
	return attempt.board if attempt != null else null


func level_id() -> int:
	return attempt.level_id if attempt != null else _level_id


func moves_left() -> int:
	if state == WON:
		return finale_rockets   # the finale Rockets use the moves up; show what the player had left at the win
	return attempt.board.moves if attempt != null else 0


## While an attempt is open the tracker holds the live balance (a continue spends it there); else the save.
func coins() -> int:
	if _attempt_open():
		return attempt.tracker.coins
	return _save.coins()


func lives() -> int:
	return _save.lives()


## One entry per goal: {"id": "OB06", "fragment": bool, "done": int, "total": int}.
func goal_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if attempt == null:
		return rows
	var goals: Array = LevelLoader.goal_list(attempt.level)
	for i in range(goals.size()):
		var g: Dictionary = goals[i]
		rows.append({
			"id": String(g.get("obstacle", "")),
			"fragment": bool(g.get("fragment", false)),
			"done": attempt.tracker.goal_units_done(i),
			"total": attempt.tracker.goal_units_total(i),
		})
	return rows


func _attempt_open() -> bool:
	return state == PLAYING or state == OFFER


## True while the scene plays a move's events (IR-176: the watchdog reads it).
func is_busy() -> bool:
	return _busy


# ---------------------------------------------------------------- the refusal the screen explains (IR-178)

var _last_refusal: Dictionary = {}


## IR-178: what the last refused swap or tap was refused for, as data the screen reads: {"reason": "booster_tutorial_pending", "booster": id}.
## {} after an accepted move or a booster use.
func last_refusal() -> Dictionary:
	return _last_refusal


## Called when a swap or tap is refused. Only the forced booster step (levels 11, 23, 29, 36) is remembered; the model is not touched.
func _note_booster_step_refusal() -> void:
	var pending: String = booster_tutorial_pending()
	if pending != "" and state == PLAYING and _armed == "":
		_last_refusal = {"reason": "booster_tutorial_pending", "booster": pending}
