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


## IR-327 (rewritten 30 Dec 2026): the native facing of EVERY hero and Monkey picture the story and the tutorials use.
## Values: "R" right, "SR" slightly right, "F" front, "SL" slightly left, "L" left. It is data: the owner reads the pictures by eye and may correct a row.
## There is no default: a key with no row has no facing ("").
const POSE_FACING: Dictionary = {
	"HERO_kancil_idle": "R", "HERO_kancil_ready": "R", "HERO_kancil_ready1": "R", "HERO_kancil_surprised": "R", "HERO_kancil_try_again": "R",
	"HERO_kancil_solemn": "SR", "HERO_kancil_concern": "R", "HERO_kancil_worried": "SR", "HERO_kancil_booster": "R", "HERO_kancil_cheer": "SR",
	"HERO_binturong_idle": "SR", "HERO_binturong_ready": "R", "HERO_binturong_try_again": "R", "HERO_binturong_surprised": "R", "HERO_binturong_gourd": "SR",
	"HERO_binturong_worried": "SR", "HERO_binturong_booster": "L", "HERO_binturong_solemn": "F", "HERO_binturong_concern": "F", "HERO_binturong_cheer": "F",
	"HERO_peafowl_idle": "R", "HERO_peafowl_ready": "R", "HERO_peafowl_try_again": "R", "HERO_peafowl_worried": "R", "HERO_peafowl_solemn": "R",
	"HERO_peafowl_concern": "R", "HERO_peafowl_surprised": "R", "HERO_peafowl_cheer": "L", "HERO_peafowl_fan": "L", "HERO_peafowl_booster": "F",
	"HERO_red_panda_ready": "R", "HERO_red_panda_try_again": "SR", "HERO_red_panda_idle": "SR", "HERO_red_panda_booster": "SL", "HERO_red_panda_worried": "SL",
	"HERO_red_panda_concern": "F", "HERO_red_panda_solemn": "F", "HERO_red_panda_surprised": "F", "HERO_red_panda_cheer": "F",
	"MENTOR_MONKEY_idle": "SR", "MENTOR_MONKEY_lecturing": "R", "MENTOR_MONKEY_pointing": "R", "MENTOR_MONKEY_surprised": "R", "MENTOR_MONKEY_reveal": "SR", "MENTOR_MONKEY_approving": "F",
}

## IR-327: panels that still fail after the mirrors. Each row: {"beat", "panel" (1-based), "character" (the picture key), "feeling" (the pose wanted)}. Empty: every panel passes.
const MISSING_POSES: Array = []


## "R", "SR", "F", "SL" or "L" for a character picture key; "" for a key with no row (a statue, a villain, a fragment, or a missing row).
static func pose_facing(key: String) -> String:
	return String(POSE_FACING.get(key, ""))


## The facing the picture shows: its native one, mirrored when asked (R<->L, SR<->SL, F stays F).
static func shown_facing(key: String, mirrored: bool) -> String:
	var n: String = pose_facing(key)
	if not mirrored:
		return n
	var swap: Dictionary = {"R": "L", "L": "R", "SR": "SL", "SL": "SR"}
	return String(swap.get(n, n))


## True when a two-sprite panel passes IR-327: the left character shows R, SR or F, the right shows L, SL or F, and two characters are not both F.
## A sprite with no row (statue, fragment) is an object: it is not checked and counts as neutral.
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
	var ls: String = shown_facing(String(left.get("key", "")), bool(left.get("mirror", false)))
	var rs: String = shown_facing(String(right.get("key", "")), bool(right.get("mirror", false)))
	if ls != "" and not ["R", "SR", "F"].has(ls):
		return false
	if rs != "" and not ["L", "SL", "F"].has(rs):
		return false
	return not (ls == "F" and rs == "F")



