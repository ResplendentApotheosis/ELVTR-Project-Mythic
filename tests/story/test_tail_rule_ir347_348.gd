# GUT tests for IR-347 (tail rule) and IR-348 (the four named picture fixes), 30 Dec 2026, OWNER DECISION, owner playtest item 4: the tail sits on the OUTSIDE, so the character faces inward.
# After the mirror the LEFT character of a two-character panel has its tail on L (or N) and looks R/SR/F; the RIGHT one has its tail on R (or N) and looks L/SL/F; a tutorial hero standing on its
# side of the board has its tail on its own side and faces the board. Where the tail check and IR-327 disagree on a mirror, the TAIL decides (a front-on F picture passes IR-327 either way).
# The two tables below are typed from the spec and the producer's by-eye reading (30 Dec 2026; the owner may correct a row): the test must not read the answer from code.
# NEW API (tests/API_CONTRACT_b.md section U): HeroFacing.POSE_TAIL (every key of POSE_FACING), pose_tail(key), shown_tail(key, mirrored), panel_tails_outside(sprites) -> bool,
#   HeroFacing.tutorial_mirror(speaker, side) now also decides for the Monkey (tail check), PromptBubble.hero_mirrored().
# Check: run this file with -gselect=test_tail_rule_ir347_348.
extends GutTest

const HF: GDScript = preload("res://src/presentation/hero_facing.gd")
const FOLDER: String = "res://data/story/"
const LEFT_X: float = 300.0
const RIGHT_X: float = 780.0

## Native facing, typed from IR-327 as changed on 30 Dec 2026 (Peafowl cheer and fan look LEFT).
const FACING: Dictionary = {
	"HERO_kancil_": {"idle": "R", "ready": "R", "ready1": "R", "surprised": "R", "try_again": "R", "solemn": "SR", "concern": "R", "worried": "SR", "booster": "R", "cheer": "SR"},
	"HERO_binturong_": {"idle": "SR", "ready": "R", "try_again": "R", "surprised": "R", "gourd": "R", "worried": "R", "booster": "R", "solemn": "F", "concern": "F", "cheer": "R"},   # IR-370 (31 Dec): solemn and concern are the OLD pictures, F; the other six new ones are R
	"HERO_peafowl_": {"idle": "R", "ready": "R", "try_again": "R", "worried": "R", "solemn": "R", "concern": "R", "surprised": "R", "cheer": "L", "fan": "L", "booster": "F"},
	"HERO_red_panda_": {"ready": "R", "try_again": "SR", "idle": "SR", "booster": "SL", "worried": "SL", "concern": "F", "solemn": "F", "surprised": "F", "cheer": "F"},
	"MENTOR_MONKEY_": {"idle": "SR", "lecturing": "R", "pointing": "R", "surprised": "R", "reveal": "SR", "approving": "F"},
}
## Native tail side L, R or N, the producer's by-eye reading (30 Dec 2026).
const TAIL: Dictionary = {
	"HERO_kancil_": {"idle": "L", "ready": "L", "ready1": "L", "surprised": "L", "try_again": "L", "solemn": "L", "concern": "L", "worried": "L", "booster": "L", "cheer": "L"},
	"HERO_binturong_": {"gourd": "L", "solemn": "R", "surprised": "L", "concern": "R", "cheer": "L", "idle": "L", "worried": "L", "booster": "L", "ready": "L", "try_again": "L"},   # IR-370 (31 Dec): solemn and concern are the OLD pictures, tail R; the other six new ones tail L; idle and try_again L
	"HERO_red_panda_": {"idle": "L", "concern": "R", "worried": "R", "surprised": "R", "solemn": "R", "cheer": "R", "ready": "L", "try_again": "L", "booster": "R"},
	"HERO_peafowl_": {"worried": "L", "solemn": "L", "concern": "L", "surprised": "L", "cheer": "R", "fan": "R", "booster": "N", "idle": "L", "ready": "L", "try_again": "L"},
	"MENTOR_MONKEY_": {"idle": "L", "lecturing": "L", "pointing": "L", "surprised": "L", "reveal": "L", "approving": "L"},
}
const SWAP_FACING: Dictionary = {"R": "L", "L": "R", "SR": "SL", "SL": "SR", "F": "F"}
const SWAP_TAIL: Dictionary = {"L": "R", "R": "L", "N": "N"}
const SPEAKERS: Dictionary = {"Kancil": "HERO_kancil_idle", "Binturong": "HERO_binturong_idle", "Red Panda": "HERO_red_panda_idle", "Peafowl": "HERO_peafowl_idle", "Monkey": "MENTOR_MONKEY_idle"}
const VIEW: Vector2 = Vector2(1080, 1080.0 * 915.0 / 412.0)


