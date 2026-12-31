# GUT tests for IR-303 (28 Dec 2026): the seven story panel edits, and nothing else changes. Data only: reads data/story/beat_*.json.
# The "before" picture of every sprite (key, x, mirror) is the fixture tests/story/fixtures/beat_sprites_before_28dec.json, taken from the data on the day the rule
# was written (the poses branch already applied). Panel numbers in the rule are 1-based; the arrays here are 0-based.
# IR-327 (30 Dec, five facing values): the beat 15 panel 3 mirror is removed; beat 20 panel 1 sprite 1 (Binturong worried, right) is mirrored instead.
# Check: run this file with -gselect=test_story_panel_edits_ir303.
extends GutTest

const FIXTURE: String = "res://tests/story/fixtures/beat_sprites_before_28dec.json"
const FOLDER: String = "res://data/story/"

## The seven edits: [file, panel index, sprite index, what changes]. "key" = the new key; "mirror" = true; "no_mirror" = the flag is absent.
const EDITS: Array = [
	["beat_007.json", 3, 0, "key", "HERO_kancil_ready1"],
	["beat_007.json", 4, 0, "key", "HERO_peafowl_fan"],
	["beat_020.json", 0, 1, "mirror", true],   # IR-327 (30 Dec): was beat_015 panel 3 sprite 0; that mirror is removed
	["beat_025.json", 5, 1, "mirror", true],
	["beat_030.json", 5, 0, "key", "HERO_kancil_ready1"],
	["beat_030.json", 5, 1, "mirror", true],
	["beat_050.json", 0, 0, "no_mirror", false],
]


func _beat(file: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + file))
	return v if v is Dictionary else {}


func _sprite(file: String, panel: int, sprite: int) -> Dictionary:
	var panels: Array = _beat(file).get("panels", [])
	if panel >= panels.size():
		return {}
	var sprites: Array = (panels[panel] as Dictionary).get("sprites", [])
	return (sprites[sprite] as Dictionary) if sprite < sprites.size() else {}


func test_IR303_1_each_of_the_seven_rows() -> void:
	for row in EDITS:
		var sp: Dictionary = _sprite(String(row[0]), int(row[1]), int(row[2]))
		var where: String = "%s panel %d sprite %d" % [row[0], int(row[1]) + 1, int(row[2])]
		assert_false(sp.is_empty(), "%s exists" % where)
		match String(row[3]):
			"key": assert_eq(String(sp.get("key", "")), String(row[4]), "%s: the sprite key" % where)
			"mirror": assert_eq(sp.get("mirror", false), true, "%s: mirror is true" % where)
			"no_mirror": assert_false(sp.has("mirror"), "%s: the mirror flag is gone" % where)


func test_IR303_1b_the_edited_sprites_are_the_right_characters() -> void:
	# guards a wrong panel being edited: speakers and positions named in the rule
	assert_eq(String(_beat("beat_007.json").panels[3].speaker), "Kancil", "beat_007 panel 4 is Kancil's line")
	assert_eq(String(_beat("beat_007.json").panels[4].speaker), "Peafowl", "beat_007 panel 5 is Peafowl's line")
	assert_eq(float(_sprite("beat_020.json", 0, 1).get("x", 0)), 780.0, "beat_020 panel 1: Binturong is in the right slot (IR-327, 30 Dec)")
	assert_true(String(_sprite("beat_020.json", 0, 1).get("key", "")).begins_with("HERO_binturong_"))
	assert_false(_sprite("beat_015.json", 2, 0).has("mirror"), "beat_015 panel 3: the mirror is removed (IR-327, 30 Dec)")
	assert_eq(float(_sprite("beat_025.json", 5, 1).get("x", 0)), 780.0, "beat_025 panel 6: Red Panda is in the right slot")
	assert_true(String(_sprite("beat_025.json", 5, 1).get("key", "")).begins_with("HERO_red_panda_"))
	assert_eq(float(_sprite("beat_030.json", 5, 1).get("x", 0)), 780.0, "beat_030 panel 6: Binturong is in the right slot")
	assert_true(String(_sprite("beat_030.json", 5, 1).get("key", "")).begins_with("HERO_binturong_"))
	assert_eq(String(_sprite("beat_050.json", 0, 0).get("key", "")), "MENTOR_MONKEY_surprised", "beat_050 panel 1 keeps the Monkey's surprised pose")


func test_IR303_3_no_other_panel_differs_from_the_file_before_the_edits() -> void:
	var before: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	assert_false(before.is_empty(), "the fixture loads")
	var allowed: Dictionary = {}
	for row in EDITS:
		allowed["%s/%d/%d" % [row[0], int(row[1]), int(row[2])]] = row
	var files: Array = before.keys()
	files.sort()
	for file in files:
		var panels_before: Array = before[file]
		var panels_now: Array = _beat(String(file)).get("panels", [])
		assert_eq(panels_now.size(), panels_before.size(), "%s: same number of panels" % file)
		for p in range(mini(panels_now.size(), panels_before.size())):
			var now_sprites: Array = (panels_now[p] as Dictionary).get("sprites", [])
			var was_sprites: Array = panels_before[p]
			assert_eq(now_sprites.size(), was_sprites.size(), "%s panel %d: same number of sprites" % [file, p + 1])
			for s in range(mini(now_sprites.size(), was_sprites.size())):
				var now: Dictionary = now_sprites[s]
				var was: Dictionary = was_sprites[s]
				var id: String = "%s/%d/%d" % [file, p, s]
				var where: String = "%s panel %d sprite %d" % [file, p + 1, s]
				assert_eq(float(now.get("x", 540.0)), float(was.x), "%s: x unchanged" % where)
				var key_ok: bool = String(now.get("key", "")) == String(was.key)
				var mirror_ok: bool = bool(now.get("mirror", false)) == bool(was.mirror)
				if ["beat_007.json/4/0", "beat_035.json/0/0"].has(id):   # IR-348 (30 Dec, as changed by the tail rule): only the Peafowl fan (beat_007 panel 5) and Red Panda surprised (beat_035 panel 1) keep a mirror true on the left (tail R). The Binturong flags (beat_007 panel 3, beat_016 panel 3, beat_030 panel 1) are withdrawn: those stay as they were (mirror false), so no allowance
					mirror_ok = true
				if ["beat_007.json/2/0", "beat_016.json/2/0", "beat_030.json/0/0"].has(id):   # IR-370 (31 Dec): solemn/concern are the old pictures (F, tail R), so these three Binturong panels are mirror true on the left (ten edits in all)
					mirror_ok = bool(now.get("mirror", false)) == true and String(now.get("key", "")) in ["HERO_binturong_concern", "HERO_binturong_solemn"] and float(now.get("x", 540.0)) == 300.0
				if id == "beat_040.json/0/1":   # IR-329 (29 Dec): Peafowl concern replaces worried, owner decision
					key_ok = true
				if allowed.has(id):
					var kind: String = String((allowed[id] as Array)[3])
					key_ok = key_ok or kind == "key"
					mirror_ok = mirror_ok or kind == "mirror" or kind == "no_mirror"
				assert_true(key_ok, "%s: key %s was %s (only the seven edits may change a key)" % [where, now.get("key"), was.key])
				assert_true(mirror_ok, "%s: mirror %s was %s (only the seven edits may change a mirror)" % [where, now.get("mirror", false), was.mirror])
