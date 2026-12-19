class_name TechTree extends RefCounted

signal cleared
signal upgrade_added(upgrade: PartUpgrade)
signal upgrade_removed(upgrade: PartUpgrade)
signal part_upgrade_added(part: PartData, upgrade: PartUpgrade)
signal part_upgrade_removed(part: PartData, upgrade: PartUpgrade)
signal category_upgrade_added(category: PartData.Category, upgrade: PartUpgrade)
signal category_upgrade_removed(category: PartData.Category, upgrade: PartUpgrade)

const DEFAULT_PATH := "res://tech_tree/default.json"

static var _default: TechTree

var _upgrades: Dictionary[String, PartUpgrade] = {}
var _part_upgrades: Dictionary[PartData, Array] = {}
var _category_upgrades: Dictionary[PartData.Category, Array] = {}

static func get_default() -> TechTree:
	_default = from_json(DEFAULT_PATH) if _default == null and PartManager != null else _default
	return _default # Need to lazy load because static init happens before autoloads (PartManager)

static func from_dict(dict: Dictionary) -> TechTree:
	var tech_tree := TechTree.new()
	tech_tree.load_dict(dict)
	return tech_tree

static func from_json(path: String) -> TechTree:
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.parse_string(text) as Dictionary
	return from_dict(json) if json != null else null

static func upgrades_to_dict(upgrades: Array[PartUpgrade] ) -> Array:
	return upgrades.map(func(upgrade: PartUpgrade) -> Dictionary: return upgrade.to_dict() )

func count_part_upgrades() -> int:
	return _part_upgrades.size()

func count_category_upgrades() -> int:
	return _category_upgrades.size()

func count_upgrades() -> int:
	return _upgrades.size()

func has_code(code: String) -> bool:
	return code in _upgrades

func has_upgrade(upgrade: PartUpgrade) -> bool:
	return upgrade != null and _upgrades.get(upgrade.code) == upgrade

func get_upgrade(code: String) -> PartUpgrade:
	return _upgrades.get(code)

func get_upgrades() -> Array[PartUpgrade]:
	return _upgrades.values()

func get_part_upgrades(part: PartData) -> Array[PartUpgrade]:
	return _part_upgrades.get(part, [] as Array[PartUpgrade] ).duplicate()

func get_category_upgrades(category: PartData.Category) -> Array[PartUpgrade]:
	return _category_upgrades.get(category, [] as Array[PartUpgrade] ).duplicate()

func to_list() -> Array[String]:
	return _upgrades.keys()

func to_dict() -> Dictionary[String, Dictionary]:
	var dict: Dictionary[String, Dictionary] = {}
	#
	for code in _upgrades:
		dict[code] = _upgrades[code].to_dict()
	return dict

func load_dict(dict: Dictionary) -> bool:
	clear()
	var success := true
	if not TypeChecker.type_check_keys_values(dict, TypeChecker.ONLY_STRINGS, {TYPE_DICTIONARY: true} ):
		return false # Invalid dictionary structure
	for code: String in dict:
		success = load_upgrade(code, dict[code] ) != null and success
	return success

func clear() -> void:
	_part_upgrades.clear()
	_category_upgrades.clear()
	_upgrades.clear()
	cleared.emit()

func load_upgrade(code: String, dict: Dictionary) -> PartUpgrade:
	var upgrade := create_upgrade(code)
	return upgrade if upgrade != null and upgrade.load_dict(dict) else null

func create_upgrade(code: String) -> PartUpgrade:
	if code.length() != PartUpgrade.CODE_LENGTH or code in _upgrades:
		return null
	var upgrade := PartUpgrade.new(code)
	upgrade.categories_changed.connect(_on_upgrade_categories_changed.bind(upgrade) )
	upgrade.part_changed.connect(_on_upgrade_part_changed.bind(upgrade) )
	_upgrades[code] = upgrade
	upgrade_added.emit(upgrade)
	return upgrade

func remove_upgrade(code: String) -> bool:
	if not _upgrades.erase(code):
		return false
	var upgrade := _upgrades[code]
	upgrade.part = null
	upgrade.categories = PartData.Category.NONE
	upgrade.categories_changed.disconnect(_on_upgrade_categories_changed)
	upgrade.part_changed.disconnect(_on_upgrade_part_changed)
	upgrade_removed.emit(upgrade)
	return true

func _on_upgrade_part_changed(old_part: PartData, new_part: PartData, upgrade: PartUpgrade) -> void:
	if old_part != null:
		_remove_part(old_part, upgrade)
	if new_part != null:
		_add_part(new_part, upgrade)
	assert(upgrade != null)

func _on_upgrade_categories_changed(old_categories: int, new_categories: int, upgrade: PartUpgrade) -> void:
	TypeChecker.iterate_flags(old_categories & ~new_categories, _remove_category.bind(upgrade) )
	TypeChecker.iterate_flags(new_categories & ~old_categories, _add_category.bind(upgrade) )
	assert(upgrade != null)

func _add_part(part: PartData, upgrade: PartUpgrade) -> void:
	var upgrades: Array[PartUpgrade] = _part_upgrades.get_or_add(part, [] as Array[PartUpgrade] )
	upgrades.append(upgrade)
	part_upgrade_added.emit(part, upgrade)

func _add_category(category: PartData.Category, upgrade: PartUpgrade) -> void:
	var upgrades: Array[PartUpgrade] = _category_upgrades.get_or_add(category, [] as Array[PartUpgrade] )
	upgrades.append(upgrade)
	category_upgrade_added.emit(category, upgrade)

func _remove_part(part: PartData, upgrade: PartUpgrade) -> void:
	var upgrades := _part_upgrades[part]
	upgrades.erase(upgrade)
	if upgrades.is_empty():
		_part_upgrades.erase(part)
	part_upgrade_removed.emit(part, upgrade)

func _remove_category(category: PartData.Category, upgrade: PartUpgrade) -> void:
	var upgrades := _category_upgrades[category]
	upgrades.erase(upgrade)
	if upgrades.is_empty():
		_part_upgrades.erase(category)
	category_upgrade_removed.emit(category, upgrade)
