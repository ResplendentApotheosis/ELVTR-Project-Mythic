# GUT tests for IR-375 (31 Dec 2026): How to play. A fixed-width icon slot and one text x in every row; text inside the banner with the Journal padding;
# Combos pictures drawn in equal 52 x 52 squares scaled from the 256 px canvas, "+" 22 px; Boosters in two sections with red headings and prices.
# px are PHONE px (tolerance 2; the picture squares 1). Node names asked of the engineer: tests/API_CONTRACT_f.md section F3.
# Check: run this file with -gselect=test_how_to_play_ir375.
extends "res://tests/screens/main_pages_base.gd"

const PAGES: Array = [["SpecialsTab", "SpecialsPage"], ["CombosTab", "CombosPage"], ["BoostersTab", "BoostersPage"]]
const PRE_LINE: String = "Pick any mix. Each costs 150 coins and is placed on the board as a special piece."
const DURING_LINE: String = "Tap the button, then tap the board. Each costs coins every time you use it, except three free uses on the level that unlocks it."
# per Combos row: the art keys of the two pictures (substring match on the picture's meta `art_key`)
const COMBO_KEYS: Array = [
	["special_rocket_row", "special_rocket_col"], ["rocket", "firecracker"], ["firecracker", "firecracker"], ["crane", "rocket"],
	["crane", "crane"], ["orb", "GROUP"], ["crane", "orb"], ["orb", "orb"],
]
# name, description (lower case, x for the multiplication sign), price, icon
const DURING_ROWS: Array = [
	["Hoof Tap", "kancil", 11, "taps a piece to remove it", 100, "booster_hoof_tap.png"],
	["Tail Slam", "binturong", 23, "smashes a 3x3 block", 200, "booster_tail_slam.png"],
	["Peach Toss", "red panda", 29, "clears one full line in any direction", 150, "booster_peach_toss.png"],
	["Feather Fan", "peafowl", 36, "shuffles the board", 100, "booster_feather_fan.png"],
]
const PRE_ROWS: Array = [["Bamboo Rocket", 150], ["Paper Crane", 150], ["Firecracker", 150]]


func _open_tab(view: Node, tab_index: int) -> Control:
	var tab: Node = find(view, String(PAGES[tab_index][0]))
	if tab != null:
		press(tab)
	await frames(3)
	return find(view, String(PAGES[tab_index][1])) as Control


func _rows(page: Node) -> Array[Control]:
	var out: Array[Control] = []
	for n in page.find_children("Row_*", "Control", true, false):
		out.append(n as Control)
	return out


func _norm(s: String) -> String:
	return s.to_lower().replace("×", "x")


func test_IR375_1_every_row_has_one_icon_slot_one_text_x_and_the_text_inside_the_banner() -> void:
	for size_name in PRIMARY:
		var k: float = to_phone(size_name)
		var view: Node = await open_screen("how_to_play", "HowToPlayView", size_name)
		if view == null:
			return
		for ti in range(3):
			var page: Control = await _open_tab(view, ti)
			if page == null:
				continue
			var rows: Array[Control] = _rows(page)
			assert_gt(rows.size(), 3, "%s %s: rows exist" % [size_name, page.name])
			var slot_x: float = NAN
			var slot_w: float = NAN
			var text_x: float = NAN
			for row in rows:
				var banner: Rect2 = grect(row)
				var slot: Node = row.find_child("IconSlot", true, false)
				var text: Node = row.find_child("RowText", true, false)
				assert_not_null(slot, "%s %s: IconSlot" % [size_name, row.name])
				assert_not_null(text, "%s %s: RowText" % [size_name, row.name])
				if slot == null or text == null:
					continue
				var s: Rect2 = grect(slot)
				var t: Rect2 = grect(text)
				if is_nan(slot_x):
					slot_x = s.position.x
					slot_w = s.size.x
					text_x = t.position.x
				assert_almost_eq(s.position.x, slot_x, 1.0, "%s %s: icon slot x is the same in every row" % [size_name, row.name])
				assert_almost_eq(s.size.x, slot_w, 1.0, "%s %s: icon slot width is the same in every row" % [size_name, row.name])
				assert_almost_eq(t.position.x, text_x, 1.0, "%s %s: text starts at the same x in every row" % [size_name, row.name])
				assert_almost_eq((s.position.x - banner.position.x) * k, 14.0, TOL, "%s %s: the 14 px Journal padding on the left" % [size_name, row.name])
				for l in labels_under(row):
					var r: Rect2 = grect(l)
					assert_true(inside(r, banner, 0.5), "%s %s: '%s' is inside the banner" % [size_name, row.name, l.text.left(24)])
					if l.name != "PriceLabel":
						assert_gte((banner.end.x - r.end.x) * k, 10.0 - TOL, "%s %s: '%s' keeps 10 px to the right edge" % [size_name, row.name, l.text.left(24)])
					assert_true(text_fits(l), "%s %s: '%s' is not cut" % [size_name, row.name, l.text.left(24)])


