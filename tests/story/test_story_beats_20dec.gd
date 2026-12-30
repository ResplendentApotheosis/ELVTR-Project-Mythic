# GUT tests for the owner decisions of 20 Dec 2026 on story beats: IR-87 (beat levels and moments, level 4 added,
# level 50 celebration), IR-98 (11 data files, comic or scene, scene fields, sprite keys with art, sprite scale),
# Purifying Water name. Pure logic. Written BEFORE the code (API: StoryScene.sprite_texture, sprite_scale_factor,
# celebration_after; UiKit.WATER_NAME). Check: run the GUT suite; this file is tests/story/test_story_beats_20dec.gd.
extends GutTest

const SC := "res://src/story/story_scene.gd"
const LEVELS: Array[int] = [1, 7, 15, 16, 17, 20, 25, 30, 35, 40, 45, 50]


func _call(method: String, args: Array) -> Variant:
	var sc: GDScript = load(SC) as GDScript
	if sc == null or not sc.has_method(method):
		fail_test("StoryScene.%s is missing" % method)
		return null
	return sc.callv(method, args)


func _beat(level: int) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/beat_%03d.json" % level))
	return v if v is Dictionary else {}


func _beat_files() -> Array[String]:
	var out: Array[String] = []
	var dir: DirAccess = DirAccess.open("res://data/story")
	if dir == null:
		return out
	for f in dir.get_files():
		if f.begins_with("beat_") and f.ends_with(".json") and f != "beat_004.json":   # beat_004.json stays on disk, never played (IR-87, OQ-303)
			out.append(f)
	return out


# ---------------------------------------------------------------- IR-87 lists and moments

func test_IR87_beat_levels_are_exactly_the_twelve() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	assert_eq(MetaRules.STORY_BEAT_LEVELS, LEVELS)
	assert_eq(MetaRules.STORY_BEAT_LEVELS, [1, 7, 15, 16, 17, 20, 25, 30, 35, 40, 45, 50] as Array[int])
	assert_eq(MetaRules.STORY_AT_LAUNCH, [1] as Array[int])


func test_IR87_story_moment_for_every_level_1_to_50() -> void:
	pending("IR-234/IR-302 (28 Dec 2026): every scene now plays after the win of the level before it; replaced by tests/story/test_story_slot_ir302.gd and test_story_flow_order_ir234.gd")
	return
	assert_eq(MetaRules.story_moment(1), "launch")
	assert_eq(MetaRules.story_moment(16), "after_win")
	for lv in range(1, 51):
		var want: String = ""
		if lv == 1:
			want = "launch"
		elif lv == 15:
			want = "before_board"
		elif [7, 17, 20, 30, 35, 40, 45].has(lv):
			want = "after_play"
		elif [16, 25, 50].has(lv):
			want = "after_win"
		assert_eq(MetaRules.story_moment(lv), want, "level %d" % lv)
	for lv in [2, 3, 4, 5, 18, 19, 49]:
		assert_eq(MetaRules.story_moment(lv), "", "level %d has no beat" % lv)


func test_IR87_level_4_is_not_offered_a_booster_choice() -> void:
	assert_false(PreLevelChoice.is_offered(4), "no booster pop-up before level 16")


func test_IR87_celebration_only_after_level_50() -> void:
	if not _has("celebration_after"):
		return
	for lv in range(1, 51):
		assert_eq(_call("celebration_after", [lv]), lv == 50, "level %d" % lv)


# ---------------------------------------------------------------- IR-98 files

func test_IR98_exactly_twelve_beat_files_and_each_names_its_level() -> void:
	var files: Array[String] = _beat_files()
	assert_eq(files.size(), 12, "12 beat files in data/story")
	for lv in LEVELS:
		var name: String = "beat_%03d.json" % lv
		assert_true(files.has(name), name + " exists")
		var d: Dictionary = _beat(lv)
		assert_eq(int(d.get("level", -1)), lv, name + " level number")
		var panels: Array = d.get("panels", [])
		assert_gte(panels.size(), 1, name + " has a page")
		for p in panels:
			assert_ne(String((p as Dictionary).get("text", "")).strip_edges(), "", name + ": no empty page")
	for lv in [2, 3, 5, 18, 19, 49]:
		assert_false(FileAccess.file_exists("res://data/story/beat_%03d.json" % lv))


