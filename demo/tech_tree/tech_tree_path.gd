class_name TechTreePath extends RefCounted

signal cleared
signal tech_tree_changed(new_tech_tree: TechTree)
signal upgrade_added(upgrade: PartUpgrade)
signal upgrade_removed(upgrade: PartUpgrade)

var tech_tree: TechTree:
	set = set_tech_tree

var _tiers: Dictionary[String, int] = {}
var _upgrades: Dictionary[String, PartUpgrade] = {}
var _part_upgrades: Dictionary[PartData, PartUpgrade] = {}
var _category_upgrades: Dictionary[PartData.Category, PartUpgrade] = {}

static func combine(upgrades: Array[PartUpgrade] ) -> PartUpgrade:
	return upgrades.reduce(func(sum: PartUpgrade, upgrade: PartUpgrade) -> PartUpgrade: sum.add(upgrade); return sum, PartUpgrade.new() )

func to_list() -> Array[String]:
	return _upgrades.keys()

func load_list(list: Array[String] ) -> bool:
	return tech_tree != null and not list.map(add_code).has(false)

func count_upgrades() -> int:
	return _upgrades.size()

func count_part_upgrades() -> int:
	return _part_upgrades.size()

func count_category_upgrades() -> int:
	return _category_upgrades.size()

func has_code(code: String) -> bool:
	return code in _upgrades

func has_upgrade(upgrade: PartUpgrade) -> bool:
	return upgrade != null and _upgrades.get(upgrade.get_code() ) == upgrade

func get_tier(group: String) -> int:
	return _tiers.get(group, 0)

func get_upgrade(code: String) -> PartUpgrade:
	return _upgrades.get(code)

func get_part_upgrade(part: PartData) -> PartUpgrade:
	return _part_upgrades.get(part)

func get_category_upgrade(category: PartData.Category) -> PartUpgrade:
	return _category_upgrades.get(category)

func get_part_upgrades(part: PartData) -> Array[PartUpgrade]:
	return tech_tree.get_part_upgrades(part).filter(has_upgrade)

func get_category_upgrades(category: PartData.Category) -> Array[PartUpgrade]:
	return tech_tree.get_category_upgrades(category).filter(has_upgrade)

func set_tech_tree(new_tech_tree: TechTree) -> void:
	if new_tech_tree == tech_tree:
		return
	if tech_tree != null:
		_disconnect_signals(tech_tree)
	if new_tech_tree != null:
		_connect_signals(new_tech_tree)
	tech_tree = new_tech_tree
	tech_tree_changed.emit(new_tech_tree)

func clear() -> void:
	_upgrades.clear()
	_part_upgrades.clear()
	_category_upgrades.clear()
	cleared.emit()

func add_code(code: String) -> bool:
	return tech_tree != null and _add_upgrade(tech_tree.get_upgrade(code) )

func remove_code(code: String) -> bool:
	return tech_tree != null and _remove_upgrade(tech_tree.get_upgrade(code) )

func _add_upgrade(upgrade: PartUpgrade) -> bool:
	if has_upgrade(upgrade):
		return false
	_upgrades[upgrade.get_code() ] = upgrade
	update_part(upgrade.part)
	update_category(upgrade.categories)
	upgrade_added.emit(upgrade)
	return true

func _remove_upgrade(upgrade: PartUpgrade) -> bool:
	if not _upgrades.erase(upgrade):
		return false
	update_part(upgrade.part)
	update_category(upgrade.categories)
	upgrade_removed.emit(upgrade)
	return true

func buy_upgrade(code: String, resources: StrategicResources, cost_multiplier := 1.0) -> bool:
	if tech_tree == null or has_code(code):
		return false
	var upgrade := tech_tree.get_upgrade(code)
	return upgrade != null and resources.buy(upgrade.cost, cost_multiplier) and _add_upgrade(upgrade)

func update_part(part: PartData) -> bool:
	if part == null:
		return false
	var upgrades := get_part_upgrades(part)
	return _part_upgrades.erase(part) if upgrades.is_empty() else _part_upgrades.set(part, combine(upgrades) )

func update_category(category: PartData.Category) -> bool:
	if category == PartData.Category.NONE:
		return false
	var upgrades := get_category_upgrades(category)
	return _category_upgrades.erase(category) if upgrades.is_empty() else _category_upgrades.set(category, combine(upgrades) )

func _connect_signals(new_tech_tree: TechTree) -> void:
	new_tech_tree.cleared.connect(clear)
	new_tech_tree.upgrade_removed.connect(_remove_upgrade)
	new_tech_tree.part_upgrade_added.connect(update_part.unbind(1) )
	new_tech_tree.part_upgrade_removed.connect(update_part.unbind(1) )
	new_tech_tree.category_upgrade_added.connect(update_category.unbind(1) )
	new_tech_tree.category_upgrade_removed.connect(update_category.unbind(1) )

func _disconnect_signals(old_tech_tree: TechTree) -> void:
	old_tech_tree.cleared.disconnect(clear)
	old_tech_tree.upgrade_removed.disconnect(_remove_upgrade)
	old_tech_tree.part_upgrade_added.disconnect(update_part)
	old_tech_tree.part_upgrade_removed.disconnect(update_part)
	old_tech_tree.category_upgrade_added.disconnect(update_category)
	old_tech_tree.category_upgrade_removed.disconnect(update_category)
