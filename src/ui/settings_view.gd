# The Settings page (IR-307, IR-309): Music, Sound effects and Vibration switches (saved at once), Replay the opening story, Credits,
# AI use, New game (behind a confirm box) and the version footer. The scene opens Credits, AI use and the replay from the signals below.
# Check: tests/screens/test_settings_audio_ir307_308.gd and test_new_game_ir309.gd.
class_name SettingsView
extends ScreenView

signal replay_opening_requested
signal credits_requested
signal ai_use_requested
signal new_game_confirmed

const SWITCHES: Array = [
	["MusicSwitch", "music", "Music"], ["SfxSwitch", "sfx", "Sound effects"], ["VibrationSwitch", "vibration", "Vibration"],
]

var _save: SaveService = null
var _switches: Dictionary = {}   # setting key -> its toggle Button
var _dialog: Control


func _init() -> void:
	super("SettingsView", "Settings")
	for s in SWITCHES:
		var b: Button = UiKit.button("", true, Vector2(0, 110))
		b.name = String(s[0])
		b.toggle_mode = true
		b.toggled.connect(_on_switch.bind(String(s[1]), String(s[2]), b))
		content.add_child(b)
		_switches[String(s[1])] = b
		_show_switch_text(b, String(s[2]), true)
	content.add_child(_entry("ReplayOpeningButton", "Replay the opening story", replay_opening_requested))
	content.add_child(_entry("CreditsButton", "Credits", credits_requested))
	content.add_child(_entry("AiUseButton", "How the art and story were made (AI use)", ai_use_requested))
	var short_line: Label = ScreenView.body(_ai_short_line())
	short_line.name = "AiUseShortLine"
	content.add_child(short_line)
	var new_game: Button = UiKit.button("New game (erases progress)", true, Vector2(0, 110))
	new_game.name = "NewGameButton"
	new_game.pressed.connect(func() -> void: _dialog.visible = true)
	content.add_child(new_game)
	var version: Label = UiKit.label("Version %s" % ProjectSettings.get_setting("application/config/version", ""), UiKit.FONT_SMALL - 4)
	version.name = "VersionLabel"
	content.add_child(version)
	_build_dialog()


## The short AI-use line, read from the same file as the AI use page.
func _ai_short_line() -> String:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/ui/ai_use.json"))
	return String((data as Dictionary).get("text", "")) if data is Dictionary else ""


func refresh(save: SaveService) -> void:
	_save = save
	_dialog.visible = false
	for key in _switches:
		var b: Button = _switches[key]
		b.set_pressed_no_signal(bool(save.setting(String(key))))
		_show_switch_text(b, _switch_name(String(key)), b.button_pressed)


func _entry(node_name: String, text: String, sig: Signal) -> Button:
	var b: Button = UiKit.button(text, true, Vector2(0, 110))
	b.name = node_name
	b.pressed.connect(func() -> void: sig.emit())
	return b


func _switch_name(key: String) -> String:
	for s in SWITCHES:
		if String(s[1]) == key:
			return String(s[2])
	return key


func _show_switch_text(b: Button, label: String, on: bool) -> void:
	b.text = "%s: %s" % [label, "on" if on else "off"]


func _on_switch(on: bool, key: String, label: String, b: Button) -> void:
	_show_switch_text(b, label, on)
	if _save != null:
		AudioSwitches.set_switch(_save, key, on)


## The confirm box over the page (hidden until New game is pressed).
func _build_dialog() -> void:
	_dialog = ColorRect.new()
	_dialog.name = "NewGameDialog"
	(_dialog as ColorRect).color = Color(0.03, 0.02, 0.05, 0.6)
	_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	_dialog.visible = false
	add_child(_dialog)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = "KitPanel"
	panel.custom_minimum_size = Vector2(820, 0)
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	panel.add_child(box)
	var text: Label = ScreenView.body("Start again from Level 1? Your levels, fragments and guardians will be lost.", UiKit.FONT_BODY)
	text.name = "DialogText"
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(text)
	var keep: Button = UiKit.button("Keep playing")
	keep.name = "KeepButton"
	keep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	keep.pressed.connect(func() -> void: _dialog.visible = false)
	box.add_child(keep)
	var erase: Button = UiKit.button("Erase and restart", true)
	erase.name = "EraseButton"
	erase.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	erase.pressed.connect(func() -> void:
		_dialog.visible = false
		new_game_confirmed.emit())
	box.add_child(erase)
