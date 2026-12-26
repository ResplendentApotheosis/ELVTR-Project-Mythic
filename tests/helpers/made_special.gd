# Boards for IR-217 (a special made during a move is never set off by that same move, 26 Dec 2026, OQ-304).
# Shared by tests/match_resolver/test_made_special_ir217.gd and the pointer tests under IR-39 and IR-21.
# All boards are 9x9, x = column, y = row from the top, 12-colour refill palette so no cascade forms. Check: run those tests.
extends RefCounted

const BB := preload("res://tests/helpers/board_builder.gd")


static func _base() -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	return board


## IR-217 test 1: Crane at (2,6); Y at (0,6),(1,6),(3,6),(4,6) and (2,7); only goal a 2-layer bramble at (6,2).
## Swap (2,6)->(2,7) makes a Y 5-line and a Jade Orb at (2,6) that falls into the Crane's cell (2,7).
static func crane_orb(goo_under_2_7: bool = false) -> BoardModel:
	var board: BoardModel = _base()
	BB.put(board, "GC", [[2, 6]])
	BB.put(board, "Y", [[0, 6], [1, 6], [3, 6], [4, 6], [2, 7]])
	board.add_content("OB02", 6, 2, 2)
	board.goals = ["OB02"]
	if goo_under_2_7:
		board.set_underlay(2, 7, "OB10", 2)
	return board


## IR-217 test 3: column Rocket at (2,6) instead of the Crane, no goal. Same swap (2,6)->(2,7).
static func rocket_orb() -> BoardModel:
	var board: BoardModel = _base()
	BB.put(board, "B|", [[2, 6]])
	BB.put(board, "Y", [[0, 6], [1, 6], [3, 6], [4, 6], [2, 7]])
	return board


## IR-217 test 4 / IR-21 test 2: R at (1,4),(2,4),(4,4); Firecracker at (3,4); R at (3,5). With `with_p`, a column Rocket P at (2,6).
## Swap (3,5)->(3,4) makes a column Rocket M at (3,4) that falls into (3,5), inside the Firecracker's blast.
static func firecracker_rocket(with_p: bool) -> BoardModel:
	var board: BoardModel = _base()
	BB.put(board, "R", [[1, 4], [2, 4], [4, 4], [3, 5]])
	BB.put(board, "YF", [[3, 4]])
	if with_p:
		BB.put(board, "B|", [[2, 6]])
	return board


## Every cell listed by a `clear` event after index `from_i`.
static func cleared_after(events: Array, from_i: int) -> Dictionary:
	var out: Dictionary = {}
	for i in range(from_i + 1, events.size()):
		if events[i].type == "clear":
			for c in events[i].cells:
				out[c] = true
	return out
