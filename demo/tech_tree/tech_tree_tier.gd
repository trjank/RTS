@tool
class_name TechTreeTier extends PanelContainer

@export var container: VBoxContainer
@export var active := false:
	set = set_active
@export var active_color := Color.BLUE:
	set = set_active_color

var _upgrades: Dictionary[PartUpgrade, TechTreeButton] = {}

static func create() -> TechTreeTier:
	return preload("res://tech_tree/tech_tree_tier.tscn").instantiate()

func _ready() -> void:
	update_color()

func is_empty() -> bool:
	return _upgrades.is_empty()

func count_upgrades() -> int:
	return _upgrades.size()

func get_button(upgrade: PartUpgrade) -> TechTreeButton:
	return _upgrades.get(upgrade)

func set_active(is_active: bool) -> void:
	active = is_active
	update_color()

func set_active_color(new_active_color: Color) -> void:
	active_color = new_active_color
	update_color()

func update_color() -> void:
	self_modulate = active_color if active else Color.WHITE

func add_upgrade(upgrade: PartUpgrade) -> TechTreeButton:
	if upgrade in _upgrades:
		return null
	var button := TechTreeButton.create()
	button.upgrade = upgrade
	container.add_child(button)
	_upgrades[upgrade] = button
	return button

func remove_upgrade(upgrade: PartUpgrade) -> bool:
	var button := get_button(upgrade)
	if button == null:
		return false
	button.queue_free()
	return _upgrades.erase(upgrade)
