# GUT tests for IR-327 (rewritten 30 Dec 2026, OWNER DECISION, OQ-383) and IR-329 (beat 40 panel 1). Five facing values per picture: R, SR, F, SL, L (SR/SL = slightly turned, they have a direction).
# A two-character panel passes when the LEFT character (x 300), after its mirror, shows R, SR or F, AND the RIGHT character (x 780) shows L, SL or F, AND the two are not both F.
# Mirror swaps R<->L and SR<->SL; F stays F. A character with an OBJECT partner (statue, fragment) is checked on its own side only (the object is F-neutral, no "both F" rule).
# The table is DATA in HeroFacing.POSE_FACING and is typed below from the spec on purpose (the test must not read the answer from code).
# MISSING_POSES lists only panels that still fail after the mirrors; it is printed every run and a listed failing panel ends PENDING, never green; a listed panel that passes is a stale row (fails).
# API (tests/API_CONTRACT_b.md section M): HeroFacing.POSE_FACING values "R"|"SR"|"F"|"SL"|"L"; HeroFacing.pose_facing(key) -> "" for no row; HeroFacing.shown_facing(key, mirrored) -> value;
#   HeroFacing.panel_faces_inward(sprites) -> bool; HeroFacing.MISSING_POSES Array of {beat, panel (1-based), character, feeling}.
# Check: run res://tests/story/test_story_facing_ir327.gd (prints the failing panels and the MISSING_POSES list).
extends GutTest

const FOLDER: String = "res://data/story/"
const LEFT_X: float = 300.0
const RIGHT_X: float = 780.0

## IR-327 table, typed from the spec (30 Dec 2026).
const KANCIL: Dictionary = {"idle": "R", "ready": "R", "ready1": "R", "surprised": "R", "try_again": "R", "solemn": "SR", "concern": "R", "worried": "SR", "booster": "R", "cheer": "SR"}
const BINTURONG: Dictionary = {"idle": "SR", "ready": "R", "try_again": "R", "surprised": "R", "gourd": "R", "worried": "R", "booster": "R", "solemn": "F", "concern": "F", "cheer": "R"}   # CHANGED 31 Dec 2026 (IR-370): solemn and concern are the OLD pictures, facing F; the other six new ones stay R; idle and try_again unchanged
const PEAFOWL: Dictionary = {"idle": "R", "ready": "R", "try_again": "R", "worried": "R", "solemn": "R", "concern": "R", "surprised": "R", "cheer": "L", "fan": "L", "booster": "F"}   # CHANGED 30 Dec 2026 (IR-327 note, OQ-386 c): Peafowl cheer and fan look LEFT (big tail on the right)
const RED_PANDA: Dictionary = {"ready": "R", "try_again": "SR", "idle": "SR", "booster": "SL", "worried": "SL", "concern": "F", "solemn": "F", "surprised": "F", "cheer": "F"}
const MONKEY: Dictionary = {"idle": "SR", "lecturing": "R", "pointing": "R", "surprised": "R", "reveal": "SR", "approving": "F"}
const MIRROR: Dictionary = {"R": "L", "L": "R", "SR": "SL", "SL": "SR", "F": "F"}
const LEFT_OK: Array[String] = ["R", "SR", "F"]
const RIGHT_OK: Array[String] = ["L", "SL", "F"]


## The spec's native facing of a key, or "" when the spec has no row for it (a missing row).
func spec_native(key: String) -> String:
	for row in [["HERO_kancil_", KANCIL], ["HERO_binturong_", BINTURONG], ["HERO_peafowl_", PEAFOWL], ["HERO_red_panda_", RED_PANDA], ["MENTOR_MONKEY_", MONKEY]]:
		var prefix: String = row[0]
		if key.begins_with(prefix):
			return String((row[1] as Dictionary).get(key.substr(prefix.length()), ""))
	return ""


func _all_spec_keys() -> Array[String]:
	var out: Array[String] = []
	for row in [["HERO_kancil_", KANCIL], ["HERO_binturong_", BINTURONG], ["HERO_peafowl_", PEAFOWL], ["HERO_red_panda_", RED_PANDA], ["MENTOR_MONKEY_", MONKEY]]:
		for pose in (row[1] as Dictionary):
			out.append(String(row[0]) + String(pose))
	return out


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


