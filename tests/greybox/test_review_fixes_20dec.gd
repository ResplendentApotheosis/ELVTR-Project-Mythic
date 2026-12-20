# GUT tests for the owner's screenshot-review decisions of 20 Dec 2026: level background colour, one-line top bar,
# booster names, scene box rect. Pure logic. Check: run the GUT suite; this file is tests/greybox/test_review_fixes_20dec.gd.
extends GutTest

const WIDTHS: Array[float] = [1080.0, 1440.0, 900.0]


func test_level_background_is_plain_beige() -> void:
	assert_eq(ObstacleTheme.LEVEL_BACKGROUND, Color8(236, 224, 200))


func test_painted_backgrounds_keys_stay() -> void:
	assert_true(CharacterArt.has_art("BG_21_30_decayed"))
	assert_eq(CharacterArt.background_key(25, false), "BG_21_30_decayed")


func _bar(w: float) -> Dictionary:
	var d: Dictionary = UiLayout.top_bar(w)
	for k in ["pause", "level", "moves", "coins"]:
		assert_true(d.has(k), "top_bar(%s) has %s" % [w, k])
		if not d.has(k):
			return {}
	return d


func test_top_bar_left_to_right_without_overlap() -> void:
	for w in WIDTHS:
		var d: Dictionary = _bar(w)
		if d.is_empty():
			return
		var order: Array = ["pause", "level", "moves", "coins"]
		for i in 3:
			var a: Rect2 = d[order[i]]
			var b: Rect2 = d[order[i + 1]]
			assert_lt(a.position.x, b.position.x, "%s before %s at %s" % [order[i], order[i + 1], w])
			assert_lte(a.end.x, b.position.x + 0.001, "%s does not overlap %s at %s" % [order[i], order[i + 1], w])


func test_top_bar_inside_margins() -> void:
	for w in WIDTHS:
		var d: Dictionary = _bar(w)
		if d.is_empty():
			return
		var left: float = (d["pause"] as Rect2).position.x
		var right: float = w - (d["coins"] as Rect2).end.x
		assert_gt(left, 0.0, "left margin at %s" % w)
		assert_gt(right, 0.0, "right margin at %s" % w)
		for k in d.keys():
			var r: Rect2 = d[k]
			assert_gte(r.position.x, left - 0.001)
			assert_lte(r.end.x, w - left + 0.001, "%s inside the right margin at %s" % [k, w])
			assert_almost_eq(r.position.y, 0.0, 0.001, "%s sits in the y = 0 band" % k)


func test_top_bar_sizes() -> void:
	for w in WIDTHS:
		var d: Dictionary = _bar(w)
		if d.is_empty():
			return
		var p: Rect2 = d["pause"]
		var l: Rect2 = d["level"]
		var m: Rect2 = d["moves"]
		var c: Rect2 = d["coins"]
		assert_almost_eq(p.size.x, p.size.y, 0.001, "pause is square at %s" % w)
		assert_almost_eq(l.size.x, m.size.x, 0.001, "level and moves same width at %s" % w)
		assert_gt(c.size.x, l.size.x, "coins wider than level at %s" % w)
		assert_gt(c.size.x, m.size.x, "coins wider than moves at %s" % w)
		assert_almost_eq(l.size.y, m.size.y, 0.001)
		assert_almost_eq(l.size.y, c.size.y, 0.001, "plates share one height at %s" % w)


func test_booster_labels_are_booster_names() -> void:
	assert_eq(UiKit.booster_label("hoof_tap"), "Hoof Tap")
	assert_eq(UiKit.booster_label("tail_slam"), "Tail Slam")
	assert_eq(UiKit.booster_label("peach_toss"), "Peach Toss")
	assert_eq(UiKit.booster_label("feather_fan"), "Feather Fan")


func test_booster_label_unknown_is_empty() -> void:
	assert_eq(UiKit.booster_label("monkey_staff"), "")
	assert_eq(UiKit.booster_label(""), "")
	assert_eq(UiKit.booster_label("Kancil"), "")


func test_scene_box_rect_phone() -> void:
	assert_eq(UiLayout.scene_box_rect(Vector2(1080, 1920)), Rect2(70, 1920.0 - 60.0 - 499.2, 940, 499.2))


func test_scene_box_rect_taller_than_9_16_keeps_60_gap() -> void:
	var r: Rect2 = UiLayout.scene_box_rect(Vector2(1080, 2400))
	assert_almost_eq(r.end.y, 2400.0 - 60.0, 0.001)
	assert_almost_eq(r.size.x, 940.0, 0.001)
	assert_almost_eq(r.size.y, 2400.0 * 0.26, 0.001)
	assert_almost_eq(r.position.x, 70.0, 0.001)


func test_scene_box_rect_ipad_wide_view_gap_is_40() -> void:
	assert_eq(UiLayout.scene_box_rect(Vector2(1440, 1920)), Rect2(250, 1920.0 - 40.0 - 499.2, 940, 499.2))


func test_dialogue_box_height_is_26_percent_of_view() -> void:
	var s: Vector2 = UiLayout.dialogue_box_rect(Vector2(1080, 1920)).size
	assert_almost_eq(s.x, 940.0, 0.001)
	assert_almost_eq(s.y, 499.2, 0.001)
