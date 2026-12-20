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

func test_sprite_scale_single_hero_is_min_of_height_and_width_rule() -> void:
	for view in VIEWS:
		var r: Rect2i = _call("visible_rect", ["HERO_kancil_idle"])
		var want: float = minf(float(_call("max_sprite_height", [view])) / r.size.y, float(_call("max_sprite_width", [view])) / r.size.x)
		assert_almost_eq(float(_call("sprite_scale", [["HERO_kancil_idle"] as Array[String], view])), want, 0.0001)


func test_sprite_scale_monkey_uses_height_only() -> void:
	for view in VIEWS:
		for key in ["MENTOR_MONKEY_idle", "MENTOR_MONKEY_pointing", "MENTOR_MONKEY_reveal"]:
			var r: Rect2i = _call("visible_rect", [key])
			var want: float = float(_call("max_sprite_height", [view])) / r.size.y
			assert_almost_eq(float(_call("sprite_scale", [[key] as Array[String], view])), want, 0.0001, key)


func test_sprite_scale_of_a_pair_is_not_more_than_either_single() -> void:
	for view in VIEWS:
		var a: float = float(_call("sprite_scale", [["HERO_kancil_idle"] as Array[String], view]))
		var b: float = float(_call("sprite_scale", [["HERO_binturong_idle"] as Array[String], view]))
		var both: float = float(_call("sprite_scale", [["HERO_kancil_idle", "HERO_binturong_idle"] as Array[String], view]))
		assert_true(both <= minf(a, b) + 0.0001, "shared scale <= smallest single scale")


# ---- the pages of beat 25

func test_beat_25_two_sprite_pages_keep_a_gap_and_share_a_scale() -> void:
	var seen: int = 0
	for view in VIEWS:
		var box: Rect2 = _box(view)
		var centres: Array = _call("pair_centres", [view])
		for page in _pages():
			var keys: Array[String] = _keys(page)
			if keys.size() != 2:
				continue
			seen += 1
			var rects: Array = _call("page_sprite_rects", [keys, view, box])
			assert_eq(rects.size(), 2)
			var tag: String = "%s on %s" % [keys, view]
			var va: Rect2 = _visible_on_screen(keys[0], rects[0])
			var vb: Rect2 = _visible_on_screen(keys[1], rects[1])
			assert_almost_eq(rects[0].size.x, rects[1].size.x, 0.01, "same scale: " + tag)
			assert_false(va.intersects(vb), "visible parts do not overlap: " + tag)
			assert_true(vb.position.x - va.end.x >= view.x * 0.10 - EPS, "gap >= 10%% of view width: %s (gap %f)" % [tag, vb.position.x - va.end.x])
			assert_almost_eq(va.get_center().x, float(centres[0]), EPS, "left sprite centred: " + tag)
			assert_almost_eq(vb.get_center().x, float(centres[1]), EPS, "right sprite centred: " + tag)
			_check_limits(keys, [va, vb], view, tag)
			# if the gap rule did not need to bite, the shared scale is the smallest single scale; else the gap is exactly 10%
			var s0: float = INF
			for k in keys:
				s0 = minf(s0, float(_call("sprite_scale", [[k] as Array[String], view])))
			var wa: float = float((_call("visible_rect", [keys[0]]) as Rect2i).size.x)
			var wb: float = float((_call("visible_rect", [keys[1]]) as Rect2i).size.x)
			var gap0: float = (float(centres[1]) - float(centres[0])) - (wa + wb) * s0 / 2.0
			var gap: float = vb.position.x - va.end.x
			if gap0 >= view.x * 0.10:
				assert_almost_eq(gap, gap0, EPS, "gap untouched when already wide enough: " + tag)
			else:
				assert_almost_eq(gap, view.x * 0.10, EPS, "gap exactly 10%% when reduced: " + tag)
	assert_eq(seen, 3 * 5, "five two-sprite pages x three screen shapes")


func test_beat_25_one_sprite_pages_are_centred_and_within_limits() -> void:
	var seen: int = 0
	for view in VIEWS:
		var box: Rect2 = _box(view)
		for page in _pages():
			var keys: Array[String] = _keys(page)
			if keys.size() != 1:
				continue
			seen += 1
			var rects: Array = _call("page_sprite_rects", [keys, view, box])
			assert_eq(rects.size(), 1)
			var v: Rect2 = _visible_on_screen(keys[0], rects[0])
			var tag: String = "%s on %s" % [keys, view]
			assert_almost_eq(v.get_center().x, view.x / 2.0, EPS, "centred: " + tag)
			_check_limits(keys, [v], view, tag)
	assert_eq(seen, 3 * 7, "seven one-sprite pages x three screen shapes")


func _check_limits(keys: Array[String], visibles: Array, view: Vector2, tag: String) -> void:
	var box: Rect2 = _box(view)
	var max_h: float = float(_call("max_sprite_height", [view]))
	var max_w: float = float(_call("max_sprite_width", [view]))
	for i in keys.size():
		var v: Rect2 = visibles[i]
		assert_true(v.size.y <= max_h + EPS, "height <= max: %s %s (%f > %f)" % [keys[i], tag, v.size.y, max_h])
		if not _is_monkey(keys[i]):
			assert_true(v.size.x <= max_w + EPS, "width <= max: %s %s (%f > %f)" % [keys[i], tag, v.size.x, max_w])
		assert_almost_eq(v.end.y, box.position.y - 0.05 * view.y, EPS, "feet 5%% of view height above the box: %s %s" % [keys[i], tag])


func test_monkey_is_equally_tall_on_all_five_pages() -> void:
	for view in VIEWS:
		var heights: Array[float] = []
		for page in _pages():
			var keys: Array[String] = _keys(page)
			if keys.size() == 1 and _is_monkey(keys[0]):
				var rects: Array = _call("page_sprite_rects", [keys, view, _box(view)])
				heights.append(_visible_on_screen(keys[0], rects[0]).size.y)
		assert_eq(heights.size(), 5, "five Monkey pages")
		for h in heights:
			assert_almost_eq(h, heights[0], 1.0, "Monkey height on %s" % view)
		assert_almost_eq(heights[0], float(_call("max_sprite_height", [view])), 1.0, "and it is the full max height")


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


func test_beat_001_panel_1_has_the_nudge() -> void:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/beat_001.json"))
	assert_eq(float((v as Dictionary)["panels"][0].get("wide_nudge_x", 0.0)), 40.0)
