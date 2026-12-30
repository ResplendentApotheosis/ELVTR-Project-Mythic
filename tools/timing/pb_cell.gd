# Prints which pictures overlap one cell over time for a fuzz move.
# Usage: godot --headless --path . -s res://tools/timing/pb_cell.gd -- <level> <seed> <move> <x> <y> <t0> <t1> [dt]
# Check: one line per sample: time and the pictures (id, kind, layer, cell, alpha) that overlap the cell by more than 25 percent.
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var m: Dictionary = PB.move_of(int(a[0]), int(a[1]), int(a[2]))
	var cell: Vector2i = Vector2i(int(a[3]), int(a[4]))
	var t: float = float(a[5])
	var dt: float = float(a[7]) if a.size() > 7 else 0.05
	while t <= float(a[6]):
		var line: String = "%.2f:" % t
		for p in PictureTimeline.all_pictures_at(m.steps, t, m.before):
			if bool(p.hidden):
				continue
			if FP.overlap_scaled(p.cell, float(p.scale), cell) > FP.OVERLAP_LIMIT:
				line += " [%s %s %s (%.2f,%.2f) a%.2f]" % [p.id, p.kind, p.layer, p.cell.x, p.cell.y, p.alpha]
		print(line)
		t += dt
	quit()
