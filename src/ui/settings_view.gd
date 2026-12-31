# The Settings page (IR-307, IR-309): Music, Sound effects and Vibration switches (saved at once), Replay the opening story, Credits,
# AI use, Start over (behind a confirm box) and the version footer. The scene opens Credits, AI use and the replay from the signals below.
# Check: tests/screens/test_settings_audio_ir307_308.gd and test_start_over_ir340_342.gd.
class_name SettingsView
extends ScreenView

signal replay_opening_requested
signal credits_requested
signal ai_use_requested
signal start_over_confirmed

## The ONE source of the three Start over labels (IR-340).
const START_OVER_LABELS: Dictionary = {"button": "Start over", "yes": "Yes, start over", "keep": "Keep my progress"}
const SWITCHES: Array = [
	["MusicSwitch", "music", "Music"], ["SfxSwitch", "sfx", "Sound effects"], ["VibrationSwitch", "vibration", "Vibration"],
]

var _save: SaveService = null
var _switches: Dictionary = {}   # setting key -> its toggle Button
var _dialog: Control
var _start_over_button: Button
var _keep_button: Button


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
	_start_over_button = UiKit.button(String(START_OVER_LABELS.button), true, Vector2(0, 110))
	_start_over_button.name = "StartOverButton"
	_start_over_button.pressed.connect(_open_dialog)
	content.add_child(_start_over_button)
	_add_test_switches()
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
	_dialog.name = "StartOverDialog"
	(_dialog as ColorRect).color = Color(0.03, 0.02, 0.05, 0.6)
	_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	_dialog.visible = false
	_dialog.gui_input.connect(_on_backdrop_input)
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
	var text: Label = ScreenView.body("Start over from Level 1? Your levels, fragments and guardians will be lost. Your sound settings stay.", UiKit.FONT_BODY)
	text.name = "DialogText"
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(text)
	_keep_button = UiKit.button(String(START_OVER_LABELS.keep))
	_keep_button.name = "StartOverKeepButton"
	_keep_button.focus_mode = Control.FOCUS_ALL
	_keep_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_keep_button.pressed.connect(close_start_over)
	box.add_child(_keep_button)
	var yes: Button = UiKit.button(String(START_OVER_LABELS.yes), true)
	yes.name = "StartOverYesButton"
	yes.focus_mode = Control.FOCUS_ALL
	yes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	yes.pressed.connect(func() -> void:
		_dialog.visible = false
		start_over_confirmed.emit())
	box.add_child(yes)


func _open_dialog() -> void:
	_dialog.visible = true
	_keep_button.grab_focus()   # IR-342: Enter right after opening means "keep", never the wipe


## IR-340: closes the box as "Keep my progress" (nothing is written).
func close_start_over() -> void:
	_dialog.visible = false


## IR-342: no Start over while a level is in play.
func set_level_playing(playing: bool) -> void:
	_start_over_button.visible = not playing
	_start_over_button.disabled = playing
	if playing:
		close_start_over()


func _on_backdrop_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var panel: Control = _keep_button.get_parent().get_parent() as Control
	if not panel.get_global_rect().has_point(_dialog.get_global_transform() * click.position):
		close_start_over()


## The back key closes the box only (consumed, so Settings stays open).
func _input(event: InputEvent) -> void:
	if _dialog != null and _dialog.visible and event.is_action_pressed("ui_cancel"):
		close_start_over()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT) and _dialog != null:
		close_start_over()


## The owner's playtest switches (IR-359): "Wobble (test)" and "Landing squash (test)", in debug builds only. They set the DebugPanel switches and are never saved.
func _add_test_switches() -> void:
	if not DebugPanel.available():
		return
	var panel: DebugPanel = DebugPanel.new()
	for pair in [["WobbleTestSwitch", "SWAP_WOBBLE_ENABLED", "Wobble (test)"], ["LandingTestSwitch", "LANDING_JUICE_ENABLED", "Landing squash (test)"], ["LandingV2TestSwitch", "LANDING_V2", "Landing v2 numbers (test)"], ["CosmeticKeysTestSwitch", "COSMETIC_KEYS_ENABLED", "Tilt and crouch (test)"], ["InputEarlyTestSwitch", "INPUT_EARLY_ENABLED", "Input right after landing (test)"]]:
		var b: Button = UiKit.button("", true, Vector2(0, 110))
		b.name = String(pair[0])
		b.toggle_mode = true
		b.button_pressed = panel.is_on(String(pair[1]))
		b.text = "%s: %s" % [pair[2], "on" if b.button_pressed else "off"]
		var switch_name: String = String(pair[1])
		var label: String = String(pair[2])
		b.toggled.connect(func(on: bool) -> void:
			panel.set_switch(switch_name, on)
			b.text = "%s: %s" % [label, "on" if on else "off"])
		content.add_child(b)
	content.add_child(panel)   # kept in the tree so the switches can apply to the window; it has no rows of its own
	panel.visible = false
