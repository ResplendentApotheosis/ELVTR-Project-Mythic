# Test seams for the fall rework (IR-336 to IR-339, 30 Dec 2026): ONE record per moving piece per fall stage, the start-time check of IR-337 and the delay seam.
# Records come from AnimationSteps.piece_moves(steps) (API_CONTRACT_b.md section Q). Until that exists, records are derived from the OLD plan (one record per hop of every `fall` move and per spawn),
# so the tests run today and fail on the old chained structure (a piece that moves twice has two records).
# Check: run res://tests/presentation/test_fall_rework_ir336.gd and test_fall_start_ir337.gd.
extends RefCounted

const P := preload("res://tests/helpers/p2p4.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")
const FRAME: float = 1.0 / 60.0
const EPS: float = 0.0005
const SCAN: float = 0.005
## Plans holding any of these are skipped by the start-time check: their starts follow a named hold (IR-140, IR-151, IR-169 (7), IR-296, IR-332).
const HOLD_TYPES: Array[String] = ["light_up", "convert", "wave", "crane_react", "crane_knock", "crane_thud"]
const HOLD_FIRES: Array[String] = ["crane_takeoff", "orb_fire"]


static func has_api(name: String) -> bool:
	for m in (AnimationSteps as GDScript).get_script_method_list():
		if String(m.name) == name:
			return true
	return false


## The records of the plan: [{"stage", "step", "refill", "from", "to", "legs": Array[Vector2i], "start", "end"}].
static func records(steps: Array) -> Array[Dictionary]:
	if has_api("piece_moves"):
		var typed: Array[Dictionary] = []
		for s in steps:
			typed.append(s)
		return (AnimationSteps as GDScript).call("piece_moves", typed)
	var out: Array[Dictionary] = []
	var stage_of: Array[int] = []
	var stage: int = 0
	for i in range(steps.size()):
		if String(steps[i].type) == "clear":
			stage += 1
		stage_of.append(stage)
	for pc in P.falling_pieces(steps):
		var refill: bool = not pc.has("from")
		var to: Vector2i = pc.to
		var from: Vector2i = Vector2i(to.x, -1) if refill else pc.from
		out.append({"stage": stage_of[int(pc.step)], "step": int(pc.step), "refill": refill, "from": from, "to": to, "legs": [from, to], "start": float(pc.start), "end": float(pc.land)})
	return out


## The latest pop start of `cell` that is not after `limit` (-INF when none).
static func pop_before(steps: Array, cell: Vector2i, limit: float) -> float:
	var best: float = -INF
	for p in P.pop_starts(steps, cell):
		if p <= limit:
			best = maxf(best, p)
	return best


static func occupied(steps: Array, before: Dictionary, cell: Vector2i, t: float) -> bool:
	for pic in PictureTimeline.all_pictures_at(steps, t, before):
		if bool(pic.get("hidden", false)) or bool(pic.get("on_fade_layer", false)):
			continue
		if FP.overlap_scaled(pic.cell, float(pic.scale), cell) > FP.OVERLAP_LIMIT:
			return true
	return false


## True when a live picture OTHER than record `r`'s own covers more than 25 percent of `cell` at `t` (the piece's own picture is found by its analytic position along its legs and left out).
static func occupied_by_others(steps: Array, before: Dictionary, cell: Vector2i, t: float, r: Dictionary) -> bool:
	var legs: Array = r.legs
	var u: float = clampf((t - float(r.start)) / maxf(float(r.end) - float(r.start), 0.0001), 0.0, 1.0)
	var own: Vector2 = FP._along(legs, u * u)
	for pic in PictureTimeline.all_pictures_at(steps, t, before):
		if bool(pic.get("hidden", false)) or bool(pic.get("on_fade_layer", false)):
			continue
		if (pic.cell as Vector2).distance_to(own) < 0.03:
			continue
		if FP.overlap_scaled(pic.cell, float(pic.scale), cell) > FP.OVERLAP_LIMIT:
			return true
	return false


## The earliest time record `r`'s piece may start because of the first board cell it enters (30 Dec 2026: only that cell; the later cells of a long path are passed while the pieces ahead move on): for that cell, the time that cell became free (no OTHER picture over 25 percent, IR-233)
## minus the time the piece needs to reach it (and one frame of slack for a far cell, as its arrival time is a model). A cell whose occupant is a piece that starts moving away at or before the
## piece's arrival counts as free from that piece's start (IR-337 (5): lockstep). -INF when nothing holds it (cells free for 0.1 s or more before), INF when a cell is still occupied on arrival by a piece that stays.
## (30 Dec 2026: was the final target cell only, which wrongly held a long path to the vacating of its LAST cell.)
static func target_free(steps: Array, before: Dictionary, r: Dictionary, recs: Array[Dictionary] = []) -> float:
	var rs: Array[Dictionary] = recs if not recs.is_empty() else records(steps)
	var worst: float = -INF
	for pc in path_cells(r):
		var c: Vector2i = pc.cell
		if c.y < 0 or c.x < 0 or c.x > 8 or c.y > 8:
			continue
		var delta: float = float(pc.delta)
		var arrive: float = float(r.start) + delta
		var free_at: float = -INF
		if occupied_by_others(steps, before, c, arrive, r):
			var found: float = -INF
			for q in rs:
				if q != r and (q.legs as Array)[0] == c and float(q.start) <= arrive + EPS:
					found = maxf(found, float(q.start))
			if found == -INF:
				return INF
			free_at = found
		else:
			var t: float = arrive
			var limit: float = maxf(0.0, arrive - 0.1)
			while t - SCAN >= limit and not occupied_by_others(steps, before, c, t - SCAN, r):
				t -= SCAN
			free_at = -INF if t <= limit + 0.0001 and limit > 0.0 else t
		if free_at != -INF:
			worst = maxf(worst, free_at - delta - (FRAME if delta > 0.0 else 0.0))
		break   # only the FIRST board cell the piece enters can hold its start; later cells are passed through while the pieces ahead move on (no overlap is the job of IR-179's tests)
	return worst


