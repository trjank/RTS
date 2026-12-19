@tool
class_name TechTreeButton extends PanelContainer

signal pressed

@export var active := true:
	set = set_active
@export var active_color := Color.WHITE:
	set = set_active_color
@export var positive_color := Color.GREEN
@export var negative_color := Color.RED
@export var resource_counter: ResourceCounter
@export var name_label: Label
@export var modifiers_label: Label

var upgrade: PartUpgrade:
	set = set_upgrade

static func create() -> TechTreeButton:
	return preload("res://tech_tree/tech_tree_button.tscn").instantiate()

func _ready() -> void:
	update_color()
	update_ui()

func set_active(is_active: bool) -> void:
	active = is_active
	update_color()

func set_active_color(new_active_color: Color) -> void:
	active_color = new_active_color
	update_color()

func set_upgrade(new_upgrade: PartUpgrade) -> void:
	if upgrade != null:
		_disconnect_signals(upgrade)
	if new_upgrade != null:
		_connect_signals(new_upgrade)
	upgrade = new_upgrade
	active = false
	update_ui()

func update_ui() -> void:
	if not is_node_ready():
		return
	if upgrade == null:
		_clear_ui()
	else:
		_set_ui()

func _get_number_color(value: float) -> Color:
	return positive_color if value <= 0.0 else negative_color

func add_modifier(modifier: String, flat: float, multiplier: float) -> void:
	var bb_code := ""
	if not is_zero_approx(flat):
		bb_code += "[color=%s]+%+.1f[/color] " % [_get_number_color(flat).to_html(), flat]
	if not is_zero_approx(multiplier):
		bb_code += "[color=%s]+%+.1f[/color] " % [_get_number_color(flat).to_html(), multiplier]
	modifiers_label.text += bb_code + modifier + "\n" if bb_code != "" else ""

func update_modifiers() -> void:
	modifiers_label.text = ""
	if upgrade == null:
		return

func _clear_ui() -> void:
	name_label.text = ""
	resource_counter.resources = StrategicResources.NONE

func _set_ui() -> void:
	name_label.text = upgrade.display_name
	resource_counter.resources = upgrade.cost

func update_color() -> void:
	self_modulate = active_color if active else Color.WHITE

func _connect_signals(new_upgrade: PartUpgrade) -> void:
	new_upgrade.display_name_changed.connect(update_ui.unbind(1) )

func _disconnect_signals(old_upgrade: PartUpgrade) -> void:
	old_upgrade.display_name_changed.disconnect(update_ui)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		pressed.emit()
