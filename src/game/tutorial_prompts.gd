# Reads the tutorial words (IR-123) from data/tutorial/prompts.json: level prompts, ally lines, idle hints, home lines.
# No shipped line is written in code. check() is the build-time check (version, level keys, moments, speakers, length).
# Check: run the GUT suite on res://tests/tutorial (test_prompts_file_ir123.gd).
class_name TutorialPrompts
extends RefCounted

const PATH: String = "res://data/tutorial/prompts.json"
const MAX_TEXT: int = 140
const SPEAKERS: Array[String] = ["Kancil", "Binturong", "Red Panda", "Peafowl", "Monkey"]
const MONKEY_LEVELS: Array[String] = ["26", "38"]
const HOME_KINDS: Array[String] = ["first_visit", "welcome_back", "no_lives"]
const HOME_FIRST_VISIT_ID: String = "home.first_visit"
const ALLY_LINES: Array[String] = ["Thank you!", "Yay!"]
const HOOF_MOMENTS: Array[String] = ["unlock", "after_first_tap"]

## IR-124: level key -> the moments its block holds. The Hoof Tap block is added under its unlock level by moments_table().
const MOMENTS: Dictionary = {
	"1": ["start", "first_move", "after_first_match"], "2": ["start"], "3": ["start"], "4": ["start", "after_gourd_open"],
	"5": ["hint"], "6": ["start"], "7": ["start"], "8": ["start"], "10": ["start"],
	"12": ["start"], "13": ["start"], "16": ["start"], "17": ["start"], "22": ["start"], "23": ["unlock", "after_first_use"], "26": ["start"],
	"29": ["unlock", "after_first_use"], "34": ["start"], "36": ["unlock", "after_first_use"], "38": ["start"],   # 23, 29, 36: IR-195
}


## The table of expected level keys and moments for this Hoof Tap unlock level.
static func moments_table(hoof_tap_level: int) -> Dictionary:
	var table: Dictionary = MOMENTS.duplicate(true)
	table[str(hoof_tap_level)] = HOOF_MOMENTS.duplicate()
	return table


## Every "<level>.<moment>" id of the file, plus the home mark. Empty when the file can't be read.
static func valid_ids(path: String = "") -> Array[String]:
	var out: Array[String] = []
	var data: Dictionary = _load(path)
	if data.is_empty():
		return out
	var levels: Dictionary = data.get("levels", {}) as Dictionary
	for lv in levels:
		for m in (levels[lv] as Dictionary):
			out.append("%s.%s" % [lv, m])
	out.append(HOME_FIRST_VISIT_ID)
	return out


# ---------------------------------------------------------------- the check

## Problems found in `data` ([] = fine).
static func check(data: Dictionary, hoof_tap_level: int) -> Array[String]:
	var problems: Array[String] = []
	if int(data.get("version", 0)) != 1:
		problems.append("version must be 1")
	var table: Dictionary = moments_table(hoof_tap_level)
	var levels: Variant = data.get("levels")
	if not levels is Dictionary:
		problems.append("levels must be an object")
	else:
		for lv in table:
			if not (levels as Dictionary).has(lv):
				problems.append("level %s is missing" % lv)
		for lv in levels:
			if not table.has(lv):
				problems.append("level %s should not have a block" % lv)
				continue
			_check_block(String(lv), (levels as Dictionary)[lv], table[lv], problems)
	if str(data.get("ally_lines")) != str(ALLY_LINES):
		problems.append("ally_lines must be exactly %s" % [ALLY_LINES])
	var idle: Variant = data.get("idle_hints")
	if not idle is Array or (idle as Array).size() != 3:
		problems.append("idle_hints must hold exactly 3 lines")
	else:
		for h in idle:
			if not h is Dictionary or not _good_text((h as Dictionary).get("text")):
				problems.append("an idle hint needs a text of 1 to %d characters" % MAX_TEXT)
	var home: Variant = data.get("home")
	if not home is Dictionary or (home as Dictionary).size() != HOME_KINDS.size():
		problems.append("home must hold exactly first_visit, welcome_back, no_lives")
	else:
		for k in HOME_KINDS:
			if not (home as Dictionary).has(k):
				problems.append("home.%s is missing" % k)
			else:
				_check_line("home." + k, (home as Dictionary)[k], "", problems)
	return problems


static func _check_block(level: String, block: Variant, want: Array, problems: Array[String]) -> void:
	if not block is Dictionary:
		problems.append("level %s must be an object" % level)
		return
	var b: Dictionary = block
	for m in want:
		if not b.has(m):
			problems.append("level %s: moment %s is missing" % [level, m])
	for m in b:
		if not want.has(m):
			problems.append("level %s: unknown moment %s" % [level, m])
		else:
			_check_line("%s.%s" % [level, m], b[m], level, problems)