## The spec check on one panel's sprites, computed from the typed table and the written mirror flags (NOT from HeroFacing's logic).
## Returns the offending character keys (empty = the panel passes); `info` gets a printable line.
func _failing_keys(sprites: Array, info: Array) -> Array[String]:
	var a: Dictionary = sprites[0]
	var b: Dictionary = sprites[1]
	var left: Dictionary = a if float(a.get("x", 540)) < float(b.get("x", 540)) else b
	var right: Dictionary = b if left == a else a
	var lk: String = String(left.get("key", ""))
	var rk: String = String(right.get("key", ""))
	var ls: String = _spec_shown(lk, bool(left.get("mirror", false)))
	var rs: String = _spec_shown(rk, bool(right.get("mirror", false)))
	info.append("left %s (mirror %s) shows %s, right %s (mirror %s) shows %s" % [lk, left.get("mirror", false), ls, rk, right.get("mirror", false), rs])
	var bad: Array[String] = []
	if _is_character(lk) and not LEFT_OK.has(ls):
		bad.append(lk)
	if _is_character(rk) and not RIGHT_OK.has(rs):
		bad.append(rk)
	if bad.is_empty() and _is_character(lk) and _is_character(rk) and ls == "F" and rs == "F":
		bad.append(lk)
		bad.append(rk)
	return bad


func _spec_shown(key: String, mirror: bool) -> String:
	var n: String = spec_native(key)
	return String(MIRROR.get(n, "")) if mirror else n


func _two_sprite_panels() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b in _beats():
		var n: int = 0
		for panel in (b.data.get("panels", []) as Array):
			n += 1
			var sprites: Array = (panel as Dictionary).get("sprites", [])
			if sprites.size() == 2 and float((sprites[0] as Dictionary).get("x", 540)) != float((sprites[1] as Dictionary).get("x", 540)):
				out.append({"beat": b.beat, "panel": n, "sprites": sprites})
	return out


## IR-327 test 1: every two-character panel faces inward by the typed table; failures listed; listed MISSING_POSES panels end the test pending.
func test_IR327_1_every_two_character_panel_faces_inward_five_values_and_not_both_front() -> void:
	var fails: Array[String] = []
	var missing: Array[String] = []
	var checked: int = 0
	for p in _two_sprite_panels():
		checked += 1
		var info: Array = []
		var bad: Array[String] = _failing_keys(p.sprites, info)
		if bad.is_empty():
			continue
		var line: String = "beat %d panel %d: %s" % [p.beat, p.panel, info[0]]
		var listed: bool = false
		for k in bad:
			listed = listed or _is_listed_missing(p.beat, p.panel, k)
		if listed:
			missing.append("MISSING POSE " + line)
		else:
			fails.append(line)
	assert_gt(checked, 25, "about 30 two-character panels were checked")
	for line in missing:
		print(line)
	for line in fails:
		print("FAIL " + line)
	_print_missing_list()
	assert_eq(fails, [] as Array[String], "%d panels do not pass IR-327 and are not on HeroFacing.MISSING_POSES" % fails.size())
	if fails.is_empty() and not missing.is_empty():
		pending("%d panel(s) wait for a new pose (HeroFacing.MISSING_POSES): the owner generates them" % missing.size())


## IR-327 test 1b: the code's own panel check (HeroFacing.panel_faces_inward) agrees with the spec check on every panel of the story files.
func test_IR327_1b_the_code_check_agrees_with_the_spec_check_on_every_panel() -> void:
	for p in _two_sprite_panels():
		var info: Array = []
		var spec_pass: bool = _failing_keys(p.sprites, info).is_empty()
		assert_eq(HeroFacing.panel_faces_inward(p.sprites), spec_pass, "beat %d panel %d: %s" % [p.beat, p.panel, info[0]])


## IR-327 test 2: spec cases for "not both F".
func test_IR327_2_peafowl_surprised_with_red_panda_concern_passes_and_two_front_on_fail() -> void:
	var ok: Array = [{"key": "HERO_peafowl_surprised", "x": 300}, {"key": "HERO_red_panda_concern", "x": 780}]
	assert_true(HeroFacing.panel_faces_inward(ok), "R on the left, F on the right: passes")
	var both_f: Array = [{"key": "HERO_red_panda_solemn", "x": 300}, {"key": "HERO_red_panda_concern", "x": 780}]
	assert_false(HeroFacing.panel_faces_inward(both_f), "F and F: fails (OQ-383 (a) default)")
	var f_and_turned: Array = [{"key": "HERO_red_panda_solemn", "x": 300}, {"key": "HERO_kancil_idle", "x": 780, "mirror": true}]
	assert_true(HeroFacing.panel_faces_inward(f_and_turned), "F on the left, L on the right: passes")