func test_IR375_2_combos_has_eight_rows_with_equal_52_squares_and_a_22_plus() -> void:
	for size_name in PRIMARY:
		var k: float = to_phone(size_name)
		var view: Node = await open_screen("how_to_play", "HowToPlayView", size_name)
		if view == null:
			return
		var page: Control = await _open_tab(view, 1)
		if page == null:
			return
		var rows: Array[Control] = _rows(page)
		assert_eq(rows.size(), 8, "%s: 8 combo rows" % size_name)
		for i in range(mini(8, rows.size())):
			var slot: Node = rows[i].find_child("IconSlot", true, false)
			if slot == null:
				continue
			var p0: Node = slot.find_child("ComboPic_0", true, false)
			var plus: Node = slot.find_child("ComboPlus", true, false)
			var p1: Node = slot.find_child("ComboPic_1", true, false)
			assert_true(p0 != null and plus != null and p1 != null, "%s row %d: two pictures and a +" % [size_name, i])
			if p0 == null or plus == null or p1 == null:
				continue
			for pair in [[p0, 0], [p1, 1]]:
				var pic: Control = pair[0] as Control
				var rr: Rect2 = grect(pic)
				assert_almost_eq(rr.size.x * k, 52.0, 1.0, "%s row %d pic %d: 52 px wide" % [size_name, i, pair[1]])
				assert_almost_eq(rr.size.y * k, 52.0, 1.0, "%s row %d pic %d: 52 px tall" % [size_name, i, pair[1]])
				var want: String = String(COMBO_KEYS[i][pair[1]])
				if want != "GROUP":
					assert_true(String(pic.get_meta("art_key", "")).contains(want), "%s row %d pic %d: shows '%s' (meta art_key '%s')" % [size_name, i, pair[1], want, pic.get_meta("art_key", "")])
				if pic is TextureRect and (pic as TextureRect).texture != null:
					assert_eq((pic as TextureRect).texture.get_width(), 256, "the picture is the 256 px canvas, scaled by one factor (not by its visible height)")
			var a: Rect2 = grect(p0)
			var b: Rect2 = grect(p1)
			var pl: Rect2 = grect(plus)
			assert_almost_eq(pl.size.x * k, 22.0, 1.0, "%s row %d: the + is 22 px wide" % [size_name, i])
			assert_gte(pl.position.x, a.end.x - 1.0, "%s row %d: + is right of the first picture" % [size_name, i])
			assert_lte(pl.end.x, b.position.x + 1.0, "%s row %d: + is left of the second picture" % [size_name, i])
		if rows.size() > 0:
			var r0: Node = rows[0].find_child("ComboPic_0", true, false)
			var r1: Node = rows[0].find_child("ComboPic_1", true, false)
			if r0 != null and r1 != null:
				assert_eq(grect(r0).size.snapped(Vector2(0.01, 0.01)), grect(r1).size.snapped(Vector2(0.01, 0.01)), "%s: the row Rocket and the column Rocket have the same drawn size" % size_name)


func test_IR375_3_orb_plus_any_special_shows_three_small_specials_in_one_square() -> void:
	var view: Node = await open_screen("how_to_play", "HowToPlayView", "412x915")
	if view == null:
		return
	var page: Control = await _open_tab(view, 1)
	if page == null:
		return
	var rows: Array[Control] = _rows(page)
	if rows.size() < 6:
		fail_test("Combos rows missing")
		return
	var group: Node = rows[5].find_child("ComboPic_1", true, false)
	if group == null:
		fail_test("row 6 has no ComboPic_1")
		return
	var square: Rect2 = grect(group)
	var minis: Array[Control] = []
	for n in group.find_children("ComboMini_*", "Control", true, false):
		minis.append(n as Control)
	assert_eq(minis.size(), 3, "three small specials")
	if minis.size() != 3:
		return
	var keys: Array = []
	for m in minis:
		keys.append(String(m.get_meta("art_key", "")))
		assert_true(inside(grect(m), square, 0.5), "%s is inside the 52 x 52 square" % m.name)
	for i in range(2):
		assert_lte(grect(minis[i]).end.x, grect(minis[i + 1]).position.x + 1.0, "side by side, left to right")
	assert_true(String(keys[0]).contains("rocket") and String(keys[1]).contains("firecracker") and String(keys[2]).contains("crane"), "Rocket, Firecracker, Crane in order (got %s)" % [keys])