func test_IR98_beat_16_is_a_scene_with_pages() -> void:
	var d: Dictionary = _beat(16)
	assert_eq(int(d.get("level", -1)), 16)
	assert_eq(String(d.get("delivered_as", "")), "scene")
	assert_gte((d.get("panels", []) as Array).size(), 1)


func test_IR98_delivered_as_is_comic_for_1_and_scene_for_the_rest() -> void:
	for lv in LEVELS:
		var want: String = "comic" if lv == 1 else "scene"
		assert_eq(String(_beat(lv).get("delivered_as", "")), want, "beat %d" % lv)


func test_IR98_scene_pages_have_speaker_text_and_one_or_two_sprites_and_a_background() -> void:
	for lv in LEVELS:
		if lv == 1:
			continue
		var d: Dictionary = _beat(lv)
		var bg: String = String(d.get("background", ""))
		assert_ne(bg, "", "beat %d has a background" % lv)
		assert_true(CharacterArt.has_art(bg), "beat %d background %s has art in CharacterArt" % [lv, bg])
		var i: int = 0
		for p in d.get("panels", []):
			i += 1
			var page: Dictionary = p
			var tag: String = "beat %d page %d" % [lv, i]
			assert_ne(String(page.get("speaker", "")).strip_edges(), "", tag + " speaker")
			assert_ne(String(page.get("text", "")).strip_edges(), "", tag + " text")
			var n: int = (page.get("sprites", []) as Array).size()
			assert_true(n == 1 or n == 2, "%s has 1 or 2 sprites, has %d" % [tag, n])


func test_IR98_the_comic_has_no_background() -> void:
	assert_false(_beat(1).has("background"))


func test_IR98_beat_7_page_1_speaker_is_peafowl() -> void:
	var panels: Array = _beat(7).get("panels", [])
	assert_gte(panels.size(), 1)
	if panels.size() > 0:
		assert_eq(String((panels[0] as Dictionary).get("speaker", "")), "Peafowl")


func test_IR98_every_page_text_is_at_most_140_characters() -> void:
	for lv in LEVELS:
		for p in _beat(lv).get("panels", []):
			var words: String = String(StoryLine.panel_line(p as Dictionary).get("words", ""))
			assert_lte(words.length(), 140, "beat %d: %s" % [lv, words])


func test_IR98_fit_check_reads_all_twelve_files() -> void:
	# the build-time check (test_story_lines_fit.gd) walks every beat_*.json: make sure none would be skipped
	var n: int = 0
	for f in _beat_files():
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/" + f))
		if v is Dictionary and (v as Dictionary).has("panels"):
			n += 1
	assert_eq(n, 12)


# ---------------------------------------------------------------- sprite lookup and scale

func test_IR98_every_sprite_key_in_every_beat_resolves_to_a_picture() -> void:
	if not _has("sprite_texture"):
		return
	var seen: Dictionary = {}
	for lv in LEVELS:
		for p in _beat(lv).get("panels", []):
			for s in (p as Dictionary).get("sprites", []):
				var key: String = String((s as Dictionary).get("key", ""))
				seen[key] = true
				var tex: Variant = _call("sprite_texture", [key])
				assert_not_null(tex, "beat %d sprite %s resolves" % [lv, key])
	for key in ["HERO_binturong_gourd", "PANGOLIN_freed", "FRAGMENT", "VILLAIN_CREEP_WRAITH", "VILLAIN_STONE_GOLEM",
			"GUARDIAN_rat_cracked", "GUARDIAN_rat_restored", "MENTOR_MONKEY_idle"]:
		assert_true(seen.has(key), "the beats use %s" % key)
		assert_not_null(_call("sprite_texture", [key]), key)


func test_IR98_unknown_sprite_key_resolves_to_null() -> void:
	assert_null(_call("sprite_texture", ["NOT_A_REAL_KEY"]))
	assert_null(_call("sprite_texture", [""]))


func test_IR98_character_art_has_the_gourd_pose_and_renamed_pangolin() -> void:
	assert_true(CharacterArt.has_art("HERO_binturong_gourd"))
	assert_true(CharacterArt.has_art("PANGOLIN_freed"))
	assert_false(CharacterArt.TEXTURES.has("PANGOLIN_FREED"))


