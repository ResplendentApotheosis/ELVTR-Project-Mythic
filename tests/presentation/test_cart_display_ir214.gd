# GUT tests for IR-214 (harvest cart display, owner art handoff section 28 and GDD row 176, 25 Dec 2026; PRESENTATION ONLY; sizes are the owner's, the rest PROVISIONAL, OQ-296 / OQ-297):
# which picture is drawn, where, the trapped pieces (about 78% size, a little darker, a few px lower), a shake on tap, freed pieces flying out, the roll-off when the last is freed, no stale picture.
# NEW API (tests/API_CONTRACT.md section 52.3 and 52.4, DISPLAY part B):
#   ObstacleTheme.TEXTURES "CART_tied" / "CART_open"; ObstacleTheme.content_keys for an OB05 entry; ObstacleTheme.draws_needs_row(id) -> bool (false for OB05)
#   CartView (src/presentation/cart_view.gd, class_name CartView, static): draw_rect, trapped, tap_step
#   BoardSnapshot content entry of an OB05 carries "slots" (Array of String, "" = freed); AnimationSteps.build makes "cart_free" and "cart_roll_off" steps from cart_piece_freed / cart_done.
# Check: run res://tests/presentation/test_cart_display_ir214.gd.
extends "res://tests/helpers/cart_test_base.gd"

const AF := preload("res://tests/helpers/art_files.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const CV: String = "res://src/presentation/cart_view.gd"
const EPS: float = 0.0001
const CELL: float = 64.0


func _cv(fn: String, args: Array) -> Variant:
	return NA.call_static(self, CV, fn, args)


func _footprint(x: int = 3, y: int = 3) -> Rect2:
	return Rect2(x * CELL, y * CELL, 2 * CELL, 2 * CELL)


## A real move on a real board: returns {"events", "steps", "obstacles" (the snapshot BEFORE the move), "board"}.
func _move_with(board: BoardModel, kind: String, a: Vector2i, b: Vector2i = Vector2i(-1, -1)) -> Dictionary:
	var before_obstacles: Dictionary = BoardSnapshot.obstacle_grid(board)
	var before: Dictionary = BoardSnapshot.piece_grid(board)
	var events: Array[BoardEvent] = MatchResolver.tap(board, a) if kind == "tap" else MatchResolver.swap(board, a, b)
	return {"events": events, "steps": AnimationSteps.build(events, before, board), "obstacles": before_obstacles, "board": board}


func _of(steps: Array, type: String) -> Array:
	var out: Array = []
	for s in steps:
		if s.type == type:
			out.append(s)
	return out


func _index_of(steps: Array, type: String) -> int:
	for i in range(steps.size()):
		if steps[i].type == type:
			return i
	return -1


# ---------------------------------------------------------------- 1 pictures

# CHANGED 28 Dec 2026 (IR-248): the keys point at the wheel-less body pictures, same 640x640 canvas.
func test_IR214_T1_both_cart_pictures_exist_and_are_640_square() -> void:
	for pair in [["CART_tied", "res://assets/board/obstacle_cart_body_tied.png"], ["CART_open", "res://assets/board/obstacle_cart_body_open.png"]]:
		assert_true(ObstacleTheme.TEXTURES.has(pair[0]), "TEXTURES has %s" % pair[0])
		assert_eq(String(ObstacleTheme.TEXTURES.get(pair[0], "")), pair[1])
		assert_true(FileAccess.file_exists(pair[1]), "%s exists" % pair[1])
		assert_eq(AF.png_size(pair[1]), Vector2i(640, 640), "%s is 640x640" % pair[1])
		assert_true(ObstacleTheme.has_art(pair[0]), "art %s is loaded (run --import once)" % pair[0])


func test_IR214_T1_the_picture_is_centred_on_the_footprint_at_125_percent_so_the_margin_is_not_clipped() -> void:
	# The middle 512 of the 640 picture is the 2x2 footprint, so the draw rectangle is 1.25 x the footprint, same centre.
	# (The spec's number "640 px for a 64 px cell" only fits a 512 px footprint; the rule is the 1.25 factor, tested at both sizes.)
	var r: Variant = _cv("draw_rect", [_footprint()])
	if r == null:
		return
	var fp: Rect2 = _footprint()
	assert_almost_eq((r as Rect2).size.x, fp.size.x * 1.25, EPS, "1.25 x the footprint")
	assert_almost_eq((r as Rect2).size.y, fp.size.y * 1.25, EPS)
	assert_almost_eq((r as Rect2).get_center().x, fp.get_center().x, EPS, "same centre")
	assert_almost_eq((r as Rect2).get_center().y, fp.get_center().y, EPS)
	var big: Variant = _cv("draw_rect", [Rect2(0, 0, 512, 512)])
	if big != null:
		assert_eq((big as Rect2).size, Vector2(640, 640), "a 512 px footprint draws the 640 px picture 1:1")
		assert_eq((big as Rect2).position, Vector2(-64, -64), "with the 64 px margin outside the footprint on every side")


func test_IR214_T1_the_old_ob05_picture_is_not_used_for_a_cart() -> void:
	for slots in [["R", "B"], ["", "B"], ["", ""]]:
		var keys: Array[String] = ObstacleTheme.content_keys({"id": "OB05", "hp": 3, "slots": slots}, _footprint())
		assert_false(keys.has("OB05"), "no old OB05 key for slots %s: %s" % [slots, keys])
		assert_eq(keys.size(), 1, "exactly one picture")


func test_IR214_T1_tied_picture_while_any_piece_is_tied_open_picture_when_none_is() -> void:
	assert_eq(ObstacleTheme.content_keys({"id": "OB05", "hp": 3, "slots": ["R", "R", "B"]}, _footprint()), ["CART_tied"] as Array[String])
	assert_eq(ObstacleTheme.content_keys({"id": "OB05", "hp": 3, "slots": ["", "R", "B"]}, _footprint()), ["CART_tied"] as Array[String], "still tied while 2 are tied")
	assert_eq(ObstacleTheme.content_keys({"id": "OB05", "hp": 3, "slots": ["", "", "B"]}, _footprint()), ["CART_tied"] as Array[String], "still tied while 1 is tied")
	assert_eq(ObstacleTheme.content_keys({"id": "OB05", "hp": 3, "slots": ["", "", ""]}, _footprint()), ["CART_open"] as Array[String], "open once none is tied")


func test_IR214_T1_the_snapshot_carries_the_compartments() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1})
	var obstacles: Dictionary = BoardSnapshot.obstacle_grid(board)
	var entry: Dictionary = obstacles.content.get(Vector2i(3, 3), {})
	assert_eq(entry.get("slots", ["<missing>"]), ["R", "R", "B"], "the snapshot entry of a cart has slots (tied piece colours in reading order)")


