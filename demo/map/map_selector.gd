class_name MapSelector extends HFlowContainer

static var _maps: Array[Map] = []

var button_group := ButtonGroup.new()

var _buttons: Dictionary[Map, MapButton] = {}

func clear() -> void:
	for map in _buttons:
		_buttons[map].queue_free()

func load_folder(folder_path: String) -> void:
	for path in DirAccess.get_files_at(folder_path):
		add_map_from_file(path)

func add_map(map: Map) -> void:
	if map == null:
		return
	var button := MapButton.create()
	button.map = map
	add_child(button)

func add_map_from_file(path: String) -> void:
	if not path.ends_with(".json"):
		return
	var map := Map.from_json(path)
	add_map(map)

func _on_file_dialog_file_selected(path: String) -> void:
	print(path)
	# TODO: Load the map
