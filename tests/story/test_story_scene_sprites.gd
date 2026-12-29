# CHANGED 29 Dec 2026 (IR-328, OWNER DECISION): the per-page fit of StoryScene.sprite_scale (single hero min of height and width, Monkey full height, shared pair scale, max height/width limits) is WITHDRAWN and its tests are removed; the fixed scales are tested in test_story_scale_ir328.gd.
# GUT tests for story sprite placement (owner decisions 20 Dec 2026, second round, section A), the skip button
# (B) and the comic nudge (C). Replaces the old fixed scale 1.3 / x 300-780 rule. Pure logic.
# Check: run the GUT suite; this file is tests/story/test_story_scene_sprites.gd.
extends GutTest

const SC := "res://src/story/story_scene.gd"
const PHONE := Vector2(1080, 1920)
const TALL := Vector2(1080, 2340)
const IPAD := Vector2(1440, 1920)
const VIEWS: Array[Vector2] = [PHONE, TALL, IPAD]
const EPS: float = 0.5


func _call(method: String, args: Array) -> Variant:
	var sc: GDScript = load(SC) as GDScript
	if sc == null or not sc.has_method(method):
		fail_test("StoryScene.%s is missing" % method)
		return null
	return sc.callv(method, args)


func _is_ipad(view: Vector2) -> bool:
	return view.x / view.y > 2.0 / 3.0


func _pages() -> Array:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/beat_025.json"))
	return (v as Dictionary).get("panels", []) if v is Dictionary else []


