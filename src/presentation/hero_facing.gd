# Which way each hero's picture looks (IR-260, IR-261): a table of the native facing, and the maths that says when a sprite must be mirrored
# so it faces the board (tutorial) or the other speaker (story). Pure functions, no nodes. Looks only.
# Check: run tests/presentation/test_hero_facing_ir260_261.gd in GUT.
class_name HeroFacing
extends RefCounted

const LEFT: int = -1
const RIGHT: int = 1
const SCREEN_CENTRE_X: float = 540.0   # story panels are laid out in a 1080 wide design

## The one place the table lives: hero -> the way the unmirrored picture looks (the owner's reading by eye, 27 Dec 2026).
const NATIVE: Dictionary = {"peafowl": RIGHT, "kancil": RIGHT, "binturong": RIGHT, "red_panda": LEFT}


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


## A story sprite entry: its written "mirror" when it has "auto_face": false or is not a table hero, else what the table says.
static func sprite_mirror(entry: Dictionary, needed: int) -> bool:
	var written: bool = bool(entry.get("mirror", false))
	var hero: String = hero_of_key(String(entry.get("key", "")))
	if entry.get("auto_face", true) == false or hero == "":
		return written
	return needs_mirror(hero, needed)


## One flag per sprite of a story panel: each table hero looks at the other sprite's x (several others: their mean x); a lone sprite looks at the screen centre.
static func story_mirrors(sprites: Array) -> Array[bool]:
	var out: Array[bool] = []
	for i in range(sprites.size()):
		var me: Dictionary = sprites[i] as Dictionary
		var others: Array[float] = []
		for j in range(sprites.size()):
			if j != i:
				others.append(float((sprites[j] as Dictionary).get("x", SCREEN_CENTRE_X)))
		var target_x: float = SCREEN_CENTRE_X
		if not others.is_empty():
			target_x = 0.0
			for x in others:
				target_x += x
			target_x /= float(others.size())
		var needed: int = RIGHT if target_x > float(me.get("x", SCREEN_CENTRE_X)) else LEFT
		out.append(sprite_mirror(me, needed))
	return out


## A tutorial hero standing on `hero_side` ("left" or "right" of the board) must look toward the board.
static func tutorial_mirror(speaker: String, hero_side: String) -> bool:
	var needed: int = RIGHT if hero_side == "left" else LEFT
	return needs_mirror(hero_of_speaker(speaker), needed)
