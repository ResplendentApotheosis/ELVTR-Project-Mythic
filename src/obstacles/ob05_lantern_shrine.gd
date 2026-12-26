# OB05 harvest cart (2x2 content, no hp; it replaced the lantern shrine on 25 Dec 2026, IR-206 to IR-211). It holds 1 to 4 tied
# pieces. A match touching it frees one piece per piece of that colour, a special frees one, a Crane landing frees one.
# The last freed piece finishes the cart: it leaves the model and counts one goal unit. Check: tests/obstacles/test_ob05_cart_*.gd.
extends ObstacleBehaviour


## A match next to the cart frees pieces (fill_from_match) but never gives it a hit (IR-208).
func takes_adjacent_match_hits() -> bool:
	return false


## A finished cart is already off the board; this only guards a cart with nothing tied (IR-211).
func can_be_hit(content: BoardContent) -> bool:
	return pieces_needed(content) > 0


## A special covering the cart frees ONE tied piece of the colour held most (IR-209). No hp, no hit event.
func on_special_hit(board: BoardModel, content: BoardContent, events: Array[BoardEvent]) -> void:
	take_one_piece(board, content, events)


## Tied pieces the cart still holds, all colours together.
static func pieces_needed(content: BoardContent) -> int:
	var total: int = 0
	for k in content.needs:
		total += int(content.needs[k])
	return total


## The colour the cart holds most. Owner decision OQ-43: a tie is broken by the level's seeded board.rng
## (tied colours are sorted first so the same seed gives the same pick).
static func most_needed_color(board: BoardModel, content: BoardContent) -> String:
	var best_n: int = 0
	var tied: Array[String] = []
	for k in content.needs:
		var n: int = int(content.needs[k])
		if n > best_n:
			best_n = n
			tied = [String(k)]
		elif n == best_n and n > 0:
			tied.append(String(k))
	if tied.is_empty():
		return ""
	tied.sort()
	if tied.size() == 1:
		return tied[0]
	return tied[board.rng.randi_range(0, tied.size() - 1)]


## A special's hit or a Crane landing: one piece of the colour held most is freed (IR-209, IR-210).
static func take_one_piece(board: BoardModel, content: BoardContent, events: Array[BoardEvent]) -> void:
	var color: String = most_needed_color(board, content)
	if color != "":
		free_piece(board, content, color, events)


## A match of `color` was made; `pieces` are its cells (plain pieces only, IR-50). If ANY piece touches a cart cell
## (up/down/left/right), one tied piece of that colour is freed for every piece of the match, up to what the cart holds (IR-208).
static func fill_from_match(board: BoardModel, pieces: Array[Vector2i], color: String, events: Array[BoardEvent]) -> void:
	for content in board.all_contents():
		if content.id != "OB05":
			continue
		var touching: bool = false
		for p in pieces:
			if _touches(content, p):
				touching = true
		if not touching:
			continue
		var fill: int = mini(pieces.size(), int(content.needs.get(color, 0)))
		for i in range(fill):
			free_piece(board, content, color, events)


## Frees one tied piece of `color` (the first compartment of that colour in reading order) and says so.
## When it was the last one the cart is finished: removed from the model, counted once, `cart_done` follows (IR-211).
static func free_piece(board: BoardModel, content: BoardContent, color: String, events: Array[BoardEvent]) -> void:
	if int(content.needs.get(color, 0)) <= 0:
		return
	content.needs[color] = int(content.needs[color]) - 1
	var compartment: int = content.slots.find(color)
	if compartment >= 0:
		content.slots[compartment] = ""
	var freed: BoardEvent = BoardEvent.new("cart_piece_freed")
	freed.cell = content.rect.position
	freed.data = {"color": color, "compartment": compartment}
	events.append(freed)
	if pieces_needed(content) > 0:
		return
	board.remove_content(content)
	board.add_collected(content.id)
	var done: BoardEvent = BoardEvent.new("cart_done")
	done.cell = content.rect.position
	done.cells = content.cells()   # the whole footprint, for the roll-off
	events.append(done)
	GoalHook.announce(board, events)


## True if `cell` is outside the cart and orthogonally next to one of its cells (OQ-08: no diagonals).
static func _touches(content: BoardContent, cell: Vector2i) -> bool:
	if content.rect.has_point(cell):
		return false
	for n in [cell + Vector2i.UP, cell + Vector2i.DOWN, cell + Vector2i.LEFT, cell + Vector2i.RIGHT]:
		if content.rect.has_point(n):
			return true
	return false
