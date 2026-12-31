# GUT tests for IR-345 (30 Dec 2026, OWNER DECISION, owner playtest item 2): a tutorial banner's box is exactly tall enough for its ribbon, its wrapped text lines and an equal padding above
# and below the text; the text is centred under the ribbon, never clipped and never spilling; width stays 0.87 to 0.93. Every entry of data/tutorial/prompts.json is laid out in a real
# PromptBubble (place_tutorial, no scene) at 412x915 and 538x802. Levels 1, 2, 3, 10, 12, 13, 26, 34, 38 are the owner's named three-line cases.
# NEW API (tests/API_CONTRACT_b.md section S): PromptBubble.line_count() -> int, PromptBubble.text_block_rect() -> Rect2 (view pixels: first line's top to last line's bottom, widest line's width).
# Check: run this file with -gselect=test_tutorial_banner_text_ir345.
extends GutTest

const SIZES: Array[Vector2] = [Vector2(1080, 1080.0 * 915.0 / 412.0), Vector2(1920.0 * 538.0 / 802.0, 1920)]
const SIZE_NAMES: Array[String] = ["412x915", "538x802"]
const NAMED_LEVELS: Array[String] = ["1", "2", "3", "10", "12", "13", "26", "34", "38"]
const PAD_TOLERANCE: float = 2.0
const TWO_LINES: String = "Swap these two pieces.\nThen match three of a kind."


func _entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial/prompts.json")) as Dictionary
	var levels: Dictionary = file.get("levels", {}) as Dictionary
	for level in levels:
		for key in (levels[level] as Dictionary):
			var e: Variant = (levels[level] as Dictionary)[key]
			if e is Dictionary and (e as Dictionary).has("text"):
				out.append({"level": String(level), "key": String(key), "speaker": String((e as Dictionary).get("speaker", "Kancil")), "text": String((e as Dictionary).text)})
	return out


## Lays `text` out as a tutorial banner at viewport `vp` and returns the measurements. The bubble is freed by GUT (add_child_autofree).
func _layout(speaker: String, text: String, vp: Vector2) -> Dictionary:
	var b: PromptBubble = PromptBubble.new()
	add_child_autofree(b)
	b.show_line(speaker, text)
	var board: Rect2 = Rect2(30.0, 300.0, vp.x - 60.0, vp.x - 60.0)
	b.place_tutorial(vp, board, vp.y - 40.0, "left")
	await get_tree().process_frame
	for fn in ["line_count", "text_block_rect"]:
		if not b.has_method(fn):
			fail_test("missing API: PromptBubble.%s() (API_CONTRACT_b.md section S)" % fn)
			return {}
	var box: Rect2 = b.box_rect()
	var ribbon: Rect2 = b.ribbon_rect()
	var block: Rect2 = b.call("text_block_rect")
	return {"box": box, "ribbon": ribbon, "block": block, "lines": int(b.call("line_count")), "vp": vp, "fits": b.text_fits(), "text_px": b.text_px()}


func _label(e: Dictionary, i: int) -> String:
	return "level %s %s at %s" % [e.level, e.key, SIZE_NAMES[i]]


func _glyphs_inside(m: Dictionary, label: String) -> void:
	var box: Rect2 = m.box
	var block: Rect2 = m.block
	assert_gt(block.size.y, 0.0, "%s: the text block has a size" % label)
	assert_true(box.grow(0.5).encloses(block), "%s: every line (%s) is inside the box (%s): nothing clipped, nothing spilling" % [label, block, box])
	assert_true(bool(m.fits), "%s: the text is whole" % label)


func test_IR345_1_every_prompts_entry_has_all_its_text_inside_the_box_at_both_sizes() -> void:
	var entries: Array[Dictionary] = _entries()
	assert_gt(entries.size(), 30, "prompts.json has many entries (read from the file, not a fixed count)")
	var seen_three: int = 0
	for i in range(SIZES.size()):
		for e in entries:
			var m: Dictionary = await _layout(e.speaker, e.text, SIZES[i])
			if m.is_empty():
				return
			print("IR345 %s: lines=%d box_h=%.1f" % [_label(e, i), m.lines, (m.box as Rect2).size.y])
			seen_three += 1 if int(m.lines) >= 3 else 0
			_glyphs_inside(m, _label(e, i))
	assert_gt(seen_three, 0, "at least one text takes 3 lines or more")


