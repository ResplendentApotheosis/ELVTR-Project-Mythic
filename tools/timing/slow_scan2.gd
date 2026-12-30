# Scratch: for every fuzz move, the longest time any playable cell (piece before and after) is empty by the picture timeline, with the cell and the special events of the move.
# Usage: -s res://tools/timing/slow_scan2.gd -- <levels...>   Prints "EMP level seed move win empty_s cell t_from | total | specials | row8_max".
extends SceneTree

const FP := preload("res://tools/timing/fuzz_debug.gd")


func _initialize() -> void:
	var levels: Array[int] = []
	for x in OS.get_cmdline_user_args():
		levels.append(int(x))
	for level in levels:
		for sd in [1, 2, 3, 4, 5, 6, 7, 8]:
			for m in FP.run(level, sd, 30):
				var total: float = AnimationSteps.total_duration(m.steps)
				var run: Dictionary = {}
				var best: float = 0.0
				var best_c: Vector2i = Vector2i(-1, -1)
				var best_t: float = 0.0
				var row8: float = 0.0
				var tm: float = 0.0
				while tm <= total:
					var pics: Array = PictureTimeline.all_pictures_at(m.steps, tm, m.before)
					for y in range(9):
						for x in range(9):
							var c: Vector2i = Vector2i(x, y)
							if not m.before.has(c):
								continue
							var covered: bool = false
							for p in pics:
								if FP.overlap(p.cell, c) > 0.25:
									covered = true
									break
							if not covered:
								if not run.has(c): run[c] = tm
							elif run.has(c):
								var l: float = tm - float(run[c])
								if float(run[c]) > 0.0 or true:
									if l > best:
										best = l; best_c = c; best_t = float(run[c])
									if y == 8 and l > row8: row8 = l
								run.erase(c)
					tm += 0.02
				# runs still open at the end are cells left empty (holes by design or after-state): ignored
				var sp: Dictionary = {}
				for e in m.events:
					if String(e.type) in ["blast", "rocket_fire", "orb_fire", "combo", "crane_takeoff", "lantern_lit", "cart_piece_freed", "cart_done", "collected", "win", "special_created"]:
						var k: String = String(e.type) + (":" + String(e.kind) if String(e.kind) != "" else "")
						sp[k] = int(sp.get(k, 0)) + 1
				print("EMP L%d s%d m%d win=%s %.2f %s %.2f | plan %.2f | row8 %.2f | %s" % [level, sd, m.move, str(m.win), best, str(best_c), best_t, total, row8, str(sp)])
	print("DONE")
	quit(0)