func test_IR375_4_boosters_two_sections_with_red_headings_lines_rows_and_prices() -> void:
	for size_name in PRIMARY:
		var view: Node = await open_screen("how_to_play", "HowToPlayView", size_name)
		if view == null:
			return
		var page: Control = await _open_tab(view, 2)
		if page == null:
			return
		assert_null(page.find_child("BoostersFooter", true, false), "the old footer is gone")
		for h in [["BoostersPreHeading", "Before a level starts (from level 16)"], ["BoostersDuringHeading", "During a level"]]:
			var head: Node = find(page, String(h[0]))
			if head is Label:
				assert_eq((head as Label).text, String(h[1]))
				assert_eq((head as Label).get_theme_color("font_color"), UiKit.NUMBER_RED, "%s is red" % h[0])
				assert_lte((head as Label).get_theme_font_size("font_size"), UiKit.FONT_SMALL, "%s is small (OQ-399 f, AI provisional)" % h[0])
		assert_eq(text_of(find(page, "BoostersPreLevel")), PRE_LINE)
		assert_eq(text_of(find(page, "BoostersDuringLine")), DURING_LINE)
		var rows: Array[Control] = _rows(page)
		assert_eq(rows.size(), 7, "%s: 3 + 4 rows" % size_name)
		if rows.size() != 7:
			return
		var heading_y: float = grect(page.find_child("BoostersDuringHeading", true, false)).position.y
		for i in range(7):
			var row: Control = rows[i]
			var price: Node = row.find_child("PriceLabel", true, false)
			var coin: Node = row.find_child("PriceCoin", true, false)
			assert_true(price is Label and coin is TextureRect, "%s row %d: a price and a coin picture" % [size_name, i])
			if not (price is Label and coin is TextureRect):
				continue
			var want_price: int = int(PRE_ROWS[i][1]) if i < 3 else int(DURING_ROWS[i - 3][4])
			assert_eq((price as Label).text.strip_edges(), str(want_price), "%s row %d: price" % [size_name, i])
			assert_true((coin as TextureRect).texture != null and (coin as TextureRect).texture.resource_path.ends_with("ui_coin.png"), "the coin picture is ui_coin.png")
			var pr: Rect2 = grect(price)
			var cr: Rect2 = grect(coin)
			assert_false(pr.intersects(cr.grow(-1.0)), "%s row %d: the coin does not cover the number" % [size_name, i])
			assert_lt(absf(pr.get_center().y - cr.get_center().y), maxf(pr.size.y, cr.size.y), "%s row %d: coin beside the number" % [size_name, i])
			var joined: String = _norm(" ".join(all_texts(row)))
			if i < 3:
				assert_true(joined.contains(_norm(String(PRE_ROWS[i][0]))), "row %d names %s" % [i, PRE_ROWS[i][0]])
				assert_lt(grect(row).position.y, heading_y, "%s row %d is in the first section" % [size_name, i])
			else:
				var d: Array = DURING_ROWS[i - 3]
				assert_true(joined.contains(_norm(String(d[0]))), "row %d names %s" % [i, d[0]])
				assert_true(joined.contains(String(d[1])), "row %d names the hero %s" % [i, d[1]])
				assert_true(joined.contains("level %d" % int(d[2])), "row %d names level %d" % [i, d[2]])
				assert_true(joined.contains(String(d[3])), "row %d says '%s' (got '%s')" % [i, d[3], joined])
				assert_gt(grect(row).position.y, heading_y, "%s row %d is in the second section" % [size_name, i])
				var icon: Node = row.find_child("IconSlot", true, false)
				var tr: TextureRect = icon.find_child("*", true, false) as TextureRect if icon != null else null
				if icon != null:
					for n in icon.find_children("*", "TextureRect", true, false):
						tr = n as TextureRect
				assert_true(tr != null and tr.texture != null and tr.texture.resource_path.ends_with(String(d[5])), "row %d icon is assets/ui/%s" % [i, d[5]])


func test_IR375_5_the_model_holds_the_new_strings_and_the_prices() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/ui/how_to_play.json"))
	assert_true(data is Dictionary)
	if not data is Dictionary:
		return
	var d: Dictionary = data
	assert_eq(String(d.get("boosters_pre_level", "")), PRE_LINE)
	assert_eq(String(d.get("boosters_during_line", "")), DURING_LINE)
	assert_eq(String(d.get("boosters_pre_heading", "")), "Before a level starts (from level 16)")
	assert_eq(String(d.get("boosters_during_heading", "")), "During a level")
	assert_false(d.has("boosters_footer"), "the footer is replaced")
	var prices: Array = []
	for b in d.get("boosters", []):
		prices.append(int((b as Dictionary).get("price", -1)))
	assert_eq(prices, [100, 200, 150, 100], "prices from the GDD table, in the order of the rows")
	var pre: Array = d.get("pre_level_items", [])
	assert_eq(pre.size(), 3, "three pre-level items")
	for p in pre:
		assert_eq(int((p as Dictionary).get("price", 0)), MetaRules.PRE_BOOSTER_PRICE)
	var combos: Array = d.get("combos", [])
	assert_eq(combos.size(), 8)
	if combos.size() == 8:
		assert_eq((combos[0] as Dictionary).get("pictures"), ["special_rocket_row", "special_rocket_col"], "Rocket + Rocket: a row Rocket and a column Rocket")
		for c in combos:
			assert_eq(((c as Dictionary).get("pictures", []) as Array).size(), 2, "two pictures per combo row")
