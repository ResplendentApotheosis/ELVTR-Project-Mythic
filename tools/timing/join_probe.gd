# Plan-level IR-385 probe: per falling piece of Level 1 moves, prints join-speed problems (same analysis as test_fall_join_ir385). Usage: godot --headless --path . -s res://tools/timing/join_probe.gd -- <seeds> [move] [verbose]
# Check: prints one line per problem piece and a total; with a move number and "v", the per-frame table of each problem piece.
extends SceneTree

const T := preload("res://tests/presentation/test_fall_join_ir385.gd")
const PB := preload("res://tests/helpers/picture_bare.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	FallJoin.debug = a.has("dbg")
	FallJoin.enabled = not a.has("off")
	var seeds: int = int(a[0])
	var only: int = int(a[1]) if a.size() > 1 else 0
	var verbose: bool = a.size() > 2
	var t: Node = T.new()
	var total: int = 0
	var pieces: int = 0
	for sd in range(int(a[3]) if a.size() > 3 else 1, seeds + 1):
		for m in PB.replay(1, sd, 40):
			if only > 0 and int(m.move) != only:
				continue
			var has_out: bool = (m.steps as Array).any(func(x: Dictionary) -> bool: return String(x.type) == "outcome")
			if a.has("nofin") and has_out:
				continue
			if a.has("fin") and not has_out:
				continue
			var tracks: Dictionary = t.plan_tracks(m.steps, m.before)
			pieces += tracks.size()
			for id in tracks:
				var r: Dictionary = t.analyse(tracks[id])
				if int(r.up) > 0 or int(r.drops) > 0 or int(r.zero) > 0:
					total += 1
					print("seed %d move %d piece %s up %d drops %d zero %d minratio %.2f chain %d" % [sd, int(m.move), str(id), r.up, r.drops, r.zero, r.min_ratio, t.max_chain(m.steps)])
					if verbose:
						var prev: float = 0.0
						var tr: Array = tracks[id]
						for i in range(tr.size()):
							var sp: float = (float(tr[i].y) - float(tr[i - 1].y)) * 60.0 if i > 0 else 0.0
							print("   f%d t=%.3f y=%.4f v=%.2f" % [i, float(tr[i].t), float(tr[i].y), sp])
	print("JOIN MISS stats (gap frames: count) ", FallJoin.stats)
	print("TOTAL problem pieces %d of %d" % [total, pieces])
	t.free()
	quit()
