class_name TechTreeButton extends PanelContainer

signal pressed(which_upgrade: PartUpgrade)

@export var active := true:
	set = set_active
@export var active_color := Color.WHITE:
	set = set_active_color
@export var positive_color := Color.GREEN
@export var negative_color := Color.RED
@export var resource_counter: ResourceCounter
@export var name_label: Label
@export var modifiers_label: RichTextLabel

var upgrade: PartUpgrade:
	set = set_upgrade

static func create() -> TechTreeButton:
	return preload("res://tech_tree/tech_tree_button.tscn").instantiate()

func _ready() -> void:
	update_color()
	update_ui()
	update_modifiers()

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

func add_flat_modifier(modifier: String, flat: float) -> void:
	if is_zero_approx(flat):
		return # Modifier has no effect
	var color := negative_color if flat <= 0.0 else positive_color
	modifiers_label.text += "[color=%s]%+.1f[/color] %s\n" % [color.to_html(), flat, modifier]

func add_multiplier_modifier(modifier: String, multiplier: float) -> void:
	if is_equal_approx(multiplier, 1.0):
		return # Modifier has no effect
	var percent := 100.0 * (multiplier - 1.0)
	var color := negative_color if percent <= 0.0 else positive_color
	modifiers_label.text += "[color=%s]%+.0f%%[/color] %s\n" % [color.to_html(), percent, modifier]

func add_modifier(modifier: String, flat: float, multiplier: float) -> void:
	add_flat_modifier(modifier, flat)
	add_multiplier_modifier(modifier, multiplier)

func update_modifiers() -> void:
	if not is_node_ready():
		return
	modifiers_label.text = ""
	if upgrade == null:
		return
	for flat in upgrade._flat:
		add_flat_modifier(flat, upgrade._flat[flat] )
	for multiplier in upgrade._multipliers:
		add_multiplier_modifier(multiplier, upgrade._multipliers[multiplier] )
	_show_weapon_modifiers(upgrade.weapon_modifiers)

func _show_weapon_modifiers(mods: WeaponModifiers) -> void:
	if mods == WeaponModifiers.NONE:
		return
	add_modifier("damage", mods.flat_damage, mods.multiplier_damage)
	add_modifier("energy", mods.flat_energy, mods.multiplier_energy)
	add_modifier("energy drain", mods.flat_energy_drain, mods.multiplier_energy_drain)
	add_modifier("cooldown", mods.flat_cooldown, mods.multiplier_cooldown)
	add_modifier("range", mods.flat_range, mods.multiplier_range)
	add_modifier("speed", mods.flat_speed, mods.multiplier_speed)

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
		pressed.emit(upgrade)
