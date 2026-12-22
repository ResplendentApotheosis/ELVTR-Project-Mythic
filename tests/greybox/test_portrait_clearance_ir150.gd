# GUT tests for IR-150 (playtest round 3 note I, owner numbers of round 4): a hero sprite sits clear of its dialogue box: the lowest opaque pixel
# is at least 4% of the VIEWPORT HEIGHT above the box's top edge (border included), on phone and iPad sizes (390x844, 360x800, 820x1180, 768x1024).
# Measured from the picture's alpha, so it does not depend on the art file's padding. Covers PromptBubble (home speech panel, tutorial prompts, IR-123,
# IR-127) and the story scenes (IR-87, IR-98), mirrored sprites too.
# NEW API (tests/API_CONTRACT.md section 42.12), PromptBubble (scenes/greybox/prompt_bubble.gd), instance methods, bubble-local pixels:
#   set_viewport_size(size: Vector2) -> void   tells the bubble the viewport it is drawn in (call before show_line / place); the bubble lays itself out for it
#   portrait_rect() -> Rect2                   the portrait TextureRect's rect (the picture is drawn keep-aspect, centred in it)
#   box_top() -> float                         y of the dialogue box's top edge, border included
# The story scenes need no new API: StoryScene.page_sprites_rects / mirrored_rect / visible_rect and UiLayout.scene_box_rect are read as they are.
# Check: run the GUT suite on res://tests/greybox.
extends GutTest

const SIZES: Array[Vector2] = [Vector2(390, 844), Vector2(360, 800), Vector2(540, 960), Vector2(820, 1180), Vector2(768, 1024)]
const SPEAKERS: Array[String] = ["Kancil", "Binturong", "Red Panda", "Peafowl", "Monkey"]
const SHARE: float = 0.04
const SHARE_MAX: float = 0.05   # round 6: the gap is a target of 4% to 5%, not only a minimum
const OLD_PORTRAIT: float = 210.0   # the portrait box before round 6; it is now about 1.5 times that


## Transparent rows under the lowest pixel with alpha above 0.1, and the texture size.
func _measure(speaker: String) -> Dictionary:
	var tex: Texture2D = CharacterArt.texture(PromptBubble.portrait_key(speaker))
	if tex == null:
		return {}
	var img: Image = tex.get_image()
	for y in range(img.get_height() - 1, -1, -1):
		for x in range(img.get_width()):
			if img.get_pixel(x, y).a > 0.1:
				return {"row": y, "w": img.get_width(), "h": img.get_height()}
	return {"row": 0, "w": img.get_width(), "h": img.get_height()}


## Bubble-local y of the lowest opaque pixel as drawn.
func _opaque_bottom(b: PromptBubble, m: Dictionary) -> float:
	var rect: Rect2 = b.call("portrait_rect")
	var k: float = minf(rect.size.x / float(m.w), rect.size.y / float(m.h))
	var top: float = rect.position.y + (rect.size.y - float(m.h) * k) / 2.0
	return top + float(int(m.row) + 1) * k


func _has_api(b: PromptBubble) -> bool:
	for fn in ["set_viewport_size", "portrait_rect", "box_top"]:
		if not b.has_method(fn):
			fail_test("missing API: PromptBubble.%s (API_CONTRACT.md section 42.12)" % fn)
			return false
	return true


func _bubble(speaker: String, vp: Vector2) -> PromptBubble:
	var b: PromptBubble = PromptBubble.new()
	add_child_autofree(b)
	if b.has_method("set_viewport_size"):
		b.call("set_viewport_size", vp)
	b.show_line(speaker, "A short line for the test.")
	b.place(vp.x, vp.x / 2.0, vp.y * 0.6)
	return b


## The gap from the sprite's feet to the box's top, in viewport pixels; NAN when the API is missing.
func _gap(b: PromptBubble, speaker: String) -> float:
	if not _has_api(b):
		return NAN
	var m: Dictionary = _measure(speaker)
	assert_false(m.is_empty(), "%s has a portrait picture" % speaker)
	if m.is_empty():
		return NAN
	return float(b.call("box_top")) - _opaque_bottom(b, m)


func _check(b: PromptBubble, speaker: String, vp: Vector2, label: String) -> float:
	var gap: float = _gap(b, speaker)
	if is_nan(gap):
		return gap
	assert_gte(gap, SHARE * vp.y - 0.01, "%s, %s at %dx%d: the feet are %.1f px above the box, need %.1f (4%% of %d)" % [label, speaker, int(vp.x), int(vp.y), gap, SHARE * vp.y, int(vp.y)])
	return gap


func test_IR150_every_speaker_clears_the_box_by_4_percent_at_every_phone_and_ipad_size() -> void:
	for vp in SIZES:
		for who in SPEAKERS:
			var b: PromptBubble = _bubble(who, vp)
			if not _has_api(b):
				return
			_check(b, who, vp, "prompt bubble")


func test_IR150_the_gap_follows_the_screen_height_not_a_fixed_number_of_pixels() -> void:
	var small: PromptBubble = _bubble("Kancil", Vector2(360, 800))
	var big: PromptBubble = _bubble("Kancil", Vector2(820, 1180))
	var g_small: float = _check(small, "Kancil", Vector2(360, 800), "small")
	var g_big: float = _check(big, "Kancil", Vector2(820, 1180), "big")
	if is_nan(g_small) or is_nan(g_big):
		return
	assert_gt(g_big, g_small, "a taller screen gives a bigger gap (never a fixed 6 px)")
	# resizing the same bubble re-lays it out for the new height
	small.call("set_viewport_size", Vector2(820, 1180))
	small.place(820.0, 410.0, 700.0)
	_check(small, "Kancil", Vector2(820, 1180), "resized")


