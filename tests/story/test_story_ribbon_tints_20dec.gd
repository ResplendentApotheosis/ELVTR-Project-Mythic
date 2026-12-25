# GUT tests for the four new ribbon colours (Pangolin, Creep Wraith, Stone Golem, Rat), owner decisions 20 Dec 2026.
# The hero tints are final: their values are asserted as they were in the code on 20 Dec 2026.
# Check: run the GUT suite; this file is tests/story/test_story_ribbon_tints_20dec.gd.
extends GutTest

const NEW: Array[String] = ["Pangolin", "Creep Wraith", "Stone Golem", "Rat"]


func _deg(c: Color) -> float:
	return c.h * 360.0


func test_hero_tints_are_unchanged() -> void:
	assert_eq(StoryLine.ribbon_tint("Binturong"), Color("3A78C8"))
	assert_eq(StoryLine.ribbon_tint("Kancil"), Color("D8962A"))
	assert_eq(StoryLine.ribbon_tint("Red Panda"), Color("C8402E"))


func test_green_speakers_and_unknown_stay_white() -> void:
	for s in ["Peafowl", "Proboscis Monkey", "Monkey", "Somebody", ""]:
		assert_eq(StoryLine.ribbon_tint(s), Color.WHITE, s)


func test_new_speakers_have_a_tint_all_different() -> void:
	var all: Array[Color] = []
	for s in NEW + ["Binturong", "Kancil", "Red Panda"]:
		var c: Color = StoryLine.ribbon_tint(s)
		assert_ne(c, Color.WHITE, s + " is not white")
		assert_false(all.has(c), s + " differs from the others")
		all.append(c)


func test_pangolin_is_warm_amber() -> void:
	var h: float = _deg(StoryLine.ribbon_tint("Pangolin"))
	assert_between(h, 25.0, 50.0, "amber hue %f" % h)


func test_creep_wraith_is_dark_purple() -> void:
	var h: float = _deg(StoryLine.ribbon_tint("Creep Wraith"))
	assert_between(h, 260.0, 290.0, "purple hue %f" % h)


func test_stone_golem_is_grey_brown() -> void:
	var c: Color = StoryLine.ribbon_tint("Stone Golem")
	assert_lt(c.s, 0.35, "saturation")
	assert_lt(c.v, 0.6, "value")


func test_rat_is_warm_sand() -> void:
	var c: Color = StoryLine.ribbon_tint("Rat")
	assert_between(_deg(c), 25.0, 45.0, "sand hue")
	assert_gt(c.v, 0.7, "value")