static func _check_line(id: String, line: Variant, level: String, problems: Array[String]) -> void:
	if not line is Dictionary:
		problems.append("%s must be an object" % id)
		return
	var speaker: String = String((line as Dictionary).get("speaker", ""))
	if not SPEAKERS.has(speaker):
		problems.append("%s: unknown speaker '%s'" % [id, speaker])
	elif speaker == "Monkey" and not MONKEY_LEVELS.has(level):
		problems.append("%s: Monkey speaks only on levels 26 and 38" % id)
	var d: Dictionary = line as Dictionary
	if d.has("text") or not (d.get("pending", false) is bool and bool(d.get("pending", false))):
		if not _good_text(d.get("text")):   # IR-195: text is 1 to 140 characters, unless the line is marked pending
			problems.append("%s: text must be 1 to %d characters (or the line must be marked pending)" % [id, MAX_TEXT])
	if d.has("target") and not _good_target(d.get("target")):
		problems.append("%s: target must be none, or button, cell, lines joined by +" % id)


## IR-195: "none" alone, or words from button, cell, lines joined by "+".
static func _good_target(target: Variant) -> bool:
	if not target is String or (target as String) == "":
		return false
	var words: PackedStringArray = (target as String).split("+")
	if words.has("none"):
		return words.size() == 1
	for w in words:
		if not ["button", "cell", "lines"].has(w):
			return false
	return true


static func _good_text(text: Variant) -> bool:
	return text is String and (text as String).length() >= 1 and (text as String).length() <= MAX_TEXT


## check() on a file. A missing file or bad JSON is one problem. hoof_tap_level -1 = MetaRules.booster_unlock_level("hoof_tap").
static func check_file(path: String, hoof_tap_level: int = -1) -> Array[String]:
	var file: String = PATH if path == "" else path
	if not FileAccess.file_exists(file):
		return ["%s does not exist" % file]
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(file)) != OK or not json.data is Dictionary:
		return ["%s is not a JSON object" % file]
	var hoof: int = MetaRules.booster_unlock_level("hoof_tap") if hoof_tap_level < 0 else hoof_tap_level
	return check(json.data as Dictionary, hoof)


# ---------------------------------------------------------------- reading

## {"speaker", "text"} of one moment, or {} when absent.
static func prompt(level: int, moment: String, path: String = "") -> Dictionary:
	var block: Variant = _levels(path).get(str(level))
	if block is Dictionary and (block as Dictionary).get(moment) is Dictionary:
		return ((block as Dictionary)[moment] as Dictionary).duplicate()
	return {}


## The moment names of a level, in file order.
static func moments(level: int, path: String = "") -> Array[String]:
	var out: Array[String] = []
	var block: Variant = _levels(path).get(str(level))
	if block is Dictionary:
		for m in (block as Dictionary):
			out.append(String(m))
	return out


static func ally_lines(path: String = "") -> Array[String]:
	var out: Array[String] = []
	var list: Variant = _load(path).get("ally_lines")
	if list is Array:
		for l in list:
			out.append(String(l))
	return out


static func idle_hints(path: String = "") -> Array[String]:
	var out: Array[String] = []
	var list: Variant = _load(path).get("idle_hints")
	if list is Array:
		for h in list:
			if h is Dictionary:
				out.append(String((h as Dictionary).get("text", "")))
	return out


static func home_line(kind: String, path: String = "") -> Dictionary:
	var home: Variant = _load(path).get("home")
	if home is Dictionary and (home as Dictionary).get(kind) is Dictionary:
		return ((home as Dictionary)[kind] as Dictionary).duplicate()
	return {}


static func _levels(path: String) -> Dictionary:
	var levels: Variant = _load(path).get("levels")
	return levels as Dictionary if levels is Dictionary else {}


static func _load(path: String) -> Dictionary:
	var file: String = PATH if path == "" else path
	if not FileAccess.file_exists(file):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(file)) != OK or not json.data is Dictionary:
		return {}
	return json.data as Dictionary


# ---------------------------------------------------------------- pending text (IR-195, OQ-277)

## "<level>.<moment>" of every level line marked pending, in file order.
static func pending_ids(path: String = "") -> Array[String]:
	var out: Array[String] = []
	var levels: Dictionary = _levels(path)
	for lv in levels:
		if not levels[lv] is Dictionary:
			continue
		for m in (levels[lv] as Dictionary):
			var line: Variant = (levels[lv] as Dictionary)[m]
			if line is Dictionary and bool((line as Dictionary).get("pending", false)):
				out.append("%s.%s" % [lv, m])
	return out


## The release build refuses to ship while a line is pending: one problem per pending id ([] = fine to ship).
static func release_check(path: String = "") -> Array[String]:
	var out: Array[String] = []
	for id in pending_ids(path):
		out.append("%s: the owner's text has not arrived (pending)" % id)
	return out


## The text a line shows. A pending line shows nothing in a release build and a marked placeholder in debug.
static func shown_text(id: String, line: Dictionary, release: bool) -> String:
	if bool(line.get("pending", false)) and String(line.get("text", "")) == "":
		return "" if release else "[PENDING %s]" % id
	return String(line.get("text", ""))
