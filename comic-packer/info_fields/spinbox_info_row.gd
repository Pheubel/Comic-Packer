@tool
class_name SpinboxInfoRow
extends InfoRow


@export var min_value: float: set = set_min_value
@export var max_value: float: set = set_max_value
@export var step: float = 1.0: set = set_step
@export var is_int: bool

@onready var info_spin_box: SpinBox = $InfoSpinBox


func _ready() -> void:
	info_spin_box.value_changed.connect(value_changed.emit)
	include_check_button.toggled.connect(_set_control_visible.bind(info_spin_box))
	if flags & 8:
		_set_control_visible(include_check_button.button_pressed, info_spin_box)


func populate(value: Variant) -> void:
	assert(value is String or value is int or value is float)
	
	if not is_node_ready():
		await ready
	
	info_spin_box.value = value


func get_value() -> Variant:
	return int(info_spin_box.value) if is_int else info_spin_box.value


func set_min_value(value: float) -> void:
	min_value = value
	
	if not is_node_ready():
		await ready
	
	info_spin_box.min_value = min_value


func set_max_value(value: float) -> void:
	max_value = value
	
	if not is_node_ready():
		await ready
	
	info_spin_box.max_value = max_value


func set_step(value: float) -> void:
	step = value
	
	if not is_node_ready():
		await ready
	
	info_spin_box.step = step
