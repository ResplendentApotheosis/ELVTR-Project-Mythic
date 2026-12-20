# GUT tests for StoryScene.page_sprites_rects (sprite dictionaries with an optional "scale") and for the visible
# height of the 256 x 256 board pictures (PANGOLIN_freed, FRAGMENT) on a scene page. Owner decisions 20 Dec 2026.
# Written BEFORE the code. Check: run the GUT suite; this file is tests/story/test_story_sprites_scale_20dec.gd.
extends GutTest

const SC := "res://src/story/story_scene.gd"
const PHONE := Vector2(1080, 1920)
const IPAD := Vector2(1440, 1920)
const VIEWS: Array[Vector2] = [PHONE, IPAD]


func _call(method: String, args: Array) -> Variant:
	var sc: GDScript = load(SC) as GDScript
	if sc == null or not sc.has_method(method):
		fail_test("StoryScene.%s is missing" % method)
		return null
	return sc.callv(method, args)


func _sprites(keys: Array, scales: Array = []) -> Array:
	var out: Array = []
	for i in keys.size():
		var d: Dictionary = {"key": keys[i], "x": 300 + 480 * i}
		if i < scales.size() and scales[i] != null:
			d["scale"] = scales[i]
		out.append(d)
	return out


func _keys(keys: Array) -> Array[String]:
	var out: Array[String] = []
	for k in keys:
		out.append(String(k))
	return out


## The visible part of a drawn sprite on screen, measured here from the picture itself (not through StoryScene).
func _visible(key: String, canvas: Rect2) -> Rect2:
	var tex: Texture2D = _call("sprite_texture", [key])
	if tex == null:
		fail_test("no picture for " + key)
		return Rect2()
	var used: Rect2i = tex.get_image().get_used_rect()
	var k: float = canvas.size.x / float(tex.get_width())
	return Rect2(canvas.position + Vector2(used.position) * k, Vector2(used.size) * k)


func _used_h(key: String) -> float:
	var tex: Texture2D = _call("sprite_texture", [key])
	return float(tex.get_image().get_used_rect().size.y) if tex != null else 0.0


func test_unscaled_sprites_are_placed_exactly_like_page_sprite_rects() -> void:
	for view in VIEWS:
		var box: Rect2 = UiLayout.scene_box_rect(view)
		for keys in [["HERO_kancil_idle", "HERO_red_panda_ready"], ["HERO_binturong_gourd"], ["MENTOR_MONKEY_idle", "VILLAIN_STONE_GOLEM"]]:
			var a: Array = _call("page_sprites_rects", [_sprites(keys), view, box])
			var b: Array = _call("page_sprite_rects", [_keys(keys), view, box])
			assert_eq(a.size(), keys.size())
			for i in mini(a.size(), b.size()):
				assert_almost_eq((a[i] as Rect2).position, (b[i] as Rect2).position, Vector2(0.01, 0.01), "%s %s" % [keys, view])
				assert_almost_eq((a[i] as Rect2).size, (b[i] as Rect2).size, Vector2(0.01, 0.01), "%s %s" % [keys, view])


func test_half_scale_sprite_is_half_as_tall_on_the_same_feet_line_and_centre() -> void:
	for view in VIEWS:
		var box: Rect2 = UiLayout.scene_box_rect(view)
		var keys: Array = ["MENTOR_MONKEY_approving", "FRAGMENT"]
		var rects: Array = _call("page_sprites_rects", [_sprites(keys, [null, 0.5]), view, box])
		assert_eq(rects.size(), 2)
		if rects.size() != 2:
			continue
		var base: float = _call("sprite_scale", [_keys(keys), view])
		var va: Rect2 = _visible("MENTOR_MONKEY_approving", rects[0])
		var vb: Rect2 = _visible("FRAGMENT", rects[1])
		var feet: float = box.position.y - 0.05 * view.y
		assert_almost_eq(va.end.y, feet, 0.5, "monkey feet on the line")
		assert_almost_eq(vb.end.y, feet, 0.5, "fragment feet on the same line")
		assert_almost_eq(va.size.y, _used_h("MENTOR_MONKEY_approving") * base, 0.5, "monkey at the shared scale")
		assert_almost_eq(vb.size.y, _used_h("FRAGMENT") * base * 0.5, 0.5, "fragment at exactly half the shared height")
		var centres: Array = _call("pair_centres", [view])
		assert_almost_eq(va.get_center().x, float(centres[0]), 0.5)
		assert_almost_eq(vb.get_center().x, float(centres[1]), 0.5)


func test_scale_one_in_the_dictionary_changes_nothing() -> void:
	var view: Vector2 = PHONE
	var box: Rect2 = UiLayout.scene_box_rect(view)
	var keys: Array = ["HERO_kancil_idle", "HERO_red_panda_ready"]
	var a: Array = _call("page_sprites_rects", [_sprites(keys, [1.0, 1.0]), view, box])
	var b: Array = _call("page_sprites_rects", [_sprites(keys), view, box])
	for i in mini(a.size(), b.size()):
		assert_almost_eq((a[i] as Rect2).size, (b[i] as Rect2).size, Vector2(0.01, 0.01))


func test_board_pictures_are_measured_on_their_visible_area() -> void:
	# a lone PANGOLIN_freed (256 x 256 picture) is as tall on screen as a hero would be: the max sprite height
	for view in VIEWS:
		var box: Rect2 = UiLayout.scene_box_rect(view)
		var rects: Array = _call("page_sprites_rects", [_sprites(["PANGOLIN_freed"]), view, box])
		assert_eq(rects.size(), 1)
		if rects.size() != 1:
			continue
		var v: Rect2 = _visible("PANGOLIN_freed", rects[0])
		var want: float = _call("max_sprite_height", [view])
		assert_almost_eq(v.size.y, want, 1.0, "visible height of PANGOLIN_freed on %s" % view)
		assert_almost_eq(v.get_center().x, view.x / 2.0, 1.0, "centred")
		assert_almost_eq(v.end.y, box.position.y - 0.05 * view.y, 1.0, "feet on the line")
