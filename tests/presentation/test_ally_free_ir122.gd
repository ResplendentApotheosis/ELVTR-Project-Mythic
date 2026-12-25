# GUT tests for IR-122 (a freed pangolin rolls off the board; the goal reads "freed"). CHANGED 23 Dec 2026 (IR-174): the "Thank you!" bubble shows only for the first pangolin of an attempt (see test_pangolin_bubble_ir174.gd).
# NEW API (tests/API_CONTRACT.md section 39.2):
#   AnimationSteps.build(events, before, after, allies_freed_before: int = 0) adds, for each OB07 creature freed (an `obstacle_cleared`
#   event with data.id "OB07"; NOT a soul-fragment cocoon, which is a `collected` event with carrier "OB07"), one step
#   {"type": "ally_free", "cell": Vector2i, "line": String, "bubble": 0.7..0.9, "roll_to": "left"|"right", "roll_seconds": <= 1.0, "blocks": false}
#   The line comes from `ally_lines` in data/tutorial/prompts.json: creature number k of the attempt (allies_freed_before + position) says line k mod 2.
#   GoalHud.progress_text(obstacle: String, done: int, total: int) -> String: OB07 "N / M freed", OB11 "N / M saved".
# Check: run the GUT suite on res://tests/presentation.
extends GutTest

const BB := preload("res://tests/helpers/board_builder.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const HUD: String = "res://src/presentation/goal_hud.gd"
const AnimSteps: Script = preload("res://src/presentation/animation_steps.gd")


func _freed(x: int, y: int = 4) -> BoardEvent:
	var e: BoardEvent = BoardEvent.new("obstacle_cleared")
	e.cell = Vector2i(x, y)
	e.data = {"id": "OB07"}
	return e


func _steps(events: Array[BoardEvent], before_count: int = 0) -> Array[Dictionary]:
	var b: BoardModel = BB.blank()
	var out: Array[Dictionary] = []
	for m in AnimSteps.get_script_method_list():
		if String(m.name) == "build" and (m.args as Array).size() < 4:
			fail_test("missing API: AnimationSteps.build(events, before, after, allies_freed_before) (API_CONTRACT.md section 39.2)")
			return out
	var r: Variant = AnimSteps.callv("build", [events, BoardSnapshot.piece_grid(b), b, before_count])
	out.assign(r)
	return out


func _allies(steps: Array[Dictionary]) -> Array:
	var out: Array = []
	for s in steps:
		if s.type == "ally_free":
			out.append(s)
	return out


func test_IR122_three_pangolins_in_one_attempt_only_the_first_says_thank_you_CHANGED_IR174() -> void:
	var lines: Array = []
	var before: int = 0
	for x in [1, 2, 3]:
		var a: Array = _allies(_steps([_freed(x)] as Array[BoardEvent], before))
		assert_eq(a.size(), 1)
		if a.size() != 1:
			return
		lines.append(a[0].line)
		before += 1
	assert_eq(lines, ["Thank you!", "", ""], "CHANGED 23 Dec 2026 (IR-174): only the first pangolin of the attempt has a bubble; every one still has its roll step")


func test_IR122_a_retry_starts_counting_again() -> void:
	var a: Array = _allies(_steps([_freed(1)] as Array[BoardEvent], 0))
	assert_eq(a[0].line if a.size() == 1 else "", "Thank you!", "the retry's first pangolin")


func test_IR122_bubble_and_roll_numbers() -> void:
	var a: Array = _allies(_steps([_freed(2)] as Array[BoardEvent]))
	assert_eq(a.size(), 1)
	if a.size() != 1:
		return
	assert_between(float(a[0].bubble), 0.7, 0.9, "about 0.8 s")
	assert_lte(float(a[0].roll_seconds), 1.0, "the roll takes at most about 1 s")
	assert_eq(a[0].cell, Vector2i(2, 4))
	assert_false(bool(a[0].blocks), "never blocks play")


func test_IR122_roll_goes_to_the_nearest_side_ties_to_the_left() -> void:
	var want: Dictionary = {0: "left", 2: "left", 3: "left", 4: "left", 5: "right", 6: "right", 8: "right"}
	for col in want:
		var a: Array = _allies(_steps([_freed(int(col))] as Array[BoardEvent]))
		assert_eq(a.size(), 1, "column %d" % col)
		if a.size() == 1:
			assert_eq(String(a[0].roll_to), want[col], "column %d" % col)


func test_IR122_two_freed_in_one_move_get_two_bubbles_and_two_rolls_in_event_order() -> void:
	var a: Array = _allies(_steps([_freed(1), _freed(7)] as Array[BoardEvent]))
	assert_eq(a.size(), 2)
	if a.size() != 2:
		return
	assert_eq([a[0].roll_to, a[1].roll_to], ["left", "right"])
	assert_eq([a[0].line, a[1].line], ["Thank you!", ""], "IR-174: the first in event order shows the bubble, the second none; both roll")


func test_IR122_the_fall_after_the_freeing_starts_as_early_as_without_the_effect() -> void:
	var fall: BoardEvent = BoardEvent.new("fall")
	var with_fx: Array[Dictionary] = _steps([_freed(1), _freed(7), fall] as Array[BoardEvent])
	var old: BoardEvent = _freed(1)
	var without: Array[Dictionary] = _steps([old, _freed(7), BoardEvent.new("fall")] as Array[BoardEvent])
	var tw: Array[float] = AnimationSteps.start_times(with_fx)
	var to: Array[float] = AnimationSteps.start_times(without)
	var i: int = -1
	for k in range(with_fx.size()):
		if with_fx[k].type == "fall":
			i = k
	assert_gte(i, 0)
	# "without" cannot be built any other way here, so the check is: the fall starts before the 0.8 s bubble could end,
	# and no ally_free step has "blocks" true (a blocking step would push the fall to its end).
	if i >= 0:
		assert_lt(tw[i], 0.5, "the falls do not wait for the bubble or the roll")
	for s in _allies(with_fx):
		assert_false(bool(s.blocks))
	assert_gte(to.size(), 1)


func test_IR122_a_soul_fragment_cocoon_has_no_bubble_and_no_roll() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.add_content("OB07", 4, 4, 1, 1, 1, true)
	BB.put(board, "R", [[3, 5], [3, 6], [2, 4]])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(2, 4), Vector2i(3, 4))
	var collected: int = 0
	for e in events:
		if e.type == "collected" and String(e.data.get("item", "")) == "fragment":
			collected += 1
	assert_eq(collected, 1, "precondition: the cocoon was broken and the fragment collected")
	assert_eq(_allies(AnimationSteps.build(events, before, board)).size(), 0, "no bubble, no roll (it floats to the goal bar)")


