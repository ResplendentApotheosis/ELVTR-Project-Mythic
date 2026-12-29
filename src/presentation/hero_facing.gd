# Which way each hero's picture looks (IR-260, IR-261): a table of the native facing, and the maths that says when a sprite must be mirrored
# so it faces the board (tutorial) or the other speaker (story). Pure functions, no nodes. Looks only.
# Check: run tests/presentation/test_hero_facing_ir260_261.gd in GUT.
class_name HeroFacing
extends RefCounted

const LEFT: int = -1
const RIGHT: int = 1
const SCREEN_CENTRE_X: float = 540.0   # story panels are laid out in a 1080 wide design

## The one place the table lives: hero -> the way the unmirrored picture looks (the owner's reading by eye, 27 Dec 2026).
const NATIVE: Dictionary = {"peafowl": RIGHT, "kancil": RIGHT, "binturong": RIGHT, "red_panda": RIGHT}


## The four heroes of the table.
static func heroes() -> Array[String]:
	var out: Array[String] = []
	for h in NATIVE:
		out.append(String(h))
	return out


## The native facing of `hero` (LEFT or RIGHT), or 0 when it is not in the table.
static func native(hero: String) -> int:
	return int(NATIVE.get(hero, 0))


## "HERO_red_panda_concern" -> "red_panda"; "" for any key that is not a table hero's picture.
static func hero_of_key(key: String) -> String:
	for h in NATIVE:
		if key.begins_with("HERO_%s_" % h):
			return String(h)
	return ""


## "Red Panda" -> "red_panda"; "" for the Monkey and unknown names.
static func hero_of_speaker(speaker: String) -> String:
	var hero: String = speaker.to_lower().replace(" ", "_")
	return hero if NATIVE.has(hero) else ""


## True when the picture of `hero` must be mirrored to look the `needed` way. Never true for a hero outside the table.
static func needs_mirror(hero: String, needed: int) -> bool:
	var n: int = native(hero)
	return n != 0 and needed != 0 and n != needed


## The way the drawn picture looks: its native facing, flipped when mirrored (0 for a hero outside the table).
static func facing(hero: String, mirrored: bool) -> int:
	return -native(hero) if mirrored else native(hero)


## A story sprite entry: its WRITTEN "mirror" (IR-305: no auto-mirror by position; the table only checks it). `_needed` is kept for old callers.
static func sprite_mirror(entry: Dictionary, _needed: int = 0) -> bool:
	return bool(entry.get("mirror", false))


## One flag per sprite of a story panel: what each sprite's entry says (IR-305).
static func story_mirrors(sprites: Array) -> Array[bool]:
	var out: Array[bool] = []
	for s in sprites:
		out.append(sprite_mirror(s as Dictionary))
	return out


## IR-327: the native facing ("RIGHT", "LEFT" or "FRONT") of EVERY hero and Monkey picture the story and the tutorials use. It is data: the owner reads the pictures by eye and may correct a row.
## There is no default: a key with no row has no facing (""), and the facing test reports it as a missing row.
const POSE_FACING: Dictionary = {
	"HERO_kancil_idle": "RIGHT", "HERO_kancil_ready": "RIGHT", "HERO_kancil_ready1": "RIGHT", "HERO_kancil_surprised": "RIGHT", "HERO_kancil_try_again": "RIGHT",
	"HERO_kancil_cheer": "FRONT", "HERO_kancil_booster": "FRONT", "HERO_kancil_solemn": "FRONT", "HERO_kancil_worried": "FRONT",
	"HERO_peafowl_idle": "RIGHT", "HERO_peafowl_ready": "RIGHT", "HERO_peafowl_worried": "RIGHT", "HERO_peafowl_surprised": "RIGHT", "HERO_peafowl_solemn": "RIGHT",
	"HERO_peafowl_concern": "RIGHT", "HERO_peafowl_try_again": "RIGHT",
	"HERO_peafowl_cheer": "FRONT", "HERO_peafowl_booster": "FRONT", "HERO_peafowl_fan": "FRONT",
	"HERO_binturong_idle": "RIGHT", "HERO_binturong_ready": "RIGHT", "HERO_binturong_try_again": "RIGHT",
	"HERO_binturong_booster": "LEFT", "HERO_binturong_worried": "LEFT",
	"HERO_binturong_cheer": "FRONT", "HERO_binturong_concern": "FRONT", "HERO_binturong_gourd": "FRONT", "HERO_binturong_solemn": "FRONT", "HERO_binturong_surprised": "FRONT",
	"HERO_red_panda_ready": "RIGHT",
	"HERO_red_panda_idle": "FRONT", "HERO_red_panda_surprised": "FRONT", "HERO_red_panda_worried": "FRONT", "HERO_red_panda_concern": "FRONT", "HERO_red_panda_solemn": "FRONT", "HERO_red_panda_cheer": "FRONT",
	"MENTOR_MONKEY_lecturing": "RIGHT", "MENTOR_MONKEY_pointing": "RIGHT", "MENTOR_MONKEY_surprised": "RIGHT", "MENTOR_MONKEY_idle": "RIGHT",
	"MENTOR_MONKEY_approving": "FRONT", "MENTOR_MONKEY_reveal": "FRONT",
}

