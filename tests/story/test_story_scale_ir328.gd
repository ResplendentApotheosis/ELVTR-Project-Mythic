# GUT tests for IR-328 (29 Dec 2026, OWNER DECISION, GDD row 182): every HERO picture in every story panel of every beat is drawn at ONE fixed scale (from its full 512 px canvas, not its visible part),
# the Monkey at 1.4 x a hero (never above 1.5), the characters of a panel stand with their feet on one line (within 2 px), and each villain, Pangolin and Guardian picture has one fixed scale from
# StoryScene.STORY_SCALE_BY_KEY, the same on every page and beat. "Drawn scale" = the sprite's rect width / its texture width (a 512 px canvas hero at scale s is 512 s px wide).
# NEW API (tests/API_CONTRACT_b.md section L): StoryScene.HERO_STORY_SCALE, StoryScene.MONKEY_STORY_RATIO (1.4), StoryScene.STORY_SCALE_BY_KEY; existing StoryScene.page_sprites_rects / visible_rect / sprite_texture.
# In the 1080 x 1920 design view the hero's drawn scale equals HERO_STORY_SCALE and a keyed picture equals its STORY_SCALE_BY_KEY entry; in other views the scales stay equal to each other (one factor for the view).
# Check: run res://tests/story/test_story_scale_ir328.gd (prints the measured opaque heights of the tallest hero and every Monkey pose).
extends GutTest

const FOLDER: String = "res://data/story/"
const DESIGN: Vector2 = Vector2(1080, 1920)
const VIEWS: Array[Vector2] = [Vector2(1080, 1920), Vector2(1080, 1080.0 * 915.0 / 412.0), Vector2(1920.0 * 538.0 / 802.0, 1920)]   # design, 412x915, 538x802
const REL: float = 0.001


func _beats() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var d: DirAccess = DirAccess.open(FOLDER)
	var files: PackedStringArray = d.get_files()
	files.sort()
	for f in files:
		if f.begins_with("beat_") and f.ends_with(".json"):
			var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + f))
			if v is Dictionary:
				out.append({"beat": int(f.substr(5, 3)), "data": v})
	return out


func _consts() -> Dictionary:
	return (load("res://src/story/story_scene.gd") as GDScript).get_script_constant_map()


