# Lists every IR-355 test-1b violation (falls into Orb target cells not within 1/60 s after their pop), grouped by plan. Run: -s res://tools/timing/ir355_viol.gd
# Check: prints one line per violation and a count per plan.
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")
const FR := preload("res://tests/helpers/fall_records.gd")
const R3 := preload("res://tests/helpers/round3.gd")
const FRAME: float = 1.0 / 60.0


func _initialize() -> void:
	var seen: Dictionary = {}
	var total: int = 0
	for e in PB.frozen():
		var m: Dictionary = PB.move_of(int(e.level), int(e.seed), int(e.move))
		if m.is_empty() or seen.has(PB.tag(m)):
			continue
		seen[PB.tag(m)] = true
		if R3.idx(m.steps, "fire", "orb_fire").is_empty() or not R3.idx(m.steps, "wave").is_empty():
			continue
		var steps: Array = m.steps
		var st: Array[float] = R3.starts(steps)
		var recs: Array[Dictionary] = FR.records(steps)
		var tgs: Array = []
		for fi in R3.idx(steps, "fire", "orb_fire"):
			for ci in R3.idx(steps, "clear"):
				if ci > fi and absf(st[ci] - st[fi]) <= 0.02:
					var pops: Dictionary = {}
					var delays: Array = steps[ci].get("delays", [])
					for k in range(steps[ci].cells.size()):
						pops[steps[ci].cells[k]] = st[ci] + (float(delays[k]) if k < delays.size() else 0.0)
					tgs.append({"clear": ci, "pops": pops})
					break
		var n: int = 0
		for res in FR.start_violations(steps, m.before, recs).info:
			var r: Dictionary = res.r
			for tg in tgs:
				if tg.pops.has(r.to) and int(r.step) > int(tg.clear) and not bool(r.refill):
					if float(res.target_free) == INF or float(r.start) - float(res.required) < -0.0005 or float(res.delta) > FRAME + 0.0005:
						n += 1
						print("  %s fall %s>%s step %d start %.3f may %.3f delta %.3f free %.3f own_pop %.3f" % [PB.tag(m), r.from, r.to, r.step, r.start, res.required, res.delta, res.target_free, tg.pops[r.to]])
		print("PLAN %s viol %d" % [PB.tag(m), n])
		total += n
	print("TOTAL %d" % total)
	quit()
