# GUT tests for StoryScene (full-screen story scene, owner decision 20 Dec 2026) and the data of beat 25.
# Pure logic. Check: run the GUT suite; this file is tests/story/test_story_scene_beat25.gd.
extends GutTest

var _file: String = ""


func before_each() -> void:
	_file = "user://zf_scene25_%d.json" % Time.get_ticks_usec()


func after_each() -> void:
	for f in [_file, _file + ".tmp", _file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _beat() -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/beat_025.json"))
	assert_true(v is Dictionary, "beat_025 parses")
	return v if v is Dictionary else {}


func _panels() -> Array:
	return _beat().get("panels", [])


func test_constants() -> void:
	assert_eq(StoryScene.SPRITE_SCALE, 1.3)
	assert_eq(StoryScene.FEET_ABOVE_BOX, 95.0)
	assert_eq(StoryScene.CANVAS, 512.0)
	assert_eq(StoryScene.BASELINE, 494.0)


func test_sprite_rect_phone_left() -> void:
	var r: Rect2 = StoryScene.sprite_rect(300.0, Vector2(1080, 1920), Rect2(70, 1440, 940, 420))
	assert_almost_eq(r.size.x, 665.6, 0.01)
	assert_almost_eq(r.size.y, 665.6, 0.01)
	assert_almost_eq(r.position.x, 300.0 - 332.8, 0.01)
	assert_almost_eq(r.position.y, 1345.0 - 642.2, 0.01)


func test_sprite_rect_feet_sit_95_above_the_box() -> void:
	var box: Rect2 = Rect2(250, 1460, 940, 420)
	var r: Rect2 = StoryScene.sprite_rect(780.0, Vector2(1440, 1920), box)
	assert_almost_eq(r.position.y + 494.0 * 1.3, box.position.y - 95.0, 0.01)


func test_sprite_rect_x_is_relative_to_the_screen_centre() -> void:
	var a: Rect2 = StoryScene.sprite_rect(540.0, Vector2(1080, 1920), Rect2(70, 1440, 940, 420))
	assert_almost_eq(a.position.x + a.size.x / 2.0, 540.0, 0.01, "540 alone is the centre")
	var b: Rect2 = StoryScene.sprite_rect(780.0, Vector2(1440, 1920), Rect2(250, 1460, 940, 420))
	assert_almost_eq(b.position.x + b.size.x / 2.0, 720.0 + 240.0, 0.01, "wide view: centre + (x - 540)")


func test_beat_25_shape() -> void:
	var d: Dictionary = _beat()
	assert_eq(d.get("delivered_as", ""), "scene")
	assert_eq(_panels().size(), 12)
	assert_eq(String(d.get("background", "")), "BG_21_30_decayed")
	assert_true(CharacterArt.has_art(String(d.get("background", ""))), "background has art")


func test_beat_25_every_sprite_has_art_and_every_panel_a_speaker() -> void:
	var i: int = 0
	for p in _panels():
		i += 1
		assert_ne(String(p.get("speaker", "")).strip_edges(), "", "speaker on page %d" % i)
		for s in p.get("sprites", []):
			assert_true(CharacterArt.has_art(String(s.get("key", ""))), "art for %s on page %d" % [s.get("key", ""), i])
			assert_true(float(s.get("x", -1.0)) >= 0.0 and float(s.get("x", 5000.0)) <= 1080.0)


func test_beat_25_darken_only_on_pages_1_and_2() -> void:
	var ps: Array = _panels()
	for i in ps.size():
		var p: Dictionary = ps[i]
		if i < 2:
			assert_almost_eq(float(p.get("darken", 0.0)), 0.07, 0.0001, "page %d" % (i + 1))
		else:
			assert_false(p.has("darken"), "page %d has no darken" % (i + 1))


func test_beat_25_peafowl_mirrored_on_pages_2_and_7() -> void:
	var ps: Array = _panels()
	for i in ps.size():
		for s in ps[i].get("sprites", []):
			var peafowl: bool = String(s.get("key", "")).begins_with("HERO_peafowl")
			if peafowl:
				assert_true(bool(s.get("mirror", false)), "peafowl mirrored on page %d" % (i + 1))
			else:
				assert_false(bool(s.get("mirror", false)), "no mirror on page %d for %s" % [i + 1, s.get("key", "")])
	var mirrored: Array = []
	for i in ps.size():
		for s in ps[i].get("sprites", []):
			if bool(s.get("mirror", false)):
				mirrored.append(i + 1)
	assert_eq(mirrored, [2, 7])


func test_beat_25_first_and_last_lines() -> void:
	var ps: Array = _panels()
	var first: Dictionary = StoryLine.panel_line(ps[0])
	assert_eq(first.get("speaker", ""), "Red Panda")
	assert_true(String(first.get("words", "")).begins_with("The Jade Temple... but it's so quiet."))
	var last: Dictionary = StoryLine.panel_line(ps[ps.size() - 1])
	assert_eq(last.get("speaker", ""), "Proboscis Monkey")
	assert_true(String(last.get("words", "")).begins_with("But a soul can be gathered again,"))
	assert_false(String(last.get("words", "")).begins_with("\""), "no quotes")


func test_story_player_background_key() -> void:
	var save := SaveService.new(_file, Callable(self, "_now"))
	var p25: StoryPlayer = StoryPlayer.new(25, save)
	assert_eq(p25.background_key(), "BG_21_30_decayed")
	var p1: StoryPlayer = StoryPlayer.new(1, save)
	assert_eq(p1.background_key(), "", "the level 1 comic has no background")


func _now() -> int:
	return 1700000000
