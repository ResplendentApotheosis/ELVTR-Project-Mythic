# Prints every picture PictureTimeline puts on one cell at a list of times, with id and layer. Usage: -- <level> <seed> <move> <x> <y> <t0> <t1> <step>
# Check: e.g. "-- 6 1 4 2 8 0.1 1.4 0.1" lists ids like g2,7 (standing) and g2,6 (fading).
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")


func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var c: Vector2i = Vector2i(int(a[3]), int(a[4]))
	var m: Dictionary = PB.move_of(int(a[0]), int(a[1]), int(a[2]))
	var t: float = float(a[5])
	while t <= float(a[6]):
		var parts: PackedStringArray = []
		for p in PictureTimeline.all_pictures_at(m.steps, t, m.before):
			var cell: Vector2 = p.cell
			if absf(cell.x - float(c.x)) < 0.75 and absf(cell.y - float(c.y)) < 0.75:
				parts.append("%s(%s)[%s%s y=%.2f a=%.2f s=%.2f]" % [str(p.id), p.kind, p.layer, " FADE" if bool(p.get("on_fade_layer", false)) else "", cell.y, float(p.get("alpha", 1.0)), float(p.scale)])
		print("t=%.3f %s" % [t, " ".join(parts)])
		t += float(a[7])
	quit()
