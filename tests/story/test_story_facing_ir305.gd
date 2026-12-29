# GUT tests for IR-305 (28 Dec 2026): in every conversation the characters face each other. Each story sprite key has a native facing (RIGHT, LEFT or FRONT);
# in a two-character panel the left one (x 300) must SHOW RIGHT or FRONT and the right one (x 780) LEFT or FRONT; shown = native reversed when `mirror` is true;
# the override flag no longer exempts a sprite. The table below is the rule's, typed here on purpose so the test does not read the answer from the code.
# NEW API (tests/API_CONTRACT_b.md B2): HeroFacing.pose_facing(key) -> "RIGHT"|"LEFT"|"FRONT"|"" ; HeroFacing.shown_facing(key, mirrored) -> String ;
# HeroFacing.panel_faces_inward(sprites: Array) -> bool (the check of one panel's sprite list). Native heroes: HeroFacing.native("red_panda") is RIGHT.
# Check: run this file with -gselect=test_story_facing_ir305.
extends GutTest

const NA := preload("res://tests/helpers/new_api.gd")
const HF: String = "res://src/presentation/hero_facing.gd"
const FOLDER: String = "res://data/story/"
const LEFT_X: float = 300.0
const RIGHT_X: float = 780.0

const RIGHT_KEYS_PREFIX: Array[String] = ["HERO_kancil_", "MENTOR_MONKEY_"]   # all poses of these face RIGHT
const FACING: Dictionary = {
	# Peafowl: every pose RIGHT except cheer (LEFT) and fan (FRONT)
	"HERO_peafowl_idle": "RIGHT", "HERO_peafowl_ready": "RIGHT", "HERO_peafowl_worried": "RIGHT", "HERO_peafowl_surprised": "RIGHT", "HERO_peafowl_solemn": "RIGHT",
	"HERO_peafowl_concern": "RIGHT", "HERO_peafowl_booster": "RIGHT", "HERO_peafowl_try_again": "RIGHT", "HERO_peafowl_cheer": "LEFT", "HERO_peafowl_fan": "FRONT",
	# Binturong
	"HERO_binturong_ready": "RIGHT", "HERO_binturong_surprised": "RIGHT", "HERO_binturong_idle": "RIGHT", "HERO_binturong_gourd": "RIGHT", "HERO_binturong_worried": "LEFT",
	"HERO_binturong_concern": "FRONT", "HERO_binturong_solemn": "FRONT", "HERO_binturong_cheer": "FRONT",
	# Red Panda
	"HERO_red_panda_ready": "RIGHT", "HERO_red_panda_idle": "RIGHT", "HERO_red_panda_surprised": "FRONT", "HERO_red_panda_worried": "FRONT",
	"HERO_red_panda_concern": "FRONT", "HERO_red_panda_solemn": "FRONT", "HERO_red_panda_cheer": "FRONT",
}


## The rule's table for a key, "" for a key that is not a character (statue, villain, fragment, pangolin picture).
func native_of(key: String) -> String:
	for p in RIGHT_KEYS_PREFIX:
		if key.begins_with(p):
			return "RIGHT"
	return String(FACING.get(key, ""))


func shown_of(key: String, mirrored: bool) -> String:
	var n: String = native_of(key)
	if mirrored and n == "RIGHT":
		return "LEFT"
	if mirrored and n == "LEFT":
		return "RIGHT"
	return n


func _hf(fn: String, args: Array) -> Variant:
	return NA.script(HF).callv(fn, args)


func _is_character(key: String) -> bool:
	return key.begins_with("HERO_") or key.begins_with("MENTOR_")


func _beats() -> Array:
	var out: Array = []
	var d: DirAccess = DirAccess.open(FOLDER)
	for f in d.get_files():
		if f.begins_with("beat_") and f.ends_with(".json"):
			var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + f))
			if v is Dictionary:
				out.append({"file": f, "data": v})
	return out


## The problems of one panel's sprite list by the rule's own table ([] = fine).
func panel_problems(sprites: Array) -> Array[String]:
	var out: Array[String] = []
	if sprites.size() != 2 or float((sprites[0] as Dictionary).get("x", 540)) == float((sprites[1] as Dictionary).get("x", 540)):
		return out
	var left: Dictionary = sprites[0] if float((sprites[0] as Dictionary).get("x", 540)) < float((sprites[1] as Dictionary).get("x", 540)) else sprites[1]
	var right: Dictionary = sprites[1] if left == sprites[0] else sprites[0]
	if _is_character(String(left.get("key", ""))):
		var s: String = shown_of(String(left.key), bool(left.get("mirror", false)))
		if s == "LEFT":
			out.append("%s on the left shows LEFT (looks away)" % left.key)
	if _is_character(String(right.get("key", ""))):
		var s2: String = shown_of(String(right.key), bool(right.get("mirror", false)))
		if s2 == "RIGHT":
			out.append("%s on the right shows RIGHT (looks away)" % right.key)
	return out


