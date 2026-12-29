# GUT tests for IR-327 (29 Dec 2026, OWNER DECISION, GDD row 182, replaces IR-305's table and its FRONT allowance) and IR-329 (beat 40 panel 1): in EVERY story panel with two characters the LEFT
# character (x 300) shows RIGHT and the RIGHT character (x 780) shows LEFT; a FRONT picture never passes; shown = native facing from the table, reversed when `mirror` is true. The table is DATA in
# HeroFacing.POSE_FACING (one row per picture; there is no "every unlisted hero picture looks RIGHT" default; a key with no row is a missing-row failure). A panel whose partners cannot face each other
# with an existing pose goes on HeroFacing.MISSING_POSES: the test prints it as "MISSING POSE" and ends PENDING, never green. The spec's table is typed below on purpose (the test must not read the answer from code).
# NEW API (tests/API_CONTRACT_b.md section L): HeroFacing.POSE_FACING (full table, values "RIGHT"/"LEFT"/"FRONT"), HeroFacing.MISSING_POSES (Array of {beat:int, panel:int (1-based), character:String (sprite key), feeling:String}),
# HeroFacing.pose_facing(key) -> "" for a key with no row. Existing: HeroFacing.shown_facing(key, mirrored), panel_faces_inward(sprites).
# Check: run res://tests/story/test_story_facing_ir327.gd (prints the failing panels and the MISSING_POSES list).
extends GutTest

const FOLDER: String = "res://data/story/"
const LEFT_X: float = 300.0
const RIGHT_X: float = 780.0

## IR-327 table, typed from the spec. Value "R", "L" or "F".
const KANCIL_NOT_R: Dictionary = {"cheer": "F", "booster": "F", "solemn": "F", "worried": "F"}
const PEAFOWL_NOT_R: Dictionary = {"cheer": "F", "booster": "F", "fan": "F"}
const BINTURONG: Dictionary = {"idle": "R", "ready": "R", "try_again": "R", "booster": "L", "worried": "L", "cheer": "F", "concern": "F", "gourd": "F", "solemn": "F", "surprised": "F"}
const MONKEY: Dictionary = {"lecturing": "R", "pointing": "R", "surprised": "R", "idle": "R", "approving": "F", "reveal": "F"}
const WORD: Dictionary = {"R": "RIGHT", "L": "LEFT", "F": "FRONT"}
const EXTRA_KANCIL_POSES: Array[String] = ["idle", "ready", "ready1", "surprised", "try_again", "cheer", "booster", "solemn", "worried"]
const EXTRA_PEAFOWL_POSES: Array[String] = ["idle", "ready", "worried", "surprised", "solemn", "concern", "booster", "try_again", "cheer", "fan"]
const EXTRA_PANDA_POSES: Array[String] = ["ready", "idle", "surprised", "worried", "concern", "solemn", "cheer"]


## The spec's native facing of a key: "R", "L", "F", or "" when the spec has no row for it (a missing row).
func spec_native(key: String) -> String:
	if key.begins_with("HERO_kancil_"):
		return String(KANCIL_NOT_R.get(key.substr(12), "R"))
	if key.begins_with("HERO_peafowl_"):
		return String(PEAFOWL_NOT_R.get(key.substr(13), "R"))
	if key.begins_with("HERO_binturong_"):
		return String(BINTURONG.get(key.substr(15), ""))
	if key.begins_with("HERO_red_panda_"):
		return "R" if key.substr(15) == "ready" else "F"
	if key.begins_with("MENTOR_MONKEY_"):
		return String(MONKEY.get(key.substr(14), ""))
	return ""


func _is_character(key: String) -> bool:
	return key.begins_with("HERO_") or key.begins_with("MENTOR_MONKEY_")


func _beats() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var d: DirAccess = DirAccess.open(FOLDER)
	var files: PackedStringArray = d.get_files()
	files.sort()
	for f in files:
		if f.begins_with("beat_") and f.ends_with(".json"):
			var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + f))
			if v is Dictionary:
				out.append({"file": f, "beat": int(f.substr(5, 3)), "data": v})
	return out