func test_IR98_sprite_scale_factor_defaults_to_one() -> void:
	assert_eq(_call("sprite_scale_factor", [{"key": "HERO_kancil_idle", "x": 300}]), 1.0)
	assert_eq(_call("sprite_scale_factor", [{}]), 1.0)
	assert_eq(_call("sprite_scale_factor", [{"key": "FRAGMENT", "scale": 0.5}]), 0.5)


func test_IR98_only_level_30_page_7_fragment_has_a_scale() -> void:
	if not _has("sprite_scale_factor"):
		return
	for lv in LEVELS:
		var i: int = 0
		for p in _beat(lv).get("panels", []):
			i += 1
			for s in (p as Dictionary).get("sprites", []):
				var sp: Dictionary = s
				var want: float = 0.5 if (lv == 30 and i == 7 and String(sp.get("key", "")) == "FRAGMENT") else 1.0
				assert_eq(_call("sprite_scale_factor", [sp]), want, "beat %d page %d %s" % [lv, i, sp.get("key", "")])


# ---------------------------------------------------------------- Purifying Water

func test_IR98_water_name_constant_and_level_30_pages() -> void:
	var consts: Dictionary = (load("res://src/presentation/ui_kit.gd") as GDScript).get_script_constant_map()
	assert_eq(consts.get("WATER_NAME", ""), "Purifying Water")
	var panels: Array = _beat(30).get("panels", [])
	var found: bool = false
	for p in panels:
		if String((p as Dictionary).get("text", "")).contains("Purifying Water"):
			found = true
	assert_true(found, "a level 30 page names Purifying Water")


# ---------------------------------------------------------------- facing rule (handoffs/crew-task-board-art-keys.md section 23)

const CENTRE: float = 540.0
const LOOKS_RIGHT: Dictionary = {
	"HERO_kancil": ["idle", "ready", "booster", "cheer", "surprised", "try_again", "concern", "solemn"],
	"HERO_binturong": ["idle", "ready", "try_again"],
	"HERO_red_panda": ["ready"],
	"HERO_peafowl": ["idle", "ready", "worried", "surprised", "try_again", "concern", "solemn"],
	"MENTOR_MONKEY": ["idle", "approving", "lecturing", "pointing"],
}
const LOOKS_LEFT: Dictionary = {
	"HERO_binturong": ["booster"],
	"MENTOR_MONKEY": ["surprised"],
}


## "right", "left" or "front" for a sprite key, from the art table.
func _looks(key: String) -> String:
	if key.begins_with("GUARDIAN_rat_"):
		return "right"
	for table in [[LOOKS_RIGHT, "right"], [LOOKS_LEFT, "left"]]:
		var d: Dictionary = table[0]
		for prefix in d:
			if key.begins_with(String(prefix) + "_") and (d[prefix] as Array).has(key.substr(String(prefix).length() + 1)):
				return String(table[1])
	return "front"


func test_IR98_facing_rule_mirror_flag_is_set_exactly_when_the_sprite_faces_away_from_the_centre() -> void:
	pending("IR-98 mirror table superseded by IR-260 / IR-327 / IR-347 (facing and tail tables in HeroFacing, runtime story_mirrors); replaced by tests/presentation/test_hero_facing_ir260_261.gd. Test was hidden by a parse error before 30 Dec.")
	return
	for lv in LEVELS:
		if lv == 1:
			continue
		var i: int = 0
		for p in _beat(lv).get("panels", []):
			i += 1
			for s in (p as Dictionary).get("sprites", []):
				var sp: Dictionary = s
				var key: String = String(sp.get("key", ""))
				var x: float = float(sp.get("x", CENTRE))
				var look: String = _looks(key)
				var want: bool = (x > CENTRE and look == "right") or (x < CENTRE and look == "left")
				assert_eq(bool(sp.get("mirror", false)), want, "beat %d page %d %s at x=%d (looks %s)" % [lv, i, key, int(x), look])


func _has(method: String) -> bool:
	var sc: GDScript = load(SC) as GDScript
	if sc == null or not sc.has_method(method):
		fail_test("StoryScene.%s is missing" % method)
		return false
	return true
