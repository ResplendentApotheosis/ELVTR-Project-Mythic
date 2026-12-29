# The How to play screen's content (IR-312): three tabs and their entries. Every text comes from ONE data file, data/ui/how_to_play.json.
# No text is typed in a script, so fixing a line means editing the file only.
# Check: run tests/screens/test_how_to_play_ir312.gd with -gselect=test_how_to_play_ir312.
class_name HowToPlayModel
extends RefCounted

const FILE: String = "res://data/ui/how_to_play.json"


static func tabs() -> Array:
	return ["Specials", "Combos", "Boosters"]


## Each: {"name", "shape", "text", "picture"}.
static func specials() -> Array:
	return _list("specials")


## Each: {"name", "text"}; one per row of the GDD's combo table.
static func combos() -> Array:
	return _list("combos")


## Each: {"name", "level", "text"}.
static func boosters() -> Array:
	return _list("boosters")


static func _list(key: String) -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if data is Dictionary and (data as Dictionary).get(key) is Array:
		return (data as Dictionary).get(key)
	return []