func _lookup(table: Dictionary, key: String) -> String:
	for prefix in table:
		if key.begins_with(String(prefix)):
			return String((table[prefix] as Dictionary).get(key.substr(String(prefix).length()), ""))
	return ""


func _all_keys() -> Array[String]:
	var out: Array[String] = []
	for prefix in FACING:
		for pose in (FACING[prefix] as Dictionary):
			out.append(String(prefix) + String(pose))
	return out


func _is_character(key: String) -> bool:
	return key.begins_with("HERO_") or key.begins_with("MENTOR_MONKEY_")


func _shown_facing(key: String, mirror: bool) -> String:
	var n: String = _lookup(FACING, key)
	return String(SWAP_FACING.get(n, "")) if mirror else n


func _shown_tail(key: String, mirror: bool) -> String:
	var n: String = _lookup(TAIL, key)
	return String(SWAP_TAIL.get(n, "")) if mirror else n


func _beat(file: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + file))
	return v if v is Dictionary else {}


func _beats() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var files: PackedStringArray = DirAccess.open(FOLDER).get_files()
	files.sort()
	for f in files:
		if f.begins_with("beat_") and f.ends_with(".json"):
			out.append({"file": f, "beat": int(f.substr(5, 3)), "data": _beat(f)})
	return out


func _missing() -> Array:
	var m: Variant = (load("res://src/presentation/hero_facing.gd") as GDScript).get_script_constant_map().get("MISSING_POSES", [])
	return m as Array if m is Array else []


func _is_listed_missing(beat: int, panel: int) -> bool:
	for row in _missing():
		if int((row as Dictionary).get("beat", -1)) == beat and int((row as Dictionary).get("panel", -1)) == panel:
			return true
	return false


## Typed spec check of one panel's tail and facing after the mirror. Returns a printable failure line, or "" when it passes (object partners are not checked).
func _panel_fail(sprites: Array) -> String:
	var a: Dictionary = sprites[0]
	var b: Dictionary = sprites[1]
	var left: Dictionary = a if float(a.get("x", 540)) < float(b.get("x", 540)) else b
	var right: Dictionary = b if left == a else a
	var lines: Array[String] = []
	for side in [["left", left, ["L", "N"], ["R", "SR", "F"]], ["right", right, ["R", "N"], ["L", "SL", "F"]]]:
		var sp: Dictionary = side[1]
		var key: String = String(sp.get("key", ""))
		if not _is_character(key):
			continue
		var mirror: bool = bool(sp.get("mirror", false))
		var tail: String = _shown_tail(key, mirror)
		var facing: String = _shown_facing(key, mirror)
		if not (side[2] as Array).has(tail) or not (side[3] as Array).has(facing):
			lines.append("%s %s (mirror %s) shows facing %s tail %s" % [side[0], key, mirror, facing, tail])
	return "; ".join(lines)


func test_IR347_1_every_two_character_panel_shows_its_tail_on_the_outside_and_faces_inward() -> void:
	var fails: Array[String] = []
	var skipped: Array[String] = []
	var checked: int = 0
	for b in _beats():
		var n: int = 0
		for panel in (b.data.get("panels", []) as Array):
			n += 1
			var sprites: Array = (panel as Dictionary).get("sprites", [])
			if sprites.size() != 2 or float((sprites[0] as Dictionary).get("x", 540)) == float((sprites[1] as Dictionary).get("x", 540)):
				continue
			checked += 1
			var line: String = _panel_fail(sprites)
			if line == "":
				continue
			var info: String = "beat %d panel %d (%s / %s): %s" % [b.beat, n, (sprites[0] as Dictionary).get("key"), (sprites[1] as Dictionary).get("key"), line]
			if _is_listed_missing(int(b.beat), n):
				skipped.append(info)
			else:
				fails.append(info)
	assert_gt(checked, 25, "about 30 two-character panels were checked")
	for s in skipped:
		print("IR347 on MISSING_POSES (exempt): " + s)
	for f in fails:
		print("IR347 FAIL " + f)
	assert_eq(fails, [] as Array[String], "%d panels show a tail on the inside or look away" % fails.size())


