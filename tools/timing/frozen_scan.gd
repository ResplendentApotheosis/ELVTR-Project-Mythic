# Replays the frozen 153 slow moves (tests/data/slow_moves_153_frozen.txt) and prints those that still have a cell bare 0.50 s or more by picture (IR-356). Optional first argument: only this cause text.
# Usage: godot --headless --path . -s res://tools/timing/frozen_scan.gd
# Check: one line per failing move (level seed move, longest bare, cell, plan length) and a count.
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")


func _initialize() -> void:
	var bad: int = 0
	var over1: int = 0
	var over15: int = 0
	var longest: float = 0.0
	var n: int = 0
	for e in PB.frozen():
		var m: Dictionary = PB.move_of(int(e.level), int(e.seed), int(e.move))
		if m.is_empty() or bool(m.win):
			print("MISSING/WIN ", e)
			continue
		n += 1
		var r: Dictionary = PB.of_move(m)
		longest = maxf(longest, float(r.worst))
		if float(r.worst) >= 1.0:
			over1 += 1
		if float(r.worst) >= 1.5:
			over15 += 1
		if PB.fails(float(r.worst), 0.0):
			bad += 1
			print("FAIL L%d s%d m%d %.2f at %s from %.2f plan %.2f | was %.2f | %s" % [e.level, e.seed, e.move, r.worst, str(r.cell), r.from, r.total, e.bare_s, String(e.cause).substr(0, 40)])
	print("frozen moves %d, still bare >= 0.5 s: %d (over 1 s: %d, over 1.5 s: %d), longest %.2f" % [n, bad, over1, over15, longest])
	quit()