# ---------------------------------------------------------------- 2 trapped pieces

func test_IR214_T2_trapped_pieces_are_78_percent_a_little_darker_and_a_few_pixels_lower() -> void:
	var content: Dictionary = {"id": "OB05", "hp": 3, "slots": ["R", "R", "B"]}
	var piece: float = 0.86 * CELL   # the normal piece's drawn size
	var out: Variant = _cv("trapped", [content, _footprint(), piece])
	if out == null:
		return
	var list: Array = out
	assert_eq(list.size(), 3, "one trapped piece per tied compartment")
	var centres: Array = [Vector2(3.5, 3.5) * CELL, Vector2(4.5, 3.5) * CELL, Vector2(3.5, 4.5) * CELL]
	var colours: Array = ["R", "R", "B"]
	for i in range(mini(list.size(), 3)):
		var p: Dictionary = list[i]
		assert_eq(int(p.slot), i, "reading order")
		assert_eq(String(p.color), colours[i])
		assert_almost_eq(float(p.size), 0.78 * piece, 1.0, "about 78% of a normal piece")
		var c: Vector2 = p.center
		assert_almost_eq(c.x, (centres[i] as Vector2).x, 1.0, "centred across the compartment")
		assert_gt(c.y, (centres[i] as Vector2).y, "a little lower than the compartment centre")
		assert_lt(c.y - (centres[i] as Vector2).y, CELL * 0.25, "only a few pixels lower")
		var tint: Color = p.tint
		assert_lt(tint.r + tint.g + tint.b, 2.9, "darker than a free piece (white tint)")
		assert_gt(tint.r + tint.g + tint.b, 1.8, "but only a little darker")


func test_IR214_T2_a_freed_compartment_is_empty() -> void:
	var out: Variant = _cv("trapped", [{"id": "OB05", "hp": 3, "slots": ["", "R", ""]}, _footprint(), 0.86 * CELL])
	if out == null:
		return
	assert_eq((out as Array).size(), 1, "only the tied piece is drawn; freed compartments stay empty (GDD row 176)")
	if (out as Array).size() == 1:
		assert_eq(int(out[0].slot), 1)


func test_IR214_T6_no_needs_row_is_drawn_for_a_cart() -> void:
	var drawn: Variant = NA.call_static(self, "res://src/theme/obstacle_theme.gd", "draws_needs_row", ["OB05"])
	if drawn != null:
		assert_false(bool(drawn), "no needs row (piece pictures and counts) for a cart (OQ-297)")


