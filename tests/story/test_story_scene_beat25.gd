# GUT tests for the data of beat 25 (full-screen story scene). Sprite placement is tested in test_story_scene_sprites.gd.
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


func test_beat_25_shape() -> void:
	var d: Dictionary = _beat()
	assert_eq(d.get("delivered_as", ""), "scene")
	assert_eq(_panels().size(), 14)  # 14 panels since the owner edit of 28 Dec 2026 (Rat no longer named in beat 25)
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


func test_beat_25_right_facing_sprites_on_the_right_are_mirrored_on_pages_2_5_6_7_and_14() -> void:
	# Facing rule (IR-98): page 2 Peafowl worried (right), page 5 Binturong idle (right), page 7 Peafowl idle (right), page 14 Monkey idle (right) at x=780.
	var ps: Array = _panels()
	var mirrored: Array = []
	for i in ps.size():
		for s in ps[i].get("sprites", []):
			if bool(s.get("mirror", false)):
				mirrored.append(i + 1)
	assert_eq(mirrored, [2, 5, 6, 7, 14])   # IR-303 row 4 (28 Dec 2026): panel 6 is now mirrored too


func test_beat_25_first_and_last_lines() -> void:
	var ps: Array = _panels()
	var first: Dictionary = StoryLine.panel_line(ps[0])
	assert_eq(first.get("speaker", ""), "Red Panda")
	assert_true(String(first.get("words", "")).begins_with("The Jade Temple... but it's so quiet."))
	var last: Dictionary = StoryLine.panel_line(ps[ps.size() - 1])
	assert_eq(last.get("speaker", ""), "Kancil")
	assert_true(String(last.get("words", "")).begins_with("Then we will gather them, one by one,"))
	assert_true(String(StoryLine.panel_line(ps[11]).get("words", "")).begins_with("But a soul can be gathered again,"), "page 12 is the old last page")
	assert_false(String(last.get("words", "")).begins_with("\""), "no quotes")


func test_story_player_background_key() -> void:
	var save := SaveService.new(_file, Callable(self, "_now"))
	var p25: StoryPlayer = StoryPlayer.new(25, save)
	assert_eq(p25.background_key(), "BG_21_30_decayed")
	var p1: StoryPlayer = StoryPlayer.new(1, save)
	assert_eq(p1.background_key(), "", "the level 1 comic has no background")


func _now() -> int:
	return 1700000000
