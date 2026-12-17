# Base class for the `dew_given` report-event tests (IR-53 report event, IR-105 test 10; 17 Dec 2026).
# Helpers to read the events by source, compare cells as a set, check the event order and the "events == new dew" invariant.
# Contract: tests/API_CONTRACT.md section 34. Check: run tests/obstacles/test_dew_given_*.gd.
extends "res://tests/helpers/gourd_test_base.gd"

## Event types that are the "effect" of a dew-giving step (a match, a special, a booster, a Crane, a gourd).
const EFFECT_TYPES: Array = ["match", "rocket_fire", "blast", "orb_fire", "combo", "crane_takeoff", "crane_landing", "booster", "gourd_opened"]


func _board() -> BoardModel:
	var board: BoardModel = BB.blank()
	board.palette = BB.spread_palette()
	board.moves = 10
	return board


## Every `dew_given` event, in order.
func given(events: Array) -> Array:
	return EV.of_type(events, "dew_given")


## The cells of every `dew_given` event with this source (untyped, in order).
func given_cells(events: Array, source: String) -> Array:
	var out: Array = []
	for e in given(events):
		if String(e.data.get("source", "")) == source:
			out.append(e.cell)
	return out


## Fails unless the `dew_given` events of this source are exactly `want` (as a set, and no cell twice).
func assert_given(events: Array, source: String, want: Array, why: String) -> void:
	var have: Array = given_cells(events, source)
	assert_eq(have.size(), want.size(), "%s: %d '%s' dew_given events wanted, got %d: %s" % [why, want.size(), source, have.size(), have])
	assert_true(EV.same_set(EV.to_set(have), EV.to_set(want)), "%s: the '%s' cells differ, got %s, wanted %s" % [why, source, have, want])


func last_index_of_type(events: Array, type: String, before: int = -1) -> int:
	var limit: int = events.size() if before < 0 else before
	var found: int = -1
	for i in range(limit):
		if events[i].type == type:
			found = i
	return found


## Order checks that hold for every move (IR-53 report event, "Order"): a "match" or "special" dew_given sits after its own
## effect (and, for a match, its `clear`) and before the next `fall`; a "gourd" one sits after its `gourd_opened`
## with no `fall` in between.
func assert_dew_order(events: Array, why: String) -> void:
	for i in range(events.size()):
		var e: BoardEvent = events[i]
		if e.type != "dew_given":
			continue
		var src: String = String(e.data.get("source", ""))
		var lf: int = last_index_of_type(events, "fall", i)
		var effect: int = -1
		for j in range(lf + 1, i):
			if EFFECT_TYPES.has(events[j].type):
				effect = j
		assert_gt(effect, -1, "%s: dew_given %s (%s) has no effect event of its own since the last fall" % [why, e.cell, src])
		if src == "match":
			var m: int = last_index_of_type(events, "match", i)
			assert_gt(m, lf, "%s: a 'match' dew_given %s needs a `match` event after the last fall" % [why, e.cell])
			var c: int = EV.index_after(events, "clear", m)
			assert_true(c > -1 and c < i, "%s: a 'match' dew_given %s comes after that match's `clear`" % [why, e.cell])
		elif src == "gourd":
			var g: int = last_index_of_type(events, "gourd_opened", i)
			assert_gt(g, lf, "%s: a 'gourd' dew_given %s needs a `gourd_opened` after the last fall" % [why, e.cell])
		elif src == "special":
			var ok: bool = false
			for j in range(lf + 1, i):
				if events[j].type != "match" and EFFECT_TYPES.has(events[j].type):
					ok = true
			assert_true(ok, "%s: a 'special' dew_given %s needs a special/booster/Crane effect event after the last fall" % [why, e.cell])
		else:
			fail_test("%s: dew_given %s has an unknown source '%s'" % [why, e.cell, src])


func dew_set(board: BoardModel) -> Dictionary:
	return EV.to_set(BB.dew_cells(board))


## Runs `run` (returns the events of one tap / swap / booster) and checks the invariant (IR-53 report event, test (c)): the
## number of `dew_given` events == the increase in dewy cells; no cell twice; each event's cell had no dew before and has
## dew after; if a tracker is given, its dew progress equals the dewy cells (events change no count). Returns the events.
func check_resolve(board: BoardModel, run: Callable, t: Variant, why: String) -> Array:
	var before: Dictionary = dew_set(board)
	var events: Array = run.call()
	var after: Dictionary = dew_set(board)
	var evs: Array = given(events)
	assert_eq(evs.size(), after.size() - before.size(), "%s: dew_given count %d must equal the %d new dewy cells" % [why, evs.size(), after.size() - before.size()])
	var seen: Dictionary = {}
	for e in evs:
		assert_false(seen.has(e.cell), "%s: %s appears twice" % [why, e.cell])
		seen[e.cell] = true
		assert_false(before.has(e.cell), "%s: %s had dew before the resolve" % [why, e.cell])
		assert_true(after.has(e.cell), "%s: %s has no dew after the resolve" % [why, e.cell])
	if t != null:
		assert_eq(units(t, 0), mini(after.size(), 81), "%s: goal progress equals the dewy cells" % why)
	assert_dew_order(events, why)
	return events


## "x,y,source" of every dew_given, in order (to compare two runs).
func given_signature(events: Array) -> Array:
	var out: Array = []
	for e in given(events):
		out.append("%d,%d,%s" % [e.cell.x, e.cell.y, String(e.data.get("source", ""))])
	return out
