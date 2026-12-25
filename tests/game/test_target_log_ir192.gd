# CHANGED 24 Dec 2026 (IR-196 narrowed): a plain Crane logs rule=IR-49 (T1); a Crane carrying a Rocket or Firecracker logs rule=IR-196 with value, goal_scores, tie and old_rule_pick (T6).
# GUT tests for IR-192 (owner round 10 item 6, 24 Dec 2026; a LOG ONLY, the aim itself is OQ-271): every special that fires writes one line
#   TARGET level=<id> move=<n> kind=<rocket_row|rocket_col|firecracker|crane|orb_tap|finale_rocket|orb_converted> from=<x,y> area=<cells> goal_hits=<k> goal_hits_top3=<m> rule=<...> goals_left_top3=<count>
# "top" = rows 0 to 2. Nothing about targeting changes: the board, events and goals equal a run without the log (OQ-271 Option A).
# NEW API (tests/API_CONTRACT.md section 49.6): TargetLog (src/game/target_log.gd, class_name TargetLog, all static):
#   lines_for(board: BoardModel, events: Array[BoardEvent], level_id: int, move_no: int) -> Array[String]   (board = the board AFTER the move; READ ONLY; goals_left_top3 counted on it)
#   write(board, events, level_id, move_no) -> Array[String]   prints each line (one print call per line) and returns them;  top_reach(lines: Array) -> int  (lines with goal_hits_top3 > 0)
#   report(lines: Array) -> String   contains "<k> of <n>" (specials that reached a top-row goal obstacle)
# Questions for rules-keeper (IR-192 text): the shrine (3,2) is in row 2, so a Crane landing on it would count in goal_hits_top3, yet test 1 says goal_hits_top3 0; test 2 says 4 while the shrine
#   is also on row 2. These tests only require the rule, kind, from and "goal_hits_top3 >= 4" where the text is clear (see the comments).
# Check: run res://tests/game/test_target_log_ir192.gd.
extends GutTest