## IR-327: panels whose two characters cannot face each other with an existing picture. Each row: {"beat", "panel" (1-based), "character" (the picture key), "feeling" (the pose wanted)}.
const MISSING_POSES: Array = [
	{"beat": 4, "panel": 1, "character": "HERO_binturong_gourd", "feeling": "gourd, looking right (beat 4 is never played, IR-87)"},
	{"beat": 7, "panel": 1, "character": "HERO_red_panda_concern", "feeling": "concern, looking left"},
	{"beat": 7, "panel": 3, "character": "HERO_binturong_concern", "feeling": "concern, looking right"},
	{"beat": 7, "panel": 5, "character": "HERO_peafowl_fan", "feeling": "fan (the Creep Wraith speech), looking right"},
	{"beat": 15, "panel": 1, "character": "HERO_red_panda_worried", "feeling": "worried, looking left"},
	{"beat": 16, "panel": 1, "character": "HERO_red_panda_surprised", "feeling": "surprised, looking left"},
	{"beat": 16, "panel": 3, "character": "HERO_binturong_solemn", "feeling": "solemn, looking right"},
	{"beat": 25, "panel": 1, "character": "HERO_red_panda_solemn", "feeling": "solemn, looking left"},
	{"beat": 25, "panel": 2, "character": "HERO_binturong_surprised", "feeling": "surprised, looking right"},
	{"beat": 25, "panel": 6, "character": "HERO_red_panda_idle", "feeling": "idle, looking left"},
	{"beat": 30, "panel": 1, "character": "HERO_binturong_solemn", "feeling": "solemn, looking right"},
	{"beat": 30, "panel": 3, "character": "MENTOR_MONKEY_approving", "feeling": "approving, looking right"},
	{"beat": 30, "panel": 6, "character": "HERO_binturong_gourd", "feeling": "gourd, looking left"},
	{"beat": 30, "panel": 7, "character": "MENTOR_MONKEY_approving", "feeling": "approving, looking right (at the fragment)"},
	{"beat": 35, "panel": 1, "character": "HERO_red_panda_surprised", "feeling": "surprised, looking right"},
	{"beat": 40, "panel": 1, "character": "HERO_binturong_surprised", "feeling": "surprised, looking right"},
	{"beat": 45, "panel": 1, "character": "HERO_red_panda_worried", "feeling": "worried, looking left"},
	{"beat": 45, "panel": 3, "character": "HERO_peafowl_cheer", "feeling": "cheer, looking left"},
	{"beat": 50, "panel": 4, "character": "HERO_kancil_cheer", "feeling": "cheer, looking right"},
	{"beat": 50, "panel": 4, "character": "HERO_red_panda_cheer", "feeling": "cheer, looking left"},
]


## "RIGHT", "LEFT" or "FRONT" for a character picture key; "" for a key with no row (a statue, a villain, a fragment, or a missing row).
static func pose_facing(key: String) -> String:
	return String(POSE_FACING.get(key, ""))


## The facing the picture shows: its native one, reversed when mirrored (FRONT stays FRONT).
static func shown_facing(key: String, mirrored: bool) -> String:
	var n: String = pose_facing(key)
	if mirrored and n == "RIGHT":
		return "LEFT"
	if mirrored and n == "LEFT":
		return "RIGHT"
	return n


## True when no character of a two-sprite panel looks away from its partner (left slot shows RIGHT, right slot LEFT; a FRONT picture does not count, IR-327).
static func panel_faces_inward(sprites: Array) -> bool:
	if sprites.size() != 2:
		return true
	var a: Dictionary = sprites[0] as Dictionary
	var b: Dictionary = sprites[1] as Dictionary
	var ax: float = float(a.get("x", SCREEN_CENTRE_X))
	var bx: float = float(b.get("x", SCREEN_CENTRE_X))
	if ax == bx:
		return true
	var left: Dictionary = a if ax < bx else b
	var right: Dictionary = b if ax < bx else a
	var lk: String = String(left.get("key", ""))
	var rk: String = String(right.get("key", ""))
	if pose_facing(lk) == "" and pose_facing(rk) == "":
		return true   # no character on either side (picture and statue)
	if pose_facing(lk) != "" and shown_facing(lk, bool(left.get("mirror", false))) != "RIGHT":
		return false
	if pose_facing(rk) != "" and shown_facing(rk, bool(right.get("mirror", false))) != "LEFT":
		return false
	return true


## A tutorial hero standing on `hero_side` ("left" or "right" of the board) must look toward the board.
static func tutorial_mirror(speaker: String, hero_side: String) -> bool:
	var needed: int = RIGHT if hero_side == "left" else LEFT
	return needs_mirror(hero_of_speaker(speaker), needed)
