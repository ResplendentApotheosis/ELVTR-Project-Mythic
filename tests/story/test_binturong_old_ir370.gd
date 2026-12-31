# GUT tests for IR-370 (31 Dec 2026, OWNER DECISION): Binturong solemn and concern are the OLD chibi pictures again (facing F, tail R); the other six new pictures stay R / L.
# Typed from the spec. Three panels (beat_007 "Why would it do that?", beat_016 panel 3, beat_030 panel 1) carry mirror true. The two asset files equal the backup files byte for byte (SHA-256).
# API: HeroFacing.POSE_FACING / POSE_TAIL rows, HeroFacing.tutorial_mirror(), existing FileAccess. No new API beyond the data and the two copied files.
# Check: run this file with -gselect=test_binturong_old_ir370.
extends GutTest

const HF: GDScript = preload("res://src/presentation/hero_facing.gd")
const BACKUP: String = "res://art/backup-binturong-chibi-30dec/"
const HEROES: String = "res://assets/heroes/"
const LEFT_X: float = 300.0
const RIGHT_X: float = 780.0


func _consts() -> Dictionary:
	return HF.get_script_constant_map()


func test_IR370_1_table_rows() -> void:
	var c: Dictionary = _consts()
	var facing: Dictionary = c.get("POSE_FACING", {})
	var tail: Dictionary = c.get("POSE_TAIL", {})
	for pose in ["solemn", "concern"]:
		assert_eq(String(facing.get("HERO_binturong_" + pose, "")), "F", "%s: facing F" % pose)
		assert_eq(String(tail.get("HERO_binturong_" + pose, "")), "R", "%s: tail R" % pose)
	for pose in ["cheer", "worried", "surprised", "gourd", "ready", "booster"]:
		assert_eq(String(facing.get("HERO_binturong_" + pose, "")), "R", "%s: facing R" % pose)
		assert_eq(String(tail.get("HERO_binturong_" + pose, "")), "L", "%s: tail L" % pose)
	for pose in ["idle", "try_again"]:
		var key: String = "HERO_binturong_" + pose
		assert_true(facing.has(key) and tail.has(key), "%s has both rows" % key)
		assert_eq(String(tail.get(key, "")), "L", "%s tail unchanged" % key)
	for key in facing:
		assert_true(tail.has(key), "every key has a tail row: %s" % key)


func _panel(file: String, start: String) -> Dictionary:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/" + file)) as Dictionary
	for p in (d.get("panels", []) as Array):
		if String((p as Dictionary).get("text", "")).begins_with(start):
			return p
	return {}


func test_IR370_2_the_three_panels_have_mirror_true_and_pass_the_checks() -> void:
	for row in [["beat_007.json", "Why would it do that?", "HERO_binturong_concern"], ["beat_030.json", "If the guardians are stone, who will save the forest now?", "HERO_binturong_solemn"], ["beat_016.json", "Poor little thing! Is it hurt?", "HERO_binturong_solemn"]]:
		var panel: Dictionary = _panel(String(row[0]), String(row[1]))
		assert_false(panel.is_empty(), "%s: the panel exists" % row[0])
		var sprites: Array = panel.get("sprites", [])
		var bin: Dictionary = {}
		for sp in sprites:
			if String((sp as Dictionary).get("key", "")) == String(row[2]):
				bin = sp
		assert_false(bin.is_empty(), "%s has %s" % [row[0], row[2]])
		assert_eq(float(bin.get("x", 0.0)), LEFT_X, "%s: Binturong on the left" % row[0])
		assert_true(bool(bin.get("mirror", false)), "%s: stored mirror is true" % row[0])
		assert_eq(String(HF.call("shown_tail", row[2], true)), "L", "%s: the shown tail is L (outside)" % row[0])
		assert_true(HF.call("panel_tails_outside", sprites), "%s: tails outside" % row[0])
		assert_true(HF.call("panel_faces_inward", sprites), "%s: IR-327 passes" % row[0])
		var fronts: int = 0
		for sp in sprites:
			var k: String = String((sp as Dictionary).get("key", ""))
			var shown: String = String(HF.call("shown_facing", k, bool((sp as Dictionary).get("mirror", false))))
			if shown == "F":
				fronts += 1
		assert_lt(fronts, 2, "%s: not both pictures front-on (IR-327)" % row[0])


func test_IR370_3_a_fake_panel_with_concern_on_the_right_is_not_mirrored_and_shows_tail_r() -> void:
	var sprites: Array = [{"key": "HERO_kancil_idle", "x": LEFT_X}, {"key": "HERO_binturong_concern", "x": RIGHT_X}]
	assert_eq(String(HF.call("shown_tail", "HERO_binturong_concern", false)), "R", "unmirrored tail R")
	assert_true(HF.call("panel_tails_outside", sprites), "concern on the right unmirrored passes the tail check")
	assert_false(HF.call("panel_tails_outside", [{"key": "HERO_kancil_idle", "x": LEFT_X}, {"key": "HERO_binturong_concern", "x": RIGHT_X, "mirror": true}]), "mirrored on the right puts the tail inside: fails")
	# tutorial mirror (the Binturong as a tutorial hero uses its idle picture, tail L: unchanged)
	assert_true(HF.call("tutorial_mirror", "Binturong", "right"), "idle tail L: mirrored on the right")
	assert_false(HF.call("tutorial_mirror", "Binturong", "left"), "not mirrored on the left")


func test_IR370_4_the_two_asset_files_equal_the_backup_files_byte_for_byte() -> void:
	for pose in ["solemn", "concern"]:
		var a: String = HEROES + "binturong_%s.png" % pose
		var b: String = BACKUP + "binturong_%s_old_chibi.png" % pose
		assert_true(FileAccess.file_exists(a), "%s exists" % a)
		assert_true(FileAccess.file_exists(b), "%s exists" % b)
		if not (FileAccess.file_exists(a) and FileAccess.file_exists(b)):
			continue
		assert_eq(FileAccess.get_sha256(a), FileAccess.get_sha256(b), "%s equals the old chibi backup" % a)
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(a))
		assert_not_null(img, "%s loads" % a)
		if img != null:
			assert_eq(img.get_size(), Vector2i(512, 512), "512 x 512")
			assert_true(img.detect_alpha() != Image.ALPHA_NONE, "has alpha")
	for pose in ["cheer", "worried", "surprised", "gourd", "ready", "booster"]:
		assert_false(FileAccess.get_sha256(HEROES + "binturong_%s.png" % pose) == FileAccess.get_sha256(BACKUP + "binturong_%s_old_chibi.png" % pose), "binturong_%s stays the NEW picture (not the backup)" % pose)