func test_IR345_2_the_named_levels_are_taller_than_a_two_line_box_with_equal_padding_above_and_below() -> void:
	var entries: Array[Dictionary] = _entries()
	var any_three: bool = false
	for i in range(SIZES.size()):
		var two: Dictionary = await _layout("Kancil", TWO_LINES, SIZES[i])
		if two.is_empty():
			return
		assert_eq(int(two.lines), 2, "the reference text takes two lines at %s" % SIZE_NAMES[i])
		for e in entries:
			if not NAMED_LEVELS.has(String(e.level)):
				continue
			var m: Dictionary = await _layout(e.speaker, e.text, SIZES[i])
			var label: String = _label(e, i)
			_glyphs_inside(m, label)
			var gap_top: float = (m.block as Rect2).position.y - (m.ribbon as Rect2).end.y
			var gap_bottom: float = (m.box as Rect2).end.y - (m.block as Rect2).end.y - PromptBubble.FRAME_BORDER * PromptBubble.TUTORIAL_TEXT_PX / float(PromptBubble.TEXT_SIZE)   # to the visible cream area
			assert_almost_eq(gap_top, gap_bottom, PAD_TOLERANCE, "%s: ribbon-to-first-line gap %.1f equals last-line-to-bottom gap %.1f" % [label, gap_top, gap_bottom])
			assert_gt(gap_top, -0.01, "%s: the text starts below the ribbon's bottom edge" % label)
			if int(m.lines) >= 3:
				any_three = true
				assert_gt((m.box as Rect2).size.y, (two.box as Rect2).size.y + 1.0, "%s: a three-line banner is taller than a two-line one" % label)
	assert_true(any_three, "at least one of the named levels is 3 lines at some size")


func test_IR345_3_equal_line_counts_give_equal_heights_one_more_line_is_one_line_taller_width_is_standard() -> void:
	var entries: Array[Dictionary] = _entries()
	for i in range(SIZES.size()):
		var height_of: Dictionary = {}   # lines -> box height
		var line_h: Dictionary = {}
		var width0: float = -1.0
		for e in entries:
			var m: Dictionary = await _layout(e.speaker, e.text, SIZES[i])
			if m.is_empty():
				return
			var n: int = int(m.lines)
			var h: float = (m.box as Rect2).size.y
			var label: String = _label(e, i)
			if height_of.has(n):
				assert_almost_eq(h, float(height_of[n]), 0.5, "%s: %d lines have the same box height as the others with %d lines" % [label, n, n])
			else:
				height_of[n] = h
				line_h[n] = (m.block as Rect2).size.y / float(n)
			var share: float = (m.box as Rect2).size.x / SIZES[i].x
			assert_between(share, 0.87 - 0.0001, 0.93 + 0.0001, "%s: width share %.3f" % [label, share])
			if width0 < 0.0:
				width0 = share
			assert_almost_eq(share, width0, 0.005, "%s: width within 0.5 points of the first banner" % label)
		var counts: Array = height_of.keys()
		counts.sort()
		for k in range(counts.size() - 1):
			var a: int = int(counts[k])
			var c: int = int(counts[k + 1])
			var diff: float = float(height_of[c]) - float(height_of[a])
			assert_gt(diff, 0.0, "%s: %d lines are taller than %d" % [SIZE_NAMES[i], c, a])
			assert_almost_eq(diff, float(line_h[a]) * float(c - a), float(line_h[a]) * 0.35 * float(c - a), "%s: %d lines are %d line(s) taller than %d" % [SIZE_NAMES[i], c, c - a, a])


func test_IR345_4_the_text_is_centred_on_the_box_and_starts_below_the_ribbon() -> void:
	for i in range(SIZES.size()):
		for e in _entries():
			var m: Dictionary = await _layout(e.speaker, e.text, SIZES[i])
			if m.is_empty():
				return
			var label: String = _label(e, i)
			assert_almost_eq((m.block as Rect2).get_center().x, (m.box as Rect2).get_center().x, PAD_TOLERANCE, "%s: text block centre x equals box centre x" % label)
			assert_gte((m.block as Rect2).position.y, (m.ribbon as Rect2).end.y - 0.01, "%s: no overlap with the ribbon rect" % label)


func test_IR345_5_every_banner_has_the_same_bottom_edge_at_one_size_and_the_text_is_at_least_18_px() -> void:
	for i in range(SIZES.size()):
		var bottom: float = NAN
		for e in _entries():
			var m: Dictionary = await _layout(e.speaker, e.text, SIZES[i])
			if m.is_empty():
				return
			var end_y: float = (m.box as Rect2).end.y
			if is_nan(bottom):
				bottom = end_y
			assert_almost_eq(end_y, bottom, 0.5, "%s: the same bottom edge y (the box grows upward)" % _label(e, i))
			var window_w: float = 412.0 if i == 0 else 538.0
			assert_gte(float(m.text_px) * window_w / SIZES[i].x, 18.0 - 0.01, "%s: text at least 18 px" % _label(e, i))