func _missing() -> Array:
	var s: GDScript = load("res://src/presentation/hero_facing.gd") as GDScript
	var m: Variant = s.get_script_constant_map().get("MISSING_POSES", null)
	return m as Array if m is Array else []


func _is_listed_missing(beat: int, panel: int, key: String) -> bool:
	for row in _missing():
		if int((row as Dictionary).get("beat", -1)) == beat and int((row as Dictionary).get("panel", -1)) == panel and String((row as Dictionary).get("character", "")) == key:
			return true
	return false


func _print_missing_list() -> void:
	var rows: Array = _missing()
	print("MISSING_POSES (%d rows):" % rows.size())
	for row in rows:
		print("  beat %s panel %s %s wants: %s" % [row.get("beat"), row.get("panel"), row.get("character"), row.get("feeling")])


## IR-327 test 1: every two-character panel faces inward, by the REAL table. Failures are listed; listed MISSING_POSES panels end the test pending.
func test_IR327_1_every_two_character_panel_faces_inward_and_front_on_does_not_count() -> void:
	var fails: Array[String] = []
	var missing: Array[String] = []
	var checked: int = 0
	for b in _beats():
		var n: int = 0
		for panel in (b.data.get("panels", []) as Array):
			n += 1
			var sprites: Array = (panel as Dictionary).get("sprites", [])
			if sprites.size() != 2 or float((sprites[0] as Dictionary).get("x", 540)) == float((sprites[1] as Dictionary).get("x", 540)):
				continue
			checked += 1
			var left: Dictionary = sprites[0] if float((sprites[0] as Dictionary).get("x", 540)) < float((sprites[1] as Dictionary).get("x", 540)) else sprites[1]
			var right: Dictionary = sprites[1] if left == sprites[0] else sprites[0]
			for side in [[left, "RIGHT", "left"], [right, "LEFT", "right"]]:
				var sp: Dictionary = side[0]
				var key: String = String(sp.get("key", ""))
				if not _is_character(key):
					continue
				var shown: String = HeroFacing.shown_facing(key, bool(sp.get("mirror", false)))
				if shown != String(side[1]):
					var line: String = "beat %d panel %d: %s on the %s shows %s (needs %s; left=%s right=%s)" % [b.beat, n, key, side[2], shown if shown != "" else "NO TABLE ROW", side[1], left.get("key"), right.get("key")]
					if _is_listed_missing(b.beat, n, key):
						missing.append("MISSING POSE " + line)
					else:
						fails.append(line)
	assert_gt(checked, 25, "about 30 two-character panels were checked")
	for line in missing:
		print(line)
	for line in fails:
		print("FAIL " + line)
	_print_missing_list()
	assert_eq(fails, [] as Array[String], "%d panels do not face each other and are not on HeroFacing.MISSING_POSES" % fails.size())
	if fails.is_empty() and not missing.is_empty():
		pending("%d panel(s) wait for a new pose (HeroFacing.MISSING_POSES): the owner generates them" % missing.size())


## IR-327 test 2: beat 7 panel 1 (Peafowl surprised R left, Red Panda concern F right) fails until the Red Panda uses a directional pose, mirrored.
func test_IR327_2_beat_7_panel_1_uses_a_directional_red_panda_mirrored_on_the_right() -> void:
	var v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "beat_007.json"))
	var sprites: Array = ((v.panels as Array)[0] as Dictionary).sprites
	var right: Dictionary = sprites[1] if float(sprites[1].x) > float(sprites[0].x) else sprites[0]
	var shown: String = HeroFacing.shown_facing(String(right.key), bool(right.get("mirror", false)))
	if _is_listed_missing(7, 1, String(right.key)):
		pending("beat 7 panel 1: MISSING POSE (%s on the right)" % right.key)
		return
	assert_eq(shown, "LEFT", "beat_007 panel 1: the right character (%s, mirror %s) shows LEFT, not front-on" % [right.key, right.get("mirror", false)])


