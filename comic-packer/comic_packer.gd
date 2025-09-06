class_name ComicPacker
extends Control

enum ViewMode {
	ONE_OFF,
	SIMPLIFIED,
	FULL,
}

signal update_save_progress(progress: float)

const IMAGE_EXTENSIONS = ["png", "jpg", "jpeg", "bmp", "tga", "webp", "svg"]
var EMPTY_IMAGE: Image = Image.create_empty(1, 1, false, Image.FORMAT_R8)

@onready var open_file_dialog: FileDialog = %OpenFileDialog
@onready var save_file_dialog: FileDialog = %SaveFileDialog
@onready var save_progress_popup: PopupPanel = %SaveProgressPopup

@onready var project_popup_menu: PopupMenu = %ProjectPopupMenu
@onready var view_mode_popup_menu: PopupMenu = %ViewModePopupMenu

@onready var page_data_split_container: VSplitContainer = %PageDataSplitContainer
@onready var preview_texture: TextureRect = %PreviewTexture
@onready var page_list: ItemList = %PageList
@onready var page_info_container: VBoxContainer = %PageInfo
@onready var general_info: VBoxContainer = %GeneralInfo


var comic_info: Dictionary = {}
var page_info: Array[Dictionary] = []
var view_mode: ViewMode:
	set(mode):
		view_mode = mode
		_update_view()


func _ready() -> void:
	get_window().files_dropped.connect(_on_files_dropped)
	page_list.item_selected.connect(_on_item_selected)
	
	for info_node in general_info.get_children():
		if info_node is InfoRow:
			info_node.value_changed.connect(func (value: Variant) -> void:
				comic_info.set(info_node.element_name, value)
			)
	
	for info_node in page_info_container.get_children():
		if info_node is InfoRow:
			info_node.value_changed.connect(func (value: Variant) -> void:
				page_info[_get_selected_item_index()].set(info_node.element_name, value)
			)
	
	project_popup_menu.id_pressed.connect(_on_project_popup_pressed)
	view_mode_popup_menu.index_pressed.connect(_on_view_mode_popup_pressed)
	save_file_dialog.file_selected.connect(_on_save_location_selected)
	
	update_save_progress.connect(func(v) -> void:
		%SaveProgressPopup/ProgressBar.value = v * 100
	)
	
	_update_view()


func add_page(page_image: Image, page_image_path: String = "") -> void:
	var page_date: Dictionary = {
		"ImageSize": page_image.get_data_size(),
		"ImageWidth": page_image.get_width(),
		"ImageHeight": page_image.get_height(),
		
		# default values
		"Type": "Story",
		"DoublePage": false,
		"_page_image": page_image,
	}
	
	if not page_image_path.is_empty():
		page_date["_page_image_path"] = page_image_path
	
	page_info.append(page_date)
	
	var index: int = page_list.add_item(("page %d" % page_info.size()) + (": %s" % page_image_path if not page_image_path.is_empty() else ""), ImageTexture.create_from_image(page_image))
	
	page_list.select(index)
	page_list.item_selected.emit(index)


func _on_project_popup_pressed(id: int) -> void:
	const SAVE_CBZ: int = 2
	
	if id == SAVE_CBZ:
		save_file_dialog.popup_centered()


func _on_view_mode_popup_pressed(index: int) -> void:
	view_mode_popup_menu.set_item_checked(view_mode as int, false)
	view_mode = index as ViewMode
	view_mode_popup_menu.set_item_checked(index, true)
	#page_list.release_focus()


func _update_view() -> void:
	for info_node in general_info.get_children():
		if info_node is InfoRow:
			info_node.visible = info_node.flags & (1 << view_mode)
	
	for info_node in page_info_container.get_children():
		if info_node is InfoRow:
			info_node.visible = info_node.flags & (1 << view_mode)


func _on_files_dropped(files: PackedStringArray) -> void:
	for file in files:
		if is_image_file(file):
			add_page(Image.load_from_file(file), file)


func _on_item_selected(index: int) -> void:
	var seleced_data: Dictionary = page_info[index]
	
	preview_texture.texture = page_list.get_item_icon(index)
	
	for info_node in page_info_container.get_children():
		if info_node is InfoRow:
			if seleced_data.has(info_node.element_name):
				info_node.populate(seleced_data[info_node.element_name])
	
	page_data_split_container.visible = true


func _on_save_location_selected(destination: String) -> void:
	%SaveProgressPopup/ProgressBar.value = 0
	save_progress_popup.show()
	save_progress_popup.popup_centered()
	
	var thread := Thread.new()
	thread.start(_create_archive.bind(destination))
	await thread.wait_to_finish()
	
	save_progress_popup.hide()


func _create_archive(destination: String) -> void:
	var writer := ZIPPacker.new()
	
	if writer.open(destination):
		push_error("Failed to create zip at '%s'" % destination)
		return
	
	var padding: int = str(page_info.size()).length()
	
	for page_index in page_info.size():
		var page: Dictionary = page_info[page_index]
		var page_image: Image = page.get("_page_image") as Image
		assert(page_image)
		
		var page_number: String = str(page_index).pad_zeros(padding)
		
		# TODO: handle more file formats, but i am sleepy atm
		writer.start_file("%s.png" % page_number)
		var png_buffer := page_image.save_png_to_buffer()
		page["ImageSize"] = png_buffer.size()
		writer.write_file(png_buffer)
		
		writer.close_file()
		update_save_progress.emit.call_deferred(page_index/float(page_info.size()))
		await get_tree().process_frame
	
	writer.start_file("ComicInfo.xml")
	writer.write_file(_to_xml_string().to_utf8_buffer())
	writer.close_file()
	
	writer.close()


func _to_xml_string() -> String:
	var xml: String = '<?xml version="1.0" encoding="utf-8"?><ComicInfo xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema" Version="2.1">'
	
	for info_node in general_info.get_children():
		if info_node is InfoRow:
			if info_node.visible and info_node.is_included():
				xml += info_node.as_xml_node()
	
	xml += "<Pages>"
	for page_index: int in page_info.size():
		var page: Dictionary = page_info[page_index] as Dictionary
		xml += "<Page "
		
		xml += 'Image="%d" ' % page_index
		
		for page_attribute: String in page:
			if page_attribute.begins_with("_"):
				continue
			
			xml += '{attribute}="{value}" '.format({
				"attribute": page_attribute,
				"value": page[page_attribute],
			})
		
		xml += "/>"
	
	xml += "</Pages>"
	
	xml += "</ComicInfo>"
	return xml


func _get_selected_item_index() -> int:
	return page_list.get_selected_items()[0] if page_list.is_anything_selected() else -1


static func is_image_file(path: String) -> bool:
	var ext = path.get_extension().to_lower()
	return IMAGE_EXTENSIONS.has(ext)
