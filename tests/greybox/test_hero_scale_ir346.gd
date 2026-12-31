# CHANGED 31 Dec 2026 (IR-368, TRIAL): the numbers below are 1.05 and tutorial factor 1.0 (were 0.7225 and 0.80); story / tutorial is 1.0 (was 1.25).
# GUT tests for IR-346 (30 Dec 2026, OWNER DECISION, owner playtest item 3: Red Panda looked far bigger than Kancil in the tutorials at levels 3, 12, 34): ONE hero picture scale, read from the
# full 512 px canvas and never from the visible part, on every screen: drawn = HERO_PICTURE_SCALE x SCREEN_FACTOR[screen] x view_factor; story 1.0, tutorial 0.80, pop-up and landing 1.0 (OQ-386 (a)
# default A, AI PROVISIONAL); the Monkey is 1.4 times. ORIGINAL_HERO_SCALE and the opaque-height check are gone.
# NEW API (tests/API_CONTRACT_b.md section T): HeroScale (src/presentation/hero_scale.gd) with HERO_PICTURE_SCALE, SCREEN_FACTOR, MONKEY_RATIO; StoryScene.HERO_STORY_SCALE reads it; PromptBubble.hero_scale();
# the landing node "HeroPicture" and GreyboxPopups.win_hero are drawn at the factor. The drawn scale is MEASURED here on the picture node (size x scale / texture width), not read from a method.
# Check: run this file with -gselect=test_hero_scale_ir346.
extends "res://tests/helpers/tutorial_view_base.gd"

const HS: String = "res://src/presentation/hero_scale.gd"
const VIEWS: Array[Vector2] = [Vector2(1080, 1080.0 * 915.0 / 412.0), Vector2(1920.0 * 538.0 / 802.0, 1920)]
const VIEW_NAMES: Array[String] = ["412x915", "538x802"]
const SPEAKERS: Array[String] = ["Kancil", "Binturong", "Red Panda", "Peafowl", "Monkey"]
const REL: float = 0.001
const ALLOWED_HERO_SCALE_NAMES: Array[String] = ["HERO_PICTURE_SCALE", "HERO_STORY_SCALE"]


func _consts() -> Dictionary:
	if not FileAccess.file_exists(HS):
		return {}
	return (load(HS) as GDScript).get_script_constant_map()


func _need() -> bool:
	if _consts().has("HERO_PICTURE_SCALE"):
		return true
	fail_test("missing API: HeroScale.HERO_PICTURE_SCALE in %s (API_CONTRACT_b.md section T)" % HS)
	return false


## The story's one view shrink factor (min of the two view ratios against the 1080 x 1920 design view, 0.1 to 1.0).
func view_factor(view: Vector2) -> float:
	return clampf(minf(view.x / 1080.0, view.y / 1920.0), 0.1, 1.0)


## The drawn canvas scale of a picture node, MEASURED: its drawn width in view pixels over its texture's width (a keep-aspect box counts at its smaller side).
func picture_scale(tr: TextureRect, stretch_scale: bool) -> float:
	var k: float = tr.get_global_transform().get_scale().x
	var w: float = tr.size.x if stretch_scale else minf(tr.size.x, tr.size.y)
	return w * k / float(tr.texture.get_width())


func tutorial_bubble_scale(speaker: String, vp: Vector2) -> float:
	var b: PromptBubble = PromptBubble.new()
	add_child_autofree(b)
	b.show_line(speaker, "Match three!")
	b.place_tutorial(vp, Rect2(30.0, 300.0, vp.x - 60.0, vp.x - 60.0), vp.y - 40.0, "left")
	await get_tree().process_frame
	return picture_scale(b.get("_portrait") as TextureRect, true)


func test_IR346_1_one_constant_story_scale_is_that_constant_no_original_hero_scale() -> void:
	if not _need():
		return
	var c: Dictionary = _consts()
	assert_almost_eq(float(c.HERO_PICTURE_SCALE), 1.05, 0.0001, "IR-368 (TRIAL, 31 Dec 2026): HERO_PICTURE_SCALE is 1.05 (was 0.7225)")
	assert_eq((load("res://src/story/story_scene.gd") as GDScript).get_script_constant_map().get("HERO_STORY_SCALE", -1.0), c.HERO_PICTURE_SCALE, "StoryScene.HERO_STORY_SCALE == HERO_PICTURE_SCALE")
	assert_false((load("res://scenes/greybox/prompt_bubble.gd") as GDScript).get_script_constant_map().has("ORIGINAL_HERO_SCALE"), "PromptBubble.ORIGINAL_HERO_SCALE does not exist")
	assert_true(c.has("SCREEN_FACTOR"), "HeroScale.SCREEN_FACTOR exists")
	if c.has("SCREEN_FACTOR"):
		var f: Dictionary = c.SCREEN_FACTOR
		assert_almost_eq(float(f.get("story", -1.0)), 1.0, 0.0001, "story factor 1.0")
		assert_almost_eq(float(f.get("tutorial", -1.0)), 1.0, 0.0001, "IR-368: tutorial factor 1.0 (was 0.80)")
		assert_almost_eq(float(f.get("popup", -1.0)), 1.0, 0.0001, "pop-up factor 1.0 (OQ-386 a, PROVISIONAL)")
		assert_almost_eq(float(f.get("landing", -1.0)), 0.6, 0.0001, "IR-368 / IR-376 (31 Dec 2026, PROVISIONAL, OQ-394 c): landing factor 0.6 (landing hero 1.05 x 0.6 = 0.63)")
	assert_almost_eq(float(c.get("MONKEY_RATIO", 0.0)), 1.4, 0.0001, "the Monkey is 1.4 times")


