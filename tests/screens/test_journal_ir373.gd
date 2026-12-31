# GUT tests for IR-373 (31 Dec 2026): the Journal. Capital J; in each row the text block starts 14 px from the banner's left edge and ends 10 px before Replay;
# Replay sits 12 px from the banner's right edge with 12 px above and below; title and sub-line centred as one block; a locked row reads "Level N" (no "Reach").
# px are PHONE px (tolerance 2, OQ-399 (a)). Node names asked of the engineer: tests/API_CONTRACT_f.md section F1.
# Check: run this file with -gselect=test_journal_ir373.
extends "res://tests/screens/main_pages_base.gd"

const ALL_SEEN: Array = [1, 7, 15, 16, 17, 20, 25, 30, 35, 40, 45, 50]


func _rows(view: Node) -> Array[Node]:
	var out: Array[Node] = []
	for n in view.find_children("JournalRow_*", "Control", true, false):
		out.append(n)
	return out


func test_IR373_1_the_landing_buttons_and_the_title_read_Journal_with_a_capital() -> void:
	var scn: Control = await open_home({})
	var row: Node = find(scn.get("home_view"), "BottomRow")
	if row != null:
		var texts: Array = []
		for c in row.get_children():
			if c is Button:
				texts.append((c as Button).text)
		assert_eq(texts, ["Journal", "Guardians", "How to play", "Settings"])
	for t in all_texts(scn.get("home_view")):
		assert_ne(t, "journal", "no lower-case 'journal' on the landing page")
	var view: Node = await open_screen("journal", "JournalView", "412x915", {"seen_beats": ALL_SEEN})
	if view == null:
		return
	assert_eq(text_of(find(view, "TitleLabel")), "Journal")
	for t in all_texts(view):
		assert_ne(t, "journal", "no lower-case 'journal' on the screen")


func test_IR373_2_padding_gaps_and_centring_at_both_sizes() -> void:
	for size_name in PRIMARY:
		var k: float = to_phone(size_name)
		var view: Node = await open_screen("journal", "JournalView", size_name, {"seen_beats": [1, 7]})
		if view == null:
			return
		var rows: Array[Node] = _rows(view)
		assert_gt(rows.size(), 5, "%s: rows exist" % size_name)
		for row in rows:
			var banner: Rect2 = grect(row)
			var text_block: Node = row.find_child("RowText", true, false)
			assert_not_null(text_block, "%s: %s has a RowText (title and sub-line block)" % [size_name, row.name])
			if text_block == null:
				continue
			var tb: Rect2 = grect(text_block)
			assert_almost_eq((tb.position.x - banner.position.x) * k, 14.0, TOL, "%s %s: left padding 14 px" % [size_name, row.name])
			assert_almost_eq((tb.get_center().y - banner.get_center().y) * k, 0.0, TOL, "%s %s: the text block is centred in the banner" % [size_name, row.name])
			var beat: String = String(row.name).trim_prefix("JournalRow_")
			var replay: Node = row.find_child("ReplayButton_" + beat, true, false)
			if replay == null:
				continue
			var rb: Rect2 = grect(replay)
			assert_gte((rb.position.x - tb.end.x) * k, 10.0 - TOL, "%s %s: at least 10 px between text and Replay" % [size_name, row.name])
			assert_almost_eq((banner.end.x - rb.end.x) * k, 12.0, TOL, "%s %s: Replay 12 px from the right edge" % [size_name, row.name])
			var top: float = (rb.position.y - banner.position.y) * k
			var bottom: float = (banner.end.y - rb.end.y) * k
			assert_almost_eq(top, 12.0, TOL, "%s %s: 12 px above Replay" % [size_name, row.name])
			assert_almost_eq(bottom, 12.0, TOL, "%s %s: 12 px below Replay" % [size_name, row.name])
			assert_almost_eq(top, bottom, TOL, "%s %s: equal above and below" % [size_name, row.name])


func test_IR373_3_every_text_is_inside_its_banner_and_the_longest_title_wraps_or_shrinks() -> void:
	for size_name in PRIMARY:
		var k: float = to_phone(size_name)
		var view: Node = await open_screen("journal", "JournalView", size_name, {"seen_beats": ALL_SEEN})
		if view == null:
			return
		var longest: String = ""
		for e in JournalModel.entries(scene.get("save")):
			if String((e as Dictionary).title).length() > longest.length():
				longest = String((e as Dictionary).title)
		var found_longest: bool = false
		for row in _rows(view):
			var banner: Rect2 = grect(row)
			for l in labels_under(row):
				var r: Rect2 = grect(l)
				assert_true(inside(r, banner, 0.5), "%s %s: '%s' %s is inside the banner %s" % [size_name, row.name, l.text, r, banner])
				assert_gte((r.position.x - banner.position.x) * k, 14.0 - TOL, "%s %s: '%s' keeps the left padding" % [size_name, row.name, l.text])
				assert_true(text_fits(l), "%s %s: the text '%s' fits its label (wrapped or shrunk, never cut)" % [size_name, row.name, l.text])
				if l.text == longest:
					found_longest = true
		assert_true(found_longest, "%s: the longest title '%s' is on screen" % [size_name, longest])


func test_IR373_4_a_locked_row_reads_Level_N_and_nothing_says_Reach() -> void:
	for size_name in PRIMARY:
		var view: Node = await open_screen("journal", "JournalView", size_name, {"seen_beats": [1, 7]})
		if view == null:
			return
		var row: Node = find(view, "JournalRow_45")
		if row != null:
			var texts: Array[String] = all_texts(row)
			assert_true(texts.has("???"), "%s: the unseen name is ???" % size_name)
			assert_true(texts.has("Level 45"), "%s: and 'Level 45'" % size_name)
			assert_false(texts.has("Replay"))
			for l in labels_under(row):
				if l.text == "Level 45":
					assert_eq(String(l.theme_type_variation), "NumberLabel", "same colour style as before (the red number label)")
		for t in all_texts(view):
			assert_false(t.begins_with("Reach"), "no 'Reach ...' text anywhere (found '%s')" % t)
		var model: Array = JournalModel.entries(scene.get("save"))
		for e in model:
			if not bool((e as Dictionary).seen) and String((e as Dictionary).button) != "":
				assert_eq(String((e as Dictionary).button), "Level %d" % int((e as Dictionary).beat), "the model's locked label")
