# Story pictures (handoff section 18): the four full-screen level 1 comic panels, key -> "res://" path, a
# load-once lookup, and comic_key(level, panel) to pick the picture behind a comic panel.
# Check: run tests/story/test_story_art_keys.gd; in the grey box, forget seen story beats and load level 1.
class_name StoryArt
extends RefCounted

## Key -> image path. Each comic picture is 1080 x 1920, no transparency.
const TEXTURES: Dictionary = {
	"STORY_COMIC_01_A": "res://assets/story/comic_01_a.jpg",
	"STORY_COMIC_01_B": "res://assets/story/comic_01_b.jpg",
	"STORY_COMIC_01_C": "res://assets/story/comic_01_c.jpg",
	"STORY_COMIC_01_D": "res://assets/story/comic_01_d.jpg",
}

## The comic panel letters, in the order of the panels in data/story/beat_001.json.
const LEVEL_1_LETTERS: Array[String] = ["A", "B", "C", "D"]

static var _loaded: Dictionary = {}   # key -> Texture2D, so each file is loaded once


static func has_art(key: String) -> bool:
	return texture(key) != null


## The picture for `key`, or null for an unknown key or a missing file.
static func texture(key: String) -> Texture2D:
	if key == "" or not TEXTURES.has(key):
		return null
	if _loaded.has(key):
		return _loaded[key] as Texture2D
	var path: String = String(TEXTURES[key])
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path) as Texture2D
	if tex != null:
		_loaded[key] = tex
	return tex


## The comic picture key for panel `panel` (0 = first) of level `level`'s story beat, or "" when there is none.
## Only level 1 has a comic so far.
static func comic_key(level: int, panel: int) -> String:
	if level != 1 or panel < 0 or panel >= LEVEL_1_LETTERS.size():
		return ""
	return "STORY_COMIC_01_" + LEVEL_1_LETTERS[panel]