func test_IR346_1b_exactly_one_hero_scale_constant_exists_in_the_game_code() -> void:
	var bad: Array[String] = []
	var rx: RegEx = RegEx.new()
	rx.compile("(?m)^\\s*const\\s+([A-Z0-9_]*HERO[A-Z0-9_]*SCALE[A-Z0-9_]*)\\s*[:=]")
	for folder in ["res://src", "res://scenes"]:
		for path in _gd_files(folder):
			var text: String = FileAccess.get_file_as_string(path)
			for m in rx.search_all(text):
				var name: String = m.get_string(1)
				if not ALLOWED_HERO_SCALE_NAMES.has(name):
					bad.append("%s: %s" % [path.get_file(), name])
	assert_eq(bad, [] as Array[String], "no second hero scale constant (HERO_SCALE_FACTOR and ORIGINAL_HERO_SCALE are replaced by SCREEN_FACTOR)")


func _gd_files(folder: String) -> Array[String]:
	var out: Array[String] = []
	var d: DirAccess = DirAccess.open(folder)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(folder + "/" + f)
	for sub in d.get_directories():
		out.append_array(_gd_files(folder + "/" + sub))
	return out


func test_IR346_3_each_tutorial_hero_is_drawn_at_080_times_the_picture_scale_the_monkey_1_4_times_at_both_views() -> void:
	if not _need():
		return
	var h: float = float(_consts().HERO_PICTURE_SCALE)
	for i in range(VIEWS.size()):
		for sp in SPEAKERS:
			var got: float = await tutorial_bubble_scale(sp, VIEWS[i])
			var want: float = 1.0 * h * view_factor(VIEWS[i]) * (1.4 if sp == "Monkey" else 1.0)
			assert_almost_eq(got, want, want * REL, "%s at %s: drawn canvas scale %.4f is %.4f (1.0 x HERO_PICTURE_SCALE%s, IR-368)" % [sp, VIEW_NAMES[i], got, want, " x 1.4" if sp == "Monkey" else ""])


func test_IR346_2_red_panda_and_kancil_have_the_same_drawn_scale_at_levels_3_12_34() -> void:
	if not _need():
		return
	var h: float = float(_consts().HERO_PICTURE_SCALE)
	var kancil: float = -1.0
	for i in range(VIEWS.size()):
		for level in [3, 12, 34]:
			var scene: Control = await open_live(level, VIEWS[i])
			await frames(scene, 20)
			var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
			if not bubble.visible:
				fail_test("level %d at %s: no banner shows" % [level, VIEW_NAMES[i]])
				continue
			var got: float = picture_scale(bubble.get("_portrait") as TextureRect, true)
			var want: float = 1.0 * h * view_factor(VIEWS[i]) * (1.4 if bubble.speaker() == "Monkey" else 1.0)
			assert_almost_eq(got, want, want * REL, "level %d (%s) at %s: drawn scale %.4f equals %.4f" % [level, bubble.speaker(), VIEW_NAMES[i], got, want])
			if bubble.speaker() == "Kancil":
				kancil = got
		var k: float = await tutorial_bubble_scale("Kancil", VIEWS[i])
		var rp: float = await tutorial_bubble_scale("Red Panda", VIEWS[i])
		assert_almost_eq(rp, k, k * REL, "%s: Red Panda %.4f and Kancil %.4f are equal" % [VIEW_NAMES[i], rp, k])


func test_IR346_5_the_same_pose_in_the_story_is_1_0_times_the_tutorial_scale() -> void:
	if not _need():
		return
	for i in range(VIEWS.size()):
		var box: Rect2 = UiLayout.scene_box_rect(VIEWS[i])
		for key in [["HERO_kancil_idle", "Kancil"], ["MENTOR_MONKEY_idle", "Monkey"]]:
			var story: float = StoryScene.page_sprites_rects([{"key": key[0], "x": 540}], VIEWS[i], box)[0].size.x / 512.0
			var tut: float = await tutorial_bubble_scale(String(key[1]), VIEWS[i])
			assert_almost_eq(story / tut, 1.0, 1.0 * REL, "%s at %s: story %.4f / tutorial %.4f is 1.0 (IR-368)" % [key[1], VIEW_NAMES[i], story, tut])


