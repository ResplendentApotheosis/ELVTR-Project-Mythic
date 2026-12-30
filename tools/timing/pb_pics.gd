# Scratch: pictures near a cell of a fuzz move at given times. Usage: -s res://tools/timing/pb_pics.gd -- level seed move cx cy t1,t2,...
extends SceneTree
const PB := preload("res://tests/helpers/picture_bare.gd")
func _initialize() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var m: Dictionary = PB.move_of(int(a[0]), int(a[1]), int(a[2]))
	for ts in a[5].split(","):
		var tt: float = float(ts)
		var o: String = ""
		for pic in PictureTimeline.all_pictures_at(m.steps, tt, m.before):
			if absf(pic.cell.x - float(a[3])) < 0.7 and absf(pic.cell.y - float(a[4])) < 0.7:
				o += "\n    %s %s cell=%s sc=%.2f al=%.2f hid=%s layer=%s" % [pic.id, pic.kind, str(pic.cell), float(pic.scale), float(pic.alpha), str(pic.hidden), pic.layer]
		print("T %.2f%s" % [tt, o])
	quit(0)
