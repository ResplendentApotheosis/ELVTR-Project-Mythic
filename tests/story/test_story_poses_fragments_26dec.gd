# Playtest 26 Dec 2026 parts 4, 6, 7: concern/solemn hero poses resolve, report of remaining "worried" story panels,
# level 26 and 38 fragment prompts, beat 25 has 14 panels that advance, note on the Rat in beat 30.
# Pure logic. Check: run the GUT suite; this file is tests/story/test_story_poses_fragments_26dec.gd.
extends GutTest

const HEROES: Array[String] = ["peafowl", "kancil", "binturong", "red_panda"]


func _beat_files() -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at("res://data/story"):
		if f.begins_with("beat_") and f.ends_with(".json"):
			out.append(f)
	out.sort()
	return out


func _panels(file: String) -> Array:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/" + file))
	return (v as Dictionary).get("panels", []) if v is Dictionary else []


# ---- (1) sprite keys resolve through the registry the story scene uses (StoryScene.sprite_texture)

func test_story_sprite_keys_all_resolve_through_story_scene_registry() -> void:
	var sc: GDScript = load("res://src/story/story_scene.gd") as GDScript
	assert_true(sc != null and sc.has_method("sprite_texture"), "StoryScene.sprite_texture exists")
	if sc == null or not sc.has_method("sprite_texture"):
		return
	var seen: int = 0
	for f in _beat_files():
		var ps: Array = _panels(f)
		for i in ps.size():
			for s in (ps[i] as Dictionary).get("sprites", []):
				var key: String = String((s as Dictionary).get("key", ""))
				seen += 1
				assert_not_null(sc.call("sprite_texture", key), "%s panel %d sprite %s resolves" % [f, i + 1, key])
	assert_gt(seen, 0)


func test_concern_and_solemn_keys_map_to_the_hero_pictures() -> void:
	for h in HEROES:
		for pose in ["concern", "solemn"]:
			var key: String = "HERO_%s_%s" % [h, pose]
			assert_true(CharacterArt.TEXTURES.has(key), "%s registered in CharacterArt" % key)
			assert_eq(String(CharacterArt.TEXTURES.get(key, "")), "res://assets/heroes/%s_%s.png" % [h, pose])
			assert_true(CharacterArt.has_art(key), "%s loads" % key)


func test_worried_poses_stay_registered_for_other_uses() -> void:
	for h in HEROES:
		assert_true(CharacterArt.has_art("HERO_%s_worried" % h), "HERO_%s_worried still registered" % h)


# ---- (2) report: every HERO_*_worried left in the story data (prints, never fails)

func test_report_remaining_worried_story_panels() -> void:
	var rows: Array[String] = []
	for f in _beat_files():
		var ps: Array = _panels(f)
		for i in ps.size():
			var p: Dictionary = ps[i]
			for s in p.get("sprites", []):
				var key: String = String((s as Dictionary).get("key", ""))
				if key.begins_with("HERO_") and key.ends_with("_worried"):
					rows.append("%s panel %d speaker=%s sprite=%s x=%s" % [f, i + 1, p.get("speaker", ""), key, (s as Dictionary).get("x", "")])
	gut.p("WORRIED REPORT (%d uses):" % rows.size())
	for r in rows:
		gut.p("  " + r)
	pass_test("report only")


# ---- (3) tutorial prompts for levels 26 and 38

func test_level_38_prompt_says_loose_fragment_ir377() -> void:
	var t: String = String(TutorialPrompts.prompt(38, "start").get("text", ""))
	assert_ne(t, "", "level 38 start prompt exists")
	assert_eq(t, "Here is a loose soul fragment. Bring it down to the bottom row to save it.")   # CHANGED 31 Dec 2026 (IR-377)
	assert_false(t.contains("riding on a piece"), "old wording gone: " + t)


func test_level_26_prompt_says_pangolin_cocoon_ir377() -> void:
	var t: String = String(TutorialPrompts.prompt(26, "start").get("text", ""))
	assert_ne(t, "", "level 26 start prompt exists")
	assert_false(t.to_lower().contains("sealed in a cocoon"), "old wording gone: " + t)   # IR-377: cocoon is now wanted
	assert_true(t.contains("pangolin cocoon") and t.contains("Match next to"), "IR-377 wording: " + t)


func test_changed_prompts_still_pass_the_prompt_file_check() -> void:
	assert_eq(TutorialPrompts.check_file("res://data/tutorial/prompts.json"), [] as Array[String])


# ---- (4) beat 25: 14 panels that all advance (text fit is covered for every beat by test_story_lines_fit.gd)

func test_beat_25_has_14_panels_that_each_advance_and_close_on_the_last() -> void:
	var ps: Array = _panels("beat_025.json")
	assert_eq(ps.size(), 14)
	for i in ps.size():
		var line: Dictionary = StoryLine.panel_line(ps[i] as Dictionary)
		assert_ne(String(line.get("words", "")).strip_edges(), "", "panel %d has text" % (i + 1))
		assert_ne(String(line.get("speaker", "")).strip_edges(), "", "panel %d has a speaker" % (i + 1))
		assert_gt(StoryLine.fit_text_size(String(line.get("words", "")), UiLayout.scene_box_rect(Vector2(1080, 1920))), 0, "panel %d fits" % (i + 1))
	var file: String = "user://zf_poses_%d.json" % Time.get_ticks_usec()
	var save := SaveService.new(file, Callable(self, "_now"))
	var p: StoryPlayer = StoryPlayer.new(25, save)
	assert_eq(p.panel_count(), 14)
	for i in 13:
		p.tap()
		assert_true(p.is_open(), "still open after tap %d" % (i + 1))
		assert_eq(p.current_index(), i + 1)
	p.tap()
	assert_false(p.is_open(), "the 14th tap closes")
	for f in [file, file + ".tmp", file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func test_beat_25_explains_scattered_souls_loose_or_clinging_without_naming_the_rat() -> void:
	var all: String = ""
	for p in _panels("beat_025.json"):
		all += " " + String((p as Dictionary).get("text", ""))
	assert_false(all.contains("Rat"), "owner edit 28 Dec: the Rat is not named in beat 25 (Rat Nibble etc aside)")
	assert_string_contains(all.to_lower(), "soul")
	assert_string_contains(all.to_lower(), "loose")
	assert_string_contains(all.to_lower(), "cling")


# ---- (5) report: does beat 30 introduce the Rat a second time?

func test_report_beat_30_rat_mentions() -> void:
	var ps: Array = _panels("beat_030.json")
	var hits: Array[String] = []
	for i in ps.size():
		var t: String = String((ps[i] as Dictionary).get("text", ""))
		if t.contains("Rat"):
			hits.append("panel %d: %s" % [i + 1, t])
	gut.p("BEAT 30 RAT NOTE: %d panel(s) mention the Rat (beat 25 does not name her, see beat 25 as edited 28 Dec)." % hits.size())
	for h in hits:
		gut.p("  " + h)
	pass_test("report only")


func _now() -> int:
	return 1700000000
