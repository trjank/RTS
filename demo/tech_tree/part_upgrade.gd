class_name PartUpgrade extends RefCounted

signal display_name_changed(new_display_name: String)
signal tier_changed(old_tier: int, new_tier: int)
signal group_changed(old_group: String, new_group: String)
signal part_changed(old_part: PartData, new_part: PartData)
signal categories_changed(old_categories: int, new_categories: int)

enum Icon {
	NONE,
	DAMAGE,
	ENERGY,
	PART
}

const MIN_TIER := 0
const MAX_GROUP_LENGTH := 64
const MAX_NAME_LENGTH := 64
const CODE_LENGTH := 4
const NULL_CODE := "NULL"
const DEFAULT_FLAT_VALUE := 0.0
const DEFAULT_MULTIPLIER_VALUE := 1.0

static var PROPERTIES: Dictionary[String, Variant.Type] = {
	"tier": TYPE_INT,
	"group": TYPE_STRING,
	"display_name": TYPE_STRING,
	"part_code": TYPE_STRING,
	"category_names": TYPE_STRING,
	"cost_data": TYPE_DICTIONARY,
	"weapon_modifier_data": TYPE_DICTIONARY,
	"flat_data": TYPE_DICTIONARY,
	"multiplier_data": TYPE_DICTIONARY
}

var tier := MIN_TIER:
	set = set_tier
var group := "":
	set = set_group
var display_name := "":
	set = set_display_name
var part: PartData:
	set = set_part
var part_code: String:
	get = get_part_code, set = set_part_code
var categories: int = PartData.Category.NONE:
	set = set_categories
var cost := StrategicResources.NONE:
	set = set_cost
var weapon_modifiers := WeaponModifiers.NONE:
	set = set_weapon_modifiers
var category_names: String:
	get = get_category_names, set = set_category_names
var cost_data: Dictionary:
	get = get_cost_data, set = set_cost_data
var weapon_modifier_data: Dictionary:
	get = get_weapon_modifier_data, set = set_weapon_modifier_data
var flat_data: Dictionary:
	get = get_flat_data, set = set_flat_data
var multiplier_data: Dictionary:
	get = get_multiplier_data, set = set_multiplier_data

var _code := NULL_CODE
var _flat: Dictionary[StringName, float] = {}
var _multipliers: Dictionary[StringName, float] = {}

func _init(const_code := NULL_CODE) -> void:
	_code = const_code if const_code.length() == CODE_LENGTH else NULL_CODE

func to_dict() -> Dictionary:
	return TypeChecker.to_dict(self, PROPERTIES)

func load_dict(dict: Dictionary) -> bool:
	return TypeChecker.load_dict(self, dict, PROPERTIES, TypeChecker.CAST_NUMBERS)

func get_code() -> String:
	return _code

func get_weapon_modifier_data() -> Dictionary:
	return weapon_modifiers.to_dict()

func get_cost_data() -> Dictionary:
	return cost.to_dict()

func set_cost_data(new_cost_data: Dictionary) -> void:
	cost = StrategicResources.from_dict(new_cost_data, true)

func get_flat(property: StringName) -> float:
	return _flat.get(property, DEFAULT_FLAT_VALUE)

func get_flat_data() -> Dictionary[StringName, float]:
	return _flat.duplicate()

func get_multiplier_data() -> Dictionary[StringName, float]:
	return _multipliers.duplicate()

func get_multiplier(property: StringName) -> float:
	return _multipliers.get(property, DEFAULT_MULTIPLIER_VALUE)

func get_category_names() -> String:
	return Flags.format(categories, PartData.Category)

func get_part_code() -> String:
	return part.get_code() if part != null else PartData.FALLBACK_CODE

func set_part_code(new_part_code: String) -> void:
	part = PartManager.get_part(new_part_code)

func set_cost(new_cost: StrategicResources) -> void:
	cost = new_cost if new_cost != null else StrategicResources.NONE

func set_weapon_modifier_data(new_weapon_modifier_data: Dictionary) -> void:
	weapon_modifiers = WeaponModifiers.from_dict(new_weapon_modifier_data)

func set_category_names(new_category_names: String) -> void:
	categories = Flags.parse(new_category_names, PartData.Category)

func set_part(new_part: PartData) -> void:
	if new_part == part:
		return
	var old_part := part
	part = new_part
	part_changed.emit(old_part, new_part)

func set_categories(new_categories: int) -> void:
	new_categories &= PartData.Category.ALL
	if new_categories == categories:
		return
	var old_categories := categories
	categories = new_categories
	categories_changed.emit(old_categories, new_categories)

func set_tier(new_tier: int) -> void:
	new_tier = maxi(new_tier, MIN_TIER)
	if new_tier == tier:
		return
	var old_tier := tier
	tier = new_tier
	tier_changed.emit(old_tier, new_tier)

func set_group(new_group: String) -> void:
	new_group = new_group.left(MAX_GROUP_LENGTH)
	if new_group == group:
		return
	var old_group := group
	group = new_group
	group_changed.emit(old_group, new_group)

func set_display_name(new_display_name: String) -> void:
	new_display_name = new_display_name.left(MAX_GROUP_LENGTH)
	if new_display_name == display_name:
		return
	display_name = new_display_name
	display_name_changed.emit(new_display_name)

func set_weapon_modifiers(new_weapon_modifiers: WeaponModifiers) -> void:
	weapon_modifiers = new_weapon_modifiers if new_weapon_modifiers != null else WeaponModifiers.NONE

func set_flat_data(new_flat_data: Dictionary) -> bool:
	var success := true
	if not TypeChecker.type_check_keys_values(new_flat_data, TypeChecker.ONLY_STRINGS, TypeChecker.ONLY_NUMBERS):
		return false # Invalid dictionary structure
	for key in new_flat_data:
		success = set_flat_upgrade(key, new_flat_data[key] ) and success
	return success

func set_multiplier_data(new_multiplier_data: Dictionary) -> bool:
	var success := true
	if not TypeChecker.type_check_keys_values(new_multiplier_data, TypeChecker.ONLY_STRINGS, TypeChecker.ONLY_NUMBERS):
		return false # Invalid dictionary structure
	for key in new_multiplier_data:
		success = set_multiplier_upgrade(key, new_multiplier_data[key] ) and success
	return success

func set_flat_upgrade(property: StringName, flat: float) -> bool:
	return PartManager.PART_PROPERTIES.get(property, TYPE_NIL) == TYPE_FLOAT and _flat.set(property, flat)

func set_multiplier_upgrade(property: StringName, multiplier: float) -> bool:
	return PartManager.PART_PROPERTIES.get(property, TYPE_NIL) == TYPE_FLOAT and _multipliers.set(property, multiplier)

func modify(property: StringName, value: float) -> float:
	return value * get_multiplier(property) + get_flat(property)

func add_flat(upgrade: PartUpgrade) -> void:
	for property in upgrade._flat:
		_flat[property] = get_flat(property) + upgrade._flat[property]
	assert(upgrade != self)

func add_multipliers(upgrade: PartUpgrade) -> void:
	for property in upgrade._multipliers:
		_multipliers[property] = get_multiplier(property) + upgrade._multipliers[property]
	assert(upgrade != self)

func add(upgrade: PartUpgrade) -> void:
	add_flat(upgrade)
	add_multipliers(upgrade)
	weapon_modifiers.add(upgrade.weapon_modifiers)