## IR-327 test 3: mirror on the right.
func test_IR327_3_kancil_idle_on_the_right_needs_the_mirror_and_slightly_turned_counts() -> void:
	var bad: Array = [{"key": "HERO_kancil_idle", "x": 300}, {"key": "HERO_kancil_idle", "x": 780, "mirror": false}]
	assert_false(HeroFacing.panel_faces_inward(bad), "Kancil idle (R) on the right, mirror false, shows R: fails")
	var good: Array = [{"key": "HERO_kancil_idle", "x": 300}, {"key": "HERO_kancil_idle", "x": 780, "mirror": true}]
	assert_true(HeroFacing.panel_faces_inward(good), "mirrored on the right: shows L, passes")
	var sl: Array = [{"key": "HERO_kancil_idle", "x": 300}, {"key": "HERO_red_panda_idle", "x": 780, "mirror": true}]
	assert_eq(HeroFacing.shown_facing("HERO_red_panda_idle", true), "SL", "Red Panda idle (SR) mirrored shows SL")
	assert_true(HeroFacing.panel_faces_inward(sl), "SL on the right against a left R: passes")
	var sr_right: Array = [{"key": "HERO_kancil_idle", "x": 300}, {"key": "HERO_red_panda_idle", "x": 780, "mirror": false}]
	assert_false(HeroFacing.panel_faces_inward(sr_right), "SR on the right, not mirrored, looks away: fails (SR is not F)")


## IR-327 test 4: L on the left.
func test_IR327_4_peafowl_cheer_on_the_left_needs_the_mirror_and_front_stays_front() -> void:
	var bad: Array = [{"key": "HERO_peafowl_cheer", "x": 300, "mirror": false}, {"key": "HERO_kancil_idle", "x": 780, "mirror": true}]
	assert_false(HeroFacing.panel_faces_inward(bad), "Peafowl cheer (L) on the left, mirror false: fails")
	var good: Array = [{"key": "HERO_peafowl_cheer", "x": 300, "mirror": true}, {"key": "HERO_kancil_idle", "x": 780, "mirror": true}]
	assert_true(HeroFacing.panel_faces_inward(good), "mirrored: shows R, passes")
	assert_eq(HeroFacing.shown_facing("HERO_red_panda_concern", true), "F", "F with mirror true stays F")
	assert_eq(HeroFacing.shown_facing("HERO_red_panda_concern", false), "F")
	var monkey_statue: Array = [{"key": "MENTOR_MONKEY_idle", "x": 300}, {"key": "GUARDIAN_rat_cracked", "x": 780}]
	assert_true(HeroFacing.panel_faces_inward(monkey_statue), "Monkey idle (SR) on the left looks toward the statue: passes")
	var monkey_front: Array = [{"key": "MENTOR_MONKEY_approving", "x": 300}, {"key": "GUARDIAN_rat_cracked", "x": 780}]
	assert_true(HeroFacing.panel_faces_inward(monkey_front), "Monkey approving (F) beside an object passes: the object is F-neutral")
	var monkey_away: Array = [{"key": "MENTOR_MONKEY_lecturing", "x": 780}, {"key": "GUARDIAN_rat_cracked", "x": 300}]
	assert_false(HeroFacing.panel_faces_inward(monkey_away), "Monkey lecturing (R) on the right of the statue, not mirrored, looks away: fails")


## IR-327 test 5: mirror mapping R<->L, SR<->SL, F<->F, unit test through every table key.
func test_IR327_5_mirror_swaps_r_l_and_sr_sl_and_leaves_f() -> void:
	var seen: Dictionary = {}
	for key in _all_spec_keys():
		var n: String = spec_native(key)
		seen[n] = true
		assert_eq(HeroFacing.shown_facing(key, false), n, "shown_facing(%s, false)" % key)
		assert_eq(HeroFacing.shown_facing(key, true), MIRROR[n], "shown_facing(%s, true)" % key)
	for v in ["R", "SR", "F", "SL", "L"]:
		if v != "SL":
			assert_true(seen.has(v) or v == "L", "the typed table uses %s" % v)
	assert_eq(HeroFacing.shown_facing("HERO_peafowl_cheer", true), "R", "L mirrored is R")
	assert_eq(HeroFacing.shown_facing("HERO_kancil_cheer", true), "SL", "SR mirrored is SL")
	assert_eq(HeroFacing.shown_facing("HERO_red_panda_booster", true), "SR", "SL mirrored is SR")