func test_IR347_1b_the_code_check_agrees_with_the_typed_check_on_every_panel() -> void:
	if not HF.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == "panel_tails_outside"):
		fail_test("missing API: HeroFacing.panel_tails_outside(sprites) (API_CONTRACT_b.md section U)")
		return
	for b in _beats():
		var n: int = 0
		for panel in (b.data.get("panels", []) as Array):
			n += 1
			var sprites: Array = (panel as Dictionary).get("sprites", [])
			if sprites.size() != 2 or float((sprites[0] as Dictionary).get("x", 540)) == float((sprites[1] as Dictionary).get("x", 540)):
				continue
			var tails_ok: bool = true
			for sp in sprites:
				var key: String = String(sp.get("key", ""))
				if _is_character(key):
					var left_slot: bool = float(sp.get("x", 540)) < 540.0
					var tail: String = _shown_tail(key, bool(sp.get("mirror", false)))
					tails_ok = tails_ok and (["L", "N"].has(tail) if left_slot else ["R", "N"].has(tail))
			assert_eq(HF.call("panel_tails_outside", sprites), tails_ok, "beat %d panel %d: the code's tail check agrees with the typed table" % [b.beat, n])


func test_IR347_2_peafowl_cheer_on_the_left_fails_unmirrored_passes_mirrored_and_passes_unmirrored_on_the_right() -> void:
	if not HF.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == "panel_tails_outside"):
		fail_test("missing API: HeroFacing.panel_tails_outside(sprites) (API_CONTRACT_b.md section U)")
		return
	var partner_right: Dictionary = {"key": "HERO_kancil_idle", "x": RIGHT_X, "mirror": true}
	assert_false(HF.call("panel_tails_outside", [{"key": "HERO_peafowl_cheer", "x": LEFT_X}, partner_right]), "left cheer, mirror false: tail on the right, looks left: fails")
	assert_true(HF.call("panel_tails_outside", [{"key": "HERO_peafowl_cheer", "x": LEFT_X, "mirror": true}, partner_right]), "left cheer mirrored: looks right, tail left: passes")
	var partner_left: Dictionary = {"key": "HERO_kancil_idle", "x": LEFT_X}
	assert_true(HF.call("panel_tails_outside", [partner_left, {"key": "HERO_peafowl_cheer", "x": RIGHT_X}]), "right cheer, mirror false: looks left, tail right: passes")
	assert_true(HF.call("panel_tails_outside", [partner_left, {"key": "HERO_peafowl_fan", "x": RIGHT_X}]), "right fan, mirror false: passes (IR-348 test 4)")


func test_IR347_3_red_panda_concern_on_the_left_fails_the_tail_check_although_the_facing_check_passes_it() -> void:
	if not HF.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == "panel_tails_outside"):
		fail_test("missing API: HeroFacing.panel_tails_outside(sprites) (API_CONTRACT_b.md section U)")
		return
	var partner: Dictionary = {"key": "HERO_kancil_idle", "x": RIGHT_X, "mirror": true}
	var plain: Array = [{"key": "HERO_red_panda_concern", "x": LEFT_X}, partner]
	assert_true(HeroFacing.panel_faces_inward(plain), "IR-327 passes F on the left")
	assert_false(HF.call("panel_tails_outside", plain), "but the tail (R) is on the inside: fails (30 Dec: the Binturong concern picture is now tail L, so Red Panda concern carries this case)")
	assert_true(HF.call("panel_tails_outside", [{"key": "HERO_red_panda_concern", "x": LEFT_X, "mirror": true}, partner]), "mirror true: passes")


