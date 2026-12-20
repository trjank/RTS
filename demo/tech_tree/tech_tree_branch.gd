class_name TechTreeBranch extends HBoxContainer

signal upgrade_pressed(upgrade: PartUpgrade)

@export var group_label: Label
@export var tiers_container: HBoxContainer

var group := "":
	set = set_group

var _tiers: Dictionary[int, TechTreeTier] = {}

static func create() -> TechTreeBranch:
	return preload("res://tech_tree/tech_tree_branch.tscn").instantiate()

func _ready() -> void:
	group_label.text = group

func is_empty() -> bool:
	return _tiers.is_empty()

func count_tiers() -> int:
	return _tiers.size()

func get_tier(tier: int) -> TechTreeTier:
	return _tiers.get(tier)

func set_group(new_group: String) -> void:
	if is_node_ready():
		group_label.text = new_group
	group = new_group

func add_tier(tier: int) -> TechTreeTier:
	if tier in _tiers:
		return _tiers[tier]
	var container := TechTreeTier.create()
	container.tier = tier
	container.upgrade_pressed.connect(upgrade_pressed.emit)
	tiers_container.add_child(container)
	tiers_container.move_child(container, clampi(tier - 1, 0, tiers_container.get_child_count() - 1) )
	_tiers[tier] = container
	return container

func remove_tier(tier: int) -> bool:
	var container := get_tier(tier)
	if container == null or not container.is_empty():
		return false
	container.queue_free()
	return _tiers.erase(tier)

## NOTE: This does not detect changes to upgrade.group or upgrade.tier (use change_tier for that)
func add_upgrade(upgrade: PartUpgrade) -> TechTreeButton:
	if upgrade == null:
		return null
	var container := add_tier(upgrade.tier)
	var button := container.add_upgrade(upgrade)
	return button

func activate_path(path: TechTreePath) -> void:
	for tier in _tiers:
		_tiers[tier].activate_path(path)

func remove_upgrade(upgrade: PartUpgrade) -> bool:
	return upgrade != null and get_tier(upgrade.tier) != null and (remove_tier(upgrade.tier) or get_tier(upgrade.tier).remove_upgrade(upgrade) )

func change_tier(old_tier: int, new_tier: int, upgrade: PartUpgrade) -> bool:
	var from := get_tier(old_tier)
	var to := get_tier(new_tier)
	return from != null and to != null and from.remove_upgrade(upgrade) and to.add_upgrade(upgrade) != null
