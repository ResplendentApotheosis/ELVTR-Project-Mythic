# GUT test for IR-363 (1a), OQ-389 (b): the TRUST CHECK of the producer's tool that names the holding step. The file tests/data/holding_step_handcheck.md has ten sampled rows (id H01 to H10, level/seed/move, cell,
# bare time, the step the tool named, the plan steps in the bare window, and a `verdict` column the owner or producer fills with agree or disagree). This test checks only that the file exists, has ten
# distinct rows with every column, that each named move can be replayed, and that the verdict column exists. It NEVER asserts what a verdict says. Check: -gselect=test_holding_step_handcheck_ir363.
extends GutTest

const PB := preload("res://tests/helpers/picture_bare.gd")
const PATH: String = "res://tests/data/holding_step_handcheck.md"


func _rows() -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	for l in FileAccess.get_file_as_string(PATH).split("\n"):
		var t: String = String(l).strip_edges()
		if t.begins_with("| H"):
			var cols: PackedStringArray = t.trim_prefix("|").trim_suffix("|").split("|")
			var clean: PackedStringArray = []
			for c in cols:
				clean.append(String(c).strip_edges())
			out.append(clean)
	return out


func test_IR363_1a_the_handcheck_file_exists_with_ten_rows_and_a_verdict_column() -> void:
	assert_true(FileAccess.file_exists(PATH), "%s exists" % PATH)
	var text: String = FileAccess.get_file_as_string(PATH)
	assert_true(text.contains("| verdict |"), "the table has a `verdict` column")
	var rows: Array[PackedStringArray] = _rows()
	assert_eq(rows.size(), 10, "ten sampled rows")
	var ids: Dictionary = {}
	for r in rows:
		assert_eq(r.size(), 7, "a row has 7 columns (id, row, cell, bare, tool named, plan steps, verdict): %s" % str(r))
		ids[r[0]] = true
		assert_true(r[4] != "" and r[5] != "", "the tool's step and the plan's steps are listed for %s" % r[0])
		# the verdict (column 7) is deliberately not asserted
	assert_eq(ids.size(), 10, "ten distinct row ids")


func test_IR363_1a_every_row_names_a_move_that_can_be_replayed() -> void:
	if not FileAccess.file_exists(PATH):
		fail_test("handcheck file missing")
		return
	var re: RegEx = RegEx.create_from_string("L(\\d+) seed (\\d+) move (\\d+)")
	for r in _rows():
		var m: RegExMatch = re.search(r[1])
		assert_not_null(m, "%s: the row column reads 'L<level> seed <s> move <n>'" % r[0])
		if m == null:
			continue
		var mv: Dictionary = PB.move_of(int(m.get_string(1)), int(m.get_string(2)), int(m.get_string(3)))
		assert_false(mv.is_empty(), "%s: %s can be replayed" % [r[0], r[1]])
