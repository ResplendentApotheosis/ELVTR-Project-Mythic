# CHANGED 31 Dec 2026 (IR-368, TRIAL): every number is read with the new values: scale 1.05, Monkey 1.47, tutorial factor 1.0 (tutorial hero 1.05, tutorial Monkey 1.47); story / tutorial = 1.0. Old header below is IR-357 history.
# GUT tests for IR-357 (30 Dec 2026, OWNER DECISION in chat): the shared hero scale is the LITERAL number 0.7225 (0.85 x 0.85) on every screen; the Monkey is 1.4 times that (1.0115); the tutorial factor stays 0.80
# (tutorial hero 0.578, tutorial Monkey 0.8092); story / tutorial = 1.25; feet on one line is IR-328 test 3 (test_story_scale_ir328.gd). The numbers are typed here on purpose: the older IR-346 tests read the constant.
# Drawn scale is MEASURED on the picture node (size x scale / texture width), as in test_hero_scale_ir346.gd.
# No new API: HeroScale.HERO_PICTURE_SCALE changes value; StoryScene.HERO_STORY_SCALE keeps reading it.
# Check: run this file with -gselect=test_hero_scale_ir357.
extends "res://tests/helpers/tutorial_view_base.gd"

const HS: String = "res://src/presentation/hero_scale.gd"
const SCALE: float = 1.05
const MONKEY: float = 1.47
const TUT: float = 1.05
const TUT_MONKEY: float = 1.47
const VIEWS: Array[Vector2] = [Vector2(1080, 1080.0 * 915.0 / 412.0), Vector2(1920.0 * 538.0 / 802.0, 1920)]
const VIEW_NAMES: Array[String] = ["412x915", "538x802"]


func view_factor(view: Vector2) -> float:
	return clampf(minf(view.x / 1080.0, view.y / 1920.0), 0.1, 1.0)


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


func test_IR357_1_the_constant_is_1_05_and_the_story_constant_equals_it() -> void:
	var c: Dictionary = (load(HS) as GDScript).get_script_constant_map()
	assert_almost_eq(float(c.get("HERO_PICTURE_SCALE", -1.0)), SCALE, 0.0001, "HERO_PICTURE_SCALE is 1.05 (IR-368)")
	var s: Dictionary = (load("res://src/story/story_scene.gd") as GDScript).get_script_constant_map()
	assert_almost_eq(float(s.get("HERO_STORY_SCALE", -1.0)), SCALE, 0.0001, "HERO_STORY_SCALE is 1.05 (it reads the one constant)")
	assert_almost_eq(float(c.get("MONKEY_RATIO", 0.0)), 1.4, 0.0001, "Monkey ratio stays 1.4")
	assert_almost_eq(float((c.get("SCREEN_FACTOR", {}) as Dictionary).get("tutorial", -1.0)), 1.0, 0.0001, "IR-368: tutorial factor is 1.0")


func test_IR357_2_story_hero_and_monkey_drawn_scales_at_the_design_view_and_other_views() -> void:
	for view in [Vector2(1080, 1920), VIEWS[0], VIEWS[1]]:
		var box: Rect2 = UiLayout.scene_box_rect(view)
		var f: float = view_factor(view)
		var kancil: float = StoryScene.page_sprites_rects([{"key": "HERO_kancil_idle", "x": 540}], view, box)[0].size.x / 512.0
		var monkey: float = StoryScene.page_sprites_rects([{"key": "MENTOR_MONKEY_idle", "x": 540}], view, box)[0].size.x / 512.0
		assert_almost_eq(kancil, SCALE * f, SCALE * f * 0.001, "%s: Kancil %.4f is 1.05 x view factor %.4f" % [view, kancil, f])
		assert_almost_eq(monkey, MONKEY * f, MONKEY * f * 0.001, "%s: Monkey %.4f is 1.47 x view factor" % [view, monkey])
		assert_almost_eq(monkey / kancil, 1.4, 0.0014, "%s: ratio 1.4" % view)


func test_IR357_3_tutorial_heroes_are_1_05_at_both_views_and_story_over_tutorial_is_1_25() -> void:
	for i in range(VIEWS.size()):
		var f: float = view_factor(VIEWS[i])
		for sp in ["Kancil", "Binturong", "Red Panda", "Peafowl"]:
			var got: float = await tutorial_bubble_scale(sp, VIEWS[i])
			assert_almost_eq(got, TUT * f, TUT * f * 0.001, "%s at %s: tutorial hero %.4f is 1.05 x view factor" % [sp, VIEW_NAMES[i], got])
		var box: Rect2 = UiLayout.scene_box_rect(VIEWS[i])
		var story: float = StoryScene.page_sprites_rects([{"key": "HERO_kancil_idle", "x": 540}], VIEWS[i], box)[0].size.x / 512.0
		var tut: float = await tutorial_bubble_scale("Kancil", VIEWS[i])
		assert_almost_eq(story / tut, 1.0, 1.0 * 0.001, "%s: story / tutorial is 1.0 (IR-368)" % VIEW_NAMES[i])


func test_IR357_3b_the_live_tutorial_levels_3_12_34_draw_the_hero_at_1_05() -> void:
	for i in range(VIEWS.size()):
		var f: float = view_factor(VIEWS[i])
		for level in [3, 12, 34]:
			var scene: Control = await open_live(level, VIEWS[i])
			await frames(scene, 20)
			var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
			if not bubble.visible:
				fail_test("level %d at %s: no banner shows" % [level, VIEW_NAMES[i]])
				continue
			var want: float = TUT * f * (1.4 if bubble.speaker() == "Monkey" else 1.0)
			var got: float = picture_scale(bubble.get("_portrait") as TextureRect, true)
			assert_almost_eq(got, want, want * 0.001, "level %d (%s) at %s: drawn %.4f is %.4f" % [level, bubble.speaker(), VIEW_NAMES[i], got, want])


func test_IR357_4_level_38_tutorial_monkey_is_1_47() -> void:
	for i in range(VIEWS.size()):
		var f: float = view_factor(VIEWS[i])
		var scene: Control = await open_live(38, VIEWS[i])
		await frames(scene, 20)
		var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
		assert_true(bubble.visible and bubble.speaker() == "Monkey", "level 38 shows the Monkey at %s" % VIEW_NAMES[i])
		var got: float = picture_scale(bubble.get("_portrait") as TextureRect, true)
		assert_almost_eq(got, TUT_MONKEY * f, TUT_MONKEY * f * 0.001, "%s: Monkey %.4f is 1.47 x view factor" % [VIEW_NAMES[i], got])


func test_IR357_6_popup_and_landing_hero_scale_is_the_constant_times_factor() -> void:
	var c: Dictionary = (load(HS) as GDScript).get_script_constant_map()
	var f: Dictionary = c.get("SCREEN_FACTOR", {})
	for i in range(VIEWS.size()):
		var want: float = 512.0 * SCALE * float(f.get("popup", 1.0)) * view_factor(VIEWS[i])
		assert_almost_eq(HeroScale.square_side("popup", VIEWS[i]), want, want * 0.001, "%s: pop-up hero box is 512 x 1.05 x factor x view factor" % VIEW_NAMES[i])
		assert_almost_eq(float(f.get("landing", 1.0)), 0.78, 0.0001, "IR-378: landing factor 0.78 (drawn 0.819)")
		var want_l: float = 512.0 * SCALE * float(f.get("landing", 1.0)) * view_factor(VIEWS[i])
		assert_almost_eq(HeroScale.square_side("landing", VIEWS[i]), want_l, want_l * 0.001, "%s: landing hero box" % VIEW_NAMES[i])