## IR-347: the native TAIL side of every picture in POSE_FACING: "L", "R" or "N" (no visible tail side). The producer's by-eye reading, 30 Dec 2026; the owner may correct a row.
## A mirrored picture swaps L and R. Rule: the left character's shown tail is L (or N), the right one's is R (or N), so the tail is on the outside and the character looks inward.
const POSE_TAIL: Dictionary = {
	"HERO_kancil_idle": "L", "HERO_kancil_ready": "L", "HERO_kancil_ready1": "L", "HERO_kancil_surprised": "L", "HERO_kancil_try_again": "L",
	"HERO_kancil_solemn": "L", "HERO_kancil_concern": "L", "HERO_kancil_worried": "L", "HERO_kancil_booster": "L", "HERO_kancil_cheer": "L",
	"HERO_binturong_idle": "L", "HERO_binturong_ready": "L", "HERO_binturong_try_again": "L", "HERO_binturong_surprised": "L", "HERO_binturong_gourd": "L",
	"HERO_binturong_worried": "L", "HERO_binturong_booster": "R", "HERO_binturong_solemn": "R", "HERO_binturong_concern": "R", "HERO_binturong_cheer": "L",
	"HERO_peafowl_idle": "L", "HERO_peafowl_ready": "L", "HERO_peafowl_try_again": "L", "HERO_peafowl_worried": "L", "HERO_peafowl_solemn": "L",
	"HERO_peafowl_concern": "L", "HERO_peafowl_surprised": "L", "HERO_peafowl_cheer": "R", "HERO_peafowl_fan": "R", "HERO_peafowl_booster": "N",
	"HERO_red_panda_ready": "L", "HERO_red_panda_try_again": "L", "HERO_red_panda_idle": "L", "HERO_red_panda_booster": "R", "HERO_red_panda_worried": "R",
	"HERO_red_panda_concern": "R", "HERO_red_panda_solemn": "R", "HERO_red_panda_surprised": "R", "HERO_red_panda_cheer": "R",
	"MENTOR_MONKEY_idle": "L", "MENTOR_MONKEY_lecturing": "L", "MENTOR_MONKEY_pointing": "L", "MENTOR_MONKEY_surprised": "L", "MENTOR_MONKEY_reveal": "L", "MENTOR_MONKEY_approving": "L",
}


## "L", "R" or "N" for a picture key; "" for a key with no row.
static func pose_tail(key: String) -> String:
	return String(POSE_TAIL.get(key, ""))


## The tail side the picture shows: its native one, swapped when mirrored (L<->R, N stays N, no row stays "").
static func shown_tail(key: String, mirrored: bool) -> String:
	var t: String = pose_tail(key)
	if not mirrored:
		return t
	return {"L": "R", "R": "L"}.get(t, t)


## True when a two-sprite panel has its tails on the outside (IR-347): the left character's shown tail is L or N, the right one's is R or N.
## Pictures with no tail row (statues, fragments, villains) are objects and are not checked. Other panels pass.
static func panel_tails_outside(sprites: Array) -> bool:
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
	var lt: String = shown_tail(String(left.get("key", "")), bool(left.get("mirror", false)))
	var rt: String = shown_tail(String(right.get("key", "")), bool(right.get("mirror", false)))
	if lt != "" and lt != "L" and lt != "N":
		return false
	if rt != "" and rt != "R" and rt != "N":
		return false
	return true


## The picture a speaker uses in a tutorial ("Red Panda" -> "HERO_red_panda_idle", "Monkey" -> "MENTOR_MONKEY_idle"); "" for an unknown name.
static func tutorial_key(speaker: String) -> String:
	if speaker == "Monkey":
		return "MENTOR_MONKEY_idle"
	var hero: String = hero_of_speaker(speaker)
	return "HERO_%s_idle" % hero if hero != "" else ""


## A tutorial hero standing on `hero_side` ("left" or "right" of the board) must have its tail on its own side and face the board (IR-347, IR-260).
## The tail decides, then the facing; the Monkey is covered too.
static func tutorial_mirror(speaker: String, hero_side: String) -> bool:
	var key: String = tutorial_key(speaker)
	if key == "":
		return false
	var own_tail: String = "L" if hero_side == "left" else "R"
	var board_way: Array = ["R", "SR", "F"] if hero_side == "left" else ["L", "SL", "F"]
	var plain_ok: bool = [own_tail, "N"].has(shown_tail(key, false)) and board_way.has(shown_facing(key, false))
	return not plain_ok
