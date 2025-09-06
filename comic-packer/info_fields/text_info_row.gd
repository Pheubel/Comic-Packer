@tool
class_name TextInfoRow
extends InfoRow


@onready var info_text_edit := %InfoTextEdit


func _ready() -> void:
	# silly work around, since multi-line does not add the new text to the signal
	info_text_edit.text_changed.connect(func (text: String = "") -> void:
		value_changed.emit(text if not text.is_empty() else info_text_edit.text)
	)
	include_check_button.toggled.connect(_set_control_visible.bind(info_text_edit))
	if flags & 8:
		_set_control_visible(include_check_button.button_pressed, info_text_edit)


func populate(value: Variant) -> void:
	assert(value is String or value is StringName)
	
	info_text_edit.text = value


func get_value() -> Variant:
	return info_text_edit.text
