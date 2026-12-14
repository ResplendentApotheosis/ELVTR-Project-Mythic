# Blast value (IR-49, 14 Dec 2026, OQ-179 to OQ-182): how many unfinished-goal targets a Rocket or Firecracker
# carried by a Paper Crane would hit if the Crane landed on a cell. Each obstacle counts once.
# Check: tests/match_resolver/test_crane_blast_value_ir49.gd.
class_name CraneBlastValue
extends RefCounted


## Targets hit by `carried` ("rocket_row", "rocket_col" or "firecracker") if the Crane lands on `landing`.
static func value(board: BoardModel, landing: Vector2i, carried: String) -> int:
	var seen: Dictionary = {}
	for c in _area(board, landing, carried):
		_add_targets(board, c, seen)
	return seen.size()


## The cells the carried special covers when the Crane lands on `landing`.
static func _area(board: BoardModel, landing: Vector2i, carried: String) -> Array[Vector2i]:
	if carried == "rocket_row":
		return SpecialFiring.row_cells(board, landing.y)
	if carried == "rocket_col":
		return SpecialFiring.col_cells(board, landing.x)
	return SpecialFiring.rect_cells(board, landing, 1)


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
