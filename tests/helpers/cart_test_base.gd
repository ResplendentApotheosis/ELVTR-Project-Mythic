# Base class for the harvest cart tests (IR-206 to IR-216, step 2, 25 Dec 2026): small boards with a cart (OB05, 2x2, tied pieces,
# no hp) and the event readers they share. Contract: tests/API_CONTRACT.md section 52. Check: run any tests/obstacles/test_ob05_cart_*.gd.
extends "res://tests/helpers/goal_test_base.gd"

const CART_LEVEL_FIXTURE: String = "res://tests/level_loader/fixtures/cart_shape_level.json"


## 9x9 board, spread palette (no cascades), 10 moves, a cart at (x, y) with `needs`; goals = ["OB05"]. `hp` is stored but never read.
func cart_board(needs: Dictionary, x: int = 3, y: int = 3, seed_value: int = 1, hp: int = -1) -> BoardModel:
	var board: BoardModel = BB.blank(9, 9, seed_value)
	board.palette = BB.spread_palette()
	board.moves = 10
	BB.add_cart(board, x, y, needs, hp)
	board.goals = ["OB05"]
	return board


## The same, with a GoalTracker for `count` carts attached. Returns the tracker.
func cart_goal(board: BoardModel, count: int = 1) -> Variant:
	return track(board, [obstacle_goal("OB05", count)])


## A 3-match of `color` along row `y` at x0..x0+2, made by one swap from (x0+2, y+1) to (x0+2, y). Returns the swap's events.
func row_match(board: BoardModel, color: String, x0: int, y: int) -> Array[BoardEvent]:
	BB.put(board, color, [[x0, y], [x0 + 1, y], [x0 + 2, y + 1]])
	return MatchResolver.swap(board, Vector2i(x0 + 2, y + 1), Vector2i(x0 + 2, y))


func freed(events: Array) -> Array:
	return EV.of_type(events, "cart_piece_freed")


## Colours of the freed pieces, in event order.
func freed_colors(events: Array) -> Array:
	var out: Array = []
	for e in freed(events):
		out.append(String(e.data.get("color", "?")))
	return out


## The cart cells (3,3)-(4,4) (or any 2x2 at x, y) hold a plain piece each and no playable cell is empty (IR-211).
func assert_cart_gone_and_open(board: BoardModel, x: int, y: int) -> void:
	for c in [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x, y + 1), Vector2i(x + 1, y + 1)]:
		assert_eq(board.content_id(c.x, c.y), "", "no cart at %s" % c)
		assert_eq(board.get_kind(c.x, c.y), "plain", "%s holds a plain piece after the board settles" % c)
	assert_eq(BB.empty_cells(board).size(), 0, "no playable cell is left empty")


## How many events of any of these types exist (used to prove that no hit, shrine_lit or obstacle_cleared event is made for a cart).
func count_any(events: Array, types: Array) -> int:
	var n: int = 0
	for t in types:
		n += EV.count(events, String(t))
	return n


## The level-11 shaped board (T-shape, a cart with 2 R tied at (3,2), 24 brambles with 58 hits) built from the fixture file
## `tests/level_loader/fixtures/cart_shape_level.json`, never from levels/ (step 3 reworks those).
func fixture_board(seed_value: int = 1) -> BoardModel:
	var att: LevelAttempt = LevelLoader.load_file(CART_LEVEL_FIXTURE, {"seed": seed_value})
	if att == null:
		fail_test("LevelLoader.load_file returned null for " + CART_LEVEL_FIXTURE + ": " + str(LevelLoader.last_errors))
		return BB.blank()
	att.board.moves = maxi(att.board.moves, 5)
	return att.board