# ---------------------------------------------------------------- 3 shake on tap

func test_IR214_T3_a_tap_on_a_tied_piece_or_the_cart_yields_a_shake_step_and_costs_nothing() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1})
	var obstacles: Dictionary = BoardSnapshot.obstacle_grid(board)
	for cell in [Vector2i(3, 3), Vector2i(4, 4), Vector2i(4, 3)]:
		var step: Variant = _cv("tap_step", [obstacles, cell])
		if step == null:
			return
		var s: Dictionary = step
		assert_eq(String(s.get("type", "")), "cart_shake", "a cart_shake step for a tap on %s" % cell)
		assert_eq(Vector2i(s.get("cell", Vector2i(-1, -1))), Vector2i(3, 3), "the cart's top-left cell")
		assert_eq(s.get("slots", []), [0, 1, 2], "every tied compartment shakes")
		assert_between(float(s.get("duration", 0.0)), 0.05, 0.6, "a short shake")
		assert_gt(float(s.get("px", 0.0)), 0.0, "it moves a few pixels")
		assert_false(bool(s.get("blocks", true)), "it never blocks")
	assert_eq(board.moves, 10, "no move is spent (IR-213)")
	MatchResolver.tap(board, Vector2i(3, 3))
	assert_eq(board.moves, 10, "and a real tap on the cart costs nothing")


func test_IR214_T3_a_tap_elsewhere_or_on_a_finished_cart_makes_no_shake() -> void:
	var board: BoardModel = cart_board({"R": 2})
	var obstacles: Dictionary = BoardSnapshot.obstacle_grid(board)
	var elsewhere: Variant = _cv("tap_step", [obstacles, Vector2i(0, 0)])
	if elsewhere == null:
		return
	assert_true((elsewhere as Dictionary).is_empty(), "no shake for a tap off the cart")
	var done: Dictionary = {"underlay": {}, "overlay": {}, "content": {}}
	assert_true((_cv("tap_step", [done, Vector2i(3, 3)]) as Dictionary).is_empty(), "no shake once the cart is gone")


# ---------------------------------------------------------------- 4 freed pieces

func test_IR214_T4_two_freed_pieces_make_two_fly_out_steps_from_different_compartments() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1})
	BB.put(board, "R", [[2, 5], [3, 5], [4, 6]])
	var m: Dictionary = _move_with(board, "swap", Vector2i(4, 6), Vector2i(4, 5))
	assert_eq(freed(m.events).size(), 2, "precondition: 2 R freed")
	var flights: Array = _of(m.steps, "cart_free")
	assert_eq(flights.size(), 2, "one fly-out step per cart_piece_freed")
	if flights.size() != 2:
		return
	assert_ne(int(flights[0].slot), int(flights[1].slot), "from different compartments")
	assert_ne(Vector2i(flights[0].from_cell), Vector2i(flights[1].from_cell), "from different cells of the cart")
	for f in flights:
		assert_true(bool(f.get("sparkle", false)), "a sparkle with each")
		assert_eq(String(f.get("color", "")), "R")
		assert_between(float(f.get("duration", 0.0)), 0.1, 1.0, "a fly-out of a fraction of a second")
		var cell: Vector2i = f.from_cell
		assert_true(cell.x >= 3 and cell.x <= 4 and cell.y >= 3 and cell.y <= 4, "starts inside the cart footprint, got %s" % cell)
	# the picture stays the tied one while 1 piece is tied
	var obstacles: Dictionary = m.obstacles
	for s in m.steps:
		BoardSnapshot.apply_step(obstacles, s, board)
		if s.type == "cart_free":
			break
	var entry: Dictionary = obstacles.content.get(Vector2i(3, 3), {})
	assert_false(entry.is_empty(), "the cart is still on the snapshot while a piece is tied")
	assert_eq(ObstacleTheme.content_keys(entry, _footprint()), ["CART_tied"] as Array[String], "tied picture while a piece is tied")


func test_IR214_T4_a_freed_compartment_is_empty_in_the_snapshot_after_its_step() -> void:
	var board: BoardModel = cart_board({"R": 1, "B": 2})
	BB.put(board, "R-", [[0, 3]])
	var m: Dictionary = _move_with(board, "tap", Vector2i(0, 3))
	var flights: Array = _of(m.steps, "cart_free")
	assert_eq(flights.size(), 1, "one piece freed by the Rocket (B is held most: a B)")
	if flights.is_empty():
		return
	var slot: int = int(flights[0].slot)
	var obstacles: Dictionary = m.obstacles
	for s in m.steps:
		BoardSnapshot.apply_step(obstacles, s, board)
		if s.type == "cart_free":
			break
	var slots: Array = obstacles.content[Vector2i(3, 3)].slots
	assert_eq(String(slots[slot]), "", "that compartment is empty in the picture")
	assert_eq(slots.size(), 3)