## IR-327 test 3: Kancil idle (R) on the right fails unmirrored and passes mirrored; FRONT never passes (the code check).
func test_IR327_3_the_code_check_fails_front_on_and_wrong_way_round_panels() -> void:
	var bad: Array = [{"key": "HERO_kancil_idle", "x": 300}, {"key": "HERO_kancil_idle", "x": 780, "mirror": false}]
	assert_false(HeroFacing.panel_faces_inward(bad), "Kancil idle (R) on the right, mirror false, shows RIGHT: fails")
	var good: Array = [{"key": "HERO_kancil_idle", "x": 300}, {"key": "HERO_kancil_idle", "x": 780, "mirror": true}]
	assert_true(HeroFacing.panel_faces_inward(good), "mirrored on the right: passes")
	var front_left: Array = [{"key": "HERO_red_panda_concern", "x": 300}, {"key": "HERO_kancil_idle", "x": 780, "mirror": true}]
	assert_false(HeroFacing.panel_faces_inward(front_left), "a FRONT picture on the left fails (IR-305's allowance is withdrawn)")
	var front_right: Array = [{"key": "HERO_kancil_idle", "x": 300}, {"key": "HERO_binturong_concern", "x": 780, "mirror": true}]
	assert_false(HeroFacing.panel_faces_inward(front_right), "a FRONT picture on the right fails")
	var monkey_statue: Array = [{"key": "MENTOR_MONKEY_idle", "x": 300}, {"key": "GUARDIAN_rat_cracked", "x": 780}]
	assert_true(HeroFacing.panel_faces_inward(monkey_statue), "Monkey idle (R) on the left looks at the statue: passes")
	var monkey_front: Array = [{"key": "MENTOR_MONKEY_approving", "x": 300}, {"key": "GUARDIAN_rat_cracked", "x": 780}]
	assert_false(HeroFacing.panel_faces_inward(monkey_front), "Monkey approving (F) is front-on: fails")


## IR-327 test 4: the table in code equals the spec's, entry for entry; no default "RIGHT"; an unknown key has no row.
func test_IR327_4_the_code_table_equals_the_spec_table_and_has_no_default() -> void:
	var s: GDScript = load("res://src/presentation/hero_facing.gd") as GDScript
	var consts: Dictionary = s.get_script_constant_map()
	assert_true(consts.has("POSE_FACING"), "HeroFacing.POSE_FACING exists")
	if not consts.has("POSE_FACING"):
		return
	var table: Dictionary = consts.POSE_FACING
	var keys: Dictionary = {}
	for b in _beats():
		for panel in (b.data.get("panels", []) as Array):
			for sp in (panel as Dictionary).get("sprites", []):
				if _is_character(String((sp as Dictionary).get("key", ""))):
					keys[String(sp.key)] = true
	for pose in EXTRA_KANCIL_POSES:
		keys["HERO_kancil_" + pose] = true
	for pose in EXTRA_PEAFOWL_POSES:
		keys["HERO_peafowl_" + pose] = true
	for pose in BINTURONG:
		keys["HERO_binturong_" + String(pose)] = true
	for pose in EXTRA_PANDA_POSES:
		keys["HERO_red_panda_" + pose] = true
	for pose in MONKEY:
		keys["MENTOR_MONKEY_" + String(pose)] = true
	assert_gt(keys.size(), 40, "many keys")
	for key in keys:
		var want: String = spec_native(String(key))
		assert_ne(want, "", "%s: the spec has a row for it (a story key with no spec row is a missing table row)" % key)
		assert_true(table.has(key), "%s has a row in HeroFacing.POSE_FACING (no default for unlisted keys)" % key)
		assert_eq(String(table.get(key, "")), String(WORD.get(want, "")), "POSE_FACING[%s]" % key)
		assert_eq(HeroFacing.pose_facing(String(key)), String(WORD.get(want, "")), "pose_facing(%s)" % key)
		assert_eq(HeroFacing.shown_facing(String(key), true), {"R": "LEFT", "L": "RIGHT", "F": "FRONT"}.get(want, ""), "shown_facing(%s, mirrored)" % key)
	assert_eq(HeroFacing.pose_facing("HERO_kancil_not_a_pose_zzz"), "", "a key with no row has no facing (the old default 'every hero picture looks RIGHT' is gone)")
	assert_eq(HeroFacing.pose_facing("GUARDIAN_rat_cracked"), "", "a statue is not a character")