## HERO_EDGE_GAP (8 view px): the tutorial hero's picture never touches the screen edge, at levels 1, 13, 26, 38, both sizes, both sides.
func test_IR345_6_the_tutorial_hero_does_not_touch_the_screen_edge() -> void:
	var entries: Array[Dictionary] = _entries()
	var checked: int = 0
	for i in range(SIZES.size()):
		for lv in ["1", "13", "26", "38"]:
			for e in entries:
				if String(e.level) != lv:
					continue
				for side in ["left", "right"]:
					var b: PromptBubble = PromptBubble.new()
					add_child_autofree(b)
					b.show_line(e.speaker, e.text)
					var vp: Vector2 = SIZES[i]
					b.place_tutorial(vp, Rect2(30.0, 300.0, vp.x - 60.0, vp.x - 60.0), vp.y - 40.0, side)
					await get_tree().process_frame
					var hero: Rect2 = b.hero_rect()
					if hero.size.x <= 0.0:
						continue
					checked += 1
					var label: String = "level %s %s side %s at %s" % [lv, e.key, side, SIZE_NAMES[i]]
					assert_gte(hero.position.x, PromptBubble.HERO_EDGE_GAP - 0.01, "%s: hero %s is in from the left edge" % [label, hero])
					assert_lte(hero.end.x, vp.x - PromptBubble.HERO_EDGE_GAP + 0.01, "%s: hero %s is in from the right edge" % [label, hero])
				break
	if checked == 0:
		pending("no tutorial hero picture is exposed (hero_rect empty)")


## ADDED 31 Dec 2026 (IR-369 test 7, IR-345 note): a TOP banner has one fixed TOP edge at one viewport size and grows DOWNWARD; equal line counts give equal heights, more lines are taller.
## NEW API (API_CONTRACT_e.md section 3): PromptBubble.place_tutorial(view, board, anchor_y, side, hero_clear, banner_clear, at_top: bool = false): anchor_y is the banner's TOP edge when at_top is true.
func test_IR345_5b_a_top_banner_has_the_same_top_edge_and_grows_downward() -> void:
	var probe: PromptBubble = PromptBubble.new()
	add_child_autofree(probe)
	var nargs: int = 0
	for m in probe.get_method_list():
		if m.name == "place_tutorial":
			nargs = (m.args as Array).size()
	if nargs < 7:
		fail_test("missing API: PromptBubble.place_tutorial(..., at_top: bool = false) has %d arguments, need 7 (API_CONTRACT_e.md section 3)" % nargs)
		return
	for i in range(SIZES.size()):
		var top: float = NAN
		var heights: Dictionary = {}
		for e in _entries():
			var b: PromptBubble = PromptBubble.new()
			add_child_autofree(b)
			b.show_line(e.speaker, e.text)
			var vp: Vector2 = SIZES[i]
			b.callv("place_tutorial", [vp, Rect2(30.0, 300.0, vp.x - 60.0, vp.x - 60.0), 40.0, "left", [] as Array[Rect2], [] as Array[Rect2], true])
			await get_tree().process_frame
			var banner: Rect2 = b.box_rect().merge(b.ribbon_rect())
			if is_nan(top):
				top = banner.position.y
			assert_almost_eq(banner.position.y, top, 0.5, "%s: the same top edge y (the box grows downward)" % _label(e, i))
			assert_eq(String(b.call("banner_place")) if b.has_method("banner_place") else "?", "top", "%s: banner_place() is top" % _label(e, i))
			var key: String = "%d" % b.line_count()
			if heights.has(key):
				assert_almost_eq(banner.size.y, float(heights[key]), 0.5, "%s: the same line count gives the same height" % _label(e, i))
			else:
				heights[key] = banner.size.y


## ADDED 31 Dec 2026 (IR-377 test 3): the owner's texts for 26.start and 38.start at 412x915, 390x844 and 538x802. Nothing may be clipped (fails). Line count: level 38 at most 3 (fails);
## level 26 PRINTS its count and never fails on it (owner's exact wording, OQ-401 (b): the engineer reports 4 lines, nobody shortens the text).
func test_IR377_3_level_26_and_38_start_banners_are_never_clipped_and_the_line_count_is_reported() -> void:
	var vps: Array[Vector2] = [SIZES[0], Vector2(1080, 1080.0 * 844.0 / 390.0), SIZES[1]]
	var names: Array[String] = ["412x915", "390x844", "538x802"]
	for level in ["26", "38"]:
		var text: String = String(((JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial/prompts.json")) as Dictionary).levels[level] as Dictionary).start.text)
		for i in range(vps.size()):
			var m: Dictionary = await _layout("Monkey", text, vps[i])
			if m.is_empty():
				return
			print("IR377 level %s start at %s: lines=%d (%d characters)" % [level, names[i], m.lines, text.length()])
			_glyphs_inside(m, "level %s start at %s" % [level, names[i]])
			if level == "38":
				assert_lte(int(m.lines), 3, "level 38 start at %s: at most 3 lines" % names[i])
			elif int(m.lines) > 3:
				print("IR377 REPORT: level 26 start needs %d lines at %s (owner's exact text, not shortened; OQ-401 b)" % [m.lines, names[i]])