func test_IR346_4a_the_landing_page_hero_is_drawn_at_the_picture_scale_times_its_factor() -> void:
	if not _need():
		return
	var h: float = float(_consts().HERO_PICTURE_SCALE)
	var f: float = float((_consts().get("SCREEN_FACTOR", {}) as Dictionary).get("landing", 0.6))
	for i in range(VIEWS.size()):
		var scene: Control = await _open_home(VIEWS[i])
		var hero: TextureRect = (scene.get("home_view") as Node).find_child("LandingHero_kancil", true, false) as TextureRect   # CHANGED 31 Dec 2026 (IR-376): the four-hero row; Kancil is drawn at the same one scale
		assert_not_null(hero, "the landing hero picture exists at %s" % VIEW_NAMES[i])
		if hero == null:
			continue
		var got: float = picture_scale(hero, false)
		var want: float = h * f * view_factor(VIEWS[i])
		assert_almost_eq(got, want, want * REL, "%s: landing hero drawn scale %.4f equals HERO_PICTURE_SCALE x landing factor x view factor = %.4f" % [VIEW_NAMES[i], got, want])


func test_IR346_4b_the_result_popup_hero_is_sized_from_the_same_constant() -> void:
	if not _need():
		return
	var h: float = float(_consts().HERO_PICTURE_SCALE)
	var f: float = float((_consts().get("SCREEN_FACTOR", {}) as Dictionary).get("popup", 1.0))
	for i in range(VIEWS.size()):
		var scene: Control = await _open_home(VIEWS[i])
		var popups: GreyboxPopups = scene.get("popups") as GreyboxPopups
		var want: float = 512.0 * h * f * view_factor(VIEWS[i])
		assert_almost_eq(popups.win_hero.custom_minimum_size.y, want, want * REL, "%s: the pop-up hero's box is 512 x HERO_PICTURE_SCALE x popup factor x view factor = %.1f px" % [VIEW_NAMES[i], want])
		assert_almost_eq(popups.win_hero.custom_minimum_size.x, want, want * REL, "%s: and square" % VIEW_NAMES[i])


func test_IR346_4c_no_screen_computes_a_hero_scale_from_an_opaque_rectangle() -> void:
	var src: String = FileAccess.get_file_as_string("res://scenes/greybox/prompt_bubble.gd")
	assert_false(src.contains("hero_scale() * board.size.y"), "the tutorial hero is not scaled by the board height over the opaque height")
	assert_false(src.contains("ORIGINAL_HERO_SCALE"), "no ORIGINAL_HERO_SCALE anywhere in the bubble")
	assert_false(src.contains("board.size.y / oh"), "no scale from the opaque height")


func _open_home(vp: Vector2) -> Control:
	var scene: Control = (load("res://scenes/greybox/greybox.tscn") as PackedScene).instantiate() as Control
	var boot: String = "user://zf_ir346_%d.json" % Time.get_ticks_usec()
	_scratch.append(boot)
	var data: Dictionary = {"seen_beats": range(1, 51), "next_level": 1, "coins": 500, "lives": 5}
	SaveService.new(boot, func() -> int: return 1700000000).debug_set(data)
	scene.set("save_path", boot)
	add_child_autofree(scene)
	var s: SaveService = SaveService.new(boot, Callable(scene, "_now"))
	scene.save = s
	scene.session = LevelSession.new(LevelLoader.level_path(1), s)
	scene.call("set_view_size", vp)
	scene.call("show_home")
	await get_tree().process_frame
	await get_tree().process_frame
	return scene


## IR-348 test 3 on the real level 38 scene (the Monkey): its mirror follows its side, and on the right its shown tail (native L) is on the right.
func test_IR348_3_level_38_tutorial_monkey_is_mirrored_when_it_stands_on_the_right() -> void:
	for i in range(VIEWS.size()):
		var scene: Control = await open_live(38, VIEWS[i])
		await frames(scene, 20)
		var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
		assert_true(bubble.visible and bubble.speaker() == "Monkey", "level 38 shows the Monkey at %s" % VIEW_NAMES[i])
		var side: String = bubble.hero_side()
		assert_eq(bubble.hero_mirrored(), side == "right", "%s: the Monkey on the %s is %s (tail L natively, so mirrored only on the right)" % [VIEW_NAMES[i], side, "mirrored" if side == "right" else "not mirrored"])
		var tr: TextureRect = bubble.get("_portrait") as TextureRect
		assert_eq(tr.flip_h, bubble.hero_mirrored(), "the picture is drawn flipped exactly when it is mirrored")