## IR-327 test 5: beat 30 panel 7 and beat 50 panel 1 (Monkey with the fragment or the cracked Rat): the Monkey faces the object or the panel is on MISSING_POSES.
func test_IR327_5_the_monkey_faces_the_object_in_beat_30_panel_7_and_beat_50_panel_1() -> void:
	for row in [["beat_030.json", 6], ["beat_050.json", 0]]:
		var v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + String(row[0])))
		var sprites: Array = ((v.panels as Array)[int(row[1])] as Dictionary).sprites
		var monkey: Dictionary = {}
		var other: Dictionary = {}
		for sp in sprites:
			if String(sp.key).begins_with("MENTOR_MONKEY_"):
				monkey = sp
			else:
				other = sp
		if monkey.is_empty():
			continue   # the panel was rewritten without the Monkey; test 1 still checks whatever it holds
		var need: String = "RIGHT" if float(monkey.x) < float(other.get("x", 540)) else "LEFT"
		var shown: String = HeroFacing.shown_facing(String(monkey.key), bool(monkey.get("mirror", false)))
		if shown != need and _is_listed_missing(int(String(row[0]).substr(5, 3)), int(row[1]) + 1, String(monkey.key)):
			continue
		assert_eq(shown, need, "%s panel %d: the Monkey (%s) faces the object (%s)" % [row[0], int(row[1]) + 1, monkey.key, other.get("key")])


## IR-327 test 6: the MISSING_POSES list exists, rows are well formed, and it is printed at the end of every run.
func test_IR327_6_the_missing_poses_list_exists_is_well_formed_and_printed() -> void:
	var s: GDScript = load("res://src/presentation/hero_facing.gd") as GDScript
	assert_true(s.get_script_constant_map().has("MISSING_POSES"), "HeroFacing.MISSING_POSES exists (zero or more rows)")
	for row in _missing():
		for k in ["beat", "panel", "character", "feeling"]:
			assert_true((row as Dictionary).has(k), "a MISSING_POSES row has %s: %s" % [k, row])
	_print_missing_list()


# ---------------------------------------------------------------- IR-329: beat 40 panel 1

func test_IR329_1_beat_40_panel_1_the_peafowl_uses_concern_mirrored_on_the_right_text_unchanged() -> void:
	var v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "beat_040.json"))
	var panel: Dictionary = (v.panels as Array)[0]
	assert_eq(String(panel.text), "Something huge is coming through the bamboo!", "text unchanged")
	var right: Dictionary = {}
	for sp in panel.sprites:
		if float(sp.x) == RIGHT_X:
			right = sp
	assert_eq(String(right.get("key", "")), "HERO_peafowl_concern", "the right sprite is the Peafowl concern (was worried)")
	assert_true(bool(right.get("mirror", false)), "mirror true")
	var tex: Texture2D = CharacterArt.texture("HERO_peafowl_concern")
	assert_not_null(tex, "the picture loads")
	if tex != null:
		assert_eq(tex.get_size(), Vector2(512, 512), "512 x 512")
		assert_true(tex.get_image().detect_alpha() != Image.ALPHA_NONE, "with alpha")
	assert_eq(HeroFacing.shown_facing("HERO_peafowl_concern", true), "LEFT", "shown facing LEFT")


func test_IR329_3_the_other_panels_of_beat_40_are_unchanged() -> void:
	var v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "beat_040.json"))
	var panels: Array = v.panels
	assert_eq(panels.size(), 4)
	var want: Array = [[1, [["VILLAIN_STONE_GOLEM", 540.0, false]]], [2, [["HERO_kancil_ready", 300.0, false], ["HERO_red_panda_ready", 780.0, true]]], [3, [["HERO_kancil_booster", 540.0, false]]]]
	for w in want:
		var got: Array = []
		for sp in (panels[int(w[0])] as Dictionary).sprites:
			got.append([String(sp.key), float(sp.x), bool(sp.get("mirror", false))])
		assert_eq(got, w[1], "panel %d is unchanged" % (int(w[0]) + 1))
	assert_eq(String((panels[0] as Dictionary).sprites[0].key), "HERO_binturong_surprised", "panel 1's left partner is not changed by IR-329 (IR-327 handles it)")
