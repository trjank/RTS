class_name TechTreeScreen extends PanelContainer

signal cleared
signal upgrade_added(upgrade: PartUpgrade)
signal upgrade_removed(upgrade: PartUpgrade)

@export var branch_container: VBoxContainer
@export var resource_counter: ResourceCounter

var player: Player:
	set = set_player

var _tech_tree: TechTree:
	set = _set_tech_tree
var _tech_tree_path: TechTreePath:
	set = _set_tech_tree_path
var _branches: Dictionary[String, TechTreeBranch] = {}
var _loaded: Dictionary[PartUpgrade, bool] = {}

func _ready() -> void:
	add_upgrades()
	update_resources()
	activate_path()

func get_branch(group: String) -> TechTreeBranch:
	return _branches.get(group)

func set_player(new_player: Player) -> void:
	if player != null:
		player.tech_tree_path_changed.disconnect(_set_tech_tree_path)
	if new_player != null:
		new_player.tech_tree_path_changed.connect(_set_tech_tree_path)
	player = new_player
	_tech_tree_path = player.tech_tree_path if new_player != null else null
	update_resources()

func _set_tech_tree(new_tech_tree: TechTree) -> void:
	if new_tech_tree == _tech_tree:
		return
	if _tech_tree != null:
		_disconnect_signals(_tech_tree)
	if new_tech_tree != null:
		_connect_signals(new_tech_tree)
	_tech_tree = new_tech_tree
	add_upgrades()

func _set_tech_tree_path(new_tech_tree_path: TechTreePath) -> void:
	if new_tech_tree_path == _tech_tree_path:
		return
	if _tech_tree_path != null:
		_disconnect_path_signals(_tech_tree_path)
	if new_tech_tree_path != null:
		_connect_path_signals(new_tech_tree_path)
	_tech_tree_path = new_tech_tree_path
	_tech_tree = new_tech_tree_path.tech_tree if new_tech_tree_path != null else null
	activate_path()

func update_resources() -> void:
	if is_node_ready():
		resource_counter.resources = player.resources if player != null else StrategicResources.NONE

func buy_upgrade(upgrade: PartUpgrade) -> bool:
	return player != null and player.buy_upgrade(upgrade.get_code() )

func activate_path() -> bool:
	if not is_node_ready() or player == null:
		return false
	for branch in _branches:
		_branches[branch].activate_path(player.tech_tree_path)
	return true

func _activate_upgrade(upgrade: PartUpgrade) -> void:
	_branches[upgrade.group].get_tier(upgrade.tier).get_button(upgrade).active = true

func _deactivate_upgrade(upgrade: PartUpgrade) -> void:
	_branches[upgrade.group].get_tier(upgrade.tier).get_button(upgrade).active = false

func add_upgrade(upgrade: PartUpgrade) -> TechTreeButton:
	if upgrade == null:
		return null
	var button := add_branch(upgrade.group).add_upgrade(upgrade)
	if button == null:
		return null # Avoid duplicates
	_connect_upgrade_signals(upgrade)
	_loaded[upgrade] = true
	upgrade_added.emit(button)
	return button

func remove_upgrade(upgrade: PartUpgrade) -> void:
	if not upgrade.group in _branches:
		return
	_branches[upgrade.group].remove_upgrade(upgrade)
	_disconnect_upgrade_signals(upgrade)
	_loaded.erase(upgrade)
	upgrade_removed.emit(upgrade)

func clear() -> void:
	for upgrade in _loaded:
		_disconnect_upgrade_signals(upgrade)
	for branch in _branches:
		_branches[branch].queue_free()
	_loaded.clear()
	_branches.clear()
	cleared.emit()

func add_branch(group: String) -> TechTreeBranch:
	if group in _branches:
		return _branches[group]
	var branch := TechTreeBranch.create()
	branch.group = group
	branch.upgrade_pressed.connect(buy_upgrade)
	branch_container.add_child(branch)
	_branches[group] = branch
	return branch

func remove_branch(group: String) -> bool:
	var branch := get_branch(group)
	if branch == null or not branch.is_empty():
		return false
	branch.queue_free()
	return _branches.erase(group)

func add_upgrades() -> bool:
	if not is_node_ready() or _tech_tree == null:
		return false
	clear()
	var added := _tech_tree.get_upgrades().map(add_upgrade)
	return not added.has(null)

func _change_group(old_group: String, new_group: String, upgrade: PartUpgrade) -> bool:
	var found := old_group in _branches and _branches[old_group].remove_upgrade(upgrade)
	add_branch(new_group).add_upgrade(upgrade)
	remove_branch(old_group)
	return found

func _change_tier(old_tier: int, new_tier: int, upgrade: PartUpgrade) -> bool:
	return upgrade.group in _branches and _branches[upgrade.group].change_tier(old_tier, new_tier, upgrade)

func _disconnect_path_signals(old_path: TechTreePath) -> void:
	old_path.tech_tree_changed.disconnect(_set_tech_tree)
	old_path.upgrade_added.disconnect(_activate_upgrade)
	old_path.upgrade_removed.disconnect(_deactivate_upgrade)
	old_path.cleared.disconnect(activate_path)

func _connect_path_signals(new_path: TechTreePath) -> void:
	new_path.tech_tree_changed.connect(_set_tech_tree)
	new_path.upgrade_added.connect(_activate_upgrade)
	new_path.upgrade_removed.connect(_deactivate_upgrade)
	new_path.cleared.connect(activate_path)

func _connect_upgrade_signals(upgrade: PartUpgrade) -> void:
	upgrade.group_changed.connect(_change_group.bind(upgrade) )
	upgrade.tier_changed.connect(_change_tier.bind(upgrade) )

func _disconnect_upgrade_signals(upgrade: PartUpgrade) -> void:
	upgrade.group_changed.disconnect(_change_group)
	upgrade.tier_changed.disconnect(_change_tier)

func _connect_signals(new_tech_tree: TechTree) -> void:
	new_tech_tree.upgrade_added.connect(add_upgrade)
	new_tech_tree.upgrade_removed.connect(remove_upgrade)

func _disconnect_signals(old_tech_tree: TechTree) -> void:
	old_tech_tree.upgrade_added.disconnect(add_upgrade)
	old_tech_tree.upgrade_removed.disconnect(remove_upgrade)
