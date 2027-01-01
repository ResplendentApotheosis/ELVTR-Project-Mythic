# GUT tests for IR-306 (28 Dec 2026): the landing page (option B). Logic part: LandingModel (src/game/landing_model.gd), pure functions on a SaveService.
# Scene part: the real greybox scene's home_view with node names listed in tests/API_CONTRACT_b.md C1.
# Retires the home page contents of IR-107 (levels won, fragments, area tiles) and the debug reset button of IR-138.
# Check: run this file with -gselect=test_landing_ir306.
extends "res://tests/helpers/screen_base.gd"

const LM: String = "res://src/game/landing_model.gd"
const T0: int = 1700000000

class FakeClock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


var _clock: FakeClock = FakeClock.new()


func _save(values: Dictionary) -> SaveService:
	var s: SaveService = SaveService.new(scratch_path("land"), Callable(_clock, "read"))
	s.debug_set(values)
	return s


func test_IR306_1_the_heart_pill_reads_lives_and_the_timer_only_below_5_lives() -> void:
	# lives 4, next life in 13:03 = 783 s: the refill clock started 1200 - 783 = 417 s ago
	var s: SaveService = _save({"lives": 4, "refill_started_at": T0 - 417})
	assert_eq(static_call(LM, "pill_text", [s]), "4 / 5 13:03")
	var full: SaveService = _save({"lives": 5})
	assert_eq(static_call(LM, "pill_text", [full]), "5 / 5", "5 lives: no timer")
	var unlimited: SaveService = _save({"lives": 3, "unlimited_until": T0 + 600})
	var unl: Variant = static_call(LM, "pill_text", [unlimited])
	assert_false(str(unl).contains(":"), "no timer while unlimited lives run (got '%s')" % unl)
	_clock.now = T0 + 60
	assert_eq(static_call(LM, "pill_text", [s]), "4 / 5 12:03", "the timer counts down in real time")


func test_IR306_2_the_play_button_text_names_the_next_level() -> void:
	assert_eq(static_call(LM, "play_text", [_save({"next_level": 7})]), "Play Level 7")
	assert_eq(static_call(LM, "play_text", [_save({"next_level": 1})]), "Play Level 1")
	assert_true(truthy(static_call(LM, "play_enabled", [_save({"next_level": 7})])))
	var done: SaveService = _save({"next_level": 51})
	assert_eq(static_call(LM, "play_text", [done]), "All levels won", "OQ-374 (a) default A: after level 50")
	assert_false(truthy(static_call(LM, "play_enabled", [done])))


func test_IR306_2b_the_chapter_line_follows_the_next_level() -> void:
	assert_eq(static_call(LM, "chapter_text", [_save({"next_level": 25})]), "Chapter 1")
	assert_eq(static_call(LM, "chapter_text", [_save({"next_level": 26})]), "Chapter 2", "OQ-374 (a): levels 26 to 50 are chapter 2")


func test_IR306_3_the_bottom_row_is_exactly_four_buttons_in_order() -> void:
	var want: Array = ["Journal", "Guardians", "How to play", "Settings"]
	assert_eq(static_call(LM, "bottom_buttons", []), want)
	var scene: Control = await open_home({"next_level": 7})
	var row: Node = find(scene.get("home_view"), "BottomRow")
	if row == null:
		return
	var texts: Array = []
	for c in row.get_children():
		if c is Button:
			texts.append((c as Button).text)
	assert_eq(texts, want, "the buttons of the bottom row, in order")
	assert_eq(row.get_child_count(), 4, "no other node is in the row")


func test_IR306_scene_the_pill_and_the_play_button_show_the_model_text() -> void:
	var scene: Control = await open_home({"next_level": 7, "lives": 5, "coins": 420})
	var home: Node = scene.get("home_view")
	var play: Node = find(home, "PlayButton")
	if play != null:
		assert_eq((play as Button).text, "Play Level 7")
	var pill: Node = find(home, "LivesLabel")
	if pill != null:
		assert_eq((pill as Label).text, "5 / 5", "the pill holds the whole 'lives / 5' text")
	var coins: Node = find(home, "CoinsLabel")
	if coins != null:
		assert_true((coins as Label).text.contains("420"), "the coin count shows")
	var title: Node = find(home, "TitleLabel")
	if title != null:
		assert_eq((title as Label).text.replace("\n", " "), "Zodiac Forest", "the title on two lines (a line break between the words)")
		assert_true((title as Label).text.contains("\n"), "the title is on two lines")
	var chapter: Node = find(home, "ChapterLabel")
	if chapter != null:
		assert_eq((chapter as Label).text, "Chapter 1")


