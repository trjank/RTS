class_name TechTreeTier extends VBoxContainer

signal upgrade_pressed(upgrade: PartUpgrade)

@export var active := false:
	set = set_active
@export var active_color := Color.BLUE:
	set = set_active_color
@export var tier := 1:
	set = set_tier
@export var tier_label: Label
@export var container: VBoxContainer
@export var strip: PanelContainer
@export var jigsaw_left: TextureRect
@export var jigsaw_right: TextureRect

var _upgrades: Dictionary[PartUpgrade, TechTreeButton] = {}

static func create() -> TechTreeTier:
	return preload("res://tech_tree/tech_tree_tier.tscn").instantiate()

func _ready() -> void:
	update_color()
	update_tier()

func is_empty() -> bool:
	return _upgrades.is_empty()

func count_upgrades() -> int:
	return _upgrades.size()

func get_button(upgrade: PartUpgrade) -> TechTreeButton:
	return _upgrades.get(upgrade)

func set_tier(new_tier: int) -> void:
	tier = new_tier
	update_tier()

func set_active(is_active: bool) -> void:
	active = is_active
	update_color()

func set_active_color(new_active_color: Color) -> void:
	active_color = new_active_color
	update_color()

func update_tier() -> void:
	if is_node_ready():
		tier_label.text = Globals.roman_numeral(tier)
	assert(tier > 0)

func update_color() -> void:
	if not is_node_ready():
		return
	var color := active_color if active else Color.WHITE
	strip.self_modulate = color
	jigsaw_left.self_modulate = color
	jigsaw_right.self_modulate = color

func activate_path(path: TechTreePath) -> void:
	for upgrade in _upgrades:
		_upgrades[upgrade].active = path.has_upgrade(upgrade)

func add_upgrade(upgrade: PartUpgrade) -> TechTreeButton:
	if upgrade in _upgrades:
		return null
	var button := TechTreeButton.create()
	button.upgrade = upgrade
	button.pressed.connect(upgrade_pressed.emit)
	container.add_child(button)
	_upgrades[upgrade] = button
	return button

func remove_upgrade(upgrade: PartUpgrade) -> bool:
	var button := get_button(upgrade)
	if button == null:
		return false
	button.queue_free()
	return _upgrades.erase(upgrade)
