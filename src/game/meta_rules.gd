# The GDD's meta numbers in one place: starting coins, lives, prices, booster unlock levels, story beat levels and moments.
# SaveService reads them from here (spec section K: "tune in playtests", so they live in one file).
# Check: tests/save_service/ (the tests hold the same numbers and fail if one drifts).
class_name MetaRules
extends RefCounted

const LAST_LEVEL: int = 50                 # the MVP ends at level 50 (IR-79)
const START_COINS: int = 500               # IR-80
const MAX_LIVES: int = 5                   # IR-81
const REFILL_SECONDS: int = 20 * 60        # one life back every 20 minutes (IR-81)
const UNLIMITED_SECONDS: int = 10 * 60     # unlimited lives after winning a chapter finale (IR-81)
const BUY_LIVES_PRICE: int = 150           # buy all 5 lives back (IR-80, IR-81)
const STREAK_FOR_CHEST: int = 6            # IR-84
const RAT_FRAGMENTS_NEEDED: int = 8        # IR-85

# Hero boosters (IR-82): price per paid use. Each booster's unlock level is ONE value in UNLOCK_LEVELS (IR-116):
# read it with booster_unlock_level(), never copy the numbers. Hoof Tap 11 is PROVISIONAL (OQ-219: 11 or 12).
const HERO_BOOSTERS: Dictionary = {
	"hoof_tap": {"price": 100},
	"tail_slam": {"price": 200},
	"peach_toss": {"price": 150},
	"feather_fan": {"price": 100},
}
const UNLOCK_LEVELS: Dictionary = {"hoof_tap": 11, "tail_slam": 23, "peach_toss": 29, "feather_fan": 36}
const STORED_USES_ON_UNLOCK: int = 3   # IR-117

static var _unlock_overrides: Dictionary = {}   # test seam only


## IR-116: the level that unlocks this booster. An unknown id returns 0 (a refusal, no default; no push_error, which would fail GUT tests).
static func booster_unlock_level(id: String) -> int:
	if _unlock_overrides.has(id):
		return int(_unlock_overrides[id])
	if not UNLOCK_LEVELS.has(id):
		return 0
	return int(UNLOCK_LEVELS[id])


## TEST SEAM: overrides one unlock level.
static func debug_set_booster_unlock_level(id: String, level: int) -> void:
	_unlock_overrides[id] = level


## TEST SEAM: back to the table.
static func debug_reset_booster_unlock_levels() -> void:
	_unlock_overrides = {}

# Pre-level boosters (IR-83, OQ-135): three separate items, 150 coins each unless one is owned. None is free.
# Each item is also the special LevelLoader places (IR-77). The fixed order is the order of this list.
const PRE_ITEMS: Array[String] = ["rocket", "crane", "firecracker"]
const PRE_BOOSTER_LEVEL: int = 16
const PRE_BOOSTER_PRICE: int = 150
const CHEST_SPECIALS: Array[String] = ["rocket", "crane"]   # the streak chest's gift (IR-84)

# Levels with a story beat (IR-87).
const STORY_BEAT_LEVELS: Array[int] = [1, 4, 15, 16, 17, 20, 25, 30, 35, 40, 45, 50]

# When each beat plays (IR-87, OQ-145 B, OQ-148 A, IR-127): at launch (before the home page), before the board, right after Play on the board, or after the win.
const STORY_AT_LAUNCH: Array[int] = [1]       # IR-127: the level 1 comic plays when the game opens, not after Play
const STORY_BEFORE_BOARD: Array[int] = [1, 15]   # the scenes that play before the board; level 1's comic is moved to the launch by story_moment() (IR-127)
const STORY_AFTER_PLAY: Array[int] = [4, 17, 20, 30, 35, 40, 45]
const STORY_AFTER_WIN: Array[int] = [16, 25, 50]


## "launch", "before_board", "after_play", "after_win", or "" for a level with no story beat.
static func story_moment(level: int) -> String:
	if STORY_AT_LAUNCH.has(level):
		return "launch"
	if STORY_BEFORE_BOARD.has(level):
		return "before_board"
	if STORY_AFTER_PLAY.has(level):
		return "after_play"
	if STORY_AFTER_WIN.has(level):
		return "after_win"
	return ""
