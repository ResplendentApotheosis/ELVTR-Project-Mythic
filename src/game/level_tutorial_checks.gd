# Validator checks for the optional `tutorial` swap hint of a level file (IR-89).
# Single-special names: no check that the swap makes the special (OQ-98 A). Combo names: both hint
# cells must hold the right pinned specials (OQ-119). No hint cell may be under moss, for any name
# (GDD row 121, OQ-121 A). Errors start with "IR-89: ".
# Check: tests/level_loader/test_tutorial_ir89.gd and test_tutorial_combo_ir89.gd.
class_name LevelTutorialChecks
extends RefCounted

# "match" is PROVISIONAL (OQ-213 b, owner yes pending): level 1 teaches a plain match that hits a bramble.
const TEACH: Array[String] = ["match", "rocket", "firecracker", "crane", "orb", "rocket_rocket", "rocket_firecracker", "tap_special"]
const TAP_TEACH: String = "tap_special"   # IR-111: the hand taps ONE pinned special
const TAP_TILES: Array[String] = ["line_h", "line_v", "firecracker", "crane"]
## The combo tutorials (IR-89, GDD row 119): their two hint cells must hold pinned specials.
const COMBO_TEACH: Array[String] = ["rocket_rocket", "rocket_firecracker"]
const ROCKET_TILES: Array[String] = ["line_h", "line_v"]


static func check(level: Dictionary, shape_ok: bool, errors: Array) -> void:
	var field: Variant = level.get("tutorial")
	if field == null:
		return
	if not field is Dictionary:
		errors.append("IR-89: tutorial must be null or an object")
		return
	var tut: Dictionary = field
	if not TEACH.has(str(tut.get("teach", ""))) or not tut.get("teach") is String:
		errors.append("IR-89: tutorial.teach must be one of %s, found %s" % [TEACH, tut.get("teach")])
	# IR-111 (OQ-222): "tap_special" shows the hand on ONE cell; every other name needs two neighbouring cells
	var tap: bool = tut.get("teach") is String and tut.get("teach") == TAP_TEACH
	var want_cells: int = 1 if tap else 2
	var cells: Variant = tut.get("hint_cells")
	if not cells is Array or (cells as Array).size() != want_cells:
		errors.append("IR-89: tutorial.hint_cells must be exactly %d cell%s" % [want_cells, "" if want_cells == 1 else "s"])
		return
	var points: Array[Vector2i] = []
	for c in cells:
		if not c is Array or (c as Array).size() != 2 or not _is_number(c[0]) or not _is_number(c[1]):
			errors.append("IR-89: each hint cell must be a pair of numbers [x, y]")
			return
		points.append(Vector2i(LevelLoader.as_int(c[0]), LevelLoader.as_int(c[1])))
	if not tap:
		var gap: Vector2i = (points[0] - points[1]).abs()
		if gap.x + gap.y != 1:
			errors.append("IR-89: the two hint cells must be different, orthogonal neighbours")
	if not shape_ok:
		return
	var board: BoardModel = LevelLoader.build_layers(level, 1)
	for p in points:
		if p.x < 0 or p.y < 0 or p.x >= board.width or p.y >= board.height:
			errors.append("IR-89: hint cell (%d,%d) is outside the board" % [p.x, p.y])
		elif not board.is_playable(p.x, p.y):
			errors.append("IR-89: hint cell (%d,%d) is not a playable cell" % [p.x, p.y])
		elif board.get_content(p.x, p.y) != null:
			errors.append("IR-89: hint cell (%d,%d) holds an obstacle, not a plain piece" % [p.x, p.y])
		elif board.overlay_hp(p.x, p.y) > 0:
			# GDD row 121 (OQ-121 A): a piece under moss is locked and can't be swapped (IR-54),
			# so the shown swap could never be made, whatever the tutorial teaches.
			errors.append("IR-89: hint cell (%d,%d) is under moss, so it can't be swapped" % [p.x, p.y])
	var teach: Variant = tut.get("teach")
	if tap and not points.is_empty() and not TAP_TILES.has(_pinned_tile(level, points[0])):
		errors.append("IR-89: tutorial 'tap_special' needs a special pinned in fixed_tiles (%s) on its hint cell" % [TAP_TILES])
	if teach is String and COMBO_TEACH.has(teach):
		_check_combo(level, String(teach), points, errors)


## OQ-119 (owner decision, chat 4 Dec 2026): each hint cell needs a `fixed_tiles` entry of the right
## kind. rocket_rocket: two Rockets (line_h / line_v, any mix). rocket_firecracker: one Rocket and one
## firecracker, either order. Checked from the file only; no swap is played.
static func _check_combo(level: Dictionary, teach: String, points: Array[Vector2i], errors: Array) -> void:
	var tiles: Array[String] = []
	for p in points:
		tiles.append(_pinned_tile(level, p))
	var rockets: int = 0
	var firecrackers: int = 0
	for t in tiles:
		if ROCKET_TILES.has(t):
			rockets += 1
		elif t == "firecracker":
			firecrackers += 1
	var ok: bool = rockets == 2 if teach == "rocket_rocket" else (rockets == 1 and firecrackers == 1)
	if not ok:
		var want: String = "two Rockets (line_h/line_v)" if teach == "rocket_rocket" else "one Rocket (line_h/line_v) and one firecracker"
		errors.append("IR-89: tutorial '%s' needs its hint cells pinned in fixed_tiles as %s, found %s" % [teach, want, tiles])


## The `tile` of the first fixed_tiles entry on `cell`, or "" if none.
static func _pinned_tile(level: Dictionary, cell: Vector2i) -> String:
	for t in LevelLoader.array_of(level.get("fixed_tiles")):
		if not t is Dictionary:
			continue
		var d: Dictionary = t
		if LevelLoader.as_int(d.get("x"), -1) == cell.x and LevelLoader.as_int(d.get("y"), -1) == cell.y:
			return String(d.get("tile", ""))
	return ""


static func _is_number(v: Variant) -> bool:
	return v is int or v is float