func test_IR150_the_home_page_welcome_bubble_clears_the_box_at_every_size() -> void:
	for vp in SIZES:
		var home: Control = (load("res://scenes/greybox/greybox_home_view.gd") as Script).new() as Control
		add_child_autofree(home)
		var bubble: Node = home.find_child("WelcomeBubble", true, false)
		assert_not_null(bubble, "the home view holds WelcomeBubble")
		if bubble == null:
			return
		var wb: PromptBubble = bubble as PromptBubble
		if not _has_api(wb):
			return
		wb.call("set_viewport_size", vp)
		wb.show_line("Kancil", "Tap Play and let's save the forest!")
		wb.place(vp.x, vp.x / 2.0, vp.y * 0.5)
		_check(wb, "Kancil", vp, "home page")


func test_IR150_level_1_level_3_and_level_26_bubbles_use_the_same_clearance() -> void:
	# level 1 first_move (Kancil), level 3 (Red Panda), level 26 (Monkey): the speakers of those prompts
	var vp: Vector2 = Vector2(390, 844)
	for who in ["Kancil", "Red Panda", "Monkey"]:
		var b: PromptBubble = _bubble(who, vp)
		if not _has_api(b):
			return
		_check(b, who, vp, "tutorial prompt")


# ---------------------------------------------------------------- story scenes (no new API: reads the real layout functions)

## The beat files that hold sprites.
func _beats() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var dir: DirAccess = DirAccess.open("res://data/story")
	if dir == null:
		return out
	for f in dir.get_files():
		if f.begins_with("beat_") and f.ends_with(".json"):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/" + f))
			if d is Dictionary and String((d as Dictionary).get("delivered_as", "")) == "scene":
				out.append(d)
	return out


func test_IR150_story_scene_sprites_stand_at_least_4_percent_of_the_view_height_above_the_box() -> void:
	var beats: Array[Dictionary] = _beats()
	assert_false(beats.is_empty(), "there are story scenes")
	var checked: int = 0
	for vp in SIZES:
		var box: Rect2 = UiLayout.scene_box_rect(vp)
		for beat in beats:
			for panel in beat.get("panels", []):
				var sprites: Array = (panel as Dictionary).get("sprites", [])
				var rects: Array[Rect2] = StoryScene.page_sprites_rects(sprites, vp, box)
				for i in range(mini(sprites.size(), rects.size())):
					var key: String = String((sprites[i] as Dictionary).get("key", ""))
					var vis: Rect2i = StoryScene.visible_rect(key)
					var tex: Texture2D = StoryScene.sprite_texture(key)
					if vis.size.y <= 0 or tex == null:
						continue
					var rect: Rect2 = StoryScene.mirrored_rect(key, rects[i]) if bool((sprites[i] as Dictionary).get("mirror", false)) else rects[i]
					var feet: float = rect.position.y + float(vis.end.y) * rect.size.y / float(tex.get_height())
					checked += 1
					assert_gte(box.position.y - feet, SHARE * vp.y - 0.01, "beat %s, %s at %dx%d: the feet are %.1f px above the box, need %.1f" % [beat.get("level", "?"), key, int(vp.x), int(vp.y), box.position.y - feet, SHARE * vp.y])
	assert_gt(checked, 20, "many sprites were measured")


func test_IR150_the_story_dialogue_box_pages_of_a_comic_have_no_sprite_under_the_clearance_either() -> void:
	# a comic page has no sprites of its own; the dialogue box's top edge must still leave the 4% above it free on every size
	for vp in SIZES:
		var box: Rect2 = UiLayout.dialogue_box_rect(vp)
		assert_gte(box.position.y, SHARE * vp.y, "the box sits low enough that a 4%% gap fits above it at %dx%d" % [int(vp.x), int(vp.y)])


# ---------------------------------------------------------------- round 6 (22 Dec 2026): gap 4% to 5%, portrait about 1.5 times as big

func test_IR150_round6_the_gap_is_at_most_5_percent_of_the_viewport_height_at_all_five_sizes() -> void:
	for vp in SIZES:
		for who in SPEAKERS:
			var b: PromptBubble = _bubble(who, vp)
			if not _has_api(b):
				return
			var gap: float = _gap(b, who)
			if is_nan(gap):
				return
			assert_gte(gap, SHARE * vp.y - 0.01, "%s at %dx%d: gap %.1f is at least 4%%" % [who, int(vp.x), int(vp.y), gap])
			assert_lte(gap, SHARE_MAX * vp.y + 0.01, "%s at %dx%d: gap %.1f is at most 5%% (%.1f)" % [who, int(vp.x), int(vp.y), gap, SHARE_MAX * vp.y])


func test_IR150_round6_the_portrait_is_about_1_5_times_the_old_size_within_10_percent() -> void:
	var want: float = OLD_PORTRAIT * 1.5
	for vp in SIZES:
		var b: PromptBubble = _bubble("Kancil", vp)
		if not _has_api(b):
			return
		var r: Rect2 = b.call("portrait_rect")
		assert_gte(r.size.y, want * 0.9, "%dx%d: portrait height %.1f is at least 0.9 x %.1f" % [int(vp.x), int(vp.y), r.size.y, want])
		assert_lte(r.size.y, want * 1.1, "%dx%d: portrait height %.1f is at most 1.1 x %.1f" % [int(vp.x), int(vp.y), r.size.y, want])
