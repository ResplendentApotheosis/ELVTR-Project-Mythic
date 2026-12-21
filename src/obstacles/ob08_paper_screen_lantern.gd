# OB08 paper-screen lantern (one-cell content with a colour). IR-74, owner decisions OQ-78 / OQ-84 (trial):
# while its screen has hp, matches next to it and specials take one hit off the screen; at hp 0 it is "open"
# and stays on the board. An open lantern is lit by a match of its colour next to it, or any special, booster
# or Crane landing on it; lit = `lantern_lit` event, removed, goal +1. Check: tests/obstacles/test_ob08_paper_screen_lantern_ir74.gd.
extends ObstacleBehaviour


## Match hits need the match's colour, so matches are handled by `hit_by_match` below, not the generic code.
func takes_adjacent_match_hits() -> bool:
	return false


## A special, booster or Crane landing covering the lantern (IR-74 (c), (d)): a closed screen loses one hit
## and is never lit by that same special; an already open lantern is lit.
func on_special_hit(board: BoardModel, content: BoardContent, events: Array[BoardEvent]) -> void:
	if content.hp > 0:
		content.hp -= 1
		events.append(BoardDamage.make_hit_event(content.rect.position, "content", content.id, content.hp))
		return   # screen at 0 = open; the lantern stays until lit
	light(board, content, events)


## A match of `color` was made on `cells`. Each lantern touching it (up, down, left or right) takes at most
## one hit: a closed screen loses one hit (any colour), and if that was its last hit and the match is its
## colour it is lit at once (OQ-84 (b)); an open lantern is lit only by a match of its colour.
static func hit_by_match(board: BoardModel, cells: Array[Vector2i], color: String, events: Array[BoardEvent]) -> void:
	for content in board.all_contents():
		if content.id != "OB08" or not _touches(content.rect.position, cells):
			continue
		if content.hp > 0:
			content.hp -= 1
			events.append(BoardDamage.make_hit_event(content.rect.position, "content", content.id, content.hp))
			if content.hp == 0 and color == content.color:
				light(board, content, events)
		elif color == content.color:
			light(board, content, events)


## Lights the lantern: removes it (its cell refills by normal falling) and counts one OB08 goal unit (IR-61).
static func light(board: BoardModel, content: BoardContent, events: Array[BoardEvent]) -> void:
	board.remove_content(content)
	board.add_collected(content.id)
	var e: BoardEvent = BoardEvent.new("lantern_lit")
	e.cell = content.rect.position
	e.cells = content.cells()   # IR-121: the whole footprint, for the light-up effect
	e.color = content.color
	events.append(e)
	GoalHook.announce(board, events)


## True if one of `cells` is orthogonally next to `lantern` (OQ-08: diagonals never count).
static func _touches(lantern: Vector2i, cells: Array[Vector2i]) -> bool:
	for c in cells:
		var d: Vector2i = (c - lantern).abs()
		if d.x + d.y == 1:
			return true
	return false
