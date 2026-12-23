# Counts the piece pictures a board view really holds (a scan of the group "piece_pictures", not the view's own table of cells) and compares
# them with what the logic board holds (IR-177). A picture nobody owns is freed, a missing one is built again, one log line is printed.
# Check: run res://tests/presentation/test_no_leftover_pictures_ir177.gd.
class_name ViewAudit
extends RefCounted

static var repair_count: int = 0


static func reset_counters() -> void:
	repair_count = 0


## Frees extra pictures, rebuilds missing ones. Returns {"extra": k, "missing": m}. Logs and counts only when it repaired something.
static func run(view: GreyboxBoardView, level_id: int = 0) -> Dictionary:
	var result: Dictionary = {"extra": 0, "missing": 0}
	if view == null or view.board == null:
		return result
	var legit: Dictionary = view.owned_pictures()   # instance id -> true
	for n in view.picture_nodes():
		if not legit.has(n.get_instance_id()):
			n.get_parent().remove_child(n)
			n.queue_free()
			result.extra += 1
	var wanted: Dictionary = BoardSnapshot.piece_grid(view.board)
	for cell in wanted:
		if not view.has_live_picture(cell):
			view.rebuild_picture(cell, wanted[cell])
			result.missing += 1
	if int(result.extra) + int(result.missing) > 0:
		repair_count += 1
		print("PICTURES repaired: level=%d extra=%d missing=%d" % [level_id, result.extra, result.missing])
	return result
