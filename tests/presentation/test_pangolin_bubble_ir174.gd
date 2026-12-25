# GUT tests for IR-174 (owner round 8 item 8; wiring PROVISIONAL, OQ-259): only the FIRST pangolin freed in each level attempt shows the "Thank you!" bubble, drawn by one reused
# label, and only while the setting `pangolin_bubble` is on (default on). Every pangolin still rolls off; the goal word "freed" and the counts stay. The soul-fragment cocoon has no bubble.
# NEW API (tests/API_CONTRACT.md section 47.6; the save part is in tests/save_service/test_settings_ir174.gd):
#   AnimationSteps.build(events, before, after, allies_freed_before: int = 0, pangolin_bubble: bool = true)
#     each "ally_free" step gains "show_bubble": bool (true only for the first creature of the attempt, i.e. allies_freed_before == 0 and the first ally step of the move, and only when
#     pangolin_bubble is true); a step with show_bubble false has "line" "" and "bubble" 0.0; the roll fields (roll_to, roll_seconds, cell, blocks false) are unchanged.
#   AnimationQueue.play(events, before, board, allies_freed_before: int = 0, pangolin_bubble: bool = true)
#   GreyboxBoardView.bubble_label() -> Label    the ONE bubble label, made once per view (in setup), reused: text set, shown, hidden; never created during playback.
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const AS_PATH: String = "res://src/presentation/animation_steps.gd"


func _freed(x: int, y: int = 4) -> BoardEvent:
	var e: BoardEvent = BoardEvent.new("obstacle_cleared")
	e.cell = Vector2i(x, y)
	e.data = {"id": "OB07"}
	return e


func _has_flag_arg() -> bool:
	for m in (load(AS_PATH) as GDScript).get_script_method_list():
		if String(m.name) == "build":
			return (m.args as Array).size() >= 5
	return false


## The ally steps of a move that frees the given columns, after `before` creatures were freed earlier in the attempt.
func _allies(columns: Array, before: int, bubble_on: bool = true) -> Array:
	if not _has_flag_arg():
		fail_test("missing API: AnimationSteps.build(events, before, after, allies_freed_before, pangolin_bubble) (tests/API_CONTRACT.md section 47.6)")
		return []
	var b: BoardModel = BB.blank()
	var events: Array[BoardEvent] = []
	for x in columns:
		events.append(_freed(int(x)))
	var steps: Array = NA.script(AS_PATH).call("build", events, BoardSnapshot.piece_grid(b), b, before, bubble_on)
	var out: Array = []
	for s in steps:
		if s.type == "ally_free":
			out.append(s)
	return out


func _shown(steps: Array) -> Array:
	var out: Array = []
	for s in steps:
		out.append(bool(s.get("show_bubble", false)))
	return out


func test_IR174_three_pangolins_in_one_attempt_one_bubble_and_three_rolls() -> void:
	var shown: Array = []
	var rolls: int = 0
	var before: int = 0
	for x in [1, 4, 7]:
		var a: Array = _allies([x], before)
		assert_eq(a.size(), 1, "every freed pangolin has its ally step (the roll-off)")
		if a.size() != 1:
			return
		shown.append(bool(a[0].get("show_bubble", false)))
		assert_true(a[0].has("roll_to"), "and rolls")
		assert_false(bool(a[0].blocks), "never blocks play")
		rolls += 1
		if bool(a[0].get("show_bubble", false)):
			assert_eq(a[0].line, "Thank you!", "the line is always Thank you!")
			assert_between(float(a[0].bubble), 0.7, 0.9, "about 0.8 s")
		else:
			assert_eq(a[0].line, "", "no line without a bubble")
			assert_eq(float(a[0].bubble), 0.0)
		before += 1
	assert_eq(shown, [true, false, false], "only the first of the attempt")
	assert_eq(rolls, 3)


func test_IR174_a_retry_counts_from_the_first_again() -> void:
	var a: Array = _allies([2], 0)
	assert_eq(_shown(a), [true], "a new attempt: the first pangolin shows the bubble")


