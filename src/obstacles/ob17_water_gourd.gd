# OB17 water gourd (content, 1 hit): matches never hurt it; a special hit opens it and gives dew to every playable
# cell within 2 steps (IR-103, IR-105). WATER_GOURD_ID is the only place the id is written in src/ (OQ-191).
# Check: tests/obstacles/test_ir103_water_gourd.gd and test_ir105_gourd_opening.gd.
extends ObstacleBehaviour

const WATER_GOURD_ID: String = "OB17"
const REACH: int = 2   # dew reaches cells with |dx| + |dy| <= 2 (IR-105, OQ-194 A)


func takes_adjacent_match_hits() -> bool:
	return false


## Opens the gourd: it leaves the board (no piece, no goal count), then the dew diamond is given.
func on_special_hit(board: BoardModel, content: BoardContent, events: Array[BoardEvent]) -> void:
	var cell: Vector2i = content.rect.position
	board.remove_content(content)
	var opened: BoardEvent = BoardEvent.new("gourd_opened")
	opened.cell = cell
	events.append(opened)
	spread_dew(board, cell, events)


## Dew for every playable cell of the diamond around `centre`, the centre included. Goo takes one hit first and
## blocks the dew if it survives. A spread is not a hit on anything else (IR-105).
static func spread_dew(board: BoardModel, centre: Vector2i, events: Array[BoardEvent]) -> void:
	for dy in range(-REACH, REACH + 1):
		for dx in range(-REACH, REACH + 1):
			if absi(dx) + absi(dy) > REACH:
				continue
			var c: Vector2i = centre + Vector2i(dx, dy)
			if not board.is_playable(c.x, c.y) or board.has_dew(c.x, c.y):
				continue
			if board.underlay_hp(c.x, c.y) > 0:
				BoardDamage.hit_underlay(board, c, {}, events)
				if board.underlay_hp(c.x, c.y) > 0:
					continue
			board.give_dew(c.x, c.y)
			var given: BoardEvent = BoardEvent.new("dew_given")
			given.cell = c
			given.data = {"source": "gourd"}
			events.append(given)
			GoalHook.announce(board, events)
