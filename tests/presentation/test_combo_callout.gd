# GUT tests for ComboCallout (GDD Feel: "Great!" / "Amazing!" / "Legendary!" at 3 / 5 / 8 cascades, handoff section 19).
# Cascade wave = one or more "match" events after the board has fallen since the previous match (or the
# start of the list); the player's own first match and anything after a "win" event are not counted.
# Check: run the GUT suite. Needs src/presentation/combo_callout.gd (godot-engineer).
extends GutTest

const BB = preload("res://tests/helpers/board_builder.gd")
const EU = preload("res://tests/helpers/event_utils.gd")


func _ev(type: String) -> BoardEvent:
	return BoardEvent.new(type)


func _list(types: Array) -> Array[BoardEvent]:
	var out: Array[BoardEvent] = []
	for t in types:
		out.append(_ev(String(t)))
	return out


# --- cascade_count ---

func test_no_events_is_zero() -> void:
	assert_eq(_cc("cascade_count", [] as Array[BoardEvent]), 0)


func test_the_players_own_match_is_not_a_cascade() -> void:
	assert_eq(_cc("cascade_count", _list(["swap", "match", "clear", "fall", "refill"])), 0)


func test_one_cascade_after_the_players_match() -> void:
	var ev: Array[BoardEvent] = _list(["swap", "match", "clear", "fall", "refill", "match", "clear", "fall", "refill"])
	assert_eq(_cc("cascade_count", ev), 1)


func test_three_cascades() -> void:
	var ev: Array[BoardEvent] = _list(["swap", "match", "clear"])
	for i in range(3):
		ev.append_array(_list(["fall", "refill", "match", "clear"]))
	ev.append_array(_list(["fall", "refill"]))
	assert_eq(_cc("cascade_count", ev), 3)


func test_several_matches_in_one_wave_count_once() -> void:
	var ev: Array[BoardEvent] = _list(["swap", "match", "clear", "fall", "refill",
		"match", "clear", "match", "clear", "match", "clear", "fall", "refill"])
	assert_eq(_cc("cascade_count", ev), 1)


func test_special_created_and_hits_between_matches_do_not_split_a_wave() -> void:
	var ev: Array[BoardEvent] = _list(["swap", "match", "clear", "fall", "refill",
		"match", "clear", "special_created", "match", "clear", "fall", "refill"])
	assert_eq(_cc("cascade_count", ev), 1)


func test_a_tap_with_no_match_then_a_cascade() -> void:
	var ev: Array[BoardEvent] = _list(["rocket_fire", "clear", "fall", "refill", "match", "clear", "fall", "refill"])
	assert_eq(_cc("cascade_count", ev), 1, "matches after a fall are cascade matches")


func test_events_after_win_are_not_counted() -> void:
	var ev: Array[BoardEvent] = _list(["swap", "match", "clear", "fall", "refill", "match", "clear", "win",
		"rocket_fire", "clear", "fall", "refill", "match", "clear", "fall", "refill", "match", "clear"])
	assert_eq(_cc("cascade_count", ev), 1)


func test_win_straight_after_the_players_match() -> void:
	assert_eq(_cc("cascade_count", _list(["swap", "match", "clear", "win", "fall", "refill", "match"])), 0)


func test_real_resolver_chain_counts_at_least_one_cascade() -> void:
	# Swap (2,3)<->(2,4) makes R R R in row 3; column 0 (G G _ G) then falls into G G G.
	var board: BoardModel = BB.from_rows([
		". . . . .",
		"G . . . .",
		"G . . . .",
		"R R Y . .",
		"G . R . .",
	], 7)
	var ev: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 3), Vector2i(2, 4))
	var matches: int = EU.count(ev, "match")
	assert_gte(matches, 2, "the player's match plus the column cascade")
	var n: int = _cc("cascade_count", ev)
	assert_gte(n, 1)
	assert_lte(n, matches - 1, "the first match is the player's")


# --- word_key ---

func test_word_key_thresholds() -> void:
	for n in [0, 1, 2]:
		assert_eq(_cc("word_key", n), "", "%d cascades" % n)
	for n in [3, 4]:
		assert_eq(_cc("word_key", n), "UI_COMBO_GREAT", "%d cascades" % n)
	for n in [5, 6, 7]:
		assert_eq(_cc("word_key", n), "UI_COMBO_AMAZING", "%d cascades" % n)
	for n in [8, 9, 20, 100]:
		assert_eq(_cc("word_key", n), "UI_COMBO_LEGENDARY", "%d cascades" % n)


func test_word_key_negative_is_empty() -> void:
	assert_eq(_cc("word_key", -1), "")


func test_word_keys_exist_in_ui_art() -> void:
	for n in [3, 5, 8]:
		var wk: String = _cc("word_key", n)
		assert_true(UiArt.TEXTURES.has(wk), "%s is a UiArt key" % wk)
		if wk == "UI_COMBO_LEGENDARY" and _legendary_missing():
			pending(WAIT)
			continue
		assert_true(UiArt.has_art(wk))


# --- display_size ---

func test_default_height_is_204() -> void:   # was 170; owner decision 20 Dec 2026 (20% bigger)
	assert_eq(_height(), 204.0)


