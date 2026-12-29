# Test helper for IR-123 to IR-127 (tutorial prompts, welcome page, tutorial_seen). Loads classes that may not exist yet through
# load()/call() so a missing class fails ONE test with a clear message. Also holds the moment table of IR-124 and a valid data builder.
# Check: used by tests/tutorial, tests/game and tests/save_service (the IR-123 to IR-127 files).
extends RefCounted

const NewApi = preload("res://tests/helpers/new_api.gd")
const TP: String = "res://src/game/tutorial_prompts.gd"
const FILE: String = "res://data/tutorial/prompts.json"
const SPEAKERS: Array = ["Kancil", "Binturong", "Red Panda", "Peafowl", "Monkey"]

## IR-124 table: level -> the moments the file holds (in the table's order). Level "11" is the Hoof Tap level (MetaRules).
const MOMENTS: Dictionary = {
	"1": ["start", "first_move", "after_first_match"], "2": ["start"], "3": ["start"], "4": ["start"], "19": ["start"], "31": ["start", "after_gourd_open"],
	"5": ["hint"], "6": ["start"], "8": ["start"], "10": ["start"], "11": ["unlock", "after_first_tap"],
	"12": ["start"], "13": ["start"], "16": ["start"], "17": ["start"], "23": ["unlock", "after_first_use"], "26": ["start", "after_first_collect"], "29": ["unlock", "tap_piece", "pick_line", "after_first_use"], "34": ["start"], "36": ["unlock", "after_first_use"], "38": ["start"],   # 23, 29, 36 added 24 Dec 2026 (IR-195); 29 has four moments since the owner text (29.tap_piece, 29.pick_line)
}
const IDLE: Array = ["Stuck? Try this swap!", "Look at the glow. That move works.", "Need a hand? This one clears something."]
const HOME: Dictionary = {
	"first_visit": "Tap Play and let's save the forest!",
	"welcome_back": "Welcome back! The forest is waiting.",
	"no_lives": "We need a rest. A life comes back every 20 minutes.",
}


## A valid data dictionary (every line "ok"); Monkey on levels 26 and 38 like the shipped file.
static func valid_data() -> Dictionary:
	var levels: Dictionary = {}
	for lv in MOMENTS:
		var block: Dictionary = {}
		for m in MOMENTS[lv]:
			block[m] = {"speaker": "Monkey" if lv == "26" or lv == "38" else "Kancil", "text": "ok", "target": "none"}   # "target" added 24 Dec 2026 (IR-195 (5))
		levels[lv] = block
	return {
		"version": 1, "levels": levels, "ally_lines": ["Thank you!", "Yay!"],
		"idle_hints": [{"text": IDLE[0]}, {"text": IDLE[1]}, {"text": IDLE[2]}],
		"home": {"first_visit": {"speaker": "Kancil", "text": HOME.first_visit}, "welcome_back": {"speaker": "Kancil", "text": HOME.welcome_back},
			"no_lives": {"speaker": "Peafowl", "text": HOME.no_lives}},
	}


## Writes `data` as JSON under user:// and returns the path (the caller removes it with remove()).
static func write(data: Variant, tag: String = "") -> String:
	var path: String = "user://zf_prompts_%s_%d.json" % [tag, Time.get_ticks_usec()]
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data) if not data is String else data)
	f.close()
	return path


static func remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func shipped() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return parsed if parsed is Dictionary else {}


## TutorialPrompts.check(data, hoof_tap_level) -> Array of problem strings ([] = fine). null (and a failed test) when missing.
static func problems(t: GutTest, data: Dictionary, hoof: int = 11) -> Array:
	var r: Variant = NewApi.call_static(t, TP, "check", [data, hoof])
	return r if r is Array else ["<missing API>"]