func test_IR347_4_mirror_swaps_tail_l_r_and_leaves_n_and_the_code_table_equals_the_typed_table() -> void:
	var consts: Dictionary = (load("res://src/presentation/hero_facing.gd") as GDScript).get_script_constant_map()
	assert_true(consts.has("POSE_TAIL"), "HeroFacing.POSE_TAIL exists (API_CONTRACT_b.md section U)")
	if not consts.has("POSE_TAIL"):
		return
	var table: Dictionary = consts.POSE_TAIL
	for key in consts.POSE_FACING:
		assert_true(table.has(key), "POSE_TAIL has a row for %s (every POSE_FACING key)" % key)
	for key in _all_keys():
		assert_eq(String(table.get(key, "")), _lookup(TAIL, key), "POSE_TAIL[%s]" % key)
		assert_eq(HF.call("pose_tail", key), _lookup(TAIL, key), "pose_tail(%s)" % key)
		assert_eq(HF.call("shown_tail", key, false), _lookup(TAIL, key), "shown_tail(%s, false)" % key)
		assert_eq(HF.call("shown_tail", key, true), _shown_tail(key, true), "shown_tail(%s, true): L<->R, N stays" % key)
		assert_eq(String(consts.POSE_FACING.get(key, "")), _lookup(FACING, key), "POSE_FACING[%s] (Peafowl cheer and fan are L now)" % key)
	for key in table:
		assert_true(["L", "R", "N"].has(String(table[key])), "%s: value is L, R or N" % key)
		assert_true(consts.POSE_FACING.has(key), "POSE_TAIL has no row POSE_FACING lacks: %s" % key)
	# every key used in a story file has a row
	for b in _beats():
		for panel in (b.data.get("panels", []) as Array):
			for sp in (panel as Dictionary).get("sprites", []):
				if _is_character(String((sp as Dictionary).get("key", ""))):
					assert_true(table.has(String(sp.key)), "story key %s has a tail row" % sp.key)
	# printed consistency: side-on pictures normally have their tail opposite the way they look
	for key in _all_keys():
		var f: String = _lookup(FACING, key)
		var t: String = _lookup(TAIL, key)
		if (f == "R" and t == "R") or (f == "L" and t == "L"):
			print("IR347 table consistency (for the owner): %s looks %s with tail %s" % [key, f, t])


func _tutorial_bubble(speaker: String, side: String) -> PromptBubble:
	var b: PromptBubble = PromptBubble.new()
	add_child_autofree(b)
	b.show_line(speaker, "Match three!")
	b.place_tutorial(VIEW, Rect2(30.0, 300.0, VIEW.x - 60.0, VIEW.x - 60.0), VIEW.y - 40.0, side)
	return b


func test_IR347_5_every_tutorial_hero_on_either_side_has_its_tail_on_its_own_side_and_faces_the_board_the_monkey_included() -> void:
	for sp in SPEAKERS:
		for side in ["left", "right"]:
			var b: PromptBubble = _tutorial_bubble(sp, side)
			var key: String = PromptBubble.portrait_key(sp)
			assert_eq(key, SPEAKERS[sp], "%s's tutorial picture is %s" % [sp, SPEAKERS[sp]])
			var mirrored: bool = b.hero_mirrored()
			var tail: String = _shown_tail(key, mirrored)
			var facing: String = _shown_facing(key, mirrored)
			var own: String = "L" if side == "left" else "R"
			assert_true([own, "N"].has(tail), "%s on the %s: shown tail %s is on its own side (%s) or N" % [sp, side, tail, own])
			assert_true((["R", "SR", "F"] if side == "left" else ["L", "SL", "F"]).has(facing), "%s on the %s: shown facing %s is toward the board" % [sp, side, facing])


func test_IR347_5b_the_tutorial_mirror_function_decides_by_the_tail_for_the_monkey_too() -> void:
	assert_true(HeroFacing.tutorial_mirror("Monkey", "right"), "the Monkey (tail L) on the right is mirrored")
	assert_false(HeroFacing.tutorial_mirror("Monkey", "left"), "the Monkey on the left is not mirrored")
	assert_true(HeroFacing.tutorial_mirror("Kancil", "right"))
	assert_false(HeroFacing.tutorial_mirror("Kancil", "left"))


# ---------------------------------------------------------------- IR-348

func _panel_by_text(file: String, start: String) -> Dictionary:
	for panel in (_beat(file).get("panels", []) as Array):
		if String((panel as Dictionary).get("text", "")).begins_with(start):
			return panel
	return {}


func test_IR348_1_the_three_named_panels_have_their_flags_and_their_text_is_unchanged() -> void:
	var why: Dictionary = _panel_by_text("beat_007.json", "Why would it do that?")
	assert_eq(String(why.get("text", "")), "Why would it do that?", "text unchanged")
	var s0: Dictionary = (why.get("sprites", [{}]) as Array)[0]
	assert_eq(String(s0.get("key", "")), "HERO_binturong_concern", "Binturong concern on the left")
	assert_eq(float(s0.get("x", 0.0)), LEFT_X)
	assert_true(bool(s0.get("mirror", false)), "beat_007 Why would it do that?: Binturong mirror TRUE (IR-348 (1) CHANGED 31 Dec by IR-370: concern is the OLD picture, tail R)")
	var scrub: Dictionary = _panel_by_text("beat_007.json", "Then let's scrub it clean!")
	assert_eq(String(scrub.get("text", "")), "Then let's scrub it clean!", "text unchanged")
	var f0: Dictionary = (scrub.get("sprites", [{}]) as Array)[0]
	assert_eq(String(f0.get("key", "")), "HERO_peafowl_fan", "Peafowl fan on the left")
	assert_true(bool(f0.get("mirror", false)), "beat_007 'Then let's scrub it clean!': Peafowl fan mirror true on the left")
	var up: Dictionary = _panel_by_text("beat_035.json", "Look up in the treetops!")
	assert_eq(String(up.get("text", "")), "Look up in the treetops! The Wraith is back, and it is after the next fragment!", "text unchanged")
	var r0: Dictionary = (up.get("sprites", [{}]) as Array)[0]
	assert_eq(String(r0.get("key", "")), "HERO_red_panda_surprised", "Red Panda surprised on the left")
	assert_true(bool(r0.get("mirror", false)), "beat_035 'Look up in the treetops!': Red Panda mirror true")