## IR-327 test 6: the table in code equals the spec's, entry for entry; no default; an unknown key has no row.
func test_IR327_6_the_code_table_equals_the_spec_table_and_has_no_default() -> void:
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
	for k in _all_spec_keys():
		keys[k] = true
	assert_gt(keys.size(), 40, "many keys")
	for key in keys:
		var want: String = spec_native(String(key))
		assert_ne(want, "", "%s: the spec has a row for it (a story key with no spec row is a missing table row)" % key)
		assert_true(table.has(key), "%s has a row in HeroFacing.POSE_FACING (no default for unlisted keys)" % key)
		assert_eq(String(table.get(key, "")), want, "POSE_FACING[%s]" % key)
		assert_eq(HeroFacing.pose_facing(String(key)), want, "pose_facing(%s)" % key)
	for key in table:
		assert_true(keys.has(key), "POSE_FACING has no row the spec lacks: %s" % key)
		assert_true(MIRROR.has(String(table[key])), "%s: value %s is one of R, SR, F, SL, L" % [key, table[key]])
	assert_eq(HeroFacing.pose_facing("HERO_kancil_not_a_pose_zzz"), "", "a key with no row has no facing (the old default is gone)")
	assert_eq(HeroFacing.pose_facing("GUARDIAN_rat_cracked"), "", "a statue is not a character")


## IR-327 test 7: beat 30 panel 7 and beat 50 panel 1 (Monkey with the fragment or the cracked Rat): the Monkey faces the object (F counts) or the panel is on MISSING_POSES.
func test_IR327_7_the_monkey_faces_the_object_in_beat_30_panel_7_and_beat_50_panel_1() -> void:
	var pend: Array[String] = []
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
		var on_left: bool = float(monkey.x) < float(other.get("x", 540))
		var shown: String = HeroFacing.shown_facing(String(monkey.key), bool(monkey.get("mirror", false)))
		var ok: bool = (LEFT_OK if on_left else RIGHT_OK).has(shown)
		if not ok and _is_listed_missing(int(String(row[0]).substr(5, 3)), int(row[1]) + 1, String(monkey.key)):
			pend.append("%s panel %d" % [row[0], int(row[1]) + 1])
			continue
		assert_true(ok, "%s panel %d: the Monkey (%s, mirror %s) on the %s shows %s and must face the object (%s)" % [row[0], int(row[1]) + 1, monkey.key, monkey.get("mirror", false), "left" if on_left else "right", shown, other.get("key")])
	if not pend.is_empty():
		pending("MISSING POSE on the MISSING_POSES list: %s" % [pend])


## IR-327 test 8: the MISSING_POSES list exists, rows are well formed, hold only panels that still fail, and are printed at the end of every run.
func test_IR327_8_the_missing_poses_list_exists_is_well_formed_only_failing_panels_and_printed() -> void:
	var s: GDScript = load("res://src/presentation/hero_facing.gd") as GDScript
	assert_true(s.get_script_constant_map().has("MISSING_POSES"), "HeroFacing.MISSING_POSES exists (zero or more rows)")
	for row in _missing():
		for k in ["beat", "panel", "character", "feeling"]:
			assert_true((row as Dictionary).has(k), "a MISSING_POSES row has %s: %s" % [k, row])
		var found: bool = false
		for p in _two_sprite_panels():
			if p.beat == int(row.get("beat", -1)) and p.panel == int(row.get("panel", -1)):
				found = true
				var info: Array = []
				var bad: Array[String] = _failing_keys(p.sprites, info)
				assert_true(bad.has(String(row.get("character", ""))), "stale MISSING_POSES row (the panel passes or the character is not an offender): %s | %s" % [row, info[0]])
		assert_true(found, "MISSING_POSES row points at a two-sprite panel: %s" % [row])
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
	assert_eq(HeroFacing.shown_facing("HERO_peafowl_concern", true), "L", "shown facing L")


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