func _keys(page: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for s in page.get("sprites", []):
		out.append(String(s.get("key", "")))
	return out


func _box(view: Vector2) -> Rect2:
	return UiLayout.scene_box_rect(view)


## The visible part of a drawn sprite, in screen pixels (canvas rect + the picture's own used rect).
func _visible_on_screen(key: String, canvas_rect: Rect2) -> Rect2:
	var vis: Rect2i = _call("visible_rect", [key])
	var tex: Texture2D = CharacterArt.texture(key)
	var k: float = canvas_rect.size.x / float(tex.get_width())
	return Rect2(canvas_rect.position + Vector2(vis.position) * k, Vector2(vis.size) * k)


func _is_monkey(key: String) -> bool:
	return key.begins_with("MENTOR_MONKEY_")


# ---- centres and limits

func test_pair_centres_iPad_19_and_81_percent() -> void:
	var c: Array = _call("pair_centres", [IPAD])
	assert_eq(c.size(), 2)
	assert_almost_eq(float(c[0]), 1440.0 * 0.19, 0.01)
	assert_almost_eq(float(c[1]), 1440.0 * 0.81, 0.01)


func test_pair_centres_phone_24_and_76_percent() -> void:
	for view in [PHONE, TALL]:
		var c: Array = _call("pair_centres", [view])
		assert_almost_eq(float(c[0]), 1080.0 * 0.24, 0.01)
		assert_almost_eq(float(c[1]), 1080.0 * 0.76, 0.01)


func test_single_centre_is_the_middle() -> void:
	for view in VIEWS:
		assert_almost_eq(float(_call("single_centre", [view])), view.x / 2.0, 0.01)


func test_max_sprite_height_34_percent_ipad_30_phone() -> void:
	assert_almost_eq(float(_call("max_sprite_height", [IPAD])), 1920.0 * 0.34, 0.01)
	assert_almost_eq(float(_call("max_sprite_height", [PHONE])), 1920.0 * 0.30, 0.01)
	assert_almost_eq(float(_call("max_sprite_height", [TALL])), 2340.0 * 0.30, 0.01)


func test_max_sprite_width_is_36_percent_of_view_width() -> void:
	for view in VIEWS:
		assert_almost_eq(float(_call("max_sprite_width", [view])), view.x * 0.36, 0.01)


# ---- visible area

func test_visible_rect_is_the_non_transparent_box_of_the_picture() -> void:
	for key in ["HERO_kancil_idle", "HERO_peafowl_worried", "MENTOR_MONKEY_pointing"]:
		var r: Rect2i = _call("visible_rect", [key])
		var img: Image = CharacterArt.texture(key).get_image()
		assert_eq(r, img.get_used_rect(), key)
		assert_true(r.size.x > 0 and r.size.y > 0)
		assert_true(r.size.x < 512 or r.size.y < 512, "%s is smaller than its canvas" % key)


# ---- scale

# ---- the pages of beat 25

# ---- B: skip button

func test_skip_rect_left_when_the_ribbon_is_on_the_right() -> void:
	var box: Rect2 = Rect2(70, 1400, 940, 500)
	var size: Vector2 = Vector2(180, 80)
	var r: Rect2 = _skip(box, size, true)
	assert_eq(r.size, size)
	assert_almost_eq(r.end.y, box.position.y - 20.0, 0.01, "bottom edge 20 px above the box")
	assert_almost_eq(r.position.x, box.position.x + 30.0, 0.01, "30 px in from the box's left corner")


func test_skip_rect_right_when_the_ribbon_is_on_the_left() -> void:
	var box: Rect2 = Rect2(250, 1460, 940, 400)
	var size: Vector2 = Vector2(200, 90)
	var r: Rect2 = _skip(box, size, false)
	assert_eq(r.size, size)
	assert_almost_eq(r.end.y, box.position.y - 20.0, 0.01)
	assert_almost_eq(r.end.x, box.end.x - 30.0, 0.01, "30 px in from the box's right corner")


func test_skip_rect_is_above_the_box_and_clear_of_the_ribbon() -> void:
	var box: Rect2 = UiLayout.scene_box_rect(PHONE)
	for right in [true, false]:
		var skip: Rect2 = _skip(box, Vector2(180, 80), right)
		var ribbon: Rect2 = StoryLine.ribbon_rect(box, right)
		assert_true(skip.end.y <= box.position.y)
		assert_false(skip.intersects(ribbon), "skip does not sit on the ribbon (ribbon right=%s)" % right)


func _skip(box: Rect2, size: Vector2, right: bool) -> Rect2:
	var sl: GDScript = load("res://src/story/story_line.gd") as GDScript
	if not sl.has_method("skip_rect"):
		fail_test("StoryLine.skip_rect is missing")
		return Rect2()
	return sl.skip_rect(box, size, right)


# ---- C: comic iPad nudge

func test_comic_rect_ipad_nudges_right_without_gaps() -> void:
	var image: Vector2 = Vector2(1080, 1920)
	var view: Vector2 = IPAD
	var r: Rect2 = _call("comic_rect", [image, view, 40.0])
	var plain: Rect2 = UiLayout.cover_rect(image, view)
	assert_true(r.position.x <= 0.001, "left edge at or left of 0")
	assert_true(r.end.x >= view.x - 0.001, "right edge covers the view")
	assert_true(r.position.y <= 0.001, "top")
	assert_true(r.end.y >= view.y - 0.001, "bottom")
	assert_true(r.get_center().x > plain.get_center().x, "centre moved right of the un-nudged picture")
	assert_almost_eq(r.size.x / r.size.y, image.x / image.y, 0.001, "shape kept")


func test_comic_rect_phone_ignores_the_nudge() -> void:
	var image: Vector2 = Vector2(1080, 1920)
	for view in [PHONE, TALL]:
		var r: Rect2 = _call("comic_rect", [image, view, 40.0])
		var plain: Rect2 = UiLayout.cover_rect(image, view)
		assert_almost_eq(r.position.x, plain.position.x, 0.01)
		assert_almost_eq(r.position.y, plain.position.y, 0.01)
		assert_almost_eq(r.size.x, plain.size.x, 0.01)
		assert_almost_eq(r.size.y, plain.size.y, 0.01)


func test_comic_rect_zero_nudge_on_ipad_still_covers() -> void:
	var r: Rect2 = _call("comic_rect", [Vector2(1080, 1920), IPAD, 0.0])
	assert_true(r.position.x <= 0.001 and r.end.x >= 1440.0 - 0.001)
	assert_true(r.position.y <= 0.001 and r.end.y >= 1920.0 - 0.001)
