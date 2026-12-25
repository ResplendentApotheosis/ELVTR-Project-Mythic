# The home screen's logic (IR-107): what the game opens on, what Play leads to, and the coins, lives, countdown,
# progress and the five 10-level areas shown there. Every function only READS the save, except launch_plan and welcome (IR-127), which mark what they show as seen.
# Names and thumbnails of the areas are PROVISIONAL (OQ-210 h). The scene (greybox_home_view.gd) only draws this.
# Check: run the GUT suite; tests/game/test_home_screen_ir107.gd and test_home_progress_ir107.gd must pass.
class_name HomeScreen
extends RefCounted

const AREA_COUNT: int = 5
const LEVELS_PER_AREA: int = 10


## What the game opens on, also after a killed app (IR-38, IR-107).
static func launch_view() -> String:
	return "home"


## Where a quit lands: the attempt has already ended with its fail (IR-107).
static func after_quit() -> String:
	return "home"


# ---------------------------------------------------------------- coins, lives, countdown

static func coins(save: SaveService) -> int:
	return save.coins()


static func lives(save: SaveService) -> int:
	return save.lives()


## The countdown shows only below 5 lives and while no unlimited lives run.
static func show_countdown(save: SaveService) -> bool:
	return save.lives() < MetaRules.MAX_LIVES and not save.unlimited_lives_active()


## Seconds until the next life; 0 when lives are full or unlimited lives run.
static func lives_countdown(save: SaveService) -> int:
	return save.seconds_to_next_life()


static func show_unlimited_badge(save: SaveService) -> bool:
	return save.unlimited_lives_active()


# ---------------------------------------------------------------- Play

## What Play does now: {"level", "allowed", "reason", "flow"}.
## level = the next level (0 once level 50 is won); reason "no_lives" or "finished" when not allowed;
## flow = "before_board_story" (level 1 / 15 scene unseen), "booster_choice" (level 16 and up) or "board".
static func play_target(save: SaveService) -> Dictionary:
	var level: int = save.next_level()
	if level > MetaRules.LAST_LEVEL:
		return {"level": 0, "allowed": false, "reason": "finished", "flow": ""}
	if not save.can_start(level):
		return {"level": level, "allowed": false, "reason": "no_lives", "flow": ""}
	var flow: String = "board"
	if MetaRules.story_moment(level) == "before_board" and save.should_play_story_beat(level):
		flow = "before_board_story"
	elif PreLevelChoice.is_offered(level):
		flow = "booster_choice"
	return {"level": level, "allowed": true, "reason": "", "flow": flow}


## The refill offer's "buy": the real SaveService result ({"ok": true} or a refusal with a message).
static func buy_refill(save: SaveService) -> Dictionary:
	return save.buy_all_lives()


## The buttons on the result screens.
static func result_buttons(won: bool) -> Array[String]:
	if won:
		return ["Next", "Home"]
	return ["Retry", "Home"]


# ---------------------------------------------------------------- progress and areas

## Levels won, 0 to 50 (the next level is the lowest one not yet won).
static func levels_won(save: SaveService) -> int:
	return clampi(save.next_level() - 1, 0, MetaRules.LAST_LEVEL)


## Soul fragments, 0 to 8.
static func fragments(save: SaveService) -> int:
	return save.fragments("rat")


## The restored guardians, e.g. ["rat"].
static func guardians_restored(save: SaveService) -> Array:
	return save.restored()


## Five entries (PROVISIONAL names and pictures): {"index", "name", "visited", "current", "complete", "won",
## "thumbnail_key"}. A not-visited area has won 0 and no thumbnail; a visited one shows the decayed picture until complete (IR-114).
static func areas(save: SaveService) -> Array[Dictionary]:
	var won: int = levels_won(save)
	var highest: int = mini(save.next_level(), MetaRules.LAST_LEVEL)
	var current: int = ceili(float(save.next_level()) / float(LEVELS_PER_AREA)) if save.next_level() <= MetaRules.LAST_LEVEL else 0
	var out: Array[Dictionary] = []
	for k in range(1, AREA_COUNT + 1):
		var first: int = LEVELS_PER_AREA * (k - 1) + 1
		var visited: bool = highest >= first
		var area_won: int = mini(LEVELS_PER_AREA, maxi(0, won - LEVELS_PER_AREA * (k - 1)))
		out.append({
			"index": k,
			"name": "Levels %d-%d" % [first, first + LEVELS_PER_AREA - 1],
			"visited": visited,
			"current": k == current,
			"complete": visited and area_won == LEVELS_PER_AREA,
			"won": area_won if visited else 0,
			"thumbnail_key": BackgroundChoice.thumbnail_key(k, save.next_level()),
		})
	return out


# ---------------------------------------------------------------- New game (reset), debug builds only (IR-138)

## The small "New game (reset)" button shows only in a debug build.
static func reset_button_visible(is_debug: bool) -> bool:
	return is_debug


## Resets the save to a new player's (tutorial_seen and beats too) when confirmed in a debug build.
## Returns {"ok": bool, "reason": "" | "not_confirmed" | "refused"}. A release build never changes anything.
static func request_reset(save: SaveService, confirmed: bool, is_debug: bool = DebugGate.enabled()) -> Dictionary:
	if not is_debug:
		return {"ok": false, "reason": "refused"}
	if not confirmed:
		return {"ok": false, "reason": "not_confirmed"}
	save.debug_reset()
	return {"ok": true, "reason": ""}


# ---------------------------------------------------------------- launch and welcome page (IR-127)

## What the game does when it opens: {"comic": bool, "beat": 1}. The level 1 comic plays first, once; it is marked
## seen the moment it starts (so a killed app does not replay it). Every later launch goes straight to the home page.
static func launch_plan(save: SaveService) -> Dictionary:
	var comic: bool = save.should_play_story_beat(1)
	if comic:
		save.mark_story_beat_seen(1)
	return {"comic": comic, "beat": 1}


## The hero's line on the home page. no_lives (0 lives, no unlimited lives running) beats first_visit beats welcome_back.
## Only first_visit marks itself seen (when `mark` is true), at the moment it shows.
## Returns {"kind", "speaker", "text", "hand_on_play", "next_level", "next_level_text"}.
static func welcome(save: SaveService, prompts_path: String = "", mark: bool = true) -> Dictionary:
	var kind: String = "welcome_back"
	if save.lives() <= 0 and not save.unlimited_lives_active():
		kind = "no_lives"
	elif save.next_level() <= 1 and not save.is_tutorial_seen(TutorialPrompts.HOME_FIRST_VISIT_ID):   # a save past level 1 is never a first visit
		kind = "first_visit"
		if mark:
			save.mark_tutorial_seen(TutorialPrompts.HOME_FIRST_VISIT_ID)
	var line: Dictionary = TutorialPrompts.home_line(kind, prompts_path)
	var level: int = save.next_level()
	return {
		"kind": kind,
		"speaker": String(line.get("speaker", "")),
		"text": String(line.get("text", "")),
		"hand_on_play": kind == "first_visit",
		"next_level": level,
		"next_level_text": "Level %d" % level if level <= MetaRules.LAST_LEVEL else "All levels won",
	}
