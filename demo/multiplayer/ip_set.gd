class_name IPSet extends RefCounted

var _set: Dictionary[String, bool] = {}

func has(ip_address: String) -> bool:
	return ip_address in _set

func add(ip_address: String) -> bool:
	# TODO: validate ip
	_set[ip_address] = true
	return true

func remove(ip_address: String) -> bool:
	return _set.erase(ip_address)

func save_txt(path: String) -> bool:
	if not path.ends_with(".txt"):
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	return file.store_string("\n".join(_set.keys() ) )

func load_txt(path: String) -> bool:
	if not path.ends_with(".txt"):
		return false
	var lines := FileAccess.get_file_as_string(path)
	# Each line is its own ip_address
	for ip_address in lines.split("\n", false):
		add(ip_address)
	return FileAccess.get_open_error() == OK
