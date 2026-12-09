class_name MapSelector extends HFlowContainer

signal map_changed(new_map: Map)

static var _maps: Array[Map] = []

@export var file_dialog: FileDialog
@export var global := true

var map: Map:
	set = set_map
var button_group := ButtonGroup.new()

var _buttons: Dictionary[Map, MapButton] = {}

static func load_map_json(path: String) -> Map:
	var new_map := Map.from_json(path)
	new_map.display_name = path.get_file()
	load_map(new_map)
	return new_map

static func load_map(new_map: Map) -> void:
	if new_map == null:
		return
	_maps.append(new_map)
	Globals.map_added.emit(new_map)

static func unload_map(old_map: Map) -> void:
	_maps.erase(old_map)
	Globals.map_removed.emit(old_map)

static func load_folder(folder_path: String) -> void:
	for path in DirAccess.get_files_at(folder_path):
		load_map_json(folder_path.path_join(path) )
	assert(DirAccess.dir_exists_absolute(folder_path) )

func _ready() -> void:
	add_maps(_maps)
	button_group.pressed.connect(_on_button_pressed)
	Globals.map_added.connect(add_map)
	Globals.map_removed.connect(remove_map)

func set_map(new_map: Map) -> void:
	if new_map == map:
		return
	if new_map in _buttons:
		_buttons[new_map].button_pressed = true
	map = new_map
	map_changed.emit(new_map)

func add_map_json(path: String) -> bool:
	return add_map(Map.from_json(path) )

## Returns number that failed
func add_maps(maps: Array[Map] ) -> int:
	return maps.map(add_map).count(false)

func add_map(new_map: Map) -> bool:
	if new_map == null or new_map in _buttons:
		return false
	var button := MapButton.create()
	button.map = new_map
	button.button_group = button_group
	add_child(button)
	return true

func remove_map(old_map: Map) -> bool:
	if not old_map in _buttons:
		return false
	_buttons[old_map].queue_free()
	_buttons.erase(old_map)
	return true

func clear() -> void:
	for old_map in _buttons:
		_buttons[old_map].queue_free()

func _on_button_pressed(button: MapButton) -> void:
	map = button.map

func _on_file_dialog_file_selected(path: String) -> void:
	if global:
		load_map_json(path)
	else: # Add locally
		add_map_json(path)
	assert(path.ends_with(".json") )

func _on_import_button_pressed() -> void:
	file_dialog.show()
