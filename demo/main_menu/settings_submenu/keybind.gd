class_name Keybind extends Button

signal rebind_started
signal rebind_ended

const MOUSE_ICONS: Dictionary[MouseButton, Texture2D] = {
	MOUSE_BUTTON_LEFT: preload("res://icons/cursor_default.png")
}
const NUM_SLOTS := 2
const ALL_ACTIONS := &""

static var action_not_found: Array[InputEvent] = []

static var _binds: Dictionary[StringName, Array] = {}

@export var action := &"":
	set = set_action
@export var slot := 0:
	set = set_slot
@export var placeholder := "--"

var _listening := false

static func _static_init() -> void:
	action_not_found.resize(NUM_SLOTS)
	action_not_found.make_read_only()
	load_from_input_map()

static func notify_input_map_changed() -> void:
	Globals.keybinds_changed.emit(ALL_ACTIONS)

static func load_from_input_map() -> void:
	get_custom_actions().all(load_action_from_input_map)

static func create() -> Keybind:
	return preload("res://main_menu/settings_submenu/keybind.tscn").instantiate()

static func to_str(event: InputEvent, default := "") -> String:
	return event.as_text().replace(" - Physical", "") if event != null else default

static func get_custom_actions() -> Array[StringName]:
	return InputMap.get_actions().filter(is_custom_action)

static func is_custom_action(action_name: StringName) -> bool:
	return not action_name.begins_with("ui_")

## Do not modify this array (use set_bind if you want to change the event)
static func get_binds(action_name: StringName) -> Array[InputEvent]:
	return _binds.get(action_name, action_not_found)

static func get_valid_binds(action_name: StringName) -> Array[InputEvent]:
	return get_binds(action_name).filter(func(bind: InputEvent) -> bool: return bind != null)

static func get_bind(action_name: StringName, event_slot: int) -> InputEvent:
	return get_binds(action_name)[event_slot]

static func set_bind(action_name: StringName, event_slot: int, new_event: InputEvent) -> bool:
	if not InputMap.has_action(action_name) or event_slot < 0 or NUM_SLOTS <= event_slot:
		return false
	_binds[action_name][event_slot] = new_event
	return save_action_to_input_map(action_name)

## NOTE: Duplicates only get saved as one slot
static func save_action_to_input_map(action_name: StringName) -> bool:
	if not InputMap.has_action(action_name):
		return false
	InputMap.action_erase_events(action_name)
	#
	for event in get_valid_binds(action_name):
		InputMap.action_add_event(action_name, event)
	Globals.keybinds_changed.emit(action_name)
	return true

static func load_action_from_input_map(action_name: StringName) -> bool:
	if not InputMap.has_action(action_name):
		return false
	var new_binds := InputMap.action_get_events(action_name)
	new_binds.resize(NUM_SLOTS)
	_binds[action_name] = new_binds
	return true

func _ready() -> void:
	update_ui()
	Globals.keybinds_changed.connect(_on_keybinds_changed)

func is_listening() -> bool:
	return _listening

func set_action(new_action: StringName) -> void:
	action = new_action
	disabled = not InputMap.has_action(new_action)
	update_ui()

func set_slot(new_slot: int) -> void:
	slot = clampi(new_slot, 0, NUM_SLOTS - 1)
	update_ui()

func update_ui() -> void:
	var event := get_bind(action, slot)
	text = to_str(event, placeholder)
	icon = MOUSE_ICONS.get(event.button_index) if event is InputEventMouseButton else null

func _on_keybinds_changed(action_name: StringName) -> void:
	if action_name == action or action_name == ALL_ACTIONS:
		update_ui()
	assert(is_custom_action(action_name) )

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed() and event.button_index == MOUSE_BUTTON_RIGHT:
		set_bind(action, slot, null)
	# (Right click unbinds the current keybind)

func _on_pressed() -> void:
	if _listening:
		return
	_listening = true
	rebind_started.emit()

func _input(event: InputEvent) -> void:
	if not _listening or not InputMap.has_action(action) or not (event is InputEventKey or event is InputEventMouseButton):
		return
	set_bind(action, slot, event)
	_listening = false
	rebind_ended.emit()