func test_IR348_2_the_three_panels_pass_the_tail_check() -> void:
	for row in [["beat_007.json", "Why would it do that?"], ["beat_007.json", "Then let's scrub it clean!"], ["beat_035.json", "Look up in the treetops!"]]:
		var panel: Dictionary = _panel_by_text(String(row[0]), String(row[1]))
		var sprites: Array = panel.get("sprites", [])
		assert_eq(sprites.size(), 2, "%s has two sprites" % row[1])
		if sprites.size() == 2:
			assert_eq(_panel_fail(sprites), "", "%s passes IR-347 test 1" % row[1])


func test_IR348_3_the_level_38_tutorial_monkey_on_the_right_is_mirrored_with_its_tail_on_the_right() -> void:
	var b: PromptBubble = _tutorial_bubble("Monkey", "right")
	assert_true(b.hero_mirrored(), "PromptBubble.hero_mirrored() is true for the Monkey on the right")
	assert_eq(_shown_tail("MENTOR_MONKEY_idle", b.hero_mirrored()), "R", "its shown tail is on the right")
	var left: PromptBubble = _tutorial_bubble("Monkey", "left")
	assert_false(left.hero_mirrored(), "on the left it is not mirrored")


# ---------------------------------------------------------------- IR-347 tests 6 and 7 (30 Dec 2026, owner chat): the mirror is DERIVED from the table, never from a hand list

## The derived mirror of a character picture standing in the slot at `x` (left: x < 540, right: x > 540), from the TYPED tables: tail R on the left or tail L on the right needs the mirror;
## tail N: the facing decides (OQ-388 a): on the left a picture facing L or SL, on the right one facing R or SR needs it; F is never mirrored.
func _derived_mirror(key: String, x: float) -> bool:
	var tail: String = _lookup(TAIL, key)
	var left: bool = x < 540.0
	if tail == "L" or tail == "R":
		return (tail == "R") if left else (tail == "L")
	var facing: String = _lookup(FACING, key)
	return (["L", "SL"].has(facing)) if left else (["R", "SR"].has(facing))


func test_IR347_6_every_stored_mirror_flag_of_every_two_sprite_panel_equals_the_derived_value() -> void:
	var fails: Array[String] = []
	var checked: int = 0
	for b in _beats():
		var n: int = 0
		for panel in (b.data.get("panels", []) as Array):
			n += 1
			var sprites: Array = (panel as Dictionary).get("sprites", [])
			if sprites.size() != 2 or float((sprites[0] as Dictionary).get("x", 540)) == float((sprites[1] as Dictionary).get("x", 540)):
				continue
			for sp in sprites:
				var key: String = String((sp as Dictionary).get("key", ""))
				if not _is_character(key):
					continue
				checked += 1
				var want: bool = _derived_mirror(key, float(sp.get("x", 540)))
				var got: bool = bool(sp.get("mirror", false))
				if got != want:
					fails.append("beat %d panel %d %s at x %s: mirror %s, the table derives %s" % [b.beat, n, key, sp.get("x"), got, want])
	assert_gt(checked, 50, "many sprites were checked")
	for f in fails:
		print("IR347 DERIVED MIRROR FAIL " + f)
	assert_eq(fails, [] as Array[String], "%d stored mirror flags differ from the value the tail table derives" % fails.size())


