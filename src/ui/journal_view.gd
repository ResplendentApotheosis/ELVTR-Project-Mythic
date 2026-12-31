# The Journal page (IR-310): rows for the opening story and every story scene, grouped by chapter. Seen rows show the name, the level and Replay;
# unseen rows show "???" and "Level N". Emits replay_requested(beat); the scene plays it without touching progress.
# Check: tests/screens/test_journal_ir310.gd.
class_name JournalView
extends ScreenView

signal replay_requested(beat: int)


func _init() -> void:
	super("JournalView", "Journal")


func refresh(save: SaveService) -> void:
	ScreenView.clear(content)
	var chapter: int = 0
	for e in JournalModel.entries(save):
		var d: Dictionary = e
		if int(d.chapter) != chapter:
			chapter = int(d.chapter)
			var head: Label = UiKit.label("Chapter %d" % chapter, UiKit.FONT_BODY, "NumberLabel")
			head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			content.add_child(head)
		content.add_child(_row(d))


func _row(d: Dictionary) -> Control:
	var panel: PanelContainer = banner("JournalRow_%d" % int(d.beat))
	var row: HBoxContainer = ScreenView.banner_row(panel)
	# title and sub-line are one block (RowText), centred in the banner
	var names: VBoxContainer = VBoxContainer.new()
	names.name = "RowText"
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.add_child(ScreenView.body(String(d.title), UiKit.FONT_BODY))
	if bool(d.seen):
		var where: String = "The opening story" if String(d.kind) == "opening" else "Level %d" % int(d.level)
		names.add_child(ScreenView.body(where, UiKit.FONT_SMALL - 4))
	row.add_child(names)
	if bool(d.seen):
		var replay: Button = UiKit.button(String(d.button), true, Vector2(240, 90))
		replay.name = "ReplayButton_%d" % int(d.beat)
		replay.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		replay.pressed.connect(func() -> void: replay_requested.emit(int(d.beat)))
		row.add_child(replay)
	elif String(d.button) != "":
		var reach: Label = UiKit.label(String(d.button), UiKit.FONT_SMALL, "NumberLabel")
		reach.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(reach)
	row.custom_minimum_size.y = 90.0   # every banner is as tall as one with a Replay button, so the rows look alike
	return panel
