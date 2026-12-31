# The Guardians screen's content (IR-311, IR-374): the Rat card (soul fragments, pips) and the 11 other guardians' statue cards (names from data/ui/guardians.json).
# Reads the save only. At 8 fragments the line reads "The Rat is awake" (OQ-374 f).
# Check: run tests/screens/test_guardians_ir311.gd and test_guardians_ir374.gd with -gselect.
class_name GuardiansModel
extends RefCounted

const FILE: String = "res://data/ui/guardians.json"


## {"count_line", "more_line", "pips" (8 bools, first F true), "awake"}.
static func card(save: SaveService) -> Dictionary:
	var need: int = MetaRules.RAT_FRAGMENTS_NEEDED
	var have: int = clampi(save.fragments("rat"), 0, need)
	var pips: Array = []
	for i in range(need):
		pips.append(i < have)
	return {
		"count_line": "%d of %d soul fragments" % [have, need],
		"more_line": "The Rat is awake" if have >= need else "%d more to wake the Rat" % (need - have),
		"pips": pips,
		"awake": have >= need,
	}


## The other 11 guardians' names.
static func locked_names() -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if data is Dictionary and (data as Dictionary).get("locked") is Array:
		return (data as Dictionary).get("locked")
	return []


## IR-374: every other guardian needs 12 fragments (GDD, Meta and economy); the Rat needs 8.
const OTHER_NEED: int = 12


## The 11 statue cards in zodiac order: {"key" (lower case), "name", "count_line" ("0 of 12")}. The count is the saved fragments of that guardian.
static func other_cards(save: SaveService) -> Array:
	var out: Array = []
	for n in locked_names():
		var key: String = String(n).to_lower()
		var have: int = clampi(save.fragments(key), 0, OTHER_NEED)
		out.append({"key": key, "name": String(n), "count_line": "%d of %d" % [have, OTHER_NEED]})
	return out
