# Test helper for pull-to-bump (IR-155 to IR-160, 22 Dec 2026): plays a swap WITH the bump flag through load(), so a missing
# 4th parameter fails one test at run time instead of breaking a whole script at parse time.
# API: MatchResolver.swap(board, from, to, bump: bool = false) (tests/API_CONTRACT.md section 43). Check: used by the *_ir157/158/159/160 tests.
extends RefCounted

const RESOLVER_PATH: String = "res://src/match/match_resolver.gd"


## MatchResolver.swap(board, from, to, bump) with the flag passed on purpose (true or false).
static func swap(board: BoardModel, from: Vector2i, to: Vector2i, bump: bool) -> Array[BoardEvent]:
	var out: Array[BoardEvent] = []
	var script: GDScript = load(RESOLVER_PATH)
	var result: Variant = script.callv("swap", [board, from, to, bump])
	if result == null:
		return out
	for e in result:
		out.append(e)
	return out


## One entry per `bump` event, in event order: [from_cell (= L), bumped cell, kind].
static func pairs(events: Array) -> Array:
	var out: Array = []
	for e in events:
		if e.type == "bump":
			out.append([e.cells[0], e.cells[1], String(e.data.get("kind", ""))])
	return out


## The bumped cells only, in event order.
static func cells(events: Array) -> Array:
	var out: Array = []
	for e in events:
		if e.type == "bump":
			out.append(e.cells[1])
	return out
