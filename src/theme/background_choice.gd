# Picks the level background and the home-screen thumbnails (IR-114): a world's decayed picture at 30% until its
# last level is won, then the restored one. Pure functions; names come from CharacterArt.
# Check: run the GUT suite on res://tests/theme (test_background_choice_ir114.gd).
class_name BackgroundChoice
extends RefCounted

const STRENGTH: float = 0.3
const LEVELS_PER_WORLD: int = 10


## World 1 to 5 of a level (levels 1-10 are world 1).
static func world_of(level: int) -> int:
	return clampi(ceili(float(level) / float(LEVELS_PER_WORLD)), 1, CharacterArt.BACKGROUND_RANGES.size())


## True once every level of the world is won (`next_level` is the lowest level not yet won).
static func world_restored(world: int, next_level: int) -> bool:
	return next_level > LEVELS_PER_WORLD * world


## The background of a level: {"key": "BG_11_20_decayed", "strength": 0.3}. A level being played is never in a
## restored world, so the restored key only shows up when the world is already won (e.g. a replay).
static func for_level(level: int, next_level: int) -> Dictionary:
	var world: int = world_of(level)
	var restored: bool = world_restored(world, next_level)
	return {"key": CharacterArt.background_key(world * LEVELS_PER_WORLD, restored), "strength": STRENGTH}


## The home-screen thumbnail of area 1-5: "" when not visited, decayed until complete, then restored.
static func thumbnail_key(area: int, next_level: int) -> String:
	if next_level < LEVELS_PER_WORLD * (area - 1) + 1:
		return ""
	return CharacterArt.background_key(area * LEVELS_PER_WORLD, world_restored(area, next_level))
