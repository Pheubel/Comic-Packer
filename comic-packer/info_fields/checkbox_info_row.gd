@tool
class_name CheckboxInfoRow
extends InfoRow


@onready var check_box: CheckBox = $CheckBox


func _ready() -> void:
	check_box.toggled.connect(value_changed.emit)
	include_check_button.toggled.connect(_set_control_visible.bind(check_box))
	if flags & 8:
		_set_control_visible(include_check_button.button_pressed, check_box)


func populate(value: Variant) -> void:
	assert(value is bool)
	
	if not is_node_ready():
		await ready
	
	check_box.button_pressed = value


func get_value() -> Variant:
	return check_box.button_pressed
