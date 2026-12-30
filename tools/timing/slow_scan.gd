# Scratch: lists every fuzz move with a board standstill over 0.3 s, an empty cell over 0.5 s or a plan over 2.5 s, with events and the steps around the gap.
# Usage: godot --headless --path . -s res://tools/timing/slow_scan.gd -- <levels...>
extends SceneTree

const FP := preload("res://tools/timing/fuzz_debug.gd")


func _initialize() -> void:
	var levels: Array[int] = []
	for x in OS.get_cmdline_user_args():
		levels.append(int(x))
	var n: int = 0
	for level in levels:
		for sd in [1, 2, 3, 4, 5, 6, 7, 8]:
			for m in FP.run(level, sd, 30):
				n += 1
				var mm: Dictionary = m.m
				var tags: PackedStringArray = []
				var still: float = maxf(float(mm.still2), float(mm.still))
				if float(mm.still2) > 0.3: tags.append("STILL %.2f@%.2f" % [mm.still2, mm.still2_at])
				if float(mm.empty) > 0.5: tags.append("EMPTY %.2f %s <%s>" % [mm.empty, str(mm.empty_cell), mm.empty_kind])
				if float(mm.total) > 2.5: tags.append("PLAN %.2f" % mm.total)
				if tags.is_empty():
					continue
				var ev: Dictionary = {}
				for e in m.events:
					var k: String = String(e.type) + (":" + String(e.kind) if String(e.kind) != "" else "")
					ev[k] = int(ev.get(k, 0)) + 1
				print("MOVE L%d s%d m%d | %s | ev=%s" % [level, sd, m.move, " | ".join(tags), str(ev)])
				var st: Array[float] = AnimationSteps.start_times(m.steps)
				var at: float = float(mm.still2_at)
				var fl: bool = float(mm.still2) > 0.3
				for i in range(m.steps.size()):
					var s: Dictionary = m.steps[i]
					var d: float = float(s.get("duration", 0.0))
					var show: bool = false
					if fl and st[i] <= at + float(mm.still2) + 0.05 and st[i] + d >= at - 0.25: show = true
					if not fl and (float(mm.empty) > 0.5 or float(mm.total) > 2.5): show = (String(s.type) in ["wait", "fire", "special", "crane_react", "convert", "orb_whirl"]) or float(s.get("duration",0)) > 0.4
					if show:
						var ex: String = ""
						for k in ["name", "hold_rule", "cell", "from", "hold", "finale", "with", "at"]:
							if s.has(k): ex += " %s=%s" % [k, str(s[k])]
						print("   #%d %s %.2f-%.2f%s" % [i, s.type, st[i], st[i] + d, ex])
	print("SCANNED ", n)
	quit(0)
