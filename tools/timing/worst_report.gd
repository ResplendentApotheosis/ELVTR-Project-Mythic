# Writes reports/timing/worst_30_slow_moves.txt (IR-362): the 30 longest bare-cell moves of tools/timing/slow_moves_report.txt (holds left out), each replayed so the longest no-motion gap, the cell and a plain cause are measured, not copied.
# Usage: godot --headless --path . -s res://tools/timing/worst_report.gd   Check: 30 rows, longest_bare_s falling; the replayed length equals the report's (a "differs" note names any that do not).
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")
const FR := preload("res://tests/helpers/fall_records.gd")
const SRC: String = "res://tools/timing/slow_moves_report.txt"
const OUT: String = "res://reports/timing/worst_30_slow_moves.txt"
const READY_TYPES: Array[String] = ["clear", "wave", "fire", "swap", "convert", "special", "collect", "shuffle", "light_up", "spin", "hit", "obstacle_cleared", "crane_react", "crane_thud", "crane_knock", "orb_blast", "orb_whirl"]


func _initialize() -> void:
	var rows: Array[Dictionary] = []
	for line in FileAccess.get_file_as_string(SRC).split("\n"):
		var p: PackedStringArray = line.split("\t")
		if p.size() == 8 and p[6] != "hold" and p[0].is_valid_int():
			rows.append({"level": int(p[0]), "seed": int(p[1]), "move": int(p[2]), "len": float(p[4]), "cells": p[5], "cause": p[6]})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.len) > float(b.len))
	var out: PackedStringArray = []
	out.append("# worst 30 slow moves (IR-362): the longest picture-based bare cells of the bot runs in tools/timing/slow_moves_report.txt (levels 1-10, 15, 17, 18, 20, 21, 24, 25, 30, 35; seeds 1-8; 30 moves each)")
	out.append("# level\tseed\tmove\tlongest_bare_s\tlongest_gap_s\tcell\tcause\tplain_cause")
	var n: int = 0
	var differs: PackedStringArray = []
	for r in rows:
		if n >= 30:
			break
		var m: Dictionary = PB.move_of(int(r.level), int(r.seed), int(r.move))
		if m.is_empty():
			continue
		var pb: Dictionary = PB.of_move(m)
		if absf(float(pb.worst) - float(r.len)) > 0.015:
			differs.append("L%d s%d m%d: report %.2f, replay %.2f" % [r.level, r.seed, r.move, r.len, pb.worst])
		var cell: Vector2i = pb.cell
		out.append("%d\t%d\t%d\t%.2f\t%.2f\t%d,%d\t%s\t%s" % [r.level, r.seed, r.move, float(pb.worst), float(m.m.still2), cell.x, cell.y, r.cause, _plain(m, cell, float(pb.from) + float(pb.worst))])
		n += 1
	if differs.size() > 0:
		out.append("# differs from the report file: " + "; ".join(differs))
	var f: FileAccess = FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n")
	f.close()
	print("worst report: %d rows, %d differ" % [n, differs.size()])
	quit()


func _plain(m: Dictionary, cell: Vector2i, run_end: float) -> String:
	var steps: Array = m.steps
	var st: Array[float] = AnimationSteps.start_times(steps)
	var kinds: Dictionary = {}
	for s in steps:
		var ty: String = String(s.type)
		if ty.begins_with("crane"):
			kinds["Crane"] = true
		elif ty.begins_with("orb"):
			kinds["Orb"] = true
		elif ty == "fire":
			kinds[String(s.get("kind", "special")).capitalize()] = true
		elif ty == "light_up":
			kinds["lantern"] = true
		elif ty == "cart_roll_off" or ty == "cart_free":
			kinds["cart"] = true
	var arrival: Dictionary = {}
	for rec in FR.records(steps):
		if rec.to == cell and float(rec.start) <= run_end + 0.02 and float(rec.end) >= run_end - 0.02:
			if arrival.is_empty() or float(rec.start) > float(arrival.start):
				arrival = rec
	var what: String = "no special" if kinds.is_empty() else "+".join(PackedStringArray(kinds.keys()))
	if arrival.is_empty():
		return "move with %s: no piece arrives at the cell in time (it is refilled late)" % what
	var ready: float = 0.0
	var by: String = "start"
	for i in range(int(arrival.step)):
		var ty: String = String(steps[i].type)
		if READY_TYPES.has(ty) and st[i] + float(steps[i].get("duration", 0.0)) >= ready:
			ready = st[i] + float(steps[i].get("duration", 0.0))
			by = ty
	var gap: float = float(arrival.start) - ready
	return "move with %s: the %s of cell %d,%d starts at %.2f s, %.2f s after %s ended%s" % [what, "refill" if bool(arrival.refill) else "fall", cell.x, cell.y, float(arrival.start), maxf(gap, 0.0), by, " (a wait the animation added)" if gap > 0.03 else " (the logic order itself)"]