func test_IR174_two_freed_in_one_move_only_the_first_in_event_order_shows_it() -> void:
	var a: Array = _allies([1, 7], 0)
	assert_eq(a.size(), 2, "two ally steps, two rolls")
	assert_eq(_shown(a), [true, false], "exactly one bubble, on the first in event order")
	if a.size() == 2:
		assert_eq([a[0].roll_to, a[1].roll_to], ["left", "right"])
	assert_eq(_shown(_allies([1, 7], 1)), [false, false], "and none when one was freed earlier in the attempt")


func test_IR174_with_the_setting_off_no_pangolin_has_a_bubble_but_all_roll() -> void:
	var a: Array = _allies([1, 7], 0, false)
	assert_eq(a.size(), 2, "both still roll off")
	assert_eq(_shown(a), [false, false], "no bubble at all")
	for s in a:
		assert_eq(String(s.line), "")
		assert_true(s.has("roll_to"))
	assert_eq(_shown(_allies([3], 0, false)), [false], "not even the first")


func test_IR174_the_goal_word_is_still_freed() -> void:
	var r: Variant = NA.call_static(self, "res://src/presentation/goal_hud.gd", "progress_text", ["OB07", 3, 24])
	assert_eq(String(r) if r != null else "", "3 / 24 freed")


func test_IR174_the_cocoon_of_level_26_has_no_bubble_and_no_roll() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.add_content("OB07", 4, 4, 1, 1, 1, true)
	BB.put(board, "R", [[3, 5], [3, 6], [2, 4]])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 4), Vector2i(3, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	for s in steps:
		assert_ne(s.type, "ally_free", "no ally step for a cocoon")


func test_IR174_one_reused_label_in_the_view_none_made_while_pangolins_are_freed() -> void:
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	var board: BoardModel = BB.blank()
	view.setup(board)
	if not view.has_method("bubble_label"):
		fail_test("missing API: GreyboxBoardView.bubble_label (tests/API_CONTRACT.md section 47.6)")
		return
	var label: Label = view.bubble_label()
	assert_not_null(label, "the view made its one bubble label")
	if label == null:
		return
	var labels_before: int = view.find_children("*", "Label", true, false).size()
	assert_eq(labels_before, 1, "exactly one Label in the view before any pangolin")
	var nodes_before: int = view.find_children("*", "", true, false).size()
	for x in [1, 4, 7]:
		var steps: Array = _allies([x], 0 if x == 1 else 1)
		if steps.is_empty():
			return
		view.play_step(steps[0])
		assert_eq(view.find_children("*", "Label", true, false).size(), 1, "column %d: still one Label (no node per pangolin)" % x)
		assert_eq(view.bubble_label(), label, "column %d: the same label object" % x)
		if x == 1:
			assert_true(label.visible, "the first pangolin shows the bubble")
			assert_eq(label.text, "Thank you!")
	assert_eq(view.find_children("*", "Label", true, false).size(), labels_before, "the view holds one bubble label before and after 3 pangolins")
	assert_lte(view.find_children("*", "", true, false).size(), nodes_before + 3, "only the three rolling pictures were added, no bubble node")


func test_IR174_the_screen_passes_the_setting_to_the_queue() -> void:
	var queue_src: String = FileAccess.get_file_as_string("res://src/presentation/animation_queue.gd")
	assert_true(queue_src.contains("pangolin_bubble"), "AnimationQueue takes the flag")
	var scene_src: String = FileAccess.get_file_as_string("res://scenes/greybox/greybox.gd")
	assert_true(scene_src.contains("setting(\"pangolin_bubble\")"), "the screen reads settings.pangolin_bubble from the save")


func test_IR174_a_pangolin_without_a_bubble_leaves_the_label_hidden() -> void:
	var view: GreyboxBoardView = GreyboxBoardView.new()
	add_child_autofree(view)
	view.setup(BB.blank())
	if not view.has_method("bubble_label"):
		fail_test("missing API: GreyboxBoardView.bubble_label (tests/API_CONTRACT.md section 47.6)")
		return
	var steps: Array = _allies([4], 2)   # the third creature of the attempt
	if steps.is_empty():
		return
	view.play_step(steps[0])
	assert_false((view.bubble_label() as Label).visible, "the label stays hidden")
	var off: Array = _allies([4], 0, false)   # setting off
	view.play_step(off[0])
	assert_false((view.bubble_label() as Label).visible, "and with the setting off even the first has none")