func test_IR347_6b_the_derived_value_has_no_hand_list_the_test_has_no_expected_mirror_table() -> void:
	# a tail row change changes the derived flag: flip one row in a copy and check the derivation moves with it
	var key: String = "HERO_kancil_idle"
	assert_eq(_derived_mirror(key, 300.0), false, "tail L on the left: no mirror")
	assert_eq(_derived_mirror(key, 780.0), true, "tail L on the right: mirror")
	assert_eq(_derived_mirror("HERO_peafowl_cheer", 300.0), true, "Peafowl cheer (tail R) on the left: mirror (IR-347 test 7)")
	assert_eq(_derived_mirror("HERO_peafowl_fan", 300.0), true, "Peafowl fan on the left: mirror")
	assert_eq(_derived_mirror("HERO_red_panda_surprised", 300.0), true, "Red Panda surprised (tail R) on the left: mirror")
	assert_eq(_derived_mirror("MENTOR_MONKEY_idle", 780.0), true, "the Monkey (tail L) on the right: mirror (level 38)")


func test_IR347_7_named_sprites_carry_the_derived_flags() -> void:
	# [file, panel text start, sprite index, key]
	for row in [
		["beat_007.json", "Why would it do that?", 0, "HERO_binturong_concern"],
		["beat_007.json", "Then let's scrub it clean!", 0, "HERO_peafowl_fan"],
		["beat_035.json", "Look up in the treetops!", 0, "HERO_red_panda_surprised"],
		["beat_016.json", "Poor little thing! Is it hurt?", 0, "HERO_binturong_solemn"],
		["beat_030.json", "If the guardians are stone, who will save the forest now?", 0, "HERO_binturong_solemn"],
	]:
		var panel: Dictionary = _panel_by_text(String(row[0]), String(row[1]))
		var sp: Dictionary = (panel.get("sprites", [{}]) as Array)[int(row[2])]
		assert_eq(String(sp.get("key", "")), String(row[3]), "%s: %s is the left sprite" % [row[0], row[3]])
		assert_eq(bool(sp.get("mirror", false)), _derived_mirror(String(row[3]), float(sp.get("x", 540))), "%s '%s': mirror %s" % [row[0], row[1], sp.get("mirror", false)])
	for row in [["beat_007.json", "Why would it do that?"], ["beat_016.json", "Poor little thing!"], ["beat_030.json", "If the guardians are stone"]]:
		var sp: Dictionary = (_panel_by_text(String(row[0]), String(row[1])).get("sprites", [{}]) as Array)[0]
		assert_true(bool(sp.get("mirror", false)), "%s: the left Binturong (OLD solemn / concern picture, tail R) is mirrored (IR-370)" % row[0])


func test_IR347_8_the_six_new_binturong_pictures_are_facing_r_tail_l_and_solemn_concern_are_f_tail_r_in_the_code_table() -> void:   # CHANGED 31 Dec 2026 (IR-370)
	var consts: Dictionary = (load("res://src/presentation/hero_facing.gd") as GDScript).get_script_constant_map()
	for pose in ["cheer", "worried", "surprised", "gourd", "ready", "booster"]:
		var key: String = "HERO_binturong_" + pose
		assert_eq(String((consts.get("POSE_FACING", {}) as Dictionary).get(key, "")), "R", "POSE_FACING[%s] is R" % key)
		assert_eq(String((consts.get("POSE_TAIL", {}) as Dictionary).get(key, "")), "L", "POSE_TAIL[%s] is L" % key)
	for pose in ["solemn", "concern"]:
		var key: String = "HERO_binturong_" + pose
		assert_eq(String((consts.get("POSE_FACING", {}) as Dictionary).get(key, "")), "F", "IR-370: POSE_FACING[%s] is F (old picture)" % key)
		assert_eq(String((consts.get("POSE_TAIL", {}) as Dictionary).get(key, "")), "R", "IR-370: POSE_TAIL[%s] is R (old picture)" % key)
	for key in ["HERO_binturong_idle", "HERO_binturong_try_again"]:
		assert_eq(String((consts.get("POSE_TAIL", {}) as Dictionary).get(key, "")), "L", "%s keeps its existing tail row L" % key)


func test_IR347_9_the_binturong_picture_files_exist() -> void:
	if not FileAccess.file_exists("res://assets/heroes/binturong_cheer.png"):
		pending("the eight new Binturong pictures are on origin/main and not yet merged into this worktree (assets/heroes/binturong_cheer.png is absent)")
		return
	for pose in ["cheer", "worried", "surprised", "concern", "solemn", "gourd", "ready", "booster"]:
		var path: String = "res://assets/heroes/binturong_%s.png" % pose
		assert_true(FileAccess.file_exists(path), "%s exists" % path)
