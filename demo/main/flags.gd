class_name Flags

static func has_multiple_flags(flags: int) -> bool:
	return flags & flags - 1 != 0

static func iterate(flags: int, f: Callable, try_empty := false) -> void:
	if try_empty and flags == 0:
		f.call(flags)
	while flags > 0:
		f.call(flags & -flags)
		flags &= flags - 1
	assert(0 <= flags)

## NOTE: You can (and should) pass an enum directly to name_to_value
static func parse(string: String, name_to_value: Dictionary, delimeter := " | ") -> int:
	var flags := 0
	#
	for name in string.split(delimeter, false):
		flags |= name_to_value.get(name, 0)
	return flags

## NOTE: You can (and should) pass an enum directly to name_to_value
static func format(flags: int, name_to_value: Dictionary, delimiter := " | ", empty := "") -> String:
	if flags == 0:
		return empty
	var has_flag := func(property: String) -> bool:
		return flags & name_to_value[property] and not has_multiple_flags(name_to_value[property] )
	return delimiter.join(name_to_value.keys().filter(has_flag) )

static func format_custom(flags: int, value_to_name: Dictionary, delimiter := " | ") -> String:
	var names := PackedStringArray()
	iterate(flags, func(flag: int) -> void:
		names.append(value_to_name.get(flag, "") ), true)
	return delimiter.join(names)