func test_IR306_scene_pressing_play_level_7_starts_the_same_path_as_ir107() -> void:
	var scene: Control = await open_home({"next_level": 7})
	var play: Node = find(scene.get("home_view"), "PlayButton")
	if play == null:
		return
	press(play)
	await frames(3)
	var session: LevelSession = scene.get("session") as LevelSession
	assert_eq(session.level_id(), 7)
	assert_true(session.state == LevelSession.PLAYING or bool(scene.get("_choosing")), "level 7 started (the board, or the booster choice from level 16)")


func test_IR306_4_the_page_has_no_retired_or_audio_controls() -> void:
	var scene: Control = await open_home({"next_level": 12})
	var home: Control = scene.get("home_view") as Control
	var rx: RegEx = RegEx.new()
	rx.compile("(?i)(/ ?50|levels won)")
	for t in all_texts(home):
		assert_null(rx.search(t), "no count of won levels on the landing page (found '%s')" % t)
	var bad_names: RegEx = RegEx.new()
	bad_names.compile("(?i)(area|music|sound|vibration|reset|levelslabel|fragmentslabel|guardianslabel)")
	for n in home.find_children("*", "", true, false):
		assert_null(bad_names.search(String(n.name)), "no node named like '%s' on the landing page" % n.name)
		assert_false(n is CheckButton or n is CheckBox or n is HSlider, "%s: no switch or slider on the landing page" % n.name)


func test_IR306_5_every_control_lies_inside_the_viewport_at_five_phone_sizes_primary_412x915_and_538x802() -> void:
	for size_name in PHONE_SIZES:
		var vp: Vector2 = PHONE_SIZES[size_name]
		var scene: Control = await open_home({"next_level": 7, "lives": 3, "refill_started_at": 1700000000 - 100}, vp)
		await frames(2)
		var home: Control = scene.get("home_view") as Control
		var view: Rect2 = Rect2(Vector2.ZERO, vp).grow(1.0)
		for n in home.find_children("*", "Control", true, false):
			var c: Control = n as Control
			if not c.is_visible_in_tree() or c.size.x <= 0.0 or c.size.y <= 0.0:
				continue
			var rect: Rect2 = c.get_global_rect()
			if String(c.name).begins_with("LandingHero_"):
				rect = _opaque_global_rect(c as TextureRect)   # IR-378/IR-388: the opaque part (alpha > 0.5) must be inside; the transparent square may pass the edge
			assert_true(view.encloses(rect), "%s: %s opaque part at %s is inside the %s viewport" % [size_name, c.name, rect, vp])


var _opaque_cache: Dictionary = {}


## The rectangle of pixels with alpha > 0.5 of a hero picture, in global px (as drawn: scaled to fit and centred in its control, mirrored when flip_h).
func _opaque_global_rect(t: TextureRect) -> Rect2:
	var key: String = String(t.name)
	if not _opaque_cache.has(key):
		var img: Image = t.texture.get_image()
		var x0: int = img.get_width()
		var y0: int = img.get_height()
		var x1: int = -1
		var y1: int = -1
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.5:
					x0 = mini(x0, x)
					x1 = maxi(x1, x)
					y0 = mini(y0, y)
					y1 = maxi(y1, y)
		_opaque_cache[key] = [Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1), img.get_size()]
	var u: Rect2i = _opaque_cache[key][0]
	var isz: Vector2 = Vector2(_opaque_cache[key][1])
	var k: float = minf(t.size.x / isz.x, t.size.y / isz.y)
	var off: Vector2 = (t.size - isz * k) * 0.5
	var left: float = float(u.position.x)
	if t.flip_h:
		left = isz.x - float(u.end.x)
	var local: Rect2 = Rect2(off + Vector2(left, float(u.position.y)) * k, Vector2(u.size) * k)
	return Rect2(t.get_global_rect().position + local.position, local.size)