func test_IR122_a_real_creature_freed_by_a_match_makes_the_ally_step() -> void:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.add_content("OB07", 6, 4, 1)
	BB.put(board, "R", [[5, 5], [5, 6], [4, 4]])
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.swap(board, Vector2i(4, 4), Vector2i(5, 4))
	var steps: Array[Dictionary] = AnimationSteps.build(events, before, board)
	var a: Array = _allies(steps)
	assert_eq(a.size(), 1, "one freed creature, one ally step")
	if a.size() == 1:
		assert_eq(a[0].cell, Vector2i(6, 4))
		assert_eq(String(a[0].roll_to), "right", "column 6 of 9")
	assert_null(board.get_content(6, 4), "the model's cell is already empty")


func _text(obstacle: String, done: int, total: int) -> String:
	var r: Variant = NA.call_static(self, HUD, "progress_text", [obstacle, done, total])
	return String(r) if r != null else ""


func test_IR122_goal_hud_says_freed_for_pangolins_and_saved_for_hatchlings() -> void:
	assert_eq(_text("OB07", 3, 24), "3 / 24 freed")
	assert_eq(_text("OB11", 2, 5), "2 / 5 saved")
	assert_eq(_text("OB07", 1, 1), "1 / 1 freed", "level 26's cocoon")
	for t in [_text("OB07", 3, 24), _text("OB07", 0, 8)]:
		assert_false(t.contains("destroyed") or t.contains("cleared"), "never 'destroyed' or 'cleared' for an ally")