const R3 := preload("res://tests/helpers/round3.gd")
const R8 := preload("res://tests/helpers/round8.gd")
const R9 := preload("res://tests/helpers/round9.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const TL: String = "res://src/game/target_log.gd"
const NA := preload("res://tests/helpers/new_api.gd")

var _warned: bool = false


## CHANGED 25 Dec 2026 (IR-212, IR-206): built from a fixture copy of the old level 11 shape with a harvest cart (2 R tied, no hp) instead of the shrine, never from levels/ (step 3 reworks those).
func _level11(seed_value: int = 1) -> BoardModel:
	var att: LevelAttempt = LevelLoader.load_file("res://tests/level_loader/fixtures/cart_shape_level.json", {"seed": seed_value})
	att.board.moves = maxi(att.board.moves, 5)
	return att.board


func _lines(board: BoardModel, events: Array[BoardEvent], move_no: int = 1) -> Array:
	if not NA.has_fn(TL, "lines_for"):
		if not _warned:
			_warned = true
			fail_test("missing API: TargetLog.lines_for (tests/API_CONTRACT.md section 49.6)")
		return []
	return NA.script(TL).call("lines_for", board, events, 11, move_no)


func _num(line: String, key: String) -> int:
	var re: RegEx = RegEx.new()
	re.compile("(?:^| )%s=(\\d+)" % key)
	var m: RegExMatch = re.search(line)
	return int(m.get_string(1)) if m != null else -1


func _tap_special(kind: String, color: String, cell: Vector2i) -> Dictionary:
	var b: BoardModel = _level11()
	b.set_piece(cell.x, cell.y, kind, color)
	var events: Array[BoardEvent] = MatchResolver.tap(b, cell)
	return {"board": b, "events": events}


# RESTORED 24 Dec 2026 (IR-196 narrowed to carried specials): a plain Crane on Level 11 still goes to the shrine by IR-49 (fewest hits left) and logs rule=IR-49 goal=OB05 hits_left=2.
# The four new fields are not required for a plain Crane; test T6 covers the carried special.
func test_IR192_T1_a_plain_crane_on_level_11_logs_the_shrine_as_its_goal_by_ir_49() -> void:
	var r: Dictionary = _tap_special("crane", "R", Vector2i(4, 6))
	var lines: Array = _lines(r.board, r.events)
	assert_eq(lines.size(), 1, "one TARGET line for one Crane")
	if lines.is_empty():
		return
	var l: String = lines[0]
	assert_true(l.begins_with("TARGET "), "starts with TARGET")
	for needle in ["level=11", "move=1", "kind=crane", "from=4,6", "rule=IR-49", "goal=OB05", "hits_left=2", "area=", "goal_hits=", "goal_hits_top3=", "goals_left_top3="]:
		assert_true(l.contains(needle), "the line holds '%s': %s" % [needle, l])


func test_IR192_T2_a_row_rocket_tapped_by_the_player_logs_rule_player_and_its_row() -> void:
	var r: Dictionary = _tap_special("rocket_row", "R", Vector2i(5, 2))
	var lines: Array = _lines(r.board, r.events)
	var fires: int = 0
	for e in r.events:
		if e.type == "rocket_fire":
			fires += 1
	assert_gte(fires, 1, "the Rocket at (4,2) fires when tapped (a row Rocket on Level 11 row 2)")
	assert_eq(lines.size(), fires, "one line per fire")
	if lines.is_empty():
		return
	var l: String = lines[0]
	for needle in ["kind=rocket_row", "from=5,2", "rule=player"]:
		assert_true(l.contains(needle), "the line holds '%s': %s" % [needle, l])
	assert_gte(_num(l, "goal_hits"), 4, "at least the 4 brambles of row 2 (0,2) (1,2) (7,2) (8,2): %s" % l)
	assert_gte(_num(l, "goal_hits_top3"), 4, "and they are all in the top rows: %s" % l)


func test_IR192_T3_a_finale_rocket_on_level_11_logs_the_seeded_draw() -> void:
	var b: BoardModel = _level11()
	b.moves = 1
	var events: Array[BoardEvent] = MatchResolver.fire_finale(b, ["rocket_row"], [Vector2i(4, 6)])
	var lines: Array = _lines(b, events)
	assert_gte(lines.size(), 1, "the finale Rocket's fire is logged")
	if lines.is_empty():
		return
	var l: String = lines[0]
	assert_true(l.contains("kind=finale_rocket"), l)
	assert_true(l.contains("rule=IR-16 draw"), "its cell and direction come from the seeded draw: %s" % l)
	assert_true(l.contains("goals_left_top3="), l)
	assert_true(l.contains("from=4,6") or l.contains("from="), "the cell is logged")


func test_IR192_T4_ten_fires_give_ten_lines_a_report_and_change_nothing() -> void:
	var cells: Array = [Vector2i(5, 2), Vector2i(4, 4), Vector2i(3, 5), Vector2i(5, 6), Vector2i(5, 7), Vector2i(2, 1), Vector2i(6, 1), Vector2i(4, 0), Vector2i(3, 7), Vector2i(5, 3)]
	var all_lines: Array = []
	var with_log: BoardModel = _level11(5)
	var without: BoardModel = _level11(5)
	for i in range(cells.size()):
		var c: Vector2i = cells[i]
		var kind: String = "rocket_row" if i % 2 == 0 else "rocket_col"
		with_log.set_piece(c.x, c.y, kind, "R")
		without.set_piece(c.x, c.y, kind, "R")
		var ev_a: Array[BoardEvent] = MatchResolver.tap(with_log, c)
		var ev_b: Array[BoardEvent] = MatchResolver.tap(without, c)
		var lines: Array = _lines(with_log, ev_a, i + 1)
		var fires: int = 0
		for e in ev_a:
			if e.type == "rocket_fire" and e.cell == c:
				fires += 1
		assert_gte(lines.size(), 1, "fire %d logged" % i)
		all_lines.append_array(lines)
		assert_eq(JM.sig(ev_a), JM.sig(ev_b), "fire %d: the events equal a run without the log" % i)
	assert_eq(R8.model_hash(with_log), R8.model_hash(without), "the board, goals and random state equal a run without the log")
	if all_lines.is_empty() or not NA.has_fn(TL, "report"):
		fail_test("missing API: TargetLog.report / top_reach (tests/API_CONTRACT.md section 49.6)")
		return
	var reach: int = int(NA.script(TL).call("top_reach", all_lines))
	assert_between(reach, 0, all_lines.size(), "top_reach is a count of lines")
	var text: String = String(NA.script(TL).call("report", all_lines))
	assert_true(text.contains("%d of %d" % [reach, all_lines.size()]), "the report prints how many specials reached a top-row goal obstacle: %s" % text)


func test_IR192_T5_every_kind_has_its_name_and_write_prints_one_line_each() -> void:
	var fire: Dictionary = _tap_special("firecracker", "R", Vector2i(4, 4))
	var orb_board: BoardModel = _level11()
	orb_board.set_piece(4, 6, "orb", "")
	var orb_events: Array[BoardEvent] = MatchResolver.tap(orb_board, Vector2i(4, 6))
	var f: Array = _lines(fire.board, fire.events)
	var o: Array = _lines(orb_board, orb_events)
	assert_gte(f.size(), 1)
	assert_gte(o.size(), 1)
	if f.is_empty() or o.is_empty():
		return
	assert_true(String(f[0]).contains("kind=firecracker") and String(f[0]).contains("rule=player"), f[0])
	assert_true(String(o[0]).contains("kind=orb_tap") and String(o[0]).contains("rule=player"), o[0])
	var log: R9.LineLog = R9.LineLog.new()
	OS.add_logger(log)
	NA.script(TL).call("write", fire.board, fire.events, 11, 3)
	OS.remove_logger(log)
	assert_eq(log.with_prefix("TARGET ").size(), f.size(), "write prints exactly one TARGET line per fire: %s" % [log.lines])


# NEW 24 Dec 2026 (IR-192 new fields, IR-196 (11)): a Crane that carries a Rocket logs the four extra fields too, so the owner can compare Level 11 before and after.
func test_IR192_T6_a_crane_carrying_a_rocket_logs_value_goal_scores_tie_and_old_rule_pick() -> void:
	var b: BoardModel = _level11(2)
	b.set_piece(3, 6, "crane", "R")
	b.set_piece(4, 6, "rocket_row", "R")
	var events: Array[BoardEvent] = MatchResolver.swap(b, Vector2i(4, 6), Vector2i(3, 6))
	assert_eq(events.filter(func(e: BoardEvent) -> bool: return e.type == "invalid_swap").size(), 0, "the swap is accepted")
	var lines: Array = _lines(b, events)
	var crane_lines: Array = lines.filter(func(l: String) -> bool: return l.contains("kind=crane") or l.contains("crane"))
	assert_gte(crane_lines.size(), 1, "the carried flight is logged: %s" % [lines])
	if crane_lines.is_empty():
		return
	var l: String = crane_lines[0]
	for needle in ["rule=IR-196", "value=", "goal_scores=", "tie=", "old_rule_pick="]:
		assert_true(l.contains(needle), "the line holds '%s': %s" % [needle, l])
	assert_gte(_num(l, "value"), 1, "a carried row Rocket's value is at least one target: %s" % l)
