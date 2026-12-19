class_name TechTreeScreen extends PanelContainer

signal cleared
signal upgrade_added(upgrade: PartUpgrade)
signal upgrade_removed(upgrade: PartUpgrade)

@export var branch_container: HFlowContainer

var tech_tree: TechTree:
	set = set_tech_tree

var _branches: Dictionary[String, TechTreeBranch] = {}
var _loaded: Dictionary[PartUpgrade, bool] = {}

func _ready() -> void:
	tech_tree = TechTree.get_default()
	add_upgrades()

func get_branch(group: String) -> TechTreeBranch:
	return _branches.get(group)

func set_tech_tree(new_tech_tree: TechTree) -> void:
	if tech_tree != null:
		_disconnect_signals(tech_tree)
	if new_tech_tree != null:
		_connect_signals(new_tech_tree)
	tech_tree = new_tech_tree
	add_upgrades()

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
	if not is_node_ready() or tech_tree == null:
		return false
	clear()
	var added := tech_tree.get_upgrades().map(add_upgrade)
	return not added.has(null)

func _change_group(old_group: String, new_group: String, upgrade: PartUpgrade) -> bool:
	var found := old_group in _branches and _branches[old_group].remove_upgrade(upgrade)
	add_branch(new_group).add_upgrade(upgrade)
	remove_branch(old_group)
	return found

func _change_tier(old_tier: int, new_tier: int, upgrade: PartUpgrade) -> bool:
	return upgrade.group in _branches and _branches[upgrade.group].change_tier(old_tier, new_tier, upgrade)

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
