# Blast value (IR-196, 24 Dec 2026): 10 x unfinished-goal targets + plain pieces that a Crane's blast (its own cell,
# or the Rocket / Firecracker it carries) would clear if it landed on a cell. Each obstacle counts once. Reads only.
# Check: tests/match_resolver/test_crane_aim_ir196.gd and test_crane_blast_value_ir49.gd.
class_name CraneBlastValue
extends RefCounted


## V = 10 x targets + plain pieces. carried: "" (a plain Crane: just the landing cell), "rocket_row", "rocket_col" or "firecracker".
static func value(board: BoardModel, landing: Vector2i, carried: String) -> int:
	var seen: Dictionary = {}
	var plain: int = 0
	for c in _area(board, landing, carried):
		var before: int = seen.size()
		_add_targets(board, c, seen)
		if c == landing:
			_add_landing_item(board, c, seen)
		if seen.size() == before and _is_plain(board, c):
			plain += 1
	return 10 * seen.size() + plain


## The cells the carried special covers when the Crane lands on `landing`.
static func _area(board: BoardModel, landing: Vector2i, carried: String) -> Array[Vector2i]:
	if carried == "rocket_row":
		return SpecialFiring.row_cells(board, landing.y)
	if carried == "rocket_col":
		return SpecialFiring.col_cells(board, landing.x)
	if carried == "firecracker":
		return SpecialFiring.rect_cells(board, landing, 1)
	return [landing] as Array[Vector2i]


## The landing cell's own drop item or unfreed fragment of an unfinished goal is one target (the landing collects it).
static func _add_landing_item(board: BoardModel, c: Vector2i, seen: Dictionary) -> void:
	var item: String = board.get_drop_item(c.x, c.y)
	if item != "" and board.goals.has(item):
		seen["item_%d_%d" % [c.x, c.y]] = true
	var content: BoardContent = board.get_content(c.x, c.y)
	if content != null and content.fragment and board.goals.has("fragment") \
			and not seen.has("content_%d" % content.get_instance_id()):
		seen["item_%d_%d" % [c.x, c.y]] = true


## A plain piece with nothing on it: no overlay, no goo or other underlay (dew does not count as an obstacle).
static func _is_plain(board: BoardModel, c: Vector2i) -> bool:
	if board.get_kind(c.x, c.y) != "plain" or board.overlay_hp(c.x, c.y) > 0:
		return false
	return board.underlay_hp(c.x, c.y) <= 0 or board.underlay_id(c.x, c.y) == "OB04"


## Adds one key to `seen` for each target on this cell. Only the top layer counts (overlay, then content, then
## underlay); a content obstacle is one key however many cells it covers. Uncovered dew cells count too.
static func _add_targets(board: BoardModel, c: Vector2i, seen: Dictionary) -> void:
	if board.goals.has("OB04") and board.is_uncovered_dew_target(c.x, c.y):
		seen["dew_%d_%d" % [c.x, c.y]] = true
	var content: BoardContent = board.get_content(c.x, c.y)
	if board.overlay_hp(c.x, c.y) > 0:
		if board.goals.has(board.overlay_id(c.x, c.y)):
			seen["top_%d_%d" % [c.x, c.y]] = true
	elif content != null:
		if board.goals.has(content.id) and not content.lit:
			seen["content_%d" % content.get_instance_id()] = true
	elif board.underlay_hp(c.x, c.y) > 0 and board.underlay_id(c.x, c.y) != "OB04" \
			and board.goals.has(board.underlay_id(c.x, c.y)):   # a cell that already has dew is no target
		seen["top_%d_%d" % [c.x, c.y]] = true
