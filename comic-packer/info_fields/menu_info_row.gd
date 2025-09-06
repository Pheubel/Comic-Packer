@tool
class_name MenuInfoRow
extends InfoRow


@export var items: PackedStringArray: set = set_items

@onready var menu_info_button: OptionButton = $MenuInfoButton


func _ready() -> void:
	menu_info_button.item_selected.connect(func (idx: int) -> void:
		value_changed.emit(menu_info_button.get_item_text(idx))
	)
	include_check_button.toggled.connect(_set_control_visible.bind(menu_info_button))
	if flags & 8:
		_set_control_visible(include_check_button.button_pressed, menu_info_button)


func populate(value: Variant) -> void:
	assert(value is String or value is StringName)
	
	if not is_node_ready():
		await ready
	
	menu_info_button.selected = items.find(String(value))


func get_value() -> Variant:
	return items[menu_info_button.selected] if menu_info_button.selected != -1 else ""


func set_items(list: PackedStringArray) -> void:
	items = list
	
	if not is_node_ready():
		await ready
	
	menu_info_button.clear()
	for item in list:
		menu_info_button.add_item(item)
	
	if menu_info_button.selected >= menu_info_button.item_count or menu_info_button.item_count == 0:
		menu_info_button.selected = menu_info_button.item_count - 1
