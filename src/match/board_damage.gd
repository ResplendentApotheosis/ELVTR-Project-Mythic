# Gives hits to obstacle layers (overlay, content, underlay) and removes them at 0 hp.
# A "hitset" Dictionary is shared by one special / one combo / one match, so each obstacle takes
# at most one hit from it (IR-10, IR-12, IR-13, IR-14, IR-45). Check: test_damage_and_obstacles.gd.
class_name BoardDamage
extends RefCounted

const HealingDew: GDScript = preload("res://src/obstacles/ob04_healing_dew.gd")


## A special covering this cell: one hit to its top obstacle layer (IR-09). Dew is never hit.
static func hit_top_layer(board: BoardModel, cell: Vector2i, hitset: Dictionary, events: Array[BoardEvent]) -> void:
	if board.overlay_hp(cell.x, cell.y) > 0:
		hit_overlay(board, cell, hitset, events)
	elif board.get_content(cell.x, cell.y) != null:
		hit_content(board, board.get_content(cell.x, cell.y), hitset, events)
	elif board.underlay_hp(cell.x, cell.y) > 0:
		hit_underlay(board, cell, hitset, events)


## Says where one special, combo or booster use STARTS (IR-53, GDD row 162 option B): if any of the
## `starts` cells has dew right now (before the use does anything), the use gives dew to every cell it
## covers. Measured once per use: the first call stores the answer in the shared hitset, later calls
## (a Crane's landing, a second part of a combo) keep it.
static func set_dew_start(board: BoardModel, hitset: Dictionary, starts: Array[Vector2i]) -> void:
	if hitset.has("gives_dew"):
		return
	var gives: bool = false
	for c in starts:
		if board.has_dew(c.x, c.y):
			gives = true
	hitset["gives_dew"] = gives


## A fresh hitset for a use that starts on one cell (see set_dew_start).
static func new_hitset(board: BoardModel, start: Vector2i) -> Dictionary:
	var hitset: Dictionary = {}
	set_dew_start(board, hitset, [start] as Array[Vector2i])
	return hitset


## After a use has cleared and hit its cells: if its starting cell had dew, every covered cell gets dew
## (goo that survived still blocks it, OQ-56). A hitset with no start recorded gives no dew.
static func give_dew_to_covered(board: BoardModel, covered: Array[Vector2i], hitset: Dictionary, events: Array[BoardEvent]) -> void:
	if bool(hitset.get("gives_dew", false)):
		HealingDew.spread_to_covered(board, covered, events)
	GoalHook.announce(board, events)


## Hits a match gives: the layer under/over its own pieces (IR-15) and every adjacent-match
## obstacle or overlay next to any of its pieces, once each (IR-14). Diagonals never count.
## A match on dew spreads it to all its cells (IR-53), after the goo under them took its hit (OQ-56).
static func hit_by_match(board: BoardModel, match_cells: Array[Vector2i], events: Array[BoardEvent]) -> void:
	var hitset: Dictionary = {}
	var in_match: Dictionary = {}
	for c in match_cells:
		in_match[c] = true
	for c in match_cells:
		# Owner decision OQ-41 (chat 27 Nov 2026): a matched piece under an overlay is cleared and
		# hits the overlay only, not the underlay below it.
		if board.overlay_hp(c.x, c.y) > 0:
			hit_overlay(board, c, hitset, events)
		elif board.underlay_hp(c.x, c.y) > 0:
			hit_underlay(board, c, hitset, events)
	HealingDew.spread_by_match(board, match_cells, events)
	GoalHook.announce(board, events)
	for c in match_cells:
		for n in neighbours(c):
			if in_match.has(n) or not board.is_playable(n.x, n.y):
				continue
			if board.overlay_hp(n.x, n.y) > 0:
				if ObstacleRegistry.behaviour(board.overlay_id(n.x, n.y)).takes_adjacent_match_hits():
					hit_overlay(board, n, hitset, events)
				continue
			var content: BoardContent = board.get_content(n.x, n.y)
			if content != null and ObstacleRegistry.behaviour(content.id).takes_adjacent_match_hits():
				hit_content(board, content, hitset, events)


static func hit_overlay(board: BoardModel, cell: Vector2i, hitset: Dictionary, events: Array[BoardEvent]) -> void:
	var key: String = "overlay:%d,%d" % [cell.x, cell.y]
	if hitset.has(key):
		return
	hitset[key] = true
	var id: String = board.overlay_id(cell.x, cell.y)
	var hp: int = board.overlay_hp(cell.x, cell.y) - 1
	board.set_overlay_hp(cell.x, cell.y, hp)
	events.append(make_hit_event(cell, "overlay", id, hp))
	if hp <= 0:
		events.append_array(ObstacleRegistry.behaviour(id).on_cleared(board, id, cell, null))
		GoalHook.announce(board, events)


static func hit_underlay(board: BoardModel, cell: Vector2i, hitset: Dictionary, events: Array[BoardEvent]) -> void:
	var id: String = board.underlay_id(cell.x, cell.y)
	if not ObstacleRegistry.behaviour(id).takes_hits():
		return   # healing dew is never damaged (IR-53)
	var key: String = "underlay:%d,%d" % [cell.x, cell.y]
	if hitset.has(key):
		return
	hitset[key] = true
	var hp: int = board.underlay_hp(cell.x, cell.y) - 1
	board.set_underlay_hp(cell.x, cell.y, hp)
	events.append(make_hit_event(cell, "underlay", id, hp))
	if hp <= 0:
		events.append_array(ObstacleRegistry.behaviour(id).on_cleared(board, id, cell, null))
		GoalHook.announce(board, events)


static func hit_content(board: BoardModel, content: BoardContent, hitset: Dictionary, events: Array[BoardEvent]) -> void:
	if hitset.has(content):
		return
	var behaviour: ObstacleBehaviour = ObstacleRegistry.behaviour(content.id)
	if not behaviour.can_be_hit(content):
		return
	hitset[content] = true
	behaviour.on_special_hit(board, content, events)


static func neighbours(c: Vector2i) -> Array[Vector2i]:
	return [c + Vector2i.UP, c + Vector2i.DOWN, c + Vector2i.LEFT, c + Vector2i.RIGHT]


static func make_hit_event(cell: Vector2i, layer: String, id: String, hp_left: int) -> BoardEvent:
	var e: BoardEvent = BoardEvent.new("hit")
	e.cell = cell
	e.data = {"layer": layer, "id": id, "hp": maxi(hp_left, 0)}
	return e


## The hit event of a content obstacle: the usual hp left, plus the hp it started with and its footprint (the view picks its crack picture from them).
static func make_content_hit_event(content: BoardContent) -> BoardEvent:
	var e: BoardEvent = make_hit_event(content.rect.position, "content", content.id, content.hp)
	e.data["hp_start"] = content.hp_start
	e.data["rect"] = content.rect
	return e
