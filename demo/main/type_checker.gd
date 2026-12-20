## Useful functions for user input validation
class_name TypeChecker

const CAST_COLORS: Dictionary[Variant.Type, Variant.Type] = {
	TYPE_STRING: TYPE_COLOR
}
const CAST_NUMBERS: Dictionary[Variant.Type, Variant.Type] = {
	TYPE_INT: TYPE_FLOAT,
	TYPE_FLOAT: TYPE_INT
}
const CAST_NUMBERS_AND_COLORS: Dictionary[Variant.Type, Variant.Type] = {
	TYPE_INT: TYPE_FLOAT,
	TYPE_FLOAT: TYPE_INT,
	TYPE_STRING: TYPE_COLOR
}
const ONLY_STRINGS: Dictionary[Variant.Type, bool] = {
	TYPE_STRING: true,
	TYPE_STRING_NAME: true
}
const ONLY_NUMBERS: Dictionary[Variant.Type, bool] = {
	TYPE_FLOAT: true,
	TYPE_INT: true
}

## Checks whether ALL keys match the given types
static func type_check_keys(dict: Dictionary, allowed_types: Dictionary[Variant.Type, bool] ) -> bool:
	return dict.keys().all(func(key: Variant) -> bool: return allowed_types.get(typeof(key), false) )

## Checks whether ALL values match the given types
static func type_check_values(dict: Dictionary, allowed_types: Dictionary[Variant.Type, bool] ) -> bool:
	return dict.values().all(func(value: Variant) -> bool: return allowed_types.get(typeof(value), false) )

## Checks whether ALL keys and values match the given types
static func type_check_keys_values(dict: Dictionary, allowed_key_types: Dictionary[Variant.Type, bool], allowed_value_types: Dictionary[Variant.Type, bool] ) -> bool:
	return type_check_keys(dict, allowed_key_types) and type_check_values(dict, allowed_value_types)

## Checks whether specific key-value pairs have valid types
static func type_check(data: Dictionary, template: Dictionary[String, Variant.Type], strict_keys := true, allowed_casts: Dictionary[Variant.Type, Variant.Type] = {} ) -> bool:
	return data.keys().all(type_check_entry.bind(data, template, strict_keys, allowed_casts) )

static func type_check_entry(key: Variant, data: Dictionary, template: Dictionary[String, Variant.Type], strict_keys := true, allowed_casts: Dictionary[Variant.Type, Variant.Type] = {} ) -> bool:
	if not key in template:
		return not strict_keys
	var type := typeof(data[key] )
	var type_allowed := template[key]
	return type == type_allowed or allowed_casts.get(type, TYPE_NIL) == type_allowed

static func to_dict(object: Object, syntax: Dictionary[String, Variant.Type] ) -> Dictionary:
	var dict := {}
	#
	for property in syntax:
		dict[property] = object.get(property)
	return dict

static func load_dict(object: Object, dict: Dictionary, syntax: Dictionary[String, Variant.Type], allowed_casts: Dictionary[Variant.Type, Variant.Type] = {} ) -> bool:
	if not type_check(dict, syntax, true, allowed_casts):
		return false
	for property in dict:
		object.set(property, dict[property] )
	return true
