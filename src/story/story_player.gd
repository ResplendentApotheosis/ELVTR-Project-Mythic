# Plays one story beat (IR-98): reads res://data/story/beat_NNN.json and steps through its panels.
# tap() shows the next panel and closes after the last one; skip() closes at once. Either way the beat is
# marked seen in the save (IR-87); a key first-time beat (IR-235) has no Skip until seen and is marked only when it closes. Pure logic: the grey box's story view draws the box (and a scene's picture).
# Check: tests/story/test_story_player_ir98.gd; in the grey box, start level 15 and the card shows first.
class_name StoryPlayer
extends RefCounted

const FOLDER: String = "res://data/story/"

var _level: int = 0
var _delivered_as: String = ""
var _background: String = ""          # a story scene's background picture key ("" = none)
var _texts: Array[String] = []
var _panels: Array[Dictionary] = []   # the whole panel (text, side, speaker, sprites, darken...)
var _index: int = 0
var _open: bool = false
var _loaded: bool = false
var _key: bool = false
var _save: SaveService


func _init(level: int, save: SaveService) -> void:
	_level = level
	_save = save
	_load()


## The data file of a beat level, e.g. 15 -> "res://data/story/beat_015.json".
static func path_for(level: int) -> String:
	return FOLDER + "beat_%03d.json" % level


## A panel is kept when it has words or something to show (sprites); a fully empty one is skipped.
func _load() -> void:
	var path: String = path_for(_level)
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return
	for panel in (data as Dictionary).get("panels", []):
		if not panel is Dictionary:
			continue
		var p: Dictionary = panel
		var text: String = String(p.get("text", ""))
		var sprites: Variant = p.get("sprites", [])
		var has_sprites: bool = sprites is Array and not (sprites as Array).is_empty()
		if text.strip_edges() != "" or has_sprites:
			_texts.append(text)
			_panels.append(p)
	if _texts.is_empty():
		return
	_key = (data as Dictionary).get("key_first_view", false) == true
	_delivered_as = String((data as Dictionary).get("delivered_as", ""))
	_background = String((data as Dictionary).get("background", ""))
	_loaded = true
	_open = true


func is_loaded() -> bool:
	return _loaded


func level() -> int:
	return _level


## "comic", "card", "dialogue", "poster" or "scene".
func delivered_as() -> String:
	return _delivered_as


## A story scene's background picture key (a CharacterArt key, e.g. "BG_21_30_decayed"); "" when none.
func background_key() -> String:
	return _background


func panel_count() -> int:
	return _texts.size()


## 0 for the first panel.
func current_index() -> int:
	return _index


func current_text() -> String:
	return _texts[_index] if _loaded else ""


## The whole current panel from the data file (e.g. {"text": ..., "side": "right"}); {} when nothing loaded.
func current_panel() -> Dictionary:
	return _panels[_index] if _loaded else {}


## True from a good load until the last panel is tapped past or Skip is pressed.
func is_open() -> bool:
	return _open


## A tap on the card: the next panel, or after the last one close and mark the beat seen.
func tap() -> void:
	if not _open:
		return
	if _index < _texts.size() - 1:
		_index += 1
	else:
		_close()


## The Skip button: close at once and mark the beat seen.
func skip() -> void:
	if not skip_available():
		return
	if _open:
		_close()


func _close() -> void:
	_open = false
	_save.mark_story_beat_seen(_level)


## IR-235: the file's "key_first_view" flag.
func is_key_first_view() -> bool:
	return _key


## IR-236: false while this is a key beat that is not in the save's seen list yet.
func skip_available() -> bool:
	return not _key or (_save.seen_story_beats() as Array).has(_level)


## Build-time check of a beat file's data (IR-235): "key_first_view" must be true or false.
static func check_data(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if data.has("key_first_view") and not data.get("key_first_view") is bool:
		errors.append("IR-235: key_first_view must be true or false")
	return errors
