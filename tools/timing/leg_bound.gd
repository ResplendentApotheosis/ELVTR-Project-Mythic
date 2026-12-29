# For each bot move with a cell empty 0.50 s or more: how many fall legs the piece that fills the cell makes (each leg is at least the fall floor), so the shortest
# possible empty time if legs stay separate. Run: -s res://tools/timing/leg_bound.gd [-- level...]
# Check: one line per move: actual empty time, legs, bound, first leg start, kind of clear.
extends SceneTree

const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var levels: Array = [2, 3, 6, 10, 15, 18, 20, 21, 25]
	if a.size() > 0:
		levels = []
		for x in a:
			levels.append(int(x))
	var bad: int = 0
	var longest: float = 0.0
	for level in levels:
		for seed_value in range(1, 9):
			for m in FP.run(level, seed_value, 60):
				if bool(m.win) or float(m.m.empty) < AnimationSteps.EMPTY_CELL_MAX - 0.0005:
					continue
				bad += 1
				longest = maxf(longest, float(m.m.empty))
				var cell: Vector2i = m.m.empty_cell
				var st: Array[float] = AnimationSteps.start_times(m.steps)
				var order: Array[int] = AnimationSteps.play_order(m.steps)
				var cur: Vector2i = cell
				var legs: int = 0
				var first_start: float = -1.0
				var spawned: bool = false
				var held: bool = false
				for oi in range(order.size() - 1, -1, -1):
					var i: int = order[oi]
					var s: Dictionary = m.steps[i]
					if String(s.type) == "fall":
						for mv in s.moves:
							if mv["to"] == cur and mv["from"] != cur:
								legs += 1
								cur = mv["from"]
								first_start = st[i]
								held = held or bool(s.get("lantern_hold", false))
								break
					elif String(s.type) == "spawn" and not spawned:
						for p in s.pieces:
							if p.cell == cur:
								spawned = true
								legs += 1
								first_start = st[i]
								held = held or bool(s.get("lantern_hold", false))
				print("L%d s%d m%d empty %.2f at %s legs %d%s bound %.2f first_leg_start %.2f%s" % [level, seed_value, m.move, float(m.m.empty), str(cell), legs, "+spawn" if spawned else "", float(legs) * 0.2846, first_start, " HELD" if held else ""])
	print("TOTAL over ", bad, " longest ", longest)
	quit()
