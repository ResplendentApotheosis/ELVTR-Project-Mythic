# Probe: level 36 Rocket+Rocket swap at many cells/seeds; logs plan steps, rocket-cell pictures, pictures on non-playable cells.
# Usage: -s res://tools/timing/level36_rr.gd -- [verbose]
extends SceneTree

func _initialize() -> void:
	var verbose: bool = OS.get_cmdline_user_args().size() > 0
	var flat_bad: int = 0
	var total: int = 0
	var pairs: Array = []
	for p in [[Vector2i(1,1),Vector2i(2,1)],[Vector2i(2,2),Vector2i(3,2)],[Vector2i(2,4),Vector2i(2,3)],[Vector2i(3,2),Vector2i(3,1)],[Vector2i(4,2),Vector2i(5,2)],[Vector2i(2,3),Vector2i(2,4)],[Vector2i(4,6),Vector2i(5,6)],[Vector2i(1,4),Vector2i(2,4)],[Vector2i(0,0),Vector2i(1,0)],[Vector2i(6,3),Vector2i(6,4)]]:
		pairs.append(p)
	for sd in range(1, 9):
		for pr in pairs:
			var att: LevelAttempt = LevelLoader.load_file("res://levels/level_036.json", {"seed": sd})
			var b: BoardModel = att.board
			var a: Vector2i = pr[0]
			var t: Vector2i = pr[1]
			if not b.is_playable(a.x, a.y) or not b.is_playable(t.x, t.y): continue
			b.auto_shuffle = false
			b.set_piece(a.x, a.y, "rocket_row", "R")
			b.set_piece(t.x, t.y, "rocket_col", "B")
			var before: Dictionary = BoardSnapshot.piece_grid(b)
			var ev: Array[BoardEvent] = MatchResolver.swap(b, a, t)
			var steps: Array[Dictionary] = AnimationSteps.build(ev, before, b)
			var st: Array[float] = AnimationSteps.start_times(steps)
			total += 1
			var tot: float = AnimationSteps.total_duration(steps)
			# non-playable pictures
			var badc: Dictionary = {}
			var tt: float = 0.0
			while tt <= tot:
				for pic in PictureTimeline.all_pictures_at(steps, tt, before):
					var c: Vector2 = pic.cell
					var ci := Vector2i(roundi(c.x), roundi(c.y))
					if absf(c.x - ci.x) < 0.45 and absf(c.y - ci.y) < 0.45 and not b.is_playable(ci.x, ci.y) and ci.x >= 0 and ci.x < 9 and ci.y >= 0 and ci.y < 9:
						var k: String = "%s %s" % [str(ci), str(pic.get("look", pic.get("kind", "")))]
						if not badc.has(k): badc[k] = tt
				tt += 0.02
			# rocket pictures in flight
			var fly_frames: int = 0
			tt = 0.0
			while tt <= tot:
				for pic in PictureTimeline.all_pictures_at(steps, tt, before):
					if str(pic).find("rocket") >= 0 and str(pic).find("fly") >= 0: fly_frames += 1
				tt += 1.0/60.0
			var evn: Array = ev.map(func(e: BoardEvent) -> String: return e.type)
			print("seed %d swap %s>%s total=%.2f steps=%d flyframes=%d nonplayable_pics=%d ev=%s" % [sd, a, t, tot, steps.size(), fly_frames, badc.size(), str(evn).substr(0,120)])
			if badc.size() > 0: print("   BAD ", str(badc).substr(0,300)); flat_bad += 1
			if verbose:
				for i in range(steps.size()):
					var s: Dictionary = steps[i]
					print("   #%d %s %.3f+%.3f %s %s" % [i, s.type, st[i], float(s.get("duration",0)), str(s.get("name","")), str(s.get("cell",s.get("cells","")))  .substr(0,80)])
	print("cases=%d with_nonplayable=%d" % [total, flat_bad])
	quit(0)
