# The How to play screen's content (IR-312): three tabs and their entries. Every text comes from ONE data file, data/ui/how_to_play.json.
# No text is typed in a script, so fixing a line means editing the file only.
# Check: run tests/screens/test_how_to_play_ir312.gd with -gselect=test_how_to_play_ir312.
class_name HowToPlayModel
extends RefCounted

const FILE: String = "res://data/ui/how_to_play.json"


static func tabs() -> Array:
	return ["Specials", "Combos", "Boosters"]


static func specials_intro() -> String:
	return _text("specials_intro")


static func specials_footer() -> String:
	return _text("specials_footer")


static func combos_intro() -> String:
	return _text("combos_intro")


static func boosters_pre_level() -> String:
	return _text("boosters_pre_level")


static func boosters_during_line() -> String:
	return _text("boosters_during_line")


static func boosters_pre_heading() -> String:
	return _text("boosters_pre_heading")


static func boosters_during_heading() -> String:
	return _text("boosters_during_heading")


## Each: {"name", "make" (how to make it), "text" (what it does), "picture"}.
static func specials() -> Array:
	return _list("specials")


## Each: {"name" (the swap), "text" (the result), "pictures" (two art keys)}; 8 rows.
static func combos() -> Array:
	return _list("combos")


## Each: {"name", "price", "picture"}; the three pre-level items.
static func pre_level_items() -> Array:
	return _list("pre_level_items")


## Each: {"name", "hero", "level", "price", "text", "icon"}.
static func boosters() -> Array:
	return _list("boosters")


static func _data() -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return data if data is Dictionary else {}


static func _text(key: String) -> String:
	return String(_data().get(key, ""))


static func _list(key: String) -> Array:
	var list: Variant = _data().get(key)
	return list if list is Array else []
