# For each bot move with a cell empty 0.50 s or more: the clearing step (flags) and the steps that run before the cell is refilled. Run: -s res://tools/timing/cap_why.gd [-- level...]
# Check: one line per move; the count at the end equals cap_count.gd.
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
	for level in levels:
		for seed_value in range(1, 9):
			for m in FP.run(level, seed_value, 60):
				if bool(m.win) or float(m.m.empty) < AnimationSteps.EMPTY_CELL_MAX - 0.0005:
					continue
				bad += 1
				var cell: Vector2i = m.m.empty_cell
				var st: Array[float] = AnimationSteps.start_times(m.steps)
				var why: String = ""
				var between: PackedStringArray = []
				var pop_i: int = -1
				for i in range(m.steps.size()):
					var s: Dictionary = m.steps[i]
					if String(s.type) == "clear" and (s.cells as Array).has(cell) and pop_i < 0:
						pop_i = i
						why = "clear#%d%s%s%s%s" % [i, " skip" if bool(s.get("skip_pop", false)) else "", " with=%s" % str(s.with) if s.has("with") else "", " glide" if s.has("glide_to") else "", " lifted" if (s.get("lifted", []) as Array).has(cell) else ""]
					if String(s.type) == "fire" and String(s.get("name", "")) == "crane_takeoff" and (s.get("from", s.cell) as Vector2i) == cell and pop_i < 0:
						pop_i = i
						why = "takeoff#%d" % i
				var fill: int = -1
				for i in range(m.steps.size()):
					var s2: Dictionary = m.steps[i]
					if String(s2.type) == "fall":
						for mv in s2.moves:
							if mv["to"] == cell and mv["from"] != cell and (fill < 0 or st[i] > st[fill]):
								fill = i
					elif String(s2.type) == "spawn":
						for p in s2.pieces:
							if p.cell == cell and (fill < 0 or st[i] > st[fill]):
								fill = i
				var ps: float = st[pop_i] if pop_i >= 0 else -1.0
				if fill >= 0 and pop_i >= 0:
					for i in range(m.steps.size()):
						var s3: Dictionary = m.steps[i]
						if st[i] >= ps - 0.001 and st[i] < st[fill] - 0.001 and not ["debris", "hit", "squash", "pop_span", "crane_thud", "obstacle_cleared", "special_bounce", "crane_react"].has(String(s3.type)):
							between.append("%s%s@%.2f" % [String(s3.type).substr(0, 5), ("/" + String(s3.get("name", "")).substr(0, 6)) if s3.has("name") else "", st[i]])
				print("L%d s%d m%d %.2f %s | %s | fill#%d%s@%.2f | %s" % [level, seed_value, m.move, float(m.m.empty), str(cell), why, fill, (" " + String(m.steps[fill].type) + (" at" if m.steps[fill].has("at") else "") + (" with=" + str(m.steps[fill].with) if m.steps[fill].has("with") else "")) if fill >= 0 else "", st[fill] if fill >= 0 else -1.0, " ".join(between)])
	print("TOTAL over ", bad)
	quit()
