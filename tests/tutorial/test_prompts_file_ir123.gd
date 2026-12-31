# GUT tests for IR-123 (data/tutorial/prompts.json and its build-time check) and the TutorialPrompts loader.
# NEW API (tests/API_CONTRACT.md section 39.3), class TutorialPrompts, src/game/tutorial_prompts.gd, all static, `path` "" = the shipped file:
#   const PATH = "res://data/tutorial/prompts.json"
#   check(data: Dictionary, hoof_tap_level: int) -> Array[String]     problems, [] when the data is fine (the build-time check)
#   check_file(path: String, hoof_tap_level: int = -1) -> Array[String]  parses first (unreadable / not JSON -> one problem); -1 = MetaRules.booster_unlock_level("hoof_tap")
#   prompt(level: int, moment: String, path: String = "") -> Dictionary  {"speaker", "text"}, {} when absent
#   moments(level: int, path: String = "") -> Array[String]            the moment names of a level in file order
#   ally_lines(path = "") -> Array[String];  idle_hints(path = "") -> Array[String];  home_line(kind: String, path = "") -> Dictionary
# Check: run the GUT suite on res://tests/tutorial.
extends GutTest

const TA := preload("res://tests/helpers/tutorial_api.gd")
const NA := preload("res://tests/helpers/new_api.gd")

var _scratch: Array[String] = []


func after_each() -> void:
	for p in _scratch:
		TA.remove(p)
	_scratch = []


func _call(fn: String, args: Array) -> Variant:
	return NA.call_static(self, TA.TP, fn, args)


## Sets data at `path` (keys, e.g. ["levels", "2", "start", "text"]) to `value` and expects the check to find a problem.
func _bad_set(path: Array, value: Variant, what: String) -> void:
	var d: Dictionary = TA.valid_data()
	var node: Variant = d
	for i in range(path.size() - 1):
		node = node[path[i]]
	node[path[path.size() - 1]] = value
	assert_gt(TA.problems(self, d).size(), 0, what)


func _bad_erase(path: Array, what: String) -> void:
	var d: Dictionary = TA.valid_data()
	var node: Variant = d
	for i in range(path.size() - 1):
		node = node[path[i]]
	(node as Dictionary).erase(path[path.size() - 1])
	assert_gt(TA.problems(self, d).size(), 0, what)


# ---------------------------------------------------------------- the check on built data

func test_IR123_valid_data_has_no_problems() -> void:
	assert_eq(TA.problems(self, TA.valid_data()), [], "the builder's data passes")


func test_IR123_a_141_character_line_fails_and_140_passes() -> void:
	var d: Dictionary = TA.valid_data()
	d.levels["2"].start.text = "x".repeat(140)
	assert_eq(TA.problems(self, d), [], "140 passes")
	d.levels["2"].start.text = "x".repeat(141)
	assert_gt(TA.problems(self, d).size(), 0, "141 fails")


func test_IR123_empty_line_unknown_speaker_and_monkey_outside_26_and_38_fail() -> void:
	_bad_set(["levels", "2", "start", "text"], "", "empty text")
	_bad_set(["levels", "2", "start", "speaker"], "Rat", "unknown speaker")
	_bad_set(["levels", "2", "start", "speaker"], "Monkey", "Monkey on level 2")
	_bad_set(["levels", "3", "start"], {"speaker": "Kancil"}, "no text key")


func test_IR123_wrong_level_keys_or_moments_fail() -> void:
	var blk: Dictionary = {"speaker": "Kancil", "text": "x"}
	_bad_set(["levels", "9"], {"start": blk}, "a level 9 block")
	_bad_set(["levels", "50"], {"start": blk}, "a level 50 block")
	_bad_erase(["levels", "13"], "level 13 missing")
	_bad_set(["levels", "31", "after_win"], blk, "an unknown moment under level 31")
	_bad_erase(["levels", "31", "after_gourd_open"], "a moment missing")
	_bad_erase(["levels", "1", "first_move"], "level 1 first_move missing")


func test_IR123_ally_lines_idle_hints_home_and_version_are_checked() -> void:
	_bad_set(["ally_lines"], ["Thank you!"], "one ally line")
	_bad_set(["ally_lines"], ["Yay!", "Thank you!"], "ally lines in the wrong order")
	_bad_set(["idle_hints"], [{"text": "a"}, {"text": "b"}], "idle_hints with 2 lines")
	_bad_set(["idle_hints", 1, "text"], "", "an empty idle line")
	_bad_erase(["home", "no_lives"], "home.no_lives missing")
	_bad_set(["home", "extra"], {"speaker": "Kancil", "text": "x"}, "an extra home key")
	_bad_set(["version"], 2, "version 2")


