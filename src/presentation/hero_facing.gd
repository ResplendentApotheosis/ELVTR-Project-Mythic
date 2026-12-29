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


## IR-305: native facing of the story pictures that are not "RIGHT" ("LEFT" or "FRONT"). Every other character picture looks RIGHT.
const POSE_FACING: Dictionary = {
	"HERO_peafowl_cheer": "LEFT", "HERO_peafowl_fan": "FRONT",
	"HERO_binturong_worried": "LEFT", "HERO_binturong_concern": "FRONT", "HERO_binturong_solemn": "FRONT", "HERO_binturong_cheer": "FRONT",
	"HERO_red_panda_surprised": "FRONT", "HERO_red_panda_worried": "FRONT", "HERO_red_panda_concern": "FRONT",
	"HERO_red_panda_solemn": "FRONT", "HERO_red_panda_cheer": "FRONT",
}


## "RIGHT", "LEFT" or "FRONT" for a character picture key; "" for a key that is not a character (statue, villain, fragment...).
static func pose_facing(key: String) -> String:
	if POSE_FACING.has(key):
		return String(POSE_FACING[key])
	if key.begins_with("HERO_") or key.begins_with("MENTOR_MONKEY_"):
		return "RIGHT"
	return ""


## The facing the picture shows: its native one, reversed when mirrored (FRONT stays FRONT).
static func shown_facing(key: String, mirrored: bool) -> String:
	var n: String = pose_facing(key)
	if mirrored and n == "RIGHT":
		return "LEFT"
	if mirrored and n == "LEFT":
		return "RIGHT"
	return n


## True when no character of a two-sprite panel looks away from its partner (left slot shows RIGHT or FRONT, right slot LEFT or FRONT).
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
	if shown_facing(String(left.get("key", "")), bool(left.get("mirror", false))) == "LEFT":
		return false
	if shown_facing(String(right.get("key", "")), bool(right.get("mirror", false))) == "RIGHT":
		return false
	return true


## A tutorial hero standing on `hero_side` ("left" or "right" of the board) must look toward the board.
static func tutorial_mirror(speaker: String, hero_side: String) -> bool:
	var needed: int = RIGHT if hero_side == "left" else LEFT
	return needs_mirror(hero_of_speaker(speaker), needed)
