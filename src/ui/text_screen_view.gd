# A page that only shows one text from a data file: Credits (data/ui/credits.json) and "How the art and story were made" (data/ui/ai_use.json).
# The owner writes the words in the file; the Label is named AiUseText or CreditsText. Check: tests/screens/test_settings_audio_ir307_308.gd.
class_name TextScreenView
extends ScreenView

var _file: String
var _label: Label


func _init(view_name: String, file: String, label_name: String) -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	var title: String = String((data as Dictionary).get("title", "")) if data is Dictionary else ""
	super(view_name, title)
	_file = file
	_label = ScreenView.body("", UiKit.FONT_BODY)
	_label.name = label_name
	content.add_child(_label)
	if data is Dictionary:
		_label.text = String((data as Dictionary).get("text", ""))