## When record `r`'s own piece is in place: its previous landing in an earlier stage, else 0.
static func source_ready(recs: Array[Dictionary], r: Dictionary) -> float:
	var ready: float = 0.0
	for q in recs:
		if q != r and not bool(r.refill) and q.to == r.from and int(q.stage) < int(r.stage):
			ready = maxf(ready, float(q.end))
	return ready


## The cells a record's piece passes in order after its start cell, with the time (seconds after its start) at which its picture first overlaps each one:
## [{"cell", "delta"}]. A vertical leg passes every cell between its ends; a diagonal leg only enters its end cell. The first cell is entered at once (IR-224: the piece starts
## in the frame the pop starts); later cells when the piece has covered (path length so far - 1) of the whole path (the fall speeds up: distance share = (time share) squared).
static func path_cells(r: Dictionary) -> Array[Dictionary]:
	return P.path_reach(r.legs, float(r.end) - float(r.start))


## The latest "pop start minus the time the piece needs to reach that cell" over the cells on the record's OWN path (not its start cell): a piece may start up to that long
## before a far cell's pop, because it only gets there later. A pop counts when it is not after the moment the piece reaches the cell plus one frame, and when no other piece was
## refilled into or passed that cell after the pop and before this piece got there.
static func path_pop(steps: Array, recs: Array[Dictionary], r: Dictionary, late: bool = false) -> float:
	var last_p: float = -INF
	for pc in path_cells(r):
		var c: Vector2i = pc.cell
		var reach: float = float(r.start) + float(pc.delta)
		var p: float = pop_before(steps, c, (float(r.start) if late else reach) + FRAME + EPS)
		if p == -INF:
			continue
		var refilled: bool = false
		for q in recs:
			if q != r and (q.to == c or (q.legs as Array).has(c)) and float(q.start) >= p - EPS and float(q.start) <= reach + EPS:
				refilled = true
		if not refilled:
			last_p = maxf(last_p, p if late else p - float(pc.delta) - (FRAME if float(pc.delta) > 0.0 else 0.0))
	return last_p


## True when the plan holds a step that makes a start follow a named hold (those moves are not used by the generic start check).
static func has_hold(steps: Array) -> bool:
	for s in steps:
		if HOLD_TYPES.has(String(s.type)) or (String(s.type) == "fire" and HOLD_FIRES.has(String(s.get("name", "")))) or String(s.get("hold_rule", "")) != "":
			return true
	return false


## Start-time violations of IR-337 (3): for each record, start must be in [required, required + 1/60] with required = the latest of target free, source ready and path pop. Returns {"checked", "bad": Array[String], "info": Array[Dictionary]}.
static func start_violations(steps: Array, before: Dictionary, recs: Array[Dictionary]) -> Dictionary:
	var bad: Array[String] = []
	var info: Array[Dictionary] = []
	for r in recs:
		var tf: float = target_free(steps, before, r, recs)
		var sr: float = source_ready(recs, r)
		var pp: float = path_pop(steps, recs, r)
		var pp_late: float = path_pop(steps, recs, r, true)
		var required: float = maxf(sr, maxf(pp, tf))   # earliest the piece may start (a far cell's pop counts less the time to get there)
		var required_late: float = maxf(sr, maxf(pp_late, tf))   # the start the rule expects within one frame (cells entered at once count in full)
		var delta: float = float(r.start) - required_late
		info.append({"r": r, "target_free": tf, "source_ready": sr, "path_pop": pp, "required": required, "delta": delta})
		var label: String = "%s>%s stage %d start %.3f (target free %.3f, source %.3f, path pop %.3f)" % [r.from, r.to, r.stage, r.start, tf, sr, pp]
		if tf == INF:
			bad.append(label + " starts while its target is still occupied")
		elif float(r.start) - required < -EPS:
			bad.append(label + " starts %.3f s BEFORE it may" % (required - float(r.start)))
		elif delta > FRAME + EPS and not bool(r.refill):   # a refill piece stacked above the board keeps its column's order (lockstep with the piece ahead), so only its early side is checked
			bad.append(label + " starts %.3f s after it may (limit 1/60)" % delta)
	return {"checked": recs.size(), "bad": bad, "info": info}


## The delay seam (API_CONTRACT_b.md section Q): `extra` = {column: seconds} added to the fall time of every piece landing in that column; {} clears it.
static func set_extra(extra: Dictionary) -> bool:
	if not has_api("set_test_fall_extra"):
		return false
	(AnimationSteps as GDScript).call("set_test_fall_extra", extra)
	return true


static func clear_extra() -> void:
	if has_api("set_test_fall_extra"):
		(AnimationSteps as GDScript).call("set_test_fall_extra", {})


## Plays the bot's first `n` moves of `level`/`seed_value` and returns the n-th plan as {"steps", "before", "events", "after", "m"} (or {} when the run ends sooner). Plain FP.run, kept in one place.
static func nth_move(level: int, seed_value: int, n: int) -> Dictionary:
	var moves: Array[Dictionary] = FP.run(level, seed_value, n)
	if moves.size() < n:
		return {}
	return moves[n - 1]


## Rebuilds the plan of a played move (same events, same before grid, the logic board after the move) so a seam set after the first run can take effect.
static func rebuild(m: Dictionary) -> Array[Dictionary]:
	var steps: Array[Dictionary] = AnimationSteps.build(m.events, m.before, m.after_board, 0)
	AnimationSteps.retime_finale(steps)
	return steps
