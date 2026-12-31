# GUT tests for IR-374 (31 Dec 2026): the Guardians screen. The Rat card on top, "Waiting to be woken", then 11 statue cards (three per row, last row two,
# left aligned, OQ-399 (c) default), each with the statue, the name and "0 of 12"; no chip or lock; the page scrolls and Back stays fixed.
# px are PHONE px (tolerance 2). Node names asked of the engineer: tests/API_CONTRACT_f.md section F2.
# Check: run this file with -gselect=test_guardians_ir374.
extends "res://tests/screens/main_pages_base.gd"

const NAMES: Array[String] = ["ox", "tiger", "rabbit", "dragon", "snake", "horse", "goat", "monkey", "rooster", "dog", "pig"]


func _cards(view: Node) -> Array[Control]:
	var out: Array[Control] = []
	for n in view.find_children("GuardianCard_*", "Control", true, false):
		out.append(n as Control)
	return out


func test_IR374_1_eleven_cards_in_zodiac_order_each_0_of_12_and_the_rat_card_0_of_8() -> void:
	var view: Node = await open_screen("guardians", "GuardiansView", "412x915")
	if view == null:
		return
	var cards: Array[Control] = _cards(view)
	assert_eq(cards.size(), 11, "11 guardian cards")
	var got: Array[String] = []
	for c in cards:
		got.append(String(c.name).trim_prefix("GuardianCard_"))
		var count: Node = c.find_child("GuardianCount", true, false)
		assert_eq(text_of(count), "0 of 12", "%s: 0 of 12 on a new save" % c.name)
		var nm: Node = c.find_child("GuardianName", true, false)
		assert_eq(text_of(nm).to_lower(), String(c.name).trim_prefix("GuardianCard_"), "%s: the name is under the picture" % c.name)
	assert_eq(got, NAMES, "zodiac order after the Rat")
	assert_eq(text_of(find(view, "CountLabel")), "0 of 8 soul fragments")
	assert_eq(text_of(find(view, "MoreLabel")), "8 more to wake the Rat")
	assert_not_null(view.find_child("RatCard", true, false), "the Rat card")


func test_IR374_2_no_chip_and_no_lock_icon_on_the_page() -> void:
	var view: Node = await open_screen("guardians", "GuardiansView", "412x915")
	if view == null:
		return
	for n in view.find_children("*", "", true, false):
		var low: String = String(n.name).to_lower()
		assert_false(low.contains("chip"), "no node named like a chip (%s)" % n.name)
		assert_false(low.contains("lock"), "no node named like a lock (%s)" % n.name)
		if n is TextureRect and (n as TextureRect).texture != null:
			assert_false((n as TextureRect).texture.resource_path.contains("ui_lock"), "%s shows no lock picture" % n.name)


func test_IR374_3_the_rat_card_then_waiting_line_then_the_grid() -> void:
	for size_name in PRIMARY:
		var view: Node = await open_screen("guardians", "GuardiansView", size_name)
		if view == null:
			return
		var rat: Node = find(view, "RatCard")
		var wait: Node = find(view, "WaitingLabel")
		var cards: Array[Control] = _cards(view)
		if rat == null or wait == null or cards.is_empty():
			return
		assert_eq(text_of(wait), "Waiting to be woken")
		assert_gte(grect(wait).position.y, grect(rat).end.y - 1.0, "%s: the line is below the Rat card" % size_name)
		for c in cards:
			assert_lte(grect(wait).end.y, grect(c).position.y + 1.0, "%s: the line is above %s" % [size_name, c.name])