func test_IR123_the_hoof_tap_block_key_follows_the_unlock_level() -> void:
	var d: Dictionary = TA.valid_data()
	assert_eq(TA.problems(self, d, 11), [])
	assert_gt(TA.problems(self, d, 12).size(), 0, "Hoof Tap moved to 12: a block at '11' no longer matches")
	var moved: Dictionary = TA.valid_data()
	var block: Variant = moved.levels["11"]
	moved.levels.erase("11")
	moved.levels["12"] = block
	assert_eq(TA.problems(self, moved, 12), [], "the block moves to '12' with it")


# ---------------------------------------------------------------- the shipped file

func test_IR123_the_shipped_file_exists_parses_and_passes_the_check() -> void:
	assert_true(FileAccess.file_exists(TA.FILE), "data/tutorial/prompts.json exists")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TA.FILE))
	assert_true(parsed is Dictionary, "it parses")
	if not parsed is Dictionary:
		return
	assert_eq(int(parsed.get("version", 0)), 1)
	var hoof: Variant = _call("check_file", [TA.FILE])
	assert_eq(hoof, [], "no problems in the shipped file")


func test_IR123_shipped_levels_and_moments_match_the_table() -> void:
	var data: Dictionary = TA.shipped()
	var levels: Dictionary = data.get("levels", {})
	assert_eq(levels.size(), 21, "21 levels (GDD row 98 plus 23, 29, 36 of IR-195)")
	for lv in TA.MOMENTS:
		assert_true(levels.has(lv), "level %s" % lv)
		if levels.has(lv):
			var got: Array = (levels[lv] as Dictionary).keys()
			var want: Array = (TA.MOMENTS[lv] as Array).duplicate()
			got.sort()
			want.sort()
			assert_eq(got, want, "level %s moments" % lv)
	assert_false(levels.has("9") or levels.has("50"))


func test_IR123_shipped_speakers_and_texts_of_the_fixed_lines() -> void:
	var lv: Dictionary = TA.shipped().get("levels", {})
	assert_eq(lv["26"].start.speaker, "Monkey")
	assert_eq(lv["38"].start.speaker, "Monkey")
	assert_eq(lv["34"].start.speaker, "Red Panda")
	assert_eq(lv["31"].start.speaker, "Binturong")
	assert_eq(lv["31"].start.text, "Look, water gourds! Only a special can break it. Tap the rocket to break it.")
	assert_eq(lv["4"].start.speaker, "Peafowl")
	assert_true(String(lv["4"].start.text).begins_with("Creep moss locks the pieces under it."))
	# CHANGED 24 Dec 2026 (IR-195): the owner's text replaced "...sealed in a creep cocoon. ..." and the pending state is gone; the exact strings are checked in test_prompts_round10_ir195.gd.
	assert_true(String(lv["26"].start.get("text", "")).begins_with("This glowing fragment is a piece of the Rat's soul."))   # CHANGED 28 Dec 2026 (IR-301)
	# CHANGED 31 Dec 2026 (IR-377): the owner's exact texts for the two fragment levels (cocoon at 26, riding piece at 38).
	var t26: String = String(lv["26"].start.get("text", ""))
	var t38: String = String(lv["38"].start.get("text", ""))
	assert_eq(t26, "This glowing fragment is a piece of the Rat's soul. It is trapped inside a pangolin cocoon. Match next to the cocoon to break it free.")
	assert_eq(t38, "Here is a loose soul fragment. Bring it down to the bottom row to save it.")
	assert_lte(t26.length(), 140)
	assert_true(t26.contains("cocoon") and t26.contains("Match next to") and t38.contains("loose") and t38.contains("bottom row"))
	for t in [t26.to_lower(), t38.to_lower()]:
		var words: PackedStringArray = t.replace(".", " ").replace(",", " ").split(" ", false)
		for w in ["he", "she", "his", "her", "him"]:
			assert_false(words.has(w), "no pronoun '%s' for the Rat" % w)
	assert_true(String(lv["26"].start.get("target", "")).contains("cell") and String(lv["38"].start.get("target", "")).contains("cell"), "both point with a cell target")
	assert_true(FileAccess.get_file_as_string("res://levels/level_026.json").contains("\"fragment\": true") or FileAccess.get_file_as_string("res://levels/level_026.json").contains("\"fragment\":true"), "IR-377 case 4: level 26 still holds the OB07 fragment")
	assert_true(FileAccess.get_file_as_string("res://levels/level_038.json").contains("fragment_item"), "IR-377 case 4: level 38 still has the fragment item")
	assert_false(bool(lv["26"].start.has("pending")), "no pending field")
	var d: Dictionary = TA.shipped()
	assert_eq(d.ally_lines, ["Thank you!", "Yay!"])
	assert_eq(((d.idle_hints as Array).map(func(h: Dictionary) -> String: return h.text)), TA.IDLE)
	for k in TA.HOME:
		assert_eq(d.home[k].text, TA.HOME[k], "home.%s" % k)


