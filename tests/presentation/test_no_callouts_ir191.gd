# GUT tests for IR-191 (owner round 10 item 5, 24 Dec 2026; CONTRADICTS the GDD Feel row "Combo callouts", OQ-273): the words "Great!", "Amazing!" and "Legendary!" never show at any cascade count (3, 5, 8+),
# as text or as a picture; the level-won banner stays; the cascade counter (logic) stays. OQ-273 default: only these three words go; hero quips are not touched.
# NEW API (tests/API_CONTRACT.md section 49.5): ComboCallout.word_key(n) returns "" for every n; ComboCallout.shown_total (static var, int) counts every word that was ever made visible and stays 0;
#   ComboCallout.show_word(key, centre) shows nothing (any key), is_showing() stays false; GreyboxScene._show_combo_word() shows nothing even if _combo_key were set.
# Check: run res://tests/presentation/test_no_callouts_ir191.gd.
extends GutTest

const R9 := preload("res://tests/helpers/round9.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const WORDS: Array[String] = ["Great!", "Amazing!", "Legendary!"]
const PICTURES: Array[String] = ["ui_combo_great", "ui_combo_amazing", "ui_combo_legendary"]


func _events(cascades: int) -> Array[BoardEvent]:
	var out: Array[BoardEvent] = []
	for t in ["swap", "match", "clear"]:
		out.append(BoardEvent.new(t))
	for i in range(cascades):
		for t in ["fall", "refill", "match", "clear"]:
			out.append(BoardEvent.new(t))
	for t in ["fall", "refill"]:
		out.append(BoardEvent.new(t))
	return out


## Every visible node under `root` that shows one of the three words (Label / Button text) or one of the three word pictures.
func _word_nodes(root: Node) -> Array[String]:
	var found: Array[String] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
			continue
		if n is Label and WORDS.has((n as Label).text.strip_edges()):
			found.append("%s text %s" % [n.name, (n as Label).text])
		if n is TextureRect and (n as TextureRect).texture != null:
			var path: String = (n as TextureRect).texture.resource_path
			for p in PICTURES:
				if path.contains(p):
					found.append("%s picture %s" % [n.name, path])
		if n is Sprite2D and (n as Sprite2D).texture != null:
			for p in PICTURES:
				if (n as Sprite2D).texture.resource_path.contains(p):
					found.append("%s sprite %s" % [n.name, p])
	return found


func test_IR191_T1_no_word_at_3_5_or_8_cascades_and_the_cascade_counter_is_unchanged() -> void:
	for n in [3, 5, 8, 12]:
		var ev: Array[BoardEvent] = _events(n)
		assert_eq(ComboCallout.cascade_count(ev), n, "the cascade counter still counts %d (logic)" % n)
		assert_eq(ComboCallout.word_key(ComboCallout.cascade_count(ev)), "", "%d cascades: no word is chosen" % n)


func test_IR191_T1b_showing_any_word_key_makes_nothing_visible() -> void:
	var node: ComboCallout = ComboCallout.new()
	node.size = Vector2(1080, 1920)
	add_child_autofree(node)
	await get_tree().process_frame
	for key in ["UI_COMBO_GREAT", "UI_COMBO_AMAZING", "UI_COMBO_LEGENDARY"]:
		node.show_word(key, Vector2(540, 900))
		await get_tree().process_frame
		assert_false(node.is_showing(), "%s: nothing is showing" % key)
		assert_eq(_word_nodes(node), [] as Array[String], "%s: no text or picture of the words is visible" % key)
	var total: Variant = (ComboCallout as GDScript).get("shown_total")
	if total == null:
		fail_test("missing API: ComboCallout.shown_total (tests/API_CONTRACT.md section 49.5)")
	else:
		assert_eq(int(total), 0, "the counter of shown words stays 0")


func test_IR191_T3_a_word_key_leaked_into_the_board_screen_still_shows_nothing() -> void:
	var made: Dictionary = await R9.open_scene(self, 1)
	var scene: Control = made.scene
	var callout: Node = scene.get("combo_callout")
	assert_not_null(callout, "the board screen has its callout layer or none at all")
	# leak a key as an old code path would: the scene must still show nothing
	scene.set("_combo_key", "UI_COMBO_LEGENDARY")
	scene.call("_show_combo_word")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(_word_nodes(scene), [] as Array[String], "no word anywhere on the board screen")
	if callout != null:
		assert_false(callout.call("is_showing"), "is_showing() is false")
	assert_eq(String(scene.get("_combo_key")), "", "and the key was consumed")
	# a few more frames: still nothing
	var shown: int = 0
	for i in range(8):
		shown += _word_nodes(scene).size()
		await get_tree().process_frame
	assert_eq(shown, 0)
	R9.cleanup(made.path)


func test_IR191_T4_the_screen_scan_finds_no_visible_node_of_the_callout_type() -> void:
	var made: Dictionary = await R9.open_scene(self, 1)
	var scene: Control = made.scene
	var visible_callouts: int = 0
	var stack: Array[Node] = [scene]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is ComboCallout and (n as ComboCallout).is_visible_in_tree() and (n as ComboCallout).is_showing():
			visible_callouts += 1
	assert_eq(visible_callouts, 0, "no callout node is visible")
	R9.cleanup(made.path)


func test_IR191_T2_the_level_won_banner_stays() -> void:
	var made: Dictionary = await R9.open_scene(self, 1)
	var scene: Control = made.scene
	var popups: Node = scene.get("popups")
	assert_not_null(popups)
	var found: bool = false
	var stack: Array[Node] = [popups]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is Label and (n as Label).text == "Level won!":
			found = true
	assert_true(found, "the level-won panel still holds its 'Level won!' title")
	assert_not_null(popups.get("win_hero"), "and its hero picture")
	R9.cleanup(made.path)


func test_IR191_T5_no_code_path_creates_a_word_for_a_cascade() -> void:
	# the move code must not choose a word any more: the line that sets _combo_key from word_key is gone or yields ""
	var src: String = FileAccess.get_file_as_string("res://scenes/greybox/greybox.gd")
	var shows: int = src.count("combo_callout.show_word(")
	if shows > 0:
		# allowed only behind the empty key guard that word_key now guarantees
		assert_true(src.contains("if key == \"\""), "a show_word call must sit behind the empty-key guard")
	var sc: String = FileAccess.get_file_as_string("res://src/presentation/combo_callout.gd")
	assert_false(sc.contains("\"UI_COMBO_GREAT\"") and sc.contains("\"at\": 3"), "the table that maps 3 / 5 / 8 cascades to a word is gone")
