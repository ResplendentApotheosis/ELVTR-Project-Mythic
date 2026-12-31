# GUT tests for IR-368 (31 Dec 2026, OWNER DECISION, TRIAL): HERO_PICTURE_SCALE 1.05, tutorial factor 1.0, Monkey 1.4 times (1.47). Numbers are typed here on purpose.
# No new API (HeroScale, StoryScene.page_sprites_rects, PromptBubble.hero_scale). Test 5 (cut pictures) is only PRINTED in test_story_scale_ir328.gd (OQ-394 b).
# Check: run this file with -gselect=test_hero_scale_ir368.
extends "res://tests/helpers/tutorial_view_base.gd"

const HS: String = "res://src/presentation/hero_scale.gd"
const VIEWS: Array[Vector2] = [Vector2(1080, 1080.0 * 915.0 / 412.0), Vector2(1920.0 * 538.0 / 802.0, 1920)]


func view_factor(view: Vector2) -> float:
	return clampf(minf(view.x / 1080.0, view.y / 1920.0), 0.1, 1.0)


func picture_scale(tr: TextureRect) -> float:
	return tr.size.x * tr.get_global_transform().get_scale().x / float(tr.texture.get_width())


func test_IR368_1_the_constants_and_the_word_trial() -> void:
	var c: Dictionary = (load(HS) as GDScript).get_script_constant_map()
	assert_almost_eq(float(c.get("HERO_PICTURE_SCALE", -1.0)), 1.05, 0.0001, "HERO_PICTURE_SCALE is 1.05")
	var f: Dictionary = c.get("SCREEN_FACTOR", {})
	assert_almost_eq(float(f.get("tutorial", -1.0)), 1.0, 0.0001, "tutorial factor 1.0")
	assert_almost_eq(float(f.get("story", -1.0)), 1.0, 0.0001, "story factor 1.0")
	assert_almost_eq(float(f.get("popup", -1.0)), 1.0, 0.0001, "pop-up factor 1.0 (unchanged)")
	assert_almost_eq(float(c.get("MONKEY_RATIO", 0.0)), 1.4, 0.0001, "Monkey ratio 1.4")
	var src: PackedStringArray = FileAccess.get_file_as_string(HS).split("\n")
	var near: String = ""
	for i in range(src.size()):
		if src[i].contains("const HERO_PICTURE_SCALE"):
			near = src[i] + (src[i - 1] if i > 0 else "")
	assert_true(near.contains("TRIAL"), "the constant's line (or the comment line above it) carries the word TRIAL")
	assert_false(near.contains("0.7225") and not near.contains("1.05"), "the comment no longer states 0.7225 as the value")


func test_IR368_2_story_panel_kancil_and_monkey_scales() -> void:
	for view in [Vector2(1080, 1920), VIEWS[0], VIEWS[1]]:
		var box: Rect2 = UiLayout.scene_box_rect(view)
		var f: float = view_factor(view)
		var kancil: float = StoryScene.page_sprites_rects([{"key": "HERO_kancil_idle", "x": 540}], view, box)[0].size.x / 512.0
		var monkey: float = StoryScene.page_sprites_rects([{"key": "MENTOR_MONKEY_idle", "x": 540}], view, box)[0].size.x / 512.0
		assert_almost_eq(kancil, 1.05 * f, 1.05 * f * 0.001, "%s: Kancil 1.05 x view factor" % view)
		assert_almost_eq(monkey, 1.47 * f, 1.47 * f * 0.001, "%s: Monkey 1.47 x view factor" % view)
		assert_almost_eq(monkey / kancil, 1.4, 0.0014, "%s: ratio 1.4" % view)
		assert_lte(monkey / kancil, 1.5, "IR-328: not above 1.5")


func test_IR368_3_live_tutorial_levels_3_12_34_and_38_monkey() -> void:
	for i in range(VIEWS.size()):
		var f: float = view_factor(VIEWS[i])
		for level in [3, 12, 34, 38]:
			var scene: Control = await open_live(level, VIEWS[i])
			await frames(scene, 20)
			var bubble: PromptBubble = scene.get("prompt_bubble") as PromptBubble
			if not bubble.visible:
				fail_test("level %d: no banner" % level)
				continue
			var want: float = 1.05 * f * (1.4 if bubble.speaker() == "Monkey" else 1.0)
			assert_almost_eq(picture_scale(bubble.get("_portrait") as TextureRect), want, want * 0.001, "level %d (%s) at %s: tutorial hero equals story hero scale" % [level, bubble.speaker(), VIEWS[i]])
			assert_almost_eq(float(bubble.call("hero_scale")), 1.05 * (1.4 if bubble.speaker() == "Monkey" else 1.0), 0.0015, "level %d: hero_scale() is 1.05 (Monkey 1.47)" % level)


func test_IR368_4_popup_and_landing_heroes_are_the_constant_times_the_factor() -> void:
	for view in VIEWS:
		for screen in ["popup", "story", "tutorial"]:
			var want: float = 512.0 * 1.05 * view_factor(view)
			assert_almost_eq(HeroScale.square_side(screen, view), want, want * 0.001, "%s at %s: 512 x 1.05 x view factor (factor 1.0)" % [screen, view])
		# landing: 1.05 x 0.78 (IR-378, 31 Dec 2026; was read from the constant)
		assert_almost_eq(float((load(HS) as GDScript).get_script_constant_map().SCREEN_FACTOR.get("landing", 1.0)), 0.78, 0.0001, "IR-378: landing factor 0.78")
		var lf: float = float((load(HS) as GDScript).get_script_constant_map().SCREEN_FACTOR.get("landing", 1.0))
		var want_l: float = 512.0 * 1.05 * lf * view_factor(view)
		assert_almost_eq(HeroScale.square_side("landing", view), want_l, want_l * 0.001, "landing at %s: 512 x 1.05 x landing factor x view factor" % view)