func test_IR305_1_every_two_character_panel_faces_inward() -> void:
	var checked: int = 0
	for b in _beats():
		var n: int = 0
		for panel in (b.data.get("panels", []) as Array):
			n += 1
			var sprites: Array = (panel as Dictionary).get("sprites", [])
			var problems: Array[String] = panel_problems(sprites)
			assert_eq(problems, [] as Array[String], "%s panel %d: %s" % [b.file, n, problems])
			if sprites.size() == 2:
				checked += 1
	assert_gt(checked, 10, "many two-sprite panels were checked")


func test_IR305_2_the_four_edited_panels_pass() -> void:
	var rows: Array = [["beat_015.json", 2, "HERO_binturong_worried", 300.0, "RIGHT"], ["beat_025.json", 5, "HERO_red_panda_idle", 780.0, "LEFT"],
		["beat_030.json", 5, "HERO_binturong_gourd", 780.0, "LEFT"], ["beat_050.json", 0, "MENTOR_MONKEY_surprised", 300.0, "RIGHT"]]
	for row in rows:
		var v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + String(row[0])))
		var sprites: Array = ((v.panels as Array)[int(row[1])] as Dictionary).sprites
		var found: bool = false
		for sp in sprites:
			if String(sp.key) == String(row[2]) and float(sp.x) == float(row[3]):
				found = true
				assert_eq(shown_of(String(sp.key), bool(sp.get("mirror", false))), String(row[4]), "%s panel %d: %s shows %s" % [row[0], int(row[1]) + 1, sp.key, row[4]])
		assert_true(found, "%s panel %d holds %s at x %d" % [row[0], int(row[1]) + 1, row[2], int(row[3])])


func test_IR305_3_the_code_check_fails_cheer_peafowl_on_the_left_and_passes_it_on_the_right() -> void:
	if not (NA.has_fn(HF, "panel_faces_inward") and NA.has_fn(HF, "pose_facing") and NA.has_fn(HF, "shown_facing")):
		fail_test("missing API: HeroFacing.panel_faces_inward / pose_facing / shown_facing (API_CONTRACT_b.md B2)")
		return
	var bad: Array = [{"key": "HERO_peafowl_cheer", "x": 300}, {"key": "HERO_kancil_idle", "x": 780, "mirror": true}]
	assert_false(_hf("panel_faces_inward", [bad]), "Peafowl cheer (LEFT) in the left slot, no mirror, fails")
	var good: Array = [{"key": "HERO_kancil_idle", "x": 300}, {"key": "HERO_peafowl_cheer", "x": 780}]
	assert_true(_hf("panel_faces_inward", [good]), "the same sprite unmirrored in the right slot passes")
	var flagged: Array = [{"key": "HERO_peafowl_cheer", "x": 300, "auto_face": false}, {"key": "HERO_kancil_idle", "x": 780, "mirror": true}]
	assert_false(_hf("panel_faces_inward", [flagged]), "the override flag no longer exempts a sprite (IR-261 CHANGED)")
	var monkey_statue: Array = [{"key": "MENTOR_MONKEY_surprised", "x": 300}, {"key": "GUARDIAN_rat_cracked", "x": 780, "mirror": true}]
	assert_true(_hf("panel_faces_inward", [monkey_statue]), "a Monkey-and-statue panel counts, the statue is the target")
	var monkey_mirrored: Array = [{"key": "MENTOR_MONKEY_surprised", "x": 300, "mirror": true}, {"key": "GUARDIAN_rat_cracked", "x": 780}]
	assert_false(_hf("panel_faces_inward", [monkey_mirrored]), "the Monkey mirrored in the left slot looks away from the statue")


func test_IR305_4_the_code_table_equals_the_rules_table_for_every_character_key_in_the_story_and_the_new_keys() -> void:
	if not (NA.has_fn(HF, "pose_facing") and NA.has_fn(HF, "shown_facing")):
		fail_test("missing API: HeroFacing.pose_facing / shown_facing (API_CONTRACT_b.md B2)")
		return
	var keys: Dictionary = {"HERO_kancil_ready1": true, "HERO_peafowl_fan": true}
	for b in _beats():
		for panel in (b.data.get("panels", []) as Array):
			for sp in (panel as Dictionary).get("sprites", []):
				if _is_character(String((sp as Dictionary).get("key", ""))):
					keys[String(sp.key)] = true
	assert_gt(keys.size(), 20, "many keys")
	for key in keys:
		var want: String = native_of(String(key))
		assert_ne(want, "", "%s is in the rule's table (a missing row is a new row to add, not an exemption)" % key)
		assert_eq(String(_hf("pose_facing", [key])), want, "pose_facing(%s)" % key)
		assert_eq(String(_hf("shown_facing", [key, true])), shown_of(String(key), true), "shown_facing(%s, mirrored)" % key)
		assert_eq(String(_hf("shown_facing", [key, false])), want, "shown_facing(%s, plain)" % key)
	assert_eq(String(_hf("pose_facing", ["GUARDIAN_rat_cracked"])), "", "a statue is not a character")
	assert_eq(HeroFacing.native("red_panda"), HeroFacing.RIGHT, "IR-260: the Red Panda's idle now faces RIGHT")
