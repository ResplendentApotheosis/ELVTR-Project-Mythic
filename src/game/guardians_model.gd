# The Guardians screen's content (IR-311): the Rat card (soul fragments, pips) and the names of the 11 locked guardians (data/ui/guardians.json).
# Reads the save only. At 8 fragments the line reads "The Rat is awake" (OQ-374 f).
# Check: run tests/screens/test_guardians_ir311.gd with -gselect=test_guardians_ir311.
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