func test_display_size_keeps_the_aspect_at_the_given_height() -> void:
	var sizes: Dictionary = {
		"UI_COMBO_GREAT": Vector2(716, 295), "UI_COMBO_AMAZING": Vector2(1012, 356),
	}
	for key in sizes:
		var src: Vector2 = sizes[key]
		var s: Vector2 = _cc3("display_size", String(key), 170.0, 100000.0)
		assert_almost_eq(s.y, 170.0, 0.01, "%s height" % key)
		assert_almost_eq(s.x, src.x * 170.0 / src.y, 0.01, "%s width" % key)


func test_all_three_words_share_one_height() -> void:
	for h in [100.0, 170.0, 200.0]:
		for key in ["UI_COMBO_GREAT", "UI_COMBO_AMAZING", "UI_COMBO_LEGENDARY"]:
			if key == "UI_COMBO_LEGENDARY" and _legendary_missing():
				pending(WAIT)
				continue
			assert_almost_eq(_cc3("display_size", key, h, 100000.0).y, h, 0.01)


func test_display_size_unknown_key_is_zero() -> void:
	assert_eq(_cc3("display_size", "", 170.0, 1080.0), Vector2.ZERO)
	assert_eq(_cc3("display_size", "UI_NOPE", 170.0, 1080.0), Vector2.ZERO)


const PATH: String = "res://src/presentation/combo_callout.gd"


# ComboCallout is reached through load() so a missing file fails these tests instead of hiding the whole file.
func _script() -> GDScript:
	if not ResourceLoader.exists(PATH):
		fail_test("src/presentation/combo_callout.gd does not exist yet")
		return null
	return load(PATH) as GDScript


func _cc(method: String, a: Variant, b: Variant = null) -> Variant:
	var sc: GDScript = _script()
	if sc == null or not sc.has_method(method):
		fail_test("ComboCallout.%s is missing" % method)
		return 0 if method == "cascade_count" else ("" if method == "word_key" else Vector2.ZERO)
	return sc.call(method, a) if b == null else sc.call(method, a, b)


func _height() -> float:
	var sc: GDScript = _script()
	if sc == null:
		return -1.0
	return float(sc.get_script_constant_map().get("HEIGHT", -1.0))


const WAIT: String = "waiting for ui_combo_legendary.png from the art branch"


func _legendary_missing() -> bool:
	return not ResourceLoader.exists("res://assets/ui/kit/ui_combo_legendary.png")


func _cc3(method: String, a: Variant, b: Variant, c: Variant) -> Variant:
	var sc: GDScript = _script()
	if sc == null or not sc.has_method(method):
		fail_test("ComboCallout.%s is missing" % method)
		return Vector2.ZERO
	return sc.call(method, a, b, c)


# --- owner decision 20 Dec 2026 (second round): UI_COMBO_FESTIVAL is now UI_COMBO_LEGENDARY; width cap 85% ---

func test_legendary_key_replaces_festival() -> void:
	assert_eq(UiArt.TEXTURES.get("UI_COMBO_LEGENDARY", ""), "res://assets/ui/kit/ui_combo_legendary.png")
	assert_false(UiArt.TEXTURES.has("UI_COMBO_FESTIVAL"), "no Festival key remains")
	for w in _script().get_script_constant_map().get("WORDS", []):
		assert_ne(String(w.key), "UI_COMBO_FESTIVAL")


func test_fit_size_caps_the_width_at_85_percent_of_the_view() -> void:
	var s: Vector2 = _cc3("fit_size", Vector2(3200, 1000), 204.0, 540.0)   # 3.2:1 picture
	assert_almost_eq(s.x, 459.0, 0.01, "540 * 0.85")
	assert_almost_eq(s.y, 459.0 / 3.2, 0.01, "height shrinks to keep the shape")


func test_fit_size_leaves_a_narrow_picture_alone() -> void:
	var s: Vector2 = _cc3("fit_size", Vector2(2.0, 1.0), 204.0, 1080.0)
	assert_almost_eq(s.x, 408.0, 0.01)
	assert_almost_eq(s.y, 204.0, 0.01)


func test_display_size_caps_the_width_on_a_narrow_view() -> void:
	var s: Vector2 = _cc3("display_size", "UI_COMBO_AMAZING", 204.0, 540.0)   # 1012 x 356 at 204 is 580 wide
	assert_almost_eq(s.x, 459.0, 0.01)
	assert_almost_eq(s.y, 459.0 * 356.0 / 1012.0, 0.01)


func test_legendary_picture_loads_when_it_arrives() -> void:
	if _legendary_missing():
		pending(WAIT)
		return
	assert_true(UiArt.has_art("UI_COMBO_LEGENDARY"))
	var tex: Texture2D = load("res://assets/ui/kit/ui_combo_legendary.png") as Texture2D
	assert_eq(tex.get_width(), 1024, "legendary width")
	assert_eq(tex.get_height(), 318, "legendary height")
	var s: Vector2 = _cc3("display_size", "UI_COMBO_LEGENDARY", 204.0, 1080.0)
	assert_true(s.x <= 1080.0 * 0.85 + 0.01)