func test_IR123_shipped_hoof_tap_block_sits_at_the_unlock_level() -> void:
	var hoof: int = int(NA.call_static(self, "res://src/game/meta_rules.gd", "booster_unlock_level", ["hoof_tap"]))
	assert_true(TA.shipped().levels.has(str(hoof)), "the unlock block key is MetaRules.booster_unlock_level('hoof_tap')")


func test_IR123_player_words_use_the_gdd_names() -> void:
	var text: String = FileAccess.get_file_as_string(TA.FILE)
	for bad in ["pagoda", "petrified pillar", "fallen stone"]:
		assert_false(text.to_lower().contains(bad), "'%s' is not a GDD name" % bad)


# ---------------------------------------------------------------- the loader

func test_IR123_loader_reads_prompt_ally_idle_and_home_from_the_shipped_file() -> void:
	var p: Variant = _call("prompt", [4, "start"])
	assert_true(p is Dictionary and p.get("speaker", "") == "Peafowl", "prompt(4, 'start')")
	assert_eq(_call("prompt", [9, "start"]), {}, "no block for level 9")
	assert_eq(_call("ally_lines", []), ["Thank you!", "Yay!"])
	assert_eq(_call("idle_hints", []), TA.IDLE)
	var h: Variant = _call("home_line", ["no_lives"])
	assert_true(h is Dictionary and h.get("speaker", "") == "Peafowl")
	assert_eq(_call("moments", [11]), ["unlock", "after_first_tap"])


func test_IR123_changing_a_line_in_the_file_changes_what_the_loader_returns_with_no_code_change() -> void:
	var d: Dictionary = TA.valid_data()
	d.levels["2"].start.text = "A brand new line from the owner."
	d.ally_lines = ["Thank you!", "Yay!"]
	d.idle_hints[0].text = "Edited idle line."
	d.home.welcome_back.text = "Edited welcome."
	var path: String = TA.write(d, "swap")
	_scratch.append(path)
	assert_eq(String(_dict(_call("prompt", [2, "start", path])).get("text", "")), "A brand new line from the owner.")
	assert_eq(_arr(_call("idle_hints", [path]))[0] if _arr(_call("idle_hints", [path])).size() > 0 else "", "Edited idle line.")
	assert_eq(String(_dict(_call("home_line", ["welcome_back", path])).get("text", "")), "Edited welcome.")
	assert_ne(String(_dict(_call("prompt", [2, "start"])).get("text", "")), "A brand new line from the owner.", "the shipped file is untouched")


func test_IR123_check_file_fails_on_a_missing_file_and_on_bad_json() -> void:
	var r: Variant = _call("check_file", ["user://zf_no_such_prompts.json", 11])
	assert_true(r is Array and (r as Array).size() > 0, "missing file")
	var path: String = TA.write("{ not json", "bad")
	_scratch.append(path)
	var r2: Variant = _call("check_file", [path, 11])
	assert_true(r2 is Array and (r2 as Array).size() > 0, "bad json")


func test_IR123_no_shipped_line_is_written_in_src() -> void:
	var data: Dictionary = TA.shipped()
	var lines: Array[String] = []
	for lv in data.get("levels", {}):
		for m in data.levels[lv]:
			lines.append(String(data.levels[lv][m].get("text", "")))   # CHANGED 24 Dec 2026: every row has a text now (no pending rows, IR-195); get() so a missing text is reported by IR-195 T1, not by a script error
	for k in data.get("home", {}):
		lines.append(String(data.home[k].text))
	for h in data.get("idle_hints", []):
		lines.append(String(h.text))
	var offenders: Array[String] = []
	_scan("res://src", lines, offenders)
	assert_eq(offenders, [], "words live in the data file only")


func _scan(dir: String, lines: Array[String], offenders: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".gd"):
			continue
		var src: String = FileAccess.get_file_as_string(dir.path_join(f))
		for l in lines:
			if l.length() > 12 and src.contains(l):
				offenders.append("%s: %s" % [dir.path_join(f), l])
	for d in DirAccess.get_directories_at(dir):
		_scan(dir.path_join(d), lines, offenders)


func _dict(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


func _arr(v: Variant) -> Array:
	return v if v is Array else []