func test_IR374_4_grid_rows_widths_gaps_and_contents() -> void:
	for size_name in PRIMARY:
		var k: float = to_phone(size_name)
		var view: Node = await open_screen("guardians", "GuardiansView", size_name)
		if view == null:
			return
		var cards: Array[Control] = _cards(view)
		if cards.size() != 11:
			fail_test("%s: expected 11 cards, got %d" % [size_name, cards.size()])
			return
		var r: Array[Rect2] = []
		for c in cards:
			r.append(grect(c))
		for row in [[0, 1, 2], [3, 4, 5], [6, 7, 8], [9, 10]]:
			for i in row:
				assert_almost_eq(r[i].position.y * k, r[row[0]].position.y * k, TOL, "%s: card %d shares its row's top" % [size_name, i])
		for row in [[0, 1, 2], [3, 4, 5], [6, 7, 8]]:
			assert_almost_eq(r[row[1]].size.x * k, r[row[0]].size.x * k, TOL, "%s: equal widths" % size_name)
			assert_almost_eq(r[row[2]].size.x * k, r[row[0]].size.x * k, TOL, "%s: equal widths" % size_name)
			var g1: float = r[row[1]].position.x - r[row[0]].end.x
			var g2: float = r[row[2]].position.x - r[row[1]].end.x
			assert_almost_eq(g1 * k, g2 * k, TOL, "%s: equal gaps" % size_name)
			assert_gt(g1, 0.0, "%s: cards do not touch" % size_name)
		assert_almost_eq(r[9].position.x * k, r[0].position.x * k, TOL, "%s: last row, card 1 on column 1" % size_name)
		assert_almost_eq(r[10].position.x * k, r[1].position.x * k, TOL, "%s: last row, card 2 on column 2 (left aligned, OQ-399 c)" % size_name)
		assert_gt(r[3].position.y, r[0].end.y - 1.0, "%s: rows are below each other" % size_name)
		for c in cards:
			var cr: Rect2 = grect(c)
			for nm in ["GuardianName", "GuardianCount", "GuardianStatue"]:
				var n: Node = c.find_child(nm, true, false)
				assert_not_null(n, "%s has %s" % [c.name, nm])
				if n != null:
					assert_true(inside(grect(n), cr, 0.5), "%s %s: %s is inside the card" % [size_name, c.name, nm])
			var statue: Node = c.find_child("GuardianStatue", true, false)
			if statue is TextureRect and (statue as TextureRect).texture != null:
				assert_true((statue as TextureRect).texture.resource_path.ends_with("guardian_%s_statue.png" % String(c.name).trim_prefix("GuardianCard_")), "%s shows its own statue" % c.name)


func test_IR374_5_the_page_scrolls_and_back_stays_fixed() -> void:
	for size_name in PRIMARY:
		var vp: Vector2 = vp_of(size_name)
		var view: Node = await open_screen("guardians", "GuardiansView", size_name)
		if view == null:
			return
		var scroll: ScrollContainer = find(view, "Scroll") as ScrollContainer
		var back: Control = find(view, "BackButton") as Control
		if scroll == null or back == null:
			return
		var content: Control = scroll.get_child(0) as Control
		assert_gt(content.size.y, scroll.size.y + 1.0, "%s: the content is taller than the viewport" % size_name)
		var back_top: Rect2 = grect(back)
		assert_true(Rect2(Vector2.ZERO, vp).grow(1.0).encloses(back_top), "%s: Back is inside the viewport" % size_name)
		for c in _cards(view):
			# IR-374 (31 Dec 2026): a card scrolled under Back is clipped by the scroll area and invisible, so compare the VISIBLE rect (card clipped by the scroll area)
			var cr: Rect2 = grect(c).intersection(grect(scroll))
			if cr.size.x > 0.0 and cr.size.y > 0.0:
				assert_false(cr.intersects(back_top), "%s: the visible part of %s does not overlap Back at the top" % [size_name, c.name])
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
		await frames(3)
		assert_gt(scroll.scroll_vertical, 0, "%s: it scrolled" % size_name)
		assert_eq(grect(back), back_top, "%s: Back is exactly where it was" % size_name)
		var pig: Node = view.find_child("GuardianCard_pig", true, false)
		assert_not_null(pig, "the Pig card")
		if pig != null:
			assert_true(grect(scroll).grow(1.0).encloses(grect(pig)), "%s: the Pig card is fully visible at the bottom" % size_name)
			assert_false(grect(pig).intersection(grect(scroll)).intersects(back_top), "%s: and its visible part is not under Back" % size_name)


func test_IR374_6_the_eleven_statue_files_exist() -> void:
	for n in NAMES:
		assert_true(FileAccess.file_exists("res://assets/guardians/guardian_%s_statue.png" % n), "guardian_%s_statue.png" % n)