# ---------------------------------------------------------------- 5 roll-off

func test_IR214_T5_the_last_piece_is_followed_by_a_roll_off_that_never_delays_the_fall() -> void:
	var board: BoardModel = cart_board({"R": 3})
	BB.put(board, "R", [[2, 5], [3, 5], [4, 6]])
	var m: Dictionary = _move_with(board, "swap", Vector2i(4, 6), Vector2i(4, 5))
	assert_eq(EV.count(m.events, "cart_done"), 1, "precondition: the cart is done")
	var steps: Array = m.steps
	var rolls: Array = _of(steps, "cart_roll_off")
	assert_eq(rolls.size(), 1, "one roll-off step")
	if rolls.is_empty():
		return
	var roll: Dictionary = rolls[0]
	assert_eq(String(roll.get("key", "")), "CART_open", "the open picture takes over for the roll-off")
	assert_eq(Vector2i(roll.cell), Vector2i(3, 3))
	assert_eq((roll.cells as Array).size(), 4, "the whole footprint")
	assert_false(bool(roll.get("blocks", true)), "the roll-off never blocks")
	assert_gt(float(roll.get("duration", 0.0)), 0.0)
	var last_free: int = -1
	for i in range(steps.size()):
		if steps[i].type == "cart_free":
			last_free = i
	assert_gt(_index_of(steps, "cart_roll_off"), last_free, "the roll-off comes after the last piece flew out")
	# the first fall starts at the same planned time as in a plan built without the cart_done event
	var without_events: Array[BoardEvent] = []
	for e in m.events:
		if e.type != "cart_done":
			without_events.append(e)
	var fresh: BoardModel = cart_board({"R": 3})
	var plain: Array[Dictionary] = AnimationSteps.build(without_events, BoardSnapshot.piece_grid(fresh), fresh)
	var t_with: Array[float] = AnimationSteps.start_times(steps)
	var t_without: Array[float] = AnimationSteps.start_times(plain)
	var f_with: int = _index_of(steps, "fall")
	var f_without: int = _index_of(plain, "fall")
	assert_gte(f_with, 0, "a fall step exists")
	if f_with >= 0 and f_without >= 0:
		assert_almost_eq(t_with[f_with], t_without[f_without], EPS, "the fall waits for nothing the roll-off adds")
	# after the roll-off the snapshot has no cart and no cart key is drawn
	var obstacles: Dictionary = m.obstacles
	for s in steps:
		BoardSnapshot.apply_step(obstacles, s, board)
	assert_eq(BoardSnapshot.content_key_at(obstacles, Vector2i(3, 3)), null, "no cart in the snapshot after the steps")
	for c in [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(4, 4)]:
		assert_eq(BoardSnapshot.content_key_at(obstacles, c), null, "no cart at %s" % c)


func test_IR214_T5_a_cart_that_is_not_done_makes_no_roll_off() -> void:
	var board: BoardModel = cart_board({"R": 2, "B": 1})
	BB.put(board, "R", [[2, 5], [3, 5], [4, 6]])
	var m: Dictionary = _move_with(board, "swap", Vector2i(4, 6), Vector2i(4, 5))
	assert_eq(_of(m.steps, "cart_roll_off").size(), 0)
	assert_eq(_of(m.steps, "cart_free").size(), 2)


func test_IR214_the_old_lit_glow_is_gone_for_a_cart() -> void:
	# OQ-296: the roll-off replaces the 0.6 s glow (IR-121 keeps the paper-screen lantern part).
	var board: BoardModel = cart_board({"R": 3})
	BB.put(board, "R", [[2, 5], [3, 5], [4, 6]])
	var m: Dictionary = _move_with(board, "swap", Vector2i(4, 6), Vector2i(4, 5))
	for s in m.steps:
		assert_false(s.type == "light_up" and String(s.get("id", "")) == "OB05", "no light_up step for a cart")


func test_IR214_the_goal_hud_reads_n_of_m_freed_for_a_cart_goal() -> void:
	# PROVISIONAL (OQ-296): "N / M freed".
	assert_eq(GoalHud.progress_text("OB05", 0, 1), "0 / 1 freed")
	assert_eq(GoalHud.progress_text("OB05", 1, 1), "1 / 1 freed")
