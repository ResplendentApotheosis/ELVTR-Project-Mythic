# Scores flicker in a run of screenshots (IR-179). Of the pixels that change between frame n-1 and n, it counts the share whose colour is BACK at frame n+1 or n+2:
# smooth motion scores 0, a picture that jumps back and forth scores high. report() names the worst move; the target is 1 % or less.
# Check: run res://tests/presentation/test_no_flicker_ir179.gd (T6, T6b), or tools/timing/flicker_run.gd for the real screen.
class_name FlickerProbe
extends RefCounted

const TARGET: float = 0.01
const SAME: float = 0.02   # two colours closer than this (per channel) count as the same


## frames: Array of Image, one per drawn frame. Returns the share (0..1) over the whole run.
static func return_share(frames: Array) -> float:
	var changed: int = 0
	var back: int = 0
	for n in range(1, frames.size() - 1):
		var before: Image = frames[n - 1]
		var now: Image = frames[n]
		var after1: Image = frames[n + 1]
		var after2: Image = frames[n + 2] if n + 2 < frames.size() else null
		var w: int = now.get_width()
		var h: int = now.get_height()
		for y in range(h):
			for x in range(w):
				var c0: Color = before.get_pixel(x, y)
				var c1: Color = now.get_pixel(x, y)
				if _same(c0, c1):
					continue
				changed += 1
				if _same(c0, after1.get_pixel(x, y)) or (after2 != null and _same(c0, after2.get_pixel(x, y))):
					back += 1
	if changed == 0:
		return 0.0
	return float(back) / float(changed)


## per_move: move name -> share. ok = every share is at or under the 1 % target.
static func report(per_move: Dictionary) -> Dictionary:
	var worst: String = ""
	var worst_share: float = -1.0
	for name in per_move:
		var share: float = float(per_move[name])
		if share > worst_share:
			worst = String(name)
			worst_share = share
	return {"worst": worst, "worst_share": maxf(worst_share, 0.0), "ok": worst_share <= TARGET}


static func _same(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) <= SAME and absf(a.g - b.g) <= SAME and absf(a.b - b.b) <= SAME
