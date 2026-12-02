class_name KeybindGridContainer extends GridContainer

func _ready() -> void:
	for action in Keybind.get_custom_actions():
		add_action(action)
	columns = 1 + Keybind.NUM_SLOTS

func add_action(action: StringName) -> void:
	_add_action_name(action)
	#
	for slot in range(Keybind.NUM_SLOTS):
		_add_keybind_slot(action, slot)
	assert(get_child_count() % (1 + Keybind.NUM_SLOTS) == 0)

func _add_action_name(action: StringName) -> void:
	var label := Label.new()
	label.text = action
	add_child(label)

func _add_keybind_slot(action: StringName, slot: int) -> void:
	var keybind := Keybind.create()
	keybind.action = action
	keybind.slot = slot
	add_child(keybind)