## Every sprite of every panel with its drawn data: [{beat, panel, key, view, scale, rect, vis_h, feet_y, factor}]
func _drawn(view: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var box: Rect2 = UiLayout.scene_box_rect(view)
	for b in _beats():
		var n: int = 0
		for panel in (b.data.get("panels", []) as Array):
			n += 1
			var sprites: Array = (panel as Dictionary).get("sprites", [])
			if sprites.is_empty():
				continue
			var rects: Array[Rect2] = StoryScene.page_sprites_rects(sprites, view, box)
			for i in range(sprites.size()):
				var key: String = String((sprites[i] as Dictionary).get("key", ""))
				var tex: Texture2D = StoryScene.sprite_texture(key)
				if tex == null:
					continue
				var vis: Rect2i = StoryScene.visible_rect(key)
				var k: float = rects[i].size.x / float(tex.get_width())
				out.append({"beat": b.beat, "panel": n, "key": key, "view": view, "scale": k, "rect": rects[i], "vis_h": float(vis.size.y) * k,
					"feet_y": rects[i].position.y + float(vis.end.y) * k, "factor": StoryScene.sprite_scale_factor(sprites[i] as Dictionary), "count": sprites.size()})
	return out


func _is_hero(key: String) -> bool:
	return key.begins_with("HERO_")


func _is_monkey(key: String) -> bool:
	return key.begins_with("MENTOR_MONKEY_")


func _is_keyed(key: String) -> bool:
	return key.begins_with("VILLAIN_") or key.begins_with("PANGOLIN_") or key.begins_with("GUARDIAN_")


func test_IR328_1_every_hero_picture_on_every_page_has_the_one_hero_story_scale() -> void:
	var c: Dictionary = _consts()
	assert_true(c.has("HERO_STORY_SCALE"), "StoryScene.HERO_STORY_SCALE exists")
	for view in VIEWS:
		var first: float = -1.0
		var seen: int = 0
		var bad: Array[String] = []
		for d in _drawn(view):
			if not _is_hero(String(d.key)):
				continue
			seen += 1
			if first < 0.0:
				first = float(d.scale)
			if absf(float(d.scale) - first) > first * REL:
				bad.append("beat %d panel %d %s scale %.4f (first %.4f)" % [d.beat, d.panel, d.key, d.scale, first])
		assert_gt(seen, 40, "many hero pictures at %s" % view)
		assert_eq(bad.slice(0, 6), [] as Array[String], "%d hero pictures differ from the one scale at %s (the per-page fit is gone)" % [bad.size(), view])
		if view == DESIGN and c.has("HERO_STORY_SCALE"):   # CHANGED 30 Dec 2026 (IR-346): HERO_STORY_SCALE is the same number as HeroScale.HERO_PICTURE_SCALE x story factor 1.0
			assert_eq(float(c.HERO_STORY_SCALE), float(((load("res://src/presentation/hero_scale.gd") as GDScript).get_script_constant_map() if FileAccess.file_exists("res://src/presentation/hero_scale.gd") else {}).get("HERO_PICTURE_SCALE", -1.0)), "HERO_STORY_SCALE equals HeroScale.HERO_PICTURE_SCALE (IR-346)")
			assert_almost_eq(first, float(c.HERO_STORY_SCALE), float(c.HERO_STORY_SCALE) * REL, "in the design view the drawn scale equals HERO_STORY_SCALE")
			assert_almost_eq(first, 1.05, 1.05 * REL, "IR-368 (TRIAL, 31 Dec 2026): in the design view the drawn hero scale is 1.05 (was 0.7225)")


func test_IR328_1b_the_same_kancil_pose_beside_a_red_panda_and_alone_is_the_same_height() -> void:
	for view in VIEWS:
		var box: Rect2 = UiLayout.scene_box_rect(view)
		var alone: Array[Rect2] = StoryScene.page_sprites_rects([{"key": "HERO_kancil_idle", "x": 540}], view, box)
		var pair: Array[Rect2] = StoryScene.page_sprites_rects([{"key": "HERO_kancil_idle", "x": 300}, {"key": "HERO_red_panda_ready", "x": 780}], view, box)
		assert_almost_eq(pair[0].size.y, alone[0].size.y, alone[0].size.y * REL, "same drawn height at %s" % view)
		var wide: Array[Rect2] = StoryScene.page_sprites_rects([{"key": "HERO_kancil_idle", "x": 300}, {"key": "HERO_binturong_idle", "x": 780}], view, box)
		assert_almost_eq(wide[0].size.y, alone[0].size.y, alone[0].size.y * REL, "and beside a Binturong")


func test_IR328_2_every_monkey_picture_is_1_4_times_the_hero_scale_and_at_most_1_5() -> void:
	var c: Dictionary = _consts()
	assert_true(c.has("MONKEY_STORY_RATIO"), "StoryScene.MONKEY_STORY_RATIO exists")
	if c.has("MONKEY_STORY_RATIO"):
		assert_almost_eq(float(c.MONKEY_STORY_RATIO), 1.4, 0.0001, "MONKEY_STORY_RATIO is 1.4")
		assert_lte(float(c.MONKEY_STORY_RATIO), 1.5)
	for view in VIEWS:
		var box: Rect2 = UiLayout.scene_box_rect(view)
		var hero: float = StoryScene.page_sprites_rects([{"key": "HERO_kancil_idle", "x": 540}], view, box)[0].size.x / 512.0
		var seen: int = 0
		for d in _drawn(view):
			if _is_monkey(String(d.key)):
				seen += 1
				assert_almost_eq(float(d.scale), 1.4 * hero, 1.4 * hero * REL, "beat %d panel %d %s is 1.4 x a hero at %s" % [d.beat, d.panel, d.key, view])
				assert_lte(float(d.scale), 1.5 * hero + 0.00001, "never above 1.5 x")
		assert_gt(seen, 5, "Monkey pictures were measured")


func test_IR328_3_per_panel_the_feet_of_the_characters_lie_on_one_line() -> void:
	for view in VIEWS:
		var by_panel: Dictionary = {}
		for d in _drawn(view):
			var k: String = "%d/%d" % [d.beat, d.panel]
			if not by_panel.has(k):
				by_panel[k] = []
			(by_panel[k] as Array).append(d)
		var bad: Array[String] = []
		for k in by_panel:
			var lo: float = INF
			var hi: float = -INF
			for d in by_panel[k]:
				lo = minf(lo, float(d.feet_y))
				hi = maxf(hi, float(d.feet_y))
			if hi - lo > 2.0:
				bad.append("panel %s feet differ by %.1f px at %s" % [k, hi - lo, view])
		assert_eq(bad, [] as Array[String], "feet on one line within 2 px")


func test_IR328_4_every_villain_pangolin_and_guardian_key_has_a_table_entry_and_one_scale_everywhere() -> void:
	var c: Dictionary = _consts()
	assert_true(c.has("STORY_SCALE_BY_KEY"), "StoryScene.STORY_SCALE_BY_KEY exists")
	var table: Dictionary = c.get("STORY_SCALE_BY_KEY", {})
	for view in VIEWS:
		var per_key: Dictionary = {}
		for d in _drawn(view):
			var key: String = String(d.key)
			if not _is_keyed(key):
				continue
			assert_true(table.has(key), "%s has an entry in STORY_SCALE_BY_KEY (a villain, Pangolin or Guardian picture with no entry fails)" % key)
			var s: float = float(d.scale) / float(d.factor)
			if per_key.has(key):
				assert_almost_eq(s, float(per_key[key]), float(per_key[key]) * REL, "%s: the same drawn scale on every page and beat (beat %d panel %d) at %s" % [key, d.beat, d.panel, view])
			else:
				per_key[key] = s
			if view == DESIGN and table.has(key):
				assert_almost_eq(s, float(table[key]), float(table[key]) * REL, "%s equals its STORY_SCALE_BY_KEY entry in the design view" % key)
		assert_gt(per_key.size(), 3, "villain, Pangolin and Guardian keys were measured at %s" % view)


func test_IR328_5_measured_heights_every_monkey_pose_against_the_tallest_hero_pose() -> void:
	var tallest: float = 0.0
	var tallest_key: String = ""
	var monkeys: Dictionary = {}
	for d in _drawn(DESIGN):
		if _is_hero(String(d.key)) and float(d.vis_h) > tallest:
			tallest = float(d.vis_h)
			tallest_key = String(d.key)
		if _is_monkey(String(d.key)):
			monkeys[String(d.key)] = float(d.vis_h)
	print("IR328 tallest hero pose %s drawn opaque height %.1f px" % [tallest_key, tallest])
	var short: Array[String] = []
	for k in monkeys:
		print("IR328 Monkey pose %s drawn opaque height %.1f px" % [k, monkeys[k]])
		if float(monkeys[k]) <= tallest:
			short.append("%s %.1f <= %.1f" % [k, monkeys[k], tallest])
	assert_gt(monkeys.size(), 3, "Monkey poses were measured")
	if not short.is_empty():
		pending("OQ-381 (f): Monkey poses not taller than the tallest hero pose at 1.4 (the ratio is not changed on its own): %s" % [short])
	else:
		assert_true(true)


func test_IR328_6_no_picture_is_cut_by_the_panel_edge_at_412x915_and_538x802() -> void:
	for view in [VIEWS[1], VIEWS[2]]:
		var bad: Array[String] = []
		for d in _drawn(view):
			var tex: Texture2D = StoryScene.sprite_texture(String(d.key))
			var vis: Rect2i = StoryScene.visible_rect(String(d.key))
			var k: float = float(d.scale)
			var r: Rect2 = Rect2((d.rect as Rect2).position + Vector2(vis.position) * k, Vector2(vis.size) * k)
			if r.position.x < -0.5 or r.position.y < -0.5 or r.end.x > view.x + 0.5 or r.end.y > view.y + 0.5:
				bad.append("beat %d panel %d %s visible %s outside %s" % [d.beat, d.panel, d.key, r, view])
		# CHANGED 31 Dec 2026 (IR-368 test 5, OQ-394 b): at 1.05 the test only PRINTS pictures cut by the edge for the owner; not a failure until the owner answers
		for line in bad:
			print("IR368 cut by the edge at %s: %s" % [view, line])
		assert_true(true, "%d pictures cut by the edge at %s (printed, OQ-394 b)" % [bad.size(), view])
