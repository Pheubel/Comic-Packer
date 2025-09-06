@tool
class_name InfoRow
extends HBoxContainer


signal value_changed(value: Variant)


@export var element_name: String: set = set_element_name
@export_flags("One off:1", "Simplified:2", "Full:4", "Optional:8", "Keep original element name:16") var flags: int = 4: set = set_fags


@onready var include_check_button: CheckButton = %IncludeCheckButton


func populate(_value: Variant) -> void:
	assert(false, "Not implemented in child class.")
	pass


func get_value() -> Variant:
	assert(false, "Not implemented in child class.")
	return null


func is_included() -> bool:
	return %IncludeCheckButton.button_pressed if bool(flags & 8) else true


func as_xml_node() -> String:
	return get_xml_template().format({
		"element_name": element_name, 
		"element_content": get_value(),
	})


func get_xml_template() -> String:
	return "<{element_name}>{element_content}</{element_name}>"


func set_element_name(value: String) -> void:
	element_name = value
	
	if not is_node_ready():
		await ready
	
	%InfoLabel.text = element_name if flags & 16 else element_name.capitalize()


func set_fags(value: int) -> void:
	flags = value
	
	if not is_node_ready():
		await ready
	
	include_check_button.visible = bool(flags & 8)


func _set_control_visible(state: bool, node: Control) -> void:
	node.visible = state
