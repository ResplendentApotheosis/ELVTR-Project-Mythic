# Turns one Crane trace record (IR-115, BoardModel.crane_trace) into a short readable line for the debug panel and console.
# Check: turn debug on, make a Crane carrying a Rocket or Firecracker fly; the debug panel and console show the line.
class_name CraneTraceText
extends RefCounted


## "Crane (3,2) carrying rocket_row: goal OB02 (unfreed fragment first), 5 cells considered, landed (4,1), tie-break: most targets"
static func line(record: Dictionary) -> String:
	var from: Vector2i = record.get("from", Vector2i(-1, -1))
	var winner: Vector2i = record.get("winner", Vector2i(-1, -1))
	var candidates: Array = record.get("candidates", [])
	return "Crane (%d,%d) carrying %s: goal %s (%s), %d cells considered, landed (%d,%d), tie-break: %s" % [
		from.x, from.y, String(record.get("carried", "?")), String(record.get("goal", "?")),
		String(record.get("reason", "?")), candidates.size(), winner.x, winner.y, String(record.get("tie_break", "?"))]
